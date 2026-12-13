-- HU SLCOPRBA-2263 (SLCOPRBA-2265) - COPY novedades Reconocer a Bureau
-- Se despliega con la rama de SLCOPRBA-1581 (PGM SP Batch)
-- ============================================================
-- sp_registrar_ctl_novedad  (Redshift Bureau / procesosbatch, base dba_batch)
-- Paso 1 de la Step Function <prefijo>-upload-bureau-sfn:
--   CALL bdm_datos.sp_registrar_ctl_novedad(:run_id, :s3_uri)
-- Carga el archivo final de la corrida (7_tablas_finish000.json) en
-- bdm_datos.ctl_novedad, para que sp_cargar_novedad sepa el tipo_carga, la
-- ruta y cuantas filas esperar de cada tabla.
--
-- QUE VALIDA (y si algo no cuadra lanza error y la Step Function falla):
--   - run_id con formato <YYYYMMDDTHH24MISSZ>_<FULL|DELTA>;
--   - s3_uri dentro del bucket de novedades del ambiente y de la carpeta
--     del run_id, sin comillas (va dentro del texto del COPY);
--   - el archivo trae UNA fila y su run_id es el recibido;
--   - tipo_carga es FULL o DELTA;
--   - vienen las 7 tablas de ctl_novedad_llave, ni una mas ni repetidas;
--   - cada tabla trae registros_esperados >= 0 y su s3_path es
--     <carpeta del run_id>/data/<tabla>/ (sp_cargar_novedad copia de ahi).
-- SUPER: la temporal NO tiene columnas SUPER. COPY FORMAT JSON 'auto' carga
-- el arreglo dominios como texto JSON en un VARCHAR y se recorre con las
-- funciones JSON de texto. Dentro de un SP, el SQL sobre tablas con SUPER
-- falla ("array value must start with {"). Solo el INSERT del paso 5 toca
-- SUPER (JSON_PARSE, por SQL dinamico).
-- CONCATENAR: en una consulta sobre tabla, variable || 'literal' || columna
-- falla en el SP ("array value must start with {"). Las rutas se arman y
-- comparan en PL/pgSQL (asignaciones), no dentro del SELECT.
-- Los pasos llevan sub-marca (4a, 4b, ...) para ubicar la sentencia que falle.
--
-- El archivo se copia primero a una temporal; ctl_novedad solo se toca si
-- todo cuadra, y en una transaccion (DELETE del run_id + INSERT): reejecutar
-- el mismo run_id es seguro.
--
-- AMBIENTE Y ROL: bdm_datos.parametros_proceso (AMBIENTE), igual que los SP
-- del Batch; rol (role chaining) y bucket salen de bdm_datos.ctl_novedad_config.
-- La cuenta configurada debe ser CURRENT_AWS_ACCOUNT.
--
-- BITACORA: el COPY pasa por bdm_datos.sp_execstring_des, como en
-- sp_cargar_validos. El resultado queda en bdm_datos.ctl_novedad_carga
-- (tabla = 'ctl_novedad').
--
-- NONATOMIC: llama a sp_execstring_des (toda la cadena de CALL en el mismo
-- modo) y necesita escribir el ERROR en el historial despues de un fallo.
-- Idempotente (CREATE OR REPLACE). UTF-8 sin BOM. ASCII sin acentos.
-- Los RAISE solo llevan variables. Nunca GRANT ... TO PUBLIC.
-- ============================================================

CREATE OR REPLACE PROCEDURE bdm_datos.sp_registrar_ctl_novedad(
    in_run_id  VARCHAR,
    in_s3_uri  VARCHAR
)
NONATOMIC
LANGUAGE plpgsql
AS $$
DECLARE
  v_codigo_proceso VARCHAR(100)   := 'NOV_COPY_BUREAU';
  v_descripcion    VARCHAR(100)   := 'Registro CTL novedades';
  v_paso           VARCHAR(10)    := '0';
  v_msjerr         VARCHAR(4000);
  v_sql            VARCHAR(65535);
  v_msg            VARCHAR(4000);
  v_err            VARCHAR(4000);

  v_run_id         VARCHAR(64);
  v_s3_uri         VARCHAR(1024);
  v_run_root       VARCHAR(1024);   -- s3://<bucket>/<base>/<run_id>/
  v_pos            INTEGER;

  v_ambiente       VARCHAR(30);
  v_cuenta_actual  VARCHAR(20);
  v_cuenta_cfg     VARCHAR(20);
  v_iam_role       VARCHAR(1000);
  v_bucket         VARCHAR(255);

  v_filas          BIGINT;
  v_run_archivo    VARCHAR(200);
  v_tipo_carga     VARCHAR(30);
  v_n_llave        BIGINT;
  v_faltan         BIGINT;
  v_sobran         BIGINT;
  v_repetidas      BIGINT;
  v_malas          BIGINT;
  v_total          BIGINT;
  v_dom_txt        VARCHAR(65535);  -- dominios como texto JSON
  v_dom_ini        VARCHAR(200);    -- inicio de dominios, para el mensaje de error
  v_elem           VARCHAR(4000);   -- un elemento de dominios
  v_reg_txt        VARCHAR(40);
  v_n_dom          INTEGER;
  v_nombre         VARCHAR(200);
  v_s3_path        VARCHAR(1024);
  v_ruta_esperada  VARCHAR(1024);

  v_intento        INTEGER;
  v_inicio         TIMESTAMP;
  v_registrado     BOOLEAN := FALSE;
