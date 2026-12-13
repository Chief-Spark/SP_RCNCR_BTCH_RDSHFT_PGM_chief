-- Procedure bdm_tempo.sp_validacion_estadisticas: export of sheet 'Estadisticas' (PP1001000007.OUT3). It does not export rows of
-- the workbook: it counts, over the same population as the sheets, what the 'Estadisticas' sheet shows
-- (table and chart series). Layer 1 and 2 are the same as sp_validacion_sin_datos / _con_datos.
-- Output CSV: seccion;orden;clave;etiqueta;cantidad (see reconocer_excel/estadisticas.py).
CREATE OR REPLACE PROCEDURE bdm_tempo.sp_validacion_estadisticas(
    in_solicitud       VARCHAR,
    in_nit_suscriptor  VARCHAR,
    in_path_archivo    VARCHAR,
    in_nemotecnico     VARCHAR,
    in_id_facturacion  VARCHAR,
    in_fecha_ejecucion VARCHAR
)
NONATOMIC
AS $$
DECLARE
    v_codigo_proceso VARCHAR(6);
    v_tabla_val VARCHAR(256);
    v_tabla_inc VARCHAR(256);
    v_tabla_carga VARCHAR(256);
    v_existe INTEGER;
    v_sentencia_poblacion VARCHAR(65535);
    v_sentencia VARCHAR(65535);
    v_validos BIGINT;
    v_inc BIGINT;
    v_tabla_dup VARCHAR(256);
    v_dup BIGINT;
    v_poblacion BIGINT;
    v_con BIGINT;
    v_personas_con BIGINT;
    v_sin BIGINT;
    v_filas INTEGER;
    v_unl_prefijo VARCHAR(1024);
    v_unl_destino VARCHAR(2048);
    v_unl_consulta VARCHAR(65535);
    v_unl_sentencia VARCHAR(65535);
    v_unl_error VARCHAR(2048);
    v_ambiente VARCHAR(25);
    v_bucket_resultado VARCHAR(512);
    v_rol_unload VARCHAR(512);
