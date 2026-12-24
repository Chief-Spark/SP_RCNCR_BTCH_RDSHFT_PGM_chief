-- HU SLCOPRBA-2263 (SLCOPRBA-2265) - COPY novedades Reconocer a Bureau
-- Se despliega con la rama de SLCOPRBA-1581 (PGM SP Batch)
-- ============================================================
-- sp_cargar_novedad  (Redshift Bureau / procesosbatch, base dba_batch)
-- Paso 2 de la Step Function <prefijo>-upload-bureau-sfn, una vez por tabla
-- (Map, carga_max_concurrency a la vez):
--   CALL bdm_datos.sp_cargar_novedad(:run_id, :tabla)
-- Un solo procedimiento para las 7 tablas; arma el SQL a partir del nombre.
--
-- PASOS
--   1. Lista blanca: la tabla debe estar en ctl_novedad_llave. El run_id debe
--      estar registrado en ctl_novedad (sp_registrar_ctl_novedad).
--   2. Corrida obsoleta: si la tabla ya se cargo OK con un run_id POSTERIOR,
--      no se carga (una corrida vieja pisaria datos nuevos).
--   3. Temporal con las columnas del CSV del UNLOAD, en su orden:
--      nov_pk, nov_sk, [nov_tipo_identificacion, nov_numero_identificacion
--      si trae_persona], y <tabla>.* (columnas de la tabla final).
--   4. COPY de <carpeta del run_id>/data/<tabla>/ a la temporal
--      (CSV IGNOREHEADER 1 GZIP, role chaining). Via sp_execstring_des.
--      Si registros_esperados = 0 no hay COPY (el UNLOAD vacio puede no dejar
--      archivos y el COPY fallaria por prefijo inexistente).
--   5. Compara filas copiadas con registros_esperados. Si no cuadran: error y
--      la tabla final NO cambia.
--   6. Llaves repetidas: se cuentan en la temporal. Solo si las hay, o en
--      mat_info_punto_interes (d7 repite el punto por persona), el origen es
--      SELECT DISTINCT de las columnas finales; si no, la temporal misma.
--      En DELTA, llaves repetidas en el origen son error (el MERGE no admite
--      dos filas de origen para una de destino).
--   7. Carga, en UNA transaccion:
--        FULL  DELETE de la tabla + INSERT (nunca TRUNCATE: confirma en el
--              acto y la tabla quedaria vacia mientras los productos leen).
--        DELTA MERGE por la llave de ctl_novedad_llave. La comparacion usa
--              COALESCE en columnas de texto y numericas enteras para que
--              NULL empate con NULL (mat_ubicacion_agregada).
--      Quien consulte durante la carga ve los datos anteriores hasta el COMMIT.
--
-- Las columnas se leen del catalogo (svv_columns), no se escriben a mano.
--
-- HISTORIAL: bdm_datos.ctl_novedad_carga, una fila por intento:
--   EN_PROCESO al empezar, OK o ERROR (con el mensaje) al terminar.
--
-- NONATOMIC: llama a sp_execstring_des y escribe el historial aun si falla.
-- La transaccion de la carga se abre con START TRANSACTION y se cierra con
-- COMMIT; ante cualquier error se hace ROLLBACK y la tabla queda como estaba.
-- La carga final NO pasa por sp_execstring_des: si ese SP confirmara su
-- bitacora, partiria la transaccion entre el DELETE y el INSERT.
--
-- Idempotente (CREATE OR REPLACE). UTF-8 sin BOM. ASCII sin acentos.
-- Los RAISE solo llevan variables. Nunca GRANT ... TO PUBLIC.
-- ============================================================

