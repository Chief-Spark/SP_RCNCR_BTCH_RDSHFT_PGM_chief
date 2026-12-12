-- Procedure bdm_tempo.sp_validacion_cargar_baseentrada: load of the .BASEENTRADA of Validacion (PP1001000007).
-- Replaces bdm_datos.sp_cargar_baseentrada for this product only: the generic one accepts 2 to 8 columns with
-- fixed credit meaning (mora, calificacion, ...) and deduplicates with MAX(), so the client data to validate is lost.
-- Input layout (10 columns, ';'):
--   tipo_id;numero_id;direccion;ciudad_direccion;departamento_direccion;telefono;departamento_telefono;
--   ciudad_telefono;celular;email
-- Output:
--   bdm_tempo.<PP>_<solicitud>_baseentrada     valid rows, one row per input line (no dedup), stable id_registro,
--                                              en_val = 1 when the persona is in the .val table (universe).
--   bdm_tempo.<PP>_<solicitud>_baseentrada_inc rows with an invalid document or a column count other than 10.
--   UNLOAD Parquet of id_registro, persona_id, direccion, ciudad_direccion, departamento_direccion and
--   direccion_reconocer_1..3 (en_val = 1 only) to <result-repository>/emrTemp/PP1001000007/<paquete>/entrada/,
--   input of the EMR Serverless standardization and address similarity step. persona_id and the positions of
--   direccion_reconocer_N are the same as BASIC.id and direccion_N in bdm_tempo.sp_validacion_con_datos.
-- Document rules (BTEQ steps 1 to 5 and step 8 transform) are the same as bdm_datos.sp_cargar_baseentrada and PESVNO.
-- Must run after bdm_datos.sp_cargar_validos (it reads the .val table).
CREATE OR REPLACE PROCEDURE bdm_tempo.sp_validacion_cargar_baseentrada(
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
    v_paquete VARCHAR(1024);
    v_ambiente VARCHAR(25);
    v_bucket_fuentes VARCHAR(512);
    v_bucket_resultado VARCHAR(512);
    v_rol VARCHAR(512);
    v_archivo VARCHAR(2048);
    v_tabla_val VARCHAR(256);
    v_tabla_carga VARCHAR(256);
    v_tabla_inc VARCHAR(256);
    v_existe INTEGER;
    v_filas_raw INTEGER;
    v_filas_filtro INTEGER;
    v_filas_validas INTEGER;
    v_filas_inc INTEGER;
    v_filas_emr INTEGER;
    v_sentencia VARCHAR(65535);
    v_unl_destino VARCHAR(2048);
    v_unl_consulta VARCHAR(65535);
    v_unl_sentencia VARCHAR(65535);
    v_error VARCHAR(2048);
BEGIN
    -- Capa 1: validacion de entrada, antes de todo DML.
    IF in_fecha_ejecucion IS NULL OR in_fecha_ejecucion = '' THEN
        RAISE EXCEPTION 'sp_validacion_cargar_baseentrada: falta in_fecha_ejecucion';
    END IF;
    -- Nombre del paquete (archivo sin extension). Es el {package_id} del framework y forma parte de las rutas S3.
    v_paquete := in_nemotecnico || in_solicitud || '-' || in_id_facturacion || '-' || in_fecha_ejecucion;
    IF v_paquete IS NULL OR v_paquete !~ '^[A-Za-z0-9._-]+$' THEN
        RAISE EXCEPTION 'sp_validacion_cargar_baseentrada: parametros invalidos para el nombre del paquete: %', v_paquete;
    END IF;
    IF in_path_archivo IS NULL OR in_path_archivo !~ '^[A-Za-z0-9._/-]+$' THEN
        RAISE EXCEPTION 'sp_validacion_cargar_baseentrada: in_path_archivo invalido: %', in_path_archivo;
    END IF;
    v_codigo_proceso := SUBSTRING(in_path_archivo, 1, 6);
    IF v_codigo_proceso !~ '^[A-Za-z0-9]{6}$'
       OR in_solicitud IS NULL OR in_solicitud !~ '^[A-Za-z0-9]+$' THEN
        RAISE EXCEPTION 'sp_validacion_cargar_baseentrada: no se pueden construir los nombres de tabla (in_path_archivo=%, in_solicitud=%)', in_path_archivo, in_solicitud;
    END IF;

    -- Ambiente actual: buckets de fuentes y de resultados, y rol de COPY/UNLOAD.
    EXECUTE 'SELECT UPPER(TRIM(valor_parametro)) FROM bdm_datos.parametros_proceso WHERE parametro = ''AMBIENTE'''
    INTO v_ambiente;
    IF v_ambiente = 'DESARROLLO' THEN
        v_bucket_fuentes := 's3://dev-651706752126-fwdynbtch-dynamic-batch-source-repository/';
        v_bucket_resultado := 's3://dev-651706752126-fwdynbtch-dynamic-batch-result-repository/';
        v_rol := 'arn:aws:iam::651706752126:role/BURoleFor-dev-651706752126-procs-espec-batch';
    ELSIF v_ambiente = 'QA' THEN
        v_bucket_fuentes := 's3://qa-124355679563-fwdynbtch-dynamic-batch-source-repository/';
        v_bucket_resultado := 's3://qa-124355679563-fwdynbtch-dynamic-batch-result-repository/';
        v_rol := 'arn:aws:iam::124355679563:role/BURoleFor-qa-124355679563-procs-espec-batch';
    ELSIF v_ambiente = 'DEMO' THEN
        v_bucket_fuentes := 's3://stg-311141534073-fwdynbtch-dynamic-batch-source-repository/';
        v_bucket_resultado := 's3://stg-311141534073-fwdynbtch-dynamic-batch-result-repository/';
        v_rol := 'arn:aws:iam::311141534073:role/BURoleFor-stg-311141534073-procs-espec-batch';
    ELSIF v_ambiente = 'PRODUCCION' THEN
        v_bucket_fuentes := 's3://prd-324037294240-fwdynbtch-dynamic-batch-source-repository/';
        v_bucket_resultado := 's3://prd-324037294240-fwdynbtch-dynamic-batch-result-repository/';
        v_rol := 'arn:aws:iam::324037294240:role/BURoleFor-pro-324037294240-procs-espec-batch';
    ELSE
        RAISE EXCEPTION 'sp_validacion_cargar_baseentrada: ambiente no reconocido: %', v_ambiente;
    END IF;

    -- Tablas de la solicitud. La del .val la crea bdm_datos.sp_cargar_validos (mismo nombre que en sp_validacion_con_datos).
    v_tabla_val := 'bdm_tempo.' || LOWER(v_codigo_proceso) || '_' || LOWER(in_solicitud) || '_val';
    v_tabla_carga := 'bdm_tempo.' || LOWER(v_codigo_proceso) || '_' || LOWER(in_solicitud) || '_baseentrada';
    v_tabla_inc := 'bdm_tempo.' || LOWER(v_codigo_proceso) || '_' || LOWER(in_solicitud) || '_baseentrada_inc';

    SELECT COUNT(*) INTO v_existe
    FROM information_schema.tables
    WHERE table_schema = 'bdm_tempo'
      AND LOWER(table_name) = LOWER(SUBSTRING(v_tabla_val, 11));
    IF v_existe = 0 THEN
        RAISE EXCEPTION 'sp_validacion_cargar_baseentrada: no existe la tabla del .val %', v_tabla_val;
    END IF;

    EXECUTE 'DROP TABLE IF EXISTS ' || v_tabla_carga;
    EXECUTE 'DROP TABLE IF EXISTS ' || v_tabla_inc;

    -- Capa 2: carga cruda, una linea por fila. Delimitador TAB para que un '|' dentro de una direccion no parta la linea.
    DROP TABLE IF EXISTS tmp_be_raw;
    CREATE TEMP TABLE tmp_be_raw (linea VARCHAR(4000));
    v_archivo := v_bucket_fuentes || in_path_archivo || '/' || v_paquete || '.BASEENTRADA';
    BEGIN
        EXECUTE 'COPY tmp_be_raw FROM ' || QUOTE_LITERAL(v_archivo)
            || ' IAM_ROLE ' || QUOTE_LITERAL(v_rol)
            || ' DELIMITER ''\t'' ACCEPTINVCHARS ''?'' REGION ''us-east-1''';
    EXCEPTION
        WHEN OTHERS THEN
            v_error := SQLERRM;
            RAISE EXCEPTION 'sp_validacion_cargar_baseentrada: fallo COPY de % : %', v_archivo, v_error;
    END;
    SELECT COUNT(*) INTO v_filas_raw FROM tmp_be_raw;

    -- Capa 3: lineas de datos (grep ^"[0-9];[0-9]" del FLD) separadas en sus 10 columnas.
    DROP TABLE IF EXISTS tmp_be_stage;
    CREATE TEMP TABLE tmp_be_stage AS
    SELECT
        CAST(TRIM(linea) AS VARCHAR(4000)) AS linea,
        CAST(REGEXP_COUNT(TRIM(linea), ';') + 1 AS SMALLINT) AS n_campos,
        CAST(LEFT(TRIM(SPLIT_PART(linea, ';', 1)), 20) AS VARCHAR(20)) AS tipo_id,
        CAST(LEFT(TRIM(SPLIT_PART(linea, ';', 2)), 30) AS VARCHAR(30)) AS numero_id,
        CAST(LEFT(TRIM(SPLIT_PART(linea, ';', 2)), 30) AS VARCHAR(30)) AS documento,
        CAST(LEFT(NULLIF(TRIM(SPLIT_PART(linea, ';', 3)), ''), 500) AS VARCHAR(500)) AS direccion,
        CAST(LEFT(NULLIF(TRIM(SPLIT_PART(linea, ';', 4)), ''), 100) AS VARCHAR(100)) AS ciudad_direccion,
        CAST(LEFT(NULLIF(TRIM(SPLIT_PART(linea, ';', 5)), ''), 100) AS VARCHAR(100)) AS departamento_direccion,
        CAST(LEFT(NULLIF(TRIM(SPLIT_PART(linea, ';', 6)), ''), 50) AS VARCHAR(50)) AS telefono,
        CAST(LEFT(NULLIF(TRIM(SPLIT_PART(linea, ';', 7)), ''), 100) AS VARCHAR(100)) AS departamento_telefono,
        CAST(LEFT(NULLIF(TRIM(SPLIT_PART(linea, ';', 8)), ''), 100) AS VARCHAR(100)) AS ciudad_telefono,
        CAST(LEFT(NULLIF(TRIM(SPLIT_PART(linea, ';', 9)), ''), 50) AS VARCHAR(50)) AS celular,
        CAST(LEFT(NULLIF(TRIM(SPLIT_PART(linea, ';', 10)), ''), 320) AS VARCHAR(320)) AS email,
        CAST(NULL AS VARCHAR(20)) AS numero_tmp,
        CAST(NULL AS CHAR(3)) AS numero_3,
        CAST(0 AS SMALLINT) AS length_id,
        CAST(0 AS SMALLINT) AS error_id
    FROM tmp_be_raw
    WHERE TRIM(linea) ~ '^[0-9];[0-9]';
    SELECT COUNT(*) INTO v_filas_filtro FROM tmp_be_stage;

    -- Archivo vacio: el FLD lo deja pasar con tablas vacias (JAAC013/VACIOS). Con contenido pero sin lineas de datos: exit 13.
    IF v_filas_raw > 0 AND v_filas_filtro = 0 THEN
        RAISE EXCEPTION 'sp_validacion_cargar_baseentrada: [%] insumo BASEENTRADA sin informacion para el proceso (FLD exit 13)', v_codigo_proceso;
    END IF;

    -- Capa 4: validacion del documento. Cada linea se valida por separado: una con otra cantidad de columnas va a _inc.
    UPDATE tmp_be_stage SET error_id = 1 WHERE n_campos <> 10;

    -- BTEQ PASO 1: documento con ceros a la izquierda hasta 16.
    UPDATE tmp_be_stage
    SET documento = SUBSTRING('0000000000000000' FROM 1 FOR (16 - LENGTH(numero_id))) || numero_id
    WHERE LENGTH(numero_id) > 1 AND LENGTH(numero_id) < 16;

    -- BTEQ PASO 2: invalidos. El '^[0-9]{1,18}$' evita que el CAST a BIGINT del paso 3 aborte el SP
    -- con un documento no numerico o demasiado largo (en el SP generico ese caso rompe la carga).
    UPDATE tmp_be_stage
    SET error_id = 1
    WHERE tipo_id NOT IN ('0', '1', '2', '3', '4', '5', '6', '7', '8', '9')
       OR documento IS NULL
       OR documento = '0000000000000000'
       OR SUBSTRING(documento, 1, 11) !~ '^[0-9]{11}'
       OR documento !~ '^[0-9]{1,18}$';

    -- BTEQ PASO 3: numero sin ceros y primeros 3 digitos del NIT.
    UPDATE tmp_be_stage
    SET numero_tmp = CAST(CAST(documento AS BIGINT) AS VARCHAR(20)),
        numero_3 = CASE WHEN tipo_id = '2' THEN SUBSTRING(CAST(CAST(documento AS BIGINT) AS VARCHAR(20)), 1, 3) ELSE NULL END
    WHERE error_id = 0;

    -- BTEQ PASO 4: longitud mayor a 11 es invalida salvo NIT.
    UPDATE tmp_be_stage
    SET length_id = LENGTH(numero_tmp)
    WHERE error_id = 0 AND numero_tmp IS NOT NULL AND LENGTH(TRIM(numero_tmp)) > 0;

    UPDATE tmp_be_stage
    SET error_id = 1
    WHERE tipo_id IN ('0', '1', '3', '4', '5', '6', '7', '8', '9')
      AND error_id = 0 AND length_id > 11;

    -- BTEQ PASO 5: normalizacion del NIT (tipo 2).
    UPDATE tmp_be_stage
    SET numero_id = CASE WHEN numero_3 BETWEEN '600' AND '900' THEN '00' || SUBSTRING(numero_tmp, 1, 9)
                         ELSE SUBSTRING(numero_tmp, 1, 11) END
    WHERE tipo_id = '2' AND LENGTH(TRIM(numero_tmp)) > 9 AND error_id = 0;

    UPDATE tmp_be_stage
    SET error_id = 1
    WHERE tipo_id = '2' AND error_id = 0 AND length_id > 11 AND numero_3 IS NULL;

    -- BTEQ PASO 8: transformacion del tipo 4 y numero sin ceros a la izquierda (rama de productos sin LPAD).
    -- Sin GROUP BY: cada linea valida es una direccion a validar. Se precalcula la llave normalizada del cruce con el .val.
    DROP TABLE IF EXISTS tmp_be_validos;
    CREATE TEMP TABLE tmp_be_validos AS
    SELECT
        T.*,
        COALESCE(NULLIF(LTRIM(T.tipo_id, '0'), ''), '0') AS tipo_norm,
        COALESCE(NULLIF(LTRIM(T.numero_id, '0'), ''), '0') AS numero_norm
    FROM (
        SELECT
            STG.linea,
            CAST(CASE WHEN STG.tipo_id = '4' AND LENGTH(STG.numero_id) = 11 AND SUBSTRING(STG.numero_id, 1, 1) BETWEEN '5' AND '9'
                      THEN SUBSTRING(STG.numero_id, 1, 1) ELSE STG.tipo_id END AS VARCHAR(20)) AS tipo_id,
            CAST(CASE WHEN STG.tipo_id = '4' AND LENGTH(STG.numero_id) = 11 AND SUBSTRING(STG.numero_id, 1, 1) BETWEEN '5' AND '9'
                      THEN LTRIM(SUBSTRING(STG.numero_id, 2), '0') ELSE LTRIM(STG.numero_id, '0') END AS VARCHAR(30)) AS numero_id,
            STG.direccion,
            STG.ciudad_direccion,
            STG.departamento_direccion,
            STG.telefono,
            STG.departamento_telefono,
            STG.ciudad_telefono,
            STG.celular,
            STG.email
        FROM tmp_be_stage STG
        WHERE STG.error_id = 0
    ) T;

    -- Capa 5: tablas de la solicitud. id_registro se calcula una sola vez y queda guardado: es la llave del
    -- ida y vuelta con el EMR. El orden por la linea completa lo hace reproducible si se reprocesa el mismo archivo.
    v_sentencia :=
        'CREATE TABLE ' || v_tabla_inc || ' AS '
        || 'SELECT CAST(ROW_NUMBER() OVER (ORDER BY STG.tipo_id, STG.numero_id, STG.linea) AS BIGINT) AS id_registro, '
        || '       CAST(1 AS SMALLINT) AS codigo_fte, STG.n_campos, STG.tipo_id, STG.numero_id, '
        || '       STG.direccion, STG.ciudad_direccion, STG.departamento_direccion, STG.telefono, '
        || '       STG.departamento_telefono, STG.ciudad_telefono, STG.celular, STG.email '
        || 'FROM tmp_be_stage STG '
        || 'WHERE STG.error_id = 1';
    EXECUTE v_sentencia;

    -- Cruce con el .val (universo): misma normalizacion que sp_validacion_con_datos en ambos lados.
    v_sentencia :=
        'CREATE TABLE ' || v_tabla_carga || ' AS '
        || 'SELECT CAST(ROW_NUMBER() OVER (ORDER BY BV.tipo_id, BV.numero_id, BV.linea) AS BIGINT) AS id_registro, '
        || '       CAST(1 AS SMALLINT) AS codigo_fte, BV.tipo_id, BV.numero_id, '
        || '       BV.direccion, BV.ciudad_direccion, BV.departamento_direccion, BV.telefono, '
        || '       BV.departamento_telefono, BV.ciudad_telefono, BV.celular, BV.email, '
        || '       CAST(CASE WHEN VT.tipo_norm IS NULL THEN 0 ELSE 1 END AS SMALLINT) AS en_val '
        || 'FROM tmp_be_validos BV '
        || 'LEFT JOIN (SELECT DISTINCT '
        || '                  COALESCE(NULLIF(LTRIM(TRIM(CAST(V.tipo_id AS VARCHAR)), ''0''), ''''), ''0'') AS tipo_norm, '
        || '                  COALESCE(NULLIF(LTRIM(TRIM(CAST(V.numero_id AS VARCHAR)), ''0''), ''''), ''0'') AS numero_norm '
        || '           FROM ' || v_tabla_val || ' V) VT '
        || '  ON VT.tipo_norm = BV.tipo_norm '
        || ' AND VT.numero_norm = BV.numero_norm';
    EXECUTE v_sentencia;

    EXECUTE 'SELECT COUNT(*) FROM ' || v_tabla_carga INTO v_filas_validas;
    EXECUTE 'SELECT COUNT(*) FROM ' || v_tabla_inc INTO v_filas_inc;
    -- Capa 6: direcciones de Reconocer de cada linea, para que el EMR calcule la similitud.
    -- Persona = BASIC.id con los mismos filtros y la misma llave normalizada que sp_validacion_con_datos; si un
    -- documento tiene varias personas, la linea sale una vez por persona (con_datos tambien saca una fila por persona).
    DROP TABLE IF EXISTS tmp_be_personas;
    v_sentencia :=
        'CREATE TEMP TABLE tmp_be_personas AS '
        || 'SELECT BE.id_registro, CAST(BASIC.id AS BIGINT) AS persona_id, '
        || '       BE.direccion, BE.ciudad_direccion, BE.departamento_direccion '
        || 'FROM ' || v_tabla_carga || ' BE '
        || 'LEFT JOIN bdm_datos.mat_info_basica BASIC '
        || '  ON BASIC.id IS NOT NULL '
        || ' AND BASIC.id NOT BETWEEN 9000000 AND 9999999 '
        || ' AND COALESCE(NULLIF(LTRIM(TRIM(CAST(BASIC.cod_tipo_ident_fte AS VARCHAR)), ''0''), ''''), ''0'') '
        || '   = COALESCE(NULLIF(LTRIM(TRIM(CAST(BE.tipo_id AS VARCHAR)), ''0''), ''''), ''0'') '
        || ' AND COALESCE(NULLIF(LTRIM(TRIM(CAST(BASIC.numero_identificacion AS VARCHAR)), ''0''), ''''), ''0'') '
        || '   = COALESCE(NULLIF(LTRIM(TRIM(CAST(BE.numero_id AS VARCHAR)), ''0''), ''''), ''0'') '
        || 'WHERE BE.en_val = 1 AND BE.direccion IS NOT NULL';
    EXECUTE v_sentencia;

    -- Numeracion de sp_validacion_con_datos (PARTITION BY info_basica, clase): la posicion N es direccion_N del Excel.
    DROP TABLE IF EXISTS tmp_be_dir_reconocer;
    CREATE TEMP TABLE tmp_be_dir_reconocer AS
    SELECT POS.info_basica, POS.posicion_bloque, POS.dato
    FROM (
        SELECT UBICA.info_basica,
               CAST(UBICA.dato AS VARCHAR(201)) AS dato,
               CAST(ROW_NUMBER() OVER (PARTITION BY UBICA.info_basica, UBICA.clase ORDER BY UBICA.orden ASC NULLS LAST, UBICA.id ASC NULLS LAST) AS INTEGER) AS posicion_bloque
        FROM bdm_datos.mat_info_ubicacion UBICA
        WHERE UBICA.clase = 'DIR'
          AND UBICA.info_basica IN (SELECT persona_id FROM tmp_be_personas WHERE persona_id IS NOT NULL)
    ) POS
    WHERE POS.posicion_bloque BETWEEN 1 AND 3;

    DROP TABLE IF EXISTS tmp_be_emr;
    CREATE TEMP TABLE tmp_be_emr AS
    SELECT PER.id_registro,
           PER.persona_id,
           PER.direccion,
           PER.ciudad_direccion,
           PER.departamento_direccion,
           CAST(MAX(CASE WHEN DIR.posicion_bloque = 1 THEN DIR.dato END) AS VARCHAR(201)) AS direccion_reconocer_1,
           CAST(MAX(CASE WHEN DIR.posicion_bloque = 2 THEN DIR.dato END) AS VARCHAR(201)) AS direccion_reconocer_2,
           CAST(MAX(CASE WHEN DIR.posicion_bloque = 3 THEN DIR.dato END) AS VARCHAR(201)) AS direccion_reconocer_3
    FROM tmp_be_personas PER
    LEFT JOIN tmp_be_dir_reconocer DIR
      ON DIR.info_basica = PER.persona_id
    GROUP BY PER.id_registro, PER.persona_id, PER.direccion, PER.ciudad_direccion, PER.departamento_direccion;

    SELECT COUNT(*) INTO v_filas_emr FROM tmp_be_emr;

    -- Capa 7: UNLOAD Parquet de las direcciones del universo a la entrada del paso EMR.
    -- CLEANPATH borra lo que haya en el prefijo: un reproceso no mezcla archivos de una corrida anterior.
    BEGIN
        v_unl_destino := v_bucket_resultado || 'emrTemp/PP1001000007/' || v_paquete || '/entrada/';
        v_unl_consulta := 'SELECT id_registro, persona_id, direccion, ciudad_direccion, departamento_direccion, '
            || 'direccion_reconocer_1, direccion_reconocer_2, direccion_reconocer_3'
            || ' FROM tmp_be_emr';
        v_unl_sentencia := 'UNLOAD (' || QUOTE_LITERAL(v_unl_consulta) || ')'
            || ' TO ' || QUOTE_LITERAL(v_unl_destino)
            || ' IAM_ROLE ' || QUOTE_LITERAL(v_rol)
            || ' FORMAT AS PARQUET CLEANPATH';
        EXECUTE v_unl_sentencia;
    EXCEPTION
        WHEN OTHERS THEN
            v_error := SQLERRM;
            RAISE EXCEPTION 'sp_validacion_cargar_baseentrada: fallo UNLOAD de % : %', v_paquete, v_error;
    END;

    -- Capa 8: resumen de la ejecucion.
    RAISE INFO 'sp_validacion_cargar_baseentrada: ambiente % lineas % validas % inconsistentes % direcciones al EMR %',
        v_ambiente, v_filas_raw, v_filas_validas, v_filas_inc, v_filas_emr;
END;
$$ LANGUAGE plpgsql;