BEGIN
    -- Capa 1: validacion de entrada, antes de todo DML (Req 2.6, 2.7).
    IF in_fecha_ejecucion IS NULL OR in_fecha_ejecucion = '' THEN
        RAISE EXCEPTION 'sp_validacion_estadisticas: falta in_fecha_ejecucion';
    END IF;
    -- El prefijo de la ruta S3 del UNLOAD sale de los parametros: se valida aqui,
    -- antes de todo DML. Un parametro NULL deja el prefijo NULL.
    v_unl_prefijo := in_nemotecnico || in_solicitud || '-' || in_id_facturacion || '-' || in_fecha_ejecucion;
    IF v_unl_prefijo IS NULL OR v_unl_prefijo !~ '^[A-Za-z0-9._-]+$' THEN
        RAISE EXCEPTION 'sp_validacion_estadisticas: parametros invalidos para la ruta de salida: %', v_unl_prefijo;
    END IF;

    -- Ambiente actual: de este salen el bucket de resultados y el rol del UNLOAD.
    -- Se resuelve antes de todo DML (misma tabla de parametros que bdm_datos.sp_cargar_validos).
    EXECUTE 'SELECT UPPER(TRIM(valor_parametro)) FROM bdm_datos.parametros_proceso WHERE parametro = ''AMBIENTE'''
    INTO v_ambiente;
    IF v_ambiente = 'DESARROLLO' THEN
        v_bucket_resultado := 's3://dev-651706752126-fwdynbtch-dynamic-batch-result-repository/';
        v_rol_unload := 'arn:aws:iam::651706752126:role/BURoleFor-dev-651706752126-procs-espec-batch';
    ELSIF v_ambiente = 'QA' THEN
        v_bucket_resultado := 's3://qa-124355679563-fwdynbtch-dynamic-batch-result-repository/';
        v_rol_unload := 'arn:aws:iam::124355679563:role/BURoleFor-qa-124355679563-procs-espec-batch';
    ELSIF v_ambiente = 'DEMO' THEN
        v_bucket_resultado := 's3://stg-311141534073-fwdynbtch-dynamic-batch-result-repository/';
        v_rol_unload := 'arn:aws:iam::311141534073:role/BURoleFor-stg-311141534073-procs-espec-batch';
    ELSIF v_ambiente = 'PRODUCCION' THEN
        v_bucket_resultado := 's3://prd-324037294240-fwdynbtch-dynamic-batch-result-repository/';
        v_rol_unload := 'arn:aws:iam::324037294240:role/BURoleFor-pro-324037294240-procs-espec-batch';
    ELSE
        RAISE EXCEPTION 'sp_validacion_estadisticas: ambiente no reconocido: %', v_ambiente;
    END IF;

    -- Nombre de la tabla con el contenido del .val, reconstruido igual que en
    -- bdm_datos.sp_cargar_validos: bdm_tempo.<primeros 6 caracteres de in_path_archivo>_<in_solicitud>_val
    -- (sp_cargar_validos usa '_VAL' o '_val' segun la rama; Redshift no distingue mayusculas).
    v_codigo_proceso := SUBSTRING(in_path_archivo, 1, 6);
    IF v_codigo_proceso IS NULL OR v_codigo_proceso !~ '^[A-Za-z0-9]{6}$'
       OR in_solicitud IS NULL OR in_solicitud !~ '^[A-Za-z0-9]+$' THEN
        RAISE EXCEPTION 'sp_validacion_estadisticas: no se puede reconstruir la tabla del .val (in_path_archivo=%, in_solicitud=%)', in_path_archivo, in_solicitud;
    END IF;
    v_tabla_val := 'bdm_tempo.' || LOWER(v_codigo_proceso) || '_' || LOWER(in_solicitud) || '_val';

    SELECT COUNT(*) INTO v_existe
    FROM information_schema.tables
    WHERE table_schema = 'bdm_tempo'
      AND LOWER(table_name) = LOWER(SUBSTRING(v_tabla_val, 11));
    IF v_existe = 0 THEN
        RAISE EXCEPTION 'sp_validacion_estadisticas: no existe la tabla del .val %', v_tabla_val;
    END IF;

    -- Nombre de la tabla con el contenido del .inc, reconstruido igual que en
    -- bdm_datos.sp_cargar_inc: bdm_tempo.<primeros 6 caracteres de in_path_archivo>_<in_solicitud>_inc
    v_tabla_inc := 'bdm_tempo.' || LOWER(v_codigo_proceso) || '_' || LOWER(in_solicitud) || '_inc';
    SELECT COUNT(*) INTO v_existe
    FROM information_schema.tables
    WHERE table_schema = 'bdm_tempo'
      AND LOWER(table_name) = LOWER(SUBSTRING(v_tabla_inc, 11));
    IF v_existe = 0 THEN
        RAISE EXCEPTION 'sp_validacion_estadisticas: no existe la tabla del .inc %', v_tabla_inc;
    END IF;

    -- Tabla del .dup de PESVNO (bdm_datos.sp_cargar_dup): bdm_tempo.<6 caracteres>_<in_solicitud>_dup.
    -- Es opcional: si el paquete no trae .dup (o el paso no corrio) los repetidos valen 0.
    v_tabla_dup := 'bdm_tempo.' || LOWER(v_codigo_proceso) || '_' || LOWER(in_solicitud) || '_dup';
    SELECT COUNT(*) INTO v_existe
    FROM information_schema.tables
    WHERE table_schema = 'bdm_tempo'
      AND LOWER(table_name) = LOWER(SUBSTRING(v_tabla_dup, 11));
    v_dup := 0;
    IF v_existe > 0 THEN
        EXECUTE 'SELECT COUNT(*) FROM ' || v_tabla_dup INTO v_dup;
    END IF;

    -- Tabla de la base de entrada (nivel 2 del YAML): la hoja 'Con datos' sale una fila por linea.
    v_tabla_carga := 'bdm_tempo.' || LOWER(v_codigo_proceso) || '_' || LOWER(in_solicitud) || '_baseentrada';
    SELECT COUNT(*) INTO v_existe
    FROM information_schema.tables
    WHERE table_schema = 'bdm_tempo'
      AND LOWER(table_name) = LOWER(SUBSTRING(v_tabla_carga, 11));
    IF v_existe = 0 THEN
        RAISE EXCEPTION 'sp_validacion_estadisticas: no existe la tabla de la base de entrada %', v_tabla_carga;
    END IF;

    -- Capa 2: poblacion = personas listadas en la tabla del .val, sin NULL ni Persona_Mock (Req 4.1, 4.2).
    -- Se cruza por codigo de tipo (VT.tipo_id = BASIC.cod_tipo_ident_fte, VARCHAR(20)) y numero de
    -- identificacion; en ambos casos se recortan espacios y ceros a la izquierda en los dos lados;
    -- EXISTS evita duplicar filas si el .val repite una persona.
    DROP TABLE IF EXISTS tmp_poblacion;
    CREATE TEMP TABLE tmp_poblacion (LIKE bdm_datos.mat_info_basica);
    v_sentencia_poblacion :=
        'INSERT INTO tmp_poblacion '
        || 'SELECT BASIC.* '
        || 'FROM bdm_datos.mat_info_basica BASIC '
        || 'WHERE BASIC.id IS NOT NULL '
        || '  AND BASIC.id NOT BETWEEN 9000000 AND 9999999 '
        || '  AND EXISTS (SELECT 1 FROM ' || v_tabla_val || ' VT '
        || '              WHERE COALESCE(NULLIF(LTRIM(TRIM(CAST(VT.tipo_id AS VARCHAR)), ''0''), ''''), ''0'') '
        || '                  = COALESCE(NULLIF(LTRIM(TRIM(CAST(BASIC.cod_tipo_ident_fte AS VARCHAR)), ''0''), ''''), ''0'') '
        || '                AND COALESCE(NULLIF(LTRIM(TRIM(CAST(VT.numero_id AS VARCHAR)), ''0''), ''''), ''0'') '
        || '                  = COALESCE(NULLIF(LTRIM(TRIM(CAST(BASIC.numero_identificacion AS VARCHAR)), ''0''), ''''), ''0''))';
    EXECUTE v_sentencia_poblacion;

    -- Capa 3: ubicaciones de la poblacion, numeradas por (persona, clase) por orden y luego id,
    -- igual que en con_datos (la posicion 1 es la que muestran 'ciudad telefono 1' y 'ciudad direccion 1').
    DROP TABLE IF EXISTS tmp_ubica_pos;
    CREATE TEMP TABLE tmp_ubica_pos AS
    SELECT UBICA.info_basica,
           UBICA.clase,
           UBICA.ciudad,
           CAST(ROW_NUMBER() OVER (PARTITION BY UBICA.info_basica, UBICA.clase ORDER BY UBICA.orden ASC NULLS LAST, UBICA.id ASC NULLS LAST) AS INTEGER) AS posicion_bloque
    FROM bdm_datos.mat_info_ubicacion UBICA
    JOIN tmp_poblacion BASIC
      ON UBICA.info_basica = BASIC.id;

    -- Cantidad de ubicaciones de cada persona por clase (TEL, DIR, EMAIL, CEL).
    DROP TABLE IF EXISTS tmp_cnt_clase;
    CREATE TEMP TABLE tmp_cnt_clase AS
    SELECT info_basica, clase, COUNT(*) AS n
    FROM tmp_ubica_pos
    GROUP BY info_basica, clase;

    -- Capa 4: totales. Con datos = filas de la hoja 'Con datos': por cada persona con alguna fila en UBICA,
    -- una por linea de la base de entrada (en_val = 1) que cruza por tipo y numero, o una si no tiene lineas
    -- (mismo cruce que sp_validacion_con_datos). Sin datos = el resto de la poblacion, igual que la hoja 'Sin datos'.
    EXECUTE 'SELECT COUNT(*) FROM ' || v_tabla_val INTO v_validos;
    EXECUTE 'SELECT COUNT(*) FROM ' || v_tabla_inc INTO v_inc;
    SELECT COUNT(*) INTO v_poblacion FROM tmp_poblacion;
    SELECT COUNT(DISTINCT info_basica) INTO v_personas_con FROM tmp_ubica_pos;
    v_sin := v_poblacion - v_personas_con;
    EXECUTE 'SELECT COALESCE(SUM(GREATEST(1, COALESCE(LIN.n, 0))), 0) '
        || 'FROM tmp_poblacion BASIC '
        || 'JOIN (SELECT DISTINCT info_basica FROM tmp_ubica_pos) PUB ON PUB.info_basica = BASIC.id '
        || 'LEFT JOIN (SELECT COALESCE(NULLIF(LTRIM(TRIM(CAST(BE.tipo_id AS VARCHAR)), ''0''), ''''), ''0'') AS llave_tipo, '
        || '                  COALESCE(NULLIF(LTRIM(TRIM(CAST(BE.numero_id AS VARCHAR)), ''0''), ''''), ''0'') AS llave_numero, '
        || '                  COUNT(*) AS n '
        || '           FROM ' || v_tabla_carga || ' BE '
        || '           WHERE BE.en_val = 1 '
        || '           GROUP BY 1, 2) LIN '
        || '  ON LIN.llave_tipo = COALESCE(NULLIF(LTRIM(TRIM(CAST(BASIC.cod_tipo_ident_fte AS VARCHAR)), ''0''), ''''), ''0'') '
        || ' AND LIN.llave_numero = COALESCE(NULLIF(LTRIM(TRIM(CAST(BASIC.numero_identificacion AS VARCHAR)), ''0''), ''''), ''0'')'
    INTO v_con;

    -- Tipo de documento de todos los registros procesados (.val y .inc).
    DROP TABLE IF EXISTS tmp_tipos;
    v_sentencia := 'CREATE TEMP TABLE tmp_tipos AS '
        || 'SELECT TRIM(CAST(tipo_id AS VARCHAR)) AS tipo_id FROM ' || v_tabla_val
        || ' UNION ALL SELECT TRIM(CAST(tipo_id AS VARCHAR)) FROM ' || v_tabla_inc;
    EXECUTE v_sentencia;

    -- Causal (CODERR de PESVNO: 01 a 07) y estado de vigencia de cada registro del .inc.
    DROP TABLE IF EXISTS tmp_inc_registros;
    v_sentencia := 'CREATE TEMP TABLE tmp_inc_registros AS '
        || 'SELECT CASE WHEN TRIM(CAST(causal AS VARCHAR)) ~ ''^[0-9]+$'' '
        || 'THEN CAST(TRIM(CAST(causal AS VARCHAR)) AS INTEGER) END AS causal, '
        || 'TRIM(CAST(estado AS VARCHAR)) AS estado FROM ' || v_tabla_inc;
    EXECUTE v_sentencia;

    DROP TABLE IF EXISTS tmp_estadisticas;
    CREATE TEMP TABLE tmp_estadisticas (
        seccion VARCHAR(20),
        orden INTEGER,
        clave VARCHAR(30),
        etiqueta VARCHAR(200),
        cantidad BIGINT
    );

    -- Tabla de la hoja (el orden y las etiquetas viven en reconocer_excel/resources/estadisticas.json).
    -- DOC_REPETIDOS: lineas del .dup de PESVNO (todas las copias de cada documento repetido).
    -- Recibidos = lineas del .prn = validos + inconsistentes + repetidos; procesados = validos + inconsistentes.
    INSERT INTO tmp_estadisticas (seccion, orden, clave, etiqueta, cantidad)
    SELECT 'TABLA', 1, 'REG_RECIBIDOS', CAST(NULL AS VARCHAR(200)), v_validos + v_inc + v_dup
    UNION ALL SELECT 'TABLA', 2, 'DOC_REPETIDOS', CAST(NULL AS VARCHAR(200)), v_dup
    UNION ALL SELECT 'TABLA', 3, 'REG_PROCESADOS', CAST(NULL AS VARCHAR(200)), v_validos + v_inc
    UNION ALL SELECT 'TABLA', 4, 'TIPO_1', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_tipos WHERE tipo_id = '1'
    UNION ALL SELECT 'TABLA', 5, 'TIPO_4', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_tipos WHERE tipo_id = '4'
    UNION ALL SELECT 'TABLA', 6, 'TIPO_2', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_tipos WHERE tipo_id = '2'
    UNION ALL SELECT 'TABLA', 7, 'TIPO_3', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_tipos WHERE tipo_id = '3'
    UNION ALL SELECT 'TABLA', 8, 'REG_VALIDOS', CAST(NULL AS VARCHAR(200)), v_validos
    UNION ALL SELECT 'TABLA', 9, 'REG_SIN_DATOS', CAST(NULL AS VARCHAR(200)), v_sin
    UNION ALL SELECT 'TABLA', 10, 'REG_CON_DATOS', CAST(NULL AS VARCHAR(200)), v_con
    UNION ALL SELECT 'TABLA', 11, 'CON_DIR', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_cnt_clase WHERE clase = 'DIR'
    UNION ALL SELECT 'TABLA', 12, 'CON_TEL', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_cnt_clase WHERE clase = 'TEL'
    UNION ALL SELECT 'TABLA', 13, 'CON_EMAIL', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_cnt_clase WHERE clase = 'EMAIL'
    UNION ALL SELECT 'TABLA', 14, 'CON_CEL', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_cnt_clase WHERE clase = 'CEL'
    UNION ALL SELECT 'TABLA', 15, 'REG_INC', CAST(NULL AS VARCHAR(200)), v_inc
    UNION ALL SELECT 'TABLA', 16, 'INC_COD_04', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_inc_registros WHERE causal = 4
    UNION ALL SELECT 'TABLA', 17, 'INC_COD_02', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_inc_registros WHERE causal = 2
    UNION ALL SELECT 'TABLA', 18, 'INC_COD_03', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_inc_registros WHERE causal = 3
    UNION ALL SELECT 'TABLA', 19, 'INC_COD_01', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_inc_registros WHERE causal = 1
    UNION ALL SELECT 'TABLA', 20, 'INC_COD_06', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_inc_registros WHERE causal = 6
    UNION ALL SELECT 'TABLA', 21, 'INC_FALLECIDOS', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_inc_registros WHERE estado = '21'
    UNION ALL SELECT 'TABLA', 22, 'INC_COD_05', CAST(NULL AS VARCHAR(200)), COUNT(*) FROM tmp_inc_registros WHERE causal = 5;

    -- Distribucion por edad y por genero: poblacion con validacion correcta, sin valores vacios.
    INSERT INTO tmp_estadisticas (seccion, orden, clave, etiqueta, cantidad)
    SELECT 'EDAD',
           CAST(ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC, TRIM(rango_edad)) AS INTEGER),
           CAST(TRIM(rango_edad) AS VARCHAR(30)),
           CAST(TRIM(rango_edad) AS VARCHAR(200)),
           COUNT(*)
    FROM tmp_poblacion
    WHERE NULLIF(TRIM(rango_edad), '') IS NOT NULL
    GROUP BY TRIM(rango_edad);

    INSERT INTO tmp_estadisticas (seccion, orden, clave, etiqueta, cantidad)
    SELECT 'GENERO',
           CAST(ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC, TRIM(genero)) AS INTEGER),
           CAST(TRIM(genero) AS VARCHAR(30)),
           CAST(TRIM(genero) AS VARCHAR(200)),
           COUNT(*)
    FROM tmp_poblacion
    WHERE NULLIF(TRIM(genero), '') IS NOT NULL
    GROUP BY TRIM(genero);

    -- Las 10 ciudades con mas registros en el telefono 1 y en la direccion 1.
    INSERT INTO tmp_estadisticas (seccion, orden, clave, etiqueta, cantidad)
    SELECT 'CIUDAD_TEL1', rn, CAST(rn AS VARCHAR(30)), CAST(ciudad AS VARCHAR(200)), n
    FROM (
        SELECT TRIM(ciudad) AS ciudad,
               COUNT(*) AS n,
               CAST(ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC, TRIM(ciudad)) AS INTEGER) AS rn
        FROM tmp_ubica_pos
        WHERE clase = 'TEL' AND posicion_bloque = 1 AND NULLIF(TRIM(ciudad), '') IS NOT NULL
        GROUP BY TRIM(ciudad)
    ) CIUDADES
    WHERE rn <= 10;

    INSERT INTO tmp_estadisticas (seccion, orden, clave, etiqueta, cantidad)
    SELECT 'CIUDAD_DIR1', rn, CAST(rn AS VARCHAR(30)), CAST(ciudad AS VARCHAR(200)), n
    FROM (
        SELECT TRIM(ciudad) AS ciudad,
               COUNT(*) AS n,
               CAST(ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC, TRIM(ciudad)) AS INTEGER) AS rn
        FROM tmp_ubica_pos
        WHERE clase = 'DIR' AND posicion_bloque = 1 AND NULLIF(TRIM(ciudad), '') IS NOT NULL
        GROUP BY TRIM(ciudad)
    ) CIUDADES
    WHERE rn <= 10;

    -- Cantidad de direcciones y de telefonos: personas con AL MENOS N (N = 1 a 3, las que exporta el producto).
    INSERT INTO tmp_estadisticas (seccion, orden, clave, etiqueta, cantidad)
    SELECT 'CANT_DIR', NUM.numero, CAST(NUM.numero AS VARCHAR(30)), CAST(NULL AS VARCHAR(200)), COUNT(CNT.info_basica)
    FROM bdm_tempo.mock_numeros NUM
    LEFT JOIN tmp_cnt_clase CNT
           ON CNT.clase = 'DIR'
          AND CNT.n >= NUM.numero
    WHERE NUM.numero BETWEEN 1 AND 3
    GROUP BY NUM.numero;

    INSERT INTO tmp_estadisticas (seccion, orden, clave, etiqueta, cantidad)
    SELECT 'CANT_TEL', NUM.numero, CAST(NUM.numero AS VARCHAR(30)), CAST(NULL AS VARCHAR(200)), COUNT(CNT.info_basica)
    FROM bdm_tempo.mock_numeros NUM
    LEFT JOIN tmp_cnt_clase CNT
           ON CNT.clase = 'TEL'
          AND CNT.n >= NUM.numero
    WHERE NUM.numero BETWEEN 1 AND 3
    GROUP BY NUM.numero;

    SELECT COUNT(*) INTO v_filas FROM tmp_estadisticas;

    -- Capa 7: UNLOAD a S3 desde tmp_estadisticas, temporal de la sesion (CSV con encabezado, delimitador punto y coma, PARALLEL OFF).
    BEGIN
        v_unl_destino := v_bucket_resultado || 'mergeTemp/' || v_unl_prefijo || '_PP1001000007.OUT3/';
        v_unl_consulta := 'SELECT '
            || 'seccion, orden, clave, etiqueta, cantidad'
            || ' FROM tmp_estadisticas'
            || ' ORDER BY CASE seccion WHEN ''TABLA'' THEN 0 WHEN ''EDAD'' THEN 1 WHEN ''GENERO'' THEN 2 WHEN ''CIUDAD_TEL1'' THEN 3 WHEN ''CIUDAD_DIR1'' THEN 4 WHEN ''CANT_DIR'' THEN 5 WHEN ''CANT_TEL'' THEN 6 ELSE 99 END, orden';
        v_unl_sentencia := 'UNLOAD (' || QUOTE_LITERAL(v_unl_consulta) || ')'
            || ' TO ' || QUOTE_LITERAL(v_unl_destino)
            || ' IAM_ROLE ' || QUOTE_LITERAL(v_rol_unload)
            || ' CSV DELIMITER ' || QUOTE_LITERAL(CHR(59))
            || ' HEADER PARALLEL OFF ALLOWOVERWRITE';
        EXECUTE v_unl_sentencia;
    EXCEPTION
        WHEN OTHERS THEN
            v_unl_error := SQLERRM;
            RAISE EXCEPTION 'sp_validacion_estadisticas: fallo UNLOAD de % : %', v_unl_prefijo, v_unl_error;
    END;

    -- Capa 8: resumen de la ejecucion, solo variables (Req 9.10).
    RAISE INFO 'sp_validacion_estadisticas: ambiente % validos % inconsistencias % con datos % sin datos % filas exportadas %', v_ambiente, v_validos, v_inc, v_con, v_sin, v_filas;
END;
$$ LANGUAGE plpgsql;