CREATE OR REPLACE PROCEDURE bdm_datos.sp_cargar_novedad(
    in_run_id  VARCHAR,
    in_tabla   VARCHAR
)
NONATOMIC
LANGUAGE plpgsql
AS $$
DECLARE
  v_codigo_proceso VARCHAR(100)   := 'NOV_COPY_BUREAU';
  v_descripcion    VARCHAR(100)   := 'Carga novedades';
  v_paso           VARCHAR(10)    := '0';
  v_msjerr         VARCHAR(4000);
  v_det_exec       VARCHAR(200);    -- detalle para sp_execstring_des (copia propia)
  v_sql            VARCHAR(65535);
  v_msg            VARCHAR(4000);
  v_err            VARCHAR(4000);

  v_run_id         VARCHAR(64);
  v_tabla          VARCHAR(64);
  v_tipo_carga     VARCHAR(10);
  v_esperados      BIGINT;
  v_s3_path        VARCHAR(1024);
  v_dom_txt        VARCHAR(65535);  -- dominios de ctl_novedad como texto JSON
  v_elem           VARCHAR(4000);
  v_reg_txt        VARCHAR(40);
  v_n_dom          INTEGER;
  v_llave          VARCHAR(512);
  v_llave_norm     VARCHAR(600);
  v_trae_persona   BOOLEAN;
  v_run_posterior  VARCHAR(64);

  v_ambiente       VARCHAR(30);
  v_cuenta_actual  VARCHAR(20);
  v_cuenta_cfg     VARCHAR(20);
  v_iam_role       VARCHAR(1000);

  v_tmp            VARCHAR(128);
  v_src            VARCHAR(128);
  v_cols           VARCHAR(65535) := '';   -- a, b, c
  v_cols_s         VARCHAR(65535) := '';   -- s.a, s.b, s.c
  v_set            VARCHAR(65535) := '';   -- b = s.b (no llave)
  v_on             VARCHAR(65535) := '';   -- condicion del MERGE
  v_grp            VARCHAR(65535) := '';   -- columnas de la llave
  v_n_llave        INTEGER;
  v_n_llave_ok     INTEGER := 0;
  v_expr_t         VARCHAR(1000);
  v_expr_s         VARCHAR(1000);
  rec              RECORD;

  v_copiados       BIGINT;
  v_antes          BIGINT;
  v_despues        BIGINT;
  v_dup            BIGINT := 0;

  v_intento        INTEGER;
  v_inicio         TIMESTAMP;
  v_registrado     BOOLEAN := FALSE;