BEGIN
  v_run_id := LEFT(TRIM(COALESCE(in_run_id, '')), 64);
  v_s3_uri := LEFT(TRIM(COALESCE(in_s3_uri, '')), 1024);

  -- ----------------------------------------------------------
  -- 0) Historial: fila EN_PROCESO (se confirma sola: NONATOMIC).
  -- ----------------------------------------------------------
  SELECT COALESCE(MAX(intento), 0) + 1 INTO v_intento
  FROM bdm_datos.ctl_novedad_carga
  WHERE run_id = v_run_id AND tabla = 'ctl_novedad';

  v_inicio := GETDATE();
  INSERT INTO bdm_datos.ctl_novedad_carga (
    run_id, tabla, intento, estado, origen, inicio, usuario_bd, mensaje)
  VALUES (
    v_run_id, 'ctl_novedad', v_intento, 'EN_PROCESO', 'SP', v_inicio, CURRENT_USER,
    LEFT('s3_uri=' || v_s3_uri, 4000));
  v_registrado := TRUE;

  -- ----------------------------------------------------------
  -- 1) Parametros de entrada. run_id y s3_uri van dentro de texto SQL:
  --    formato estricto y sin comillas.
  -- ----------------------------------------------------------
  v_paso := '1';
  IF v_run_id !~ '^[0-9]{8}T[0-9]{6}Z_(FULL|DELTA)$' THEN
    v_msg := 'run_id con formato invalido (se espera YYYYMMDDTHHMMSSZ_FULL|DELTA): ' || v_run_id;
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- Solo letras, digitos y . _ - / : sin comillas ni barras invertidas.
  IF v_s3_uri !~ '^s3://[a-z0-9.-]+/[A-Za-z0-9_./-]+[.]json$' THEN
    v_msg := 's3_uri invalido: ' || v_s3_uri;
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- ----------------------------------------------------------
  -- 2) Ambiente, cuenta, rol y bucket.
  -- ----------------------------------------------------------
  v_paso := '2';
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
  SELECT valor INTO v_bucket FROM bdm_datos.ctl_novedad_config
  WHERE ambiente = v_ambiente AND parametro = 'bucket_novedades';
  IF v_cuenta_cfg IS NULL OR v_iam_role IS NULL OR v_bucket IS NULL THEN
    v_msg := 'Faltan parametros en bdm_datos.ctl_novedad_config para el ambiente ' || v_ambiente
          || ' (aws_account_id, iam_role_copy, bucket_novedades). Despliegue el DT.';
    RAISE EXCEPTION '%', v_msg;
  END IF;

  v_cuenta_actual := CURRENT_AWS_ACCOUNT;
  IF v_cuenta_actual <> v_cuenta_cfg THEN
    v_msg := 'La cuenta del cluster (' || v_cuenta_actual || ') no es la configurada para '
          || v_ambiente || ' (' || v_cuenta_cfg || '). Revise AMBIENTE y ctl_novedad_config.';
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- El archivo debe estar en el bucket del ambiente y en la carpeta del run_id.
  v_pos := POSITION('/' || v_run_id || '/' IN v_s3_uri);
  IF v_s3_uri NOT LIKE 's3://' || v_bucket || '/%' OR v_pos = 0 THEN
    v_msg := 's3_uri fuera del bucket ' || v_bucket || ' o de la carpeta del run_id: ' || v_s3_uri;
    RAISE EXCEPTION '%', v_msg;
  END IF;
  v_run_root := SUBSTRING(v_s3_uri, 1, v_pos + LEN(v_run_id) + 1);

  SELECT COUNT(*) INTO v_n_llave FROM bdm_datos.ctl_novedad_llave;
  IF v_n_llave = 0 THEN
    v_msg := 'bdm_datos.ctl_novedad_llave esta vacia. Despliegue el DT.';
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- ----------------------------------------------------------
  -- 3) COPY del archivo final a una temporal (via sp_execstring_des).
  -- ----------------------------------------------------------
  v_paso := '3';
  DROP TABLE IF EXISTS tmp_ctl_novedad;
  CREATE TEMP TABLE tmp_ctl_novedad (
    run_id      VARCHAR(200),
    tipo_carga  VARCHAR(30),
    fecha_fin   VARCHAR(30),
    dominios    VARCHAR(65535)   -- el arreglo llega como texto JSON (sin SUPER)
  );

  v_sql := 'COPY tmp_ctl_novedad (run_id, tipo_carga, fecha_fin, dominios) '
        || 'FROM ''' || v_s3_uri || ''' '
        || 'IAM_ROLE ''' || v_iam_role || ''' '
        || 'FORMAT JSON ''auto''';
  v_msjerr := NULL;
  CALL bdm_datos.sp_execstring_des(v_paso, v_codigo_proceso, v_run_id, v_descripcion, GETDATE(),
                                   v_sql, 'Copy CTL novedades', v_msjerr);
  IF v_msjerr IS NOT NULL AND TRIM(v_msjerr) <> '' THEN
    v_msg := 'COPY del archivo final: ' || v_msjerr;
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- ----------------------------------------------------------
  -- 4) Validaciones del contenido.
  -- ----------------------------------------------------------
  v_paso := '4a';
  SELECT COUNT(*) INTO v_filas FROM tmp_ctl_novedad;
  IF v_filas <> 1 THEN
    v_msg := 'El archivo final debe traer 1 registro y trae ' || v_filas::VARCHAR;
    RAISE EXCEPTION '%', v_msg;
  END IF;

  v_paso := '4b';
  SELECT run_id, tipo_carga, dominios INTO v_run_archivo, v_tipo_carga, v_dom_txt
  FROM tmp_ctl_novedad;
  IF COALESCE(v_run_archivo, '') <> v_run_id THEN
    v_msg := 'El run_id del archivo (' || COALESCE(v_run_archivo, 'NULL')
          || ') no es el recibido (' || v_run_id || ')';
    RAISE EXCEPTION '%', v_msg;
  END IF;
  IF COALESCE(v_tipo_carga, '') NOT IN ('FULL', 'DELTA') THEN
    v_msg := 'tipo_carga no soportado (FULL|DELTA): ' || COALESCE(v_tipo_carga, 'NULL');
    RAISE EXCEPTION '%', v_msg;
  END IF;

  -- dominios (texto JSON) -> filas (nombre, s3_path, registros_esperados).
  v_paso := '4c';
  IF v_dom_txt IS NULL OR NOT IS_VALID_JSON_ARRAY(v_dom_txt) THEN
    -- Solo letras, digitos y signos comunes en el mensaje.
    v_dom_ini := REGEXP_REPLACE(LEFT(COALESCE(v_dom_txt, 'NULL'), 120), '[^A-Za-z0-9_.:/ ,{}-]', '?');
    v_msg := 'dominios no es un arreglo JSON en el archivo final. Inicio: ' || v_dom_ini;
    RAISE EXCEPTION '%', v_msg;
  END IF;
  v_n_dom := JSON_ARRAY_LENGTH(v_dom_txt);

  v_paso := '4d';
  DROP TABLE IF EXISTS tmp_ctl_dominio;
  CREATE TEMP TABLE tmp_ctl_dominio (
    nombre              VARCHAR(200),
    s3_path             VARCHAR(1024),
    registros_esperados BIGINT
  );
  -- Ruta y conteo se validan aqui, en PL/pgSQL (ver CONCATENAR arriba).
  v_malas := 0;
  FOR v_i IN 0 .. v_n_dom - 1 LOOP
    v_elem    := JSON_EXTRACT_ARRAY_ELEMENT_TEXT(v_dom_txt, v_i);
    v_nombre  := NULLIF(JSON_EXTRACT_PATH_TEXT(v_elem, 'nombre'), '');
    v_s3_path := NULLIF(JSON_EXTRACT_PATH_TEXT(v_elem, 's3_path'), '');
    v_reg_txt := NULLIF(JSON_EXTRACT_PATH_TEXT(v_elem, 'registros_esperados'), '');
    -- Guarda de longitud y formato antes del cast: solo enteros >= 0.
    IF v_reg_txt IS NOT NULL AND v_reg_txt !~ '^[0-9]{1,18}$' THEN
      v_reg_txt := NULL;
    END IF;
    v_ruta_esperada := v_run_root || 'data/' || COALESCE(v_nombre, '') || '/';
    IF v_reg_txt IS NULL OR v_s3_path IS NULL OR v_s3_path <> v_ruta_esperada THEN
      v_malas := v_malas + 1;
    END IF;
    INSERT INTO tmp_ctl_dominio (nombre, s3_path, registros_esperados)
    VALUES (v_nombre, v_s3_path, v_reg_txt::BIGINT);
  END LOOP;

  v_paso := '4e';
  SELECT COUNT(*) INTO v_faltan
  FROM bdm_datos.ctl_novedad_llave l
  LEFT JOIN tmp_ctl_dominio d ON d.nombre = l.tabla
  WHERE d.nombre IS NULL;

  v_paso := '4f';
  SELECT COUNT(*) INTO v_sobran
  FROM tmp_ctl_dominio d
  LEFT JOIN bdm_datos.ctl_novedad_llave l ON l.tabla = d.nombre
  WHERE l.tabla IS NULL;

  v_paso := '4g';
  SELECT COUNT(*) INTO v_repetidas
  FROM (SELECT nombre FROM tmp_ctl_dominio GROUP BY nombre HAVING COUNT(*) > 1) x;

  IF v_faltan > 0 OR v_sobran > 0 OR v_repetidas > 0 OR v_malas > 0 THEN
    v_msg := 'El archivo final no trae las ' || v_n_llave::VARCHAR || ' tablas esperadas: faltan '
          || v_faltan::VARCHAR || ', sobran ' || v_sobran::VARCHAR || ', repetidas '
          || v_repetidas::VARCHAR || ', con ruta o conteo invalido ' || v_malas::VARCHAR;
    RAISE EXCEPTION '%', v_msg;
  END IF;

  v_paso := '4h';
  SELECT SUM(registros_esperados) INTO v_total FROM tmp_ctl_dominio;

  -- ----------------------------------------------------------
  -- 5) Guardar en ctl_novedad (una transaccion).
  -- ----------------------------------------------------------
  v_paso := '5';
  START TRANSACTION;
  -- ctl_novedad tiene la columna SUPER: todo por SQL dinamico. run_id y
  -- s3_uri ya se validaron (sin comillas).
  EXECUTE 'DELETE FROM bdm_datos.ctl_novedad WHERE run_id = ''' || v_run_id || '''';
  v_paso := '5a';
  EXECUTE 'INSERT INTO bdm_datos.ctl_novedad (run_id, tipo_carga, fecha_fin, dominios, s3_uri) '
       || 'SELECT run_id, tipo_carga, fecha_fin, JSON_PARSE(dominios), ''' || v_s3_uri || ''' FROM tmp_ctl_novedad';
  COMMIT;

  v_paso := '5b';
  DROP TABLE IF EXISTS tmp_ctl_dominio;
  DROP TABLE IF EXISTS tmp_ctl_novedad;

  UPDATE bdm_datos.ctl_novedad_carga
  SET estado              = 'OK',
      tipo_carga          = v_tipo_carga,
      registros_esperados = v_total,
      registros_copiados  = v_filas,
      mensaje             = LEFT('tipo_carga=' || v_tipo_carga || ' tablas=' || v_n_llave::VARCHAR
                                 || ' s3_uri=' || v_s3_uri, 4000),
      fin                 = GETDATE(),
      duracion_seg        = DATEDIFF(second, v_inicio, GETDATE())
  WHERE run_id = v_run_id AND tabla = 'ctl_novedad' AND intento = v_intento;

  v_msg := 'sp_registrar_ctl_novedad OK run_id=' || v_run_id || ' tipo_carga=' || v_tipo_carga;
  RAISE INFO '%', v_msg;

EXCEPTION WHEN OTHERS THEN
  v_err := LEFT(SQLERRM, 3900);
  -- Deshace una transaccion abierta (si no la hay, solo avisa).
  ROLLBACK;
  IF v_registrado THEN
    UPDATE bdm_datos.ctl_novedad_carga
    SET estado       = 'ERROR',
        tipo_carga   = CASE WHEN v_tipo_carga IN ('FULL', 'DELTA') THEN v_tipo_carga END,
        mensaje      = LEFT('paso ' || v_paso || ': ' || v_err, 4000),
        fin          = GETDATE(),
        duracion_seg = DATEDIFF(second, v_inicio, GETDATE())
    WHERE run_id = v_run_id AND tabla = 'ctl_novedad' AND intento = v_intento;
  END IF;
  v_msg := '[' || v_codigo_proceso || '] sp_registrar_ctl_novedad run_id=' || v_run_id
        || ' paso ' || v_paso || ': ' || v_err;
  RAISE EXCEPTION '%', v_msg;
END;
$$;

GRANT EXECUTE ON PROCEDURE bdm_datos.sp_registrar_ctl_novedad(VARCHAR, VARCHAR) TO ROLE edf_users;
