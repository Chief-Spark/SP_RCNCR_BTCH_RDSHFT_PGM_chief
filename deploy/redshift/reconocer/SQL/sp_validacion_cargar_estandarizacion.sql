-- Procedure bdm_tempo.sp_validacion_cargar_estandarizacion: load of the EMR Serverless output of Validacion (PP1001000007).
-- Reads the Parquet written by estandarizar_direcciones.py in
--   <result-repository>/emrTemp/PP1001000007/<paquete>/salida/
-- and creates bdm_tempo.<PP>_<solicitud>_dir_std, one row per (id_registro, persona_id), used by
-- bdm_tempo.sp_validacion_con_datos for the "% Coincidencia direccion" and "Posicion de direccion en Reconocer" columns.
-- Must run after the EMR step (nivel 3) and before bdm_tempo.sp_validacion_con_datos.
CREATE OR REPLACE PROCEDURE bdm_tempo.sp_validacion_cargar_estandarizacion(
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
    v_bucket_resultado VARCHAR(512);
    v_rol VARCHAR(512);
    v_origen VARCHAR(2048);
    v_tabla_std VARCHAR(256);
    v_filas INTEGER;
    v_error VARCHAR(2048);
BEGIN
    -- Capa 1: validacion de entrada, antes de todo DML.
    IF in_fecha_ejecucion IS NULL OR in_fecha_ejecucion = '' THEN
        RAISE EXCEPTION 'sp_validacion_cargar_estandarizacion: falta in_fecha_ejecucion';
    END IF;
    v_paquete := in_nemotecnico || in_solicitud || '-' || in_id_facturacion || '-' || in_fecha_ejecucion;
    IF v_paquete IS NULL OR v_paquete !~ '^[A-Za-z0-9._-]+$' THEN
        RAISE EXCEPTION 'sp_validacion_cargar_estandarizacion: parametros invalidos para el nombre del paquete: %', v_paquete;
    END IF;
    v_codigo_proceso := SUBSTRING(in_path_archivo, 1, 6);
    IF v_codigo_proceso IS NULL OR v_codigo_proceso !~ '^[A-Za-z0-9]{6}$'
       OR in_solicitud IS NULL OR in_solicitud !~ '^[A-Za-z0-9]+$' THEN
        RAISE EXCEPTION 'sp_validacion_cargar_estandarizacion: no se puede construir el nombre de tabla (in_path_archivo=%, in_solicitud=%)', in_path_archivo, in_solicitud;
    END IF;

    -- Ambiente actual: bucket de resultados y rol de COPY (misma tabla de parametros que los demas SP).
    EXECUTE 'SELECT UPPER(TRIM(valor_parametro)) FROM bdm_datos.parametros_proceso WHERE parametro = ''AMBIENTE'''
    INTO v_ambiente;
    IF v_ambiente = 'DESARROLLO' THEN
        v_bucket_resultado := 's3://dev-651706752126-fwdynbtch-dynamic-batch-result-repository/';
        v_rol := 'arn:aws:iam::651706752126:role/BURoleFor-dev-651706752126-procs-espec-batch';
    ELSIF v_ambiente = 'QA' THEN
        v_bucket_resultado := 's3://qa-124355679563-fwdynbtch-dynamic-batch-result-repository/';
        v_rol := 'arn:aws:iam::124355679563:role/BURoleFor-qa-124355679563-procs-espec-batch';
    ELSIF v_ambiente = 'DEMO' THEN
        v_bucket_resultado := 's3://stg-311141534073-fwdynbtch-dynamic-batch-result-repository/';
        v_rol := 'arn:aws:iam::311141534073:role/BURoleFor-stg-311141534073-procs-espec-batch';
    ELSIF v_ambiente = 'PRODUCCION' THEN
        v_bucket_resultado := 's3://prd-324037294240-fwdynbtch-dynamic-batch-result-repository/';
        v_rol := 'arn:aws:iam::324037294240:role/BURoleFor-pro-324037294240-procs-espec-batch';
    ELSE
        RAISE EXCEPTION 'sp_validacion_cargar_estandarizacion: ambiente no reconocido: %', v_ambiente;
    END IF;

    -- Capa 2: tabla de la solicitud, recreada en cada corrida para que un reproceso no duplique filas.
    -- COPY de Parquet asigna por posicion: el orden de las columnas es el del select final del script del EMR.
    v_tabla_std := 'bdm_tempo.' || LOWER(v_codigo_proceso) || '_' || LOWER(in_solicitud) || '_dir_std';
    EXECUTE 'DROP TABLE IF EXISTS ' || v_tabla_std;
    EXECUTE 'CREATE TABLE ' || v_tabla_std || ' ('
        || 'id_registro BIGINT, '
        || 'persona_id BIGINT, '
        || 'contactstandardized VARCHAR(1000), '
        || 'contactstandardizedscore DOUBLE PRECISION, '
        || 'standardizedmunicipality VARCHAR(256), '
        || 'standardizeddepartment VARCHAR(256), '
        || 'standardizeddanecode VARCHAR(20), '
        || 'coincidencia_direccion DOUBLE PRECISION, '
        || 'posicion_direccion INTEGER)';

    -- Capa 3: COPY. El prefijo 'part-' deja fuera el _SUCCESS que escribe Spark (0 bytes, no es Parquet).
    v_origen := v_bucket_resultado || 'emrTemp/PP1001000007/' || v_paquete || '/salida/part-';
    BEGIN
        EXECUTE 'COPY ' || v_tabla_std || ' FROM ' || QUOTE_LITERAL(v_origen)
            || ' IAM_ROLE ' || QUOTE_LITERAL(v_rol)
            || ' FORMAT AS PARQUET';
    EXCEPTION
        WHEN OTHERS THEN
            v_error := SQLERRM;
            -- Sin direcciones para el EMR la salida puede no tener partes: la tabla queda vacia.
            IF v_error ILIKE '%prefix%does not exist%' OR v_error ILIKE '%no such key%' THEN
                RAISE INFO 'sp_validacion_cargar_estandarizacion: salida del EMR sin archivos en %', v_origen;
            ELSE
                RAISE EXCEPTION 'sp_validacion_cargar_estandarizacion: fallo COPY de % : %', v_origen, v_error;
            END IF;
    END;

    -- Capa 4: resumen de la ejecucion.
    EXECUTE 'SELECT COUNT(*) FROM ' || v_tabla_std INTO v_filas;
    RAISE INFO 'sp_validacion_cargar_estandarizacion: ambiente % tabla % filas %', v_ambiente, v_tabla_std, v_filas;
END;
$$ LANGUAGE plpgsql;