BEGIN
  v_run_id := LEFT(TRIM(COALESCE(in_run_id, '')), 64);
  v_tabla  := LEFT(LOWER(TRIM(COALESCE(in_tabla, ''))), 64);

  -- ----------------------------------------------------------
  -- 0) Historial: fila EN_PROCESO (se confirma sola: NONATOMIC).
  -- ----------------------------------------------------------
  SELECT COALESCE(MAX(intento), 0) + 1 INTO v_intento
  FROM bdm_datos.ctl_novedad_carga
  WHERE run_id = v_run_id AND tabla = v_tabla;

  v_inicio := GETDATE();
  INSERT INTO bdm_datos.ctl_novedad_carga (
    run_id, tabla, intento, estado, origen, inicio, usuario_bd)
  VALUES (
    v_run_id, v_tabla, v_intento, 'EN_PROCESO', 'SP', v_inicio, CURRENT_USER);
  v_registrado := TRUE;

  -- ----------------------------------------------------------
  -- 1) Lista blanca de la tabla y datos de la corrida.
  -- ----------------------------------------------------------
  v_paso := '1';
  IF v_run_id !~ '^[0-9]{8}T[0-9]{6}Z_(FULL|DELTA)$' THEN
    v_msg := 'run_id con formato invalido: ' || v_run_id;
    RAISE EXCEPTION '%', v_msg;
  END IF;

  v_paso := '1a';
  SELECT llave, trae_persona INTO v_llave, v_trae_persona
  FROM bdm_datos.ctl_novedad_llave
  WHERE tabla = v_tabla;
  IF v_llave IS NULL THEN
    v_msg := 'La tabla ' || v_tabla || ' no esta en bdm_datos.ctl_novedad_llave';
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- SQL dinamico: ctl_novedad tiene una columna SUPER (ver mas abajo).
  v_paso := '1b';
  EXECUTE 'SELECT tipo_carga FROM bdm_datos.ctl_novedad WHERE run_id = '''
       || v_run_id || '''' INTO v_tipo_carga;
  IF v_tipo_carga IS NULL THEN
    v_msg := 'El run_id ' || v_run_id || ' no esta en bdm_datos.ctl_novedad: '
          || 'ejecute primero sp_registrar_ctl_novedad';
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- Sin PartiQL (c.dominios d) ni SQL estatico sobre SUPER: dentro de un SP
  -- fallan ("array value must start with {"). El run_id ya se valido.
  v_paso := '1c';
  EXECUTE 'SELECT JSON_SERIALIZE(dominios) FROM bdm_datos.ctl_novedad WHERE run_id = '''
       || v_run_id || '''' INTO v_dom_txt;
  IF v_dom_txt IS NOT NULL AND IS_VALID_JSON_ARRAY(v_dom_txt) THEN
    v_n_dom := JSON_ARRAY_LENGTH(v_dom_txt);
    FOR v_i IN 0 .. v_n_dom - 1 LOOP
      v_elem := JSON_EXTRACT_ARRAY_ELEMENT_TEXT(v_dom_txt, v_i);
      IF JSON_EXTRACT_PATH_TEXT(v_elem, 'nombre') = v_tabla THEN
        v_s3_path := NULLIF(JSON_EXTRACT_PATH_TEXT(v_elem, 's3_path'), '');
        v_reg_txt := NULLIF(JSON_EXTRACT_PATH_TEXT(v_elem, 'registros_esperados'), '');
        -- Guarda de longitud y formato antes del cast.
        IF v_reg_txt ~ '^[0-9]{1,18}$' THEN
          v_esperados := v_reg_txt::BIGINT;
        END IF;
        EXIT;
      END IF;
    END LOOP;
  END IF;
  -- La ruta va dentro del texto del COPY: solo letras, digitos y . _ - /
  v_paso := '1d';
  IF v_esperados IS NULL OR v_s3_path IS NULL
     OR v_s3_path !~ '^s3://[a-z0-9.-]+/[A-Za-z0-9_./-]+/$' THEN
    v_msg := 'Sin ruta o conteo valido para ' || v_tabla || ' en ctl_novedad (run_id ' || v_run_id || ')';
    RAISE EXCEPTION '%', v_msg;
  END IF;

  UPDATE bdm_datos.ctl_novedad_carga
  SET tipo_carga = v_tipo_carga, registros_esperados = v_esperados
  WHERE run_id = v_run_id AND tabla = v_tabla AND intento = v_intento;

  -- ----------------------------------------------------------
  -- 2) Corrida obsoleta: ya hay una carga OK con un run_id posterior.
  --    El run_id empieza con la fecha UTC (YYYYMMDDTHHMMSSZ): ordena por texto.
  -- ----------------------------------------------------------
  v_paso := '2';
  SELECT MAX(run_id) INTO v_run_posterior
  FROM bdm_datos.ctl_novedad_carga
  WHERE tabla = v_tabla
    AND estado = 'OK'
    AND LEFT(run_id, 16) > LEFT(v_run_id, 16);
  IF v_run_posterior IS NOT NULL THEN
    v_msg := 'Corrida obsoleta: ' || v_tabla || ' ya se cargo con el run_id posterior '
          || v_run_posterior;
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- ----------------------------------------------------------
  -- 3) Ambiente, cuenta y rol.
  -- ----------------------------------------------------------
  v_paso := '3';
  SELECT valor_parametro INTO v_ambiente
  FROM bdm_datos.parametros_proceso
  WHERE parametro = 'AMBIENTE';
  IF v_ambiente IS NULL THEN
    v_msg := 'No se encontro AMBIENTE en bdm_datos.parametros_proceso';
    RAISE EXCEPTION '%', v_msg;
  END IF;
  v_ambiente := UPPER(TRIM(v_ambiente));

  SELECT valor INTO v_cuenta_cfg FROM bdm_datos.ctl_novedad_config
  WHERE ambiente = v_ambiente AND parametro = 'aws_account_id';
  SELECT valor INTO v_iam_role FROM bdm_datos.ctl_novedad_config
  WHERE ambiente = v_ambiente AND parametro = 'iam_role_copy';
  IF v_cuenta_cfg IS NULL OR v_iam_role IS NULL THEN
    v_msg := 'Faltan parametros en bdm_datos.ctl_novedad_config para el ambiente ' || v_ambiente;
    RAISE EXCEPTION '%', v_msg;
  END IF;
  v_cuenta_actual := CURRENT_AWS_ACCOUNT;
  IF v_cuenta_actual <> v_cuenta_cfg THEN
    v_msg := 'La cuenta del cluster (' || v_cuenta_actual || ') no es la configurada para '
          || v_ambiente || ' (' || v_cuenta_cfg || ')';
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- ----------------------------------------------------------
  -- 4) Columnas de la tabla final (catalogo) y piezas del SQL.
  -- ----------------------------------------------------------
  v_paso := '4';
  v_llave_norm := ',' || REPLACE(v_llave, ' ', '') || ',';
  v_n_llave    := LEN(v_llave_norm) - LEN(REPLACE(v_llave_norm, ',', '')) - 1;

  FOR rec IN
    SELECT column_name::VARCHAR(128) AS col, data_type::VARCHAR(128) AS tipo
    FROM svv_columns
    WHERE table_schema = 'bdm_datos' AND table_name = v_tabla
    ORDER BY ordinal_position
  LOOP
    IF v_cols <> '' THEN
      v_cols   := v_cols   || ', ';
      v_cols_s := v_cols_s || ', ';
    END IF;
    v_cols   := v_cols   || rec.col;
    v_cols_s := v_cols_s || 's.' || rec.col;

    IF POSITION(',' || rec.col || ',' IN v_llave_norm) > 0 THEN
      v_n_llave_ok := v_n_llave_ok + 1;
      IF rec.tipo LIKE 'character%' THEN
        v_expr_t := 'COALESCE(' || v_tabla || '.' || rec.col || ', ''~'')';
        v_expr_s := 'COALESCE(s.' || rec.col || ', ''~'')';
      ELSIF rec.tipo IN ('smallint', 'integer', 'bigint') THEN
        v_expr_t := 'COALESCE(' || v_tabla || '.' || rec.col || ', -32768)';
        v_expr_s := 'COALESCE(s.' || rec.col || ', -32768)';
      ELSE
        v_expr_t := v_tabla || '.' || rec.col;
        v_expr_s := 's.' || rec.col;
      END IF;
      IF v_on <> '' THEN
        v_on  := v_on  || ' AND ';
        v_grp := v_grp || ', ';
      END IF;
      v_on  := v_on  || v_expr_t || ' = ' || v_expr_s;
      v_grp := v_grp || rec.col;
    ELSE
      IF v_set <> '' THEN
        v_set := v_set || ', ';
      END IF;
      v_set := v_set || rec.col || ' = s.' || rec.col;
    END IF;
  END LOOP;

  IF v_cols = '' THEN
    v_msg := 'La tabla bdm_datos.' || v_tabla || ' no existe o el usuario no la ve. Despliegue el STRCT.';
    RAISE EXCEPTION '%', v_msg;
  END IF;
  IF v_n_llave_ok <> v_n_llave OR v_set = '' THEN
    v_msg := 'La llave de ' || v_tabla || ' en ctl_novedad_llave (' || v_llave
          || ') no corresponde con las columnas de la tabla';
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- ----------------------------------------------------------
  -- 5) Temporal con el orden del CSV y COPY (via sp_execstring_des).
  -- ----------------------------------------------------------
  v_paso := '5';
  v_tmp := 'tmp_nov_' || v_tabla;
  v_src := 'tmp_nov_src_' || v_tabla;
  EXECUTE 'DROP TABLE IF EXISTS ' || v_tmp;
  EXECUTE 'DROP TABLE IF EXISTS ' || v_src;

  v_sql := 'CREATE TEMP TABLE ' || v_tmp || ' AS SELECT '
        || 'CAST(NULL AS VARCHAR(256)) AS nov_pk, '
        || 'CAST(NULL AS VARCHAR(2048)) AS nov_sk, ';
  IF v_trae_persona THEN
    v_sql := v_sql
        || 'CAST(NULL AS VARCHAR(30)) AS nov_tipo_identificacion, '
        || 'CAST(NULL AS BIGINT) AS nov_numero_identificacion, ';
  END IF;
  v_sql := v_sql || 't.* FROM bdm_datos.' || v_tabla || ' t WHERE 1 = 0';
  EXECUTE v_sql;

  IF v_esperados > 0 THEN
    v_sql := 'COPY ' || v_tmp || ' '
          || 'FROM ''' || v_s3_path || ''' '
          || 'IAM_ROLE ''' || v_iam_role || ''' '
          || 'FORMAT AS CSV IGNOREHEADER 1 GZIP EMPTYASNULL '
          || 'DATEFORMAT ''auto'' TIMEFORMAT ''auto'' '
          || 'COMPUPDATE OFF STATUPDATE OFF';
    -- El 7o argumento va en una variable propia: con 'Copy ' || v_tabla
    -- directo, la llamada dejaba v_tabla vacia y el paso 8 armaba
    -- "SELECT COUNT(*) FROM bdm_datos." (syntax error at end of input).
    v_det_exec := 'Copy ' || v_tabla;
    v_msjerr := NULL;
    CALL bdm_datos.sp_execstring_des(v_paso, v_codigo_proceso, v_run_id, v_descripcion, GETDATE(),
                                     v_sql, v_det_exec, v_msjerr);
    -- Por si la llamada devuelve valores en otros argumentos: se reponen.
    v_run_id := LEFT(TRIM(COALESCE(in_run_id, '')), 64);
    v_tabla  := LEFT(LOWER(TRIM(COALESCE(in_tabla, ''))), 64);
    v_paso   := '5';
    IF v_msjerr IS NOT NULL AND TRIM(v_msjerr) <> '' THEN
      v_msg := 'COPY de ' || v_tabla || ': ' || v_msjerr;
      RAISE EXCEPTION '%', v_msg;
    END IF;
  END IF;

  -- ----------------------------------------------------------
  -- 6) Conteo contra el archivo final.
  -- ----------------------------------------------------------
  v_paso := '6';
  EXECUTE 'SELECT COUNT(*) FROM ' || v_tmp INTO v_copiados;
  IF v_copiados <> v_esperados THEN
    v_msg := 'Conteo de ' || v_tabla || ' no cuadra: el archivo final dice '
          || v_esperados::VARCHAR || ' y el COPY dejo ' || v_copiados::VARCHAR;
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- ----------------------------------------------------------
  -- 7) Origen sin duplicados exactos y control de llaves repetidas.
  -- ----------------------------------------------------------
  v_paso := '7';
  -- EL DISTINCT SOLO CUANDO HACE FALTA (volumen PDN: 697 M filas en ubicacion).
  -- Antes se copiaba SIEMPRE la temporal entera con DISTINCT de todas las
  -- columnas. Ahora primero se cuentan las llaves repetidas en la propia
  -- temporal (GROUP BY de la llave, mucho mas barato). Solo si hay repetidas,
  -- o si es mat_info_punto_interes (el exportador lo repite por persona), se
  -- arma el origen con DISTINCT y se vuelve a contar sobre el. Sin repetidas,
  -- el origen ES la temporal: el resultado es el mismo y se ahorra una copia.
  EXECUTE 'SELECT COUNT(*) FROM (SELECT 1 FROM ' || v_tmp || ' GROUP BY ' || v_grp
       || ' HAVING COUNT(*) > 1) x' INTO v_dup;
  IF v_tabla = 'mat_info_punto_interes' OR v_dup > 0 THEN
    EXECUTE 'CREATE TEMP TABLE ' || v_src || ' AS SELECT DISTINCT ' || v_cols || ' FROM ' || v_tmp;
    EXECUTE 'SELECT COUNT(*) FROM (SELECT 1 FROM ' || v_src || ' GROUP BY ' || v_grp
         || ' HAVING COUNT(*) > 1) x' INTO v_dup;
  ELSE
    v_src := v_tmp;
  END IF;
  IF v_tipo_carga = 'DELTA' AND v_dup > 0 THEN
    v_msg := 'DELTA de ' || v_tabla || ': ' || v_dup::VARCHAR
          || ' llaves repetidas en el origen; el MERGE no se puede aplicar';
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- ----------------------------------------------------------
  -- 8) Carga de la tabla final en UNA transaccion.
  -- ----------------------------------------------------------
  v_paso := '8';
  IF v_tabla IS NULL OR v_tabla !~ '^mat_[a-z_]+$' THEN
    v_msg := 'Nombre de tabla invalido antes de la carga: ' || COALESCE(v_tabla, 'NULL');
    RAISE EXCEPTION '%', v_msg;
  END IF;
  EXECUTE 'SELECT COUNT(*) FROM bdm_datos.' || v_tabla INTO v_antes;

  START TRANSACTION;
  IF v_tipo_carga = 'FULL' THEN
    EXECUTE 'DELETE FROM bdm_datos.' || v_tabla || ' WHERE 1 = 1';
    EXECUTE 'INSERT INTO bdm_datos.' || v_tabla || ' (' || v_cols || ') '
         || 'SELECT ' || v_cols || ' FROM ' || v_src;
  ELSIF v_copiados > 0 THEN
    -- Redshift no admite alias en la tabla destino del MERGE (42601 near "t"):
    -- la condicion la nombra por su nombre de tabla.
    EXECUTE 'MERGE INTO bdm_datos.' || v_tabla || ' '
         || 'USING ' || v_src || ' s '
         || 'ON ' || v_on || ' '
         || 'WHEN MATCHED THEN UPDATE SET ' || v_set || ' '
         || 'WHEN NOT MATCHED THEN INSERT (' || v_cols || ') VALUES (' || v_cols_s || ')';
  END IF;
  EXECUTE 'SELECT COUNT(*) FROM bdm_datos.' || v_tabla INTO v_despues;
  COMMIT;

  EXECUTE 'DROP TABLE IF EXISTS ' || v_src;
  EXECUTE 'DROP TABLE IF EXISTS ' || v_tmp;

  -- El mensaje se arma en PL/pgSQL: variable || 'literal' dentro de una
  -- consulta sobre tabla falla en el SP ("array value must start with {").
  v_msg := v_tipo_carga || ' OK desde ' || v_s3_path;
  UPDATE bdm_datos.ctl_novedad_carga
  SET estado             = 'OK',
      registros_copiados = v_copiados,
      filas_antes        = v_antes,
      filas_despues      = v_despues,
      duplicados_llave   = v_dup,
      mensaje            = LEFT(v_msg, 4000),
      fin                = GETDATE(),
      duracion_seg       = DATEDIFF(second, v_inicio, GETDATE())
  WHERE run_id = v_run_id AND tabla = v_tabla AND intento = v_intento;

  v_msg := 'sp_cargar_novedad OK run_id=' || v_run_id || ' tabla=' || v_tabla || ' '
        || v_tipo_carga || ' copiadas=' || v_copiados::VARCHAR
        || ' antes=' || v_antes::VARCHAR || ' despues=' || v_despues::VARCHAR;
  RAISE INFO '%', v_msg;

EXCEPTION WHEN OTHERS THEN
  v_err := LEFT(SQLERRM, 3900);
  -- Deshace la carga si la transaccion quedo abierta: la tabla final queda
  -- como estaba. Si no hay transaccion abierta, solo avisa.
  ROLLBACK;
  IF v_registrado THEN
    UPDATE bdm_datos.ctl_novedad_carga
    SET estado             = 'ERROR',
        registros_copiados = v_copiados,
        filas_antes        = v_antes,
        duplicados_llave   = v_dup,
        mensaje            = LEFT('paso ' || v_paso || ': ' || v_err, 4000),
        fin                = GETDATE(),
        duracion_seg       = DATEDIFF(second, v_inicio, GETDATE())
    WHERE run_id = v_run_id AND tabla = v_tabla AND intento = v_intento;
  END IF;
  v_msg := '[' || v_codigo_proceso || '] sp_cargar_novedad run_id=' || v_run_id
        || ' tabla=' || v_tabla || ' paso ' || v_paso || ': ' || v_err;
  RAISE EXCEPTION '%', v_msg;
END;
$$;

GRANT EXECUTE ON PROCEDURE bdm_datos.sp_cargar_novedad(VARCHAR, VARCHAR) TO ROLE rol_copy;
