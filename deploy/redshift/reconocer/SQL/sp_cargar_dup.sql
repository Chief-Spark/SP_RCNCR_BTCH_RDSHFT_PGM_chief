-- Procedure bdm_datos.sp_cargar_dup: carga el .dup que deja PESVNO junto al .val y al .inc.
-- El .dup trae TODAS las copias de cada documento repetido en el .prn (PESVNO no deja ninguna en el
-- .val ni en el .inc). Formato posicional igual al .val: tipo(1) + numero(11) + nombre(45) + resto.
-- Destino: bdm_tempo.<primeros 6 caracteres de in_path_archivo>_<in_solicitud>_DUP, el mismo patron
-- de bdm_datos.sp_cargar_validos / sp_cargar_inc. La leen los 7 SP de estadisticas (DOC_REPETIDOS).
-- El .dup es OPCIONAL: si el archivo no existe en S3 la tabla queda creada y vacia, y el paso no falla.
-- Firma de 6 VARCHAR posicionales (la arma el Framework). NONATOMIC como toda la cadena.
-- Idempotente (CREATE OR REPLACE; la tabla se borra y se recrea en cada corrida). ASCII sin acentos.
CREATE OR REPLACE PROCEDURE bdm_datos.sp_cargar_dup(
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
    v_ambiente VARCHAR(25);
    v_bucket_fuentes VARCHAR(512);
    v_rol VARCHAR(512);
    v_archivo VARCHAR(1024);
    v_tabla_raw VARCHAR(256);
    v_tabla_dup VARCHAR(256);
    v_sentencia VARCHAR(65535);
    v_error VARCHAR(2048);
    v_filas BIGINT;
BEGIN
    v_codigo_proceso := SUBSTRING(in_path_archivo, 1, 6);
    IF v_codigo_proceso IS NULL OR v_codigo_proceso !~ '^[A-Za-z0-9]{6}$'
       OR in_solicitud IS NULL OR in_solicitud !~ '^[A-Za-z0-9]+$' THEN
        RAISE EXCEPTION 'sp_cargar_dup: parametros invalidos (in_path_archivo=%, in_solicitud=%)', in_path_archivo, in_solicitud;
    END IF;

    EXECUTE 'SELECT UPPER(TRIM(valor_parametro)) FROM bdm_datos.parametros_proceso WHERE parametro = ''AMBIENTE'''
    INTO v_ambiente;
    IF v_ambiente = 'DESARROLLO' THEN
        v_bucket_fuentes := 's3://dev-651706752126-fwdynbtch-dynamic-batch-source-repository/';
        v_rol := 'arn:aws:iam::651706752126:role/BURoleFor-dev-651706752126-procs-espec-batch';
    ELSIF v_ambiente = 'QA' THEN
        v_bucket_fuentes := 's3://qa-124355679563-fwdynbtch-dynamic-batch-source-repository/';
        v_rol := 'arn:aws:iam::124355679563:role/BURoleFor-qa-124355679563-procs-espec-batch';
    ELSIF v_ambiente = 'DEMO' THEN
        v_bucket_fuentes := 's3://stg-311141534073-fwdynbtch-dynamic-batch-source-repository/';
        v_rol := 'arn:aws:iam::311141534073:role/BURoleFor-stg-311141534073-procs-espec-batch';
    ELSIF v_ambiente = 'PRODUCCION' THEN
        v_bucket_fuentes := 's3://prd-324037294240-fwdynbtch-dynamic-batch-source-repository/';
        v_rol := 'arn:aws:iam::324037294240:role/BURoleFor-pro-324037294240-procs-espec-batch';
    ELSE
        RAISE EXCEPTION 'sp_cargar_dup: ambiente no reconocido: %', v_ambiente;
    END IF;

    -- Misma ruta que arma sp_cargar_inc, con extension .dup.
    v_archivo := v_bucket_fuentes || in_path_archivo || '/' || in_nemotecnico || in_solicitud || '-'
        || in_id_facturacion || '-' || in_fecha_ejecucion || '.dup';
    v_tabla_raw := 'bdm_tempo.' || v_codigo_proceso || '_' || in_solicitud || '_TRABAJO_RAW_DUP';
    v_tabla_dup := 'bdm_tempo.' || v_codigo_proceso || '_' || in_solicitud || '_DUP';

    EXECUTE 'DROP TABLE IF EXISTS ' || v_tabla_raw;
    EXECUTE 'DROP TABLE IF EXISTS ' || v_tabla_dup;
    EXECUTE 'CREATE TABLE ' || v_tabla_raw || ' (linea VARCHAR(4000))';

    -- El .dup puede no existir (paquete sin repetidos o que no paso por PESVNO): el COPY falla con
    -- "prefix does not exist" y se sigue con la tabla vacia. Delimitador TAB: el archivo es posicional
    -- y un '|' en un nombre partiria la linea con el delimitador por defecto. LATIN1 -> ACCEPTINVCHARS.
    BEGIN
        v_sentencia := 'COPY ' || v_tabla_raw || ' FROM ' || QUOTE_LITERAL(v_archivo)
            || ' IAM_ROLE ' || QUOTE_LITERAL(v_rol)
            || ' REGION ''us-east-1'' DELIMITER ''\t'' ACCEPTINVCHARS';
        EXECUTE v_sentencia;
    EXCEPTION
        WHEN OTHERS THEN
            v_error := SQLERRM;
            RAISE INFO 'sp_cargar_dup: sin .dup en % (%). Repetidos = 0.', v_archivo, v_error;
    END;

    v_sentencia := 'CREATE TABLE ' || v_tabla_dup || ' AS '
        || 'SELECT CAST(ROW_NUMBER() OVER (ORDER BY 1) AS BIGINT) AS cod_dw_idx, '
        || 'CAST(TRIM(SUBSTRING(linea, 1, 1)) AS VARCHAR(3)) AS tipo_id, '
        || 'CAST(LPAD(TRIM(SUBSTRING(linea, 2, 11)), 11, ''0'') AS VARCHAR(20)) AS numero_id, '
        || 'CAST(NULLIF(TRIM(SUBSTRING(linea, 13, 45)), '''') AS VARCHAR(200)) AS nombre '
        || 'FROM ' || v_tabla_raw || ' '
        || 'WHERE LENGTH(TRIM(COALESCE(linea, ''''))) > 0';
    EXECUTE v_sentencia;
    EXECUTE 'DROP TABLE IF EXISTS ' || v_tabla_raw;

    EXECUTE 'SELECT COUNT(*) FROM ' || v_tabla_dup INTO v_filas;
    RAISE INFO 'sp_cargar_dup: % lineas repetidas cargadas en %', v_filas, v_tabla_dup;
END;
$$ LANGUAGE plpgsql;
