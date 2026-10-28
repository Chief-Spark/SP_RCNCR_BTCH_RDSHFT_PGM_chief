-- ============================================================
-- 02_sp_exp_unload.sql
-- bdm_datos.exp_unload: UNICO punto del paquete que compone la ruta S3 y
-- ejecuta el UNLOAD. Los 18 SP de explotacion lo llaman; la logica de S3 no
-- se repite 18 veces.
-- (repo pgm / sp_rcncr_btch_rdshft_pgm_chief)
-- Prerrequisito: _strct desplegado (bdm_datos.exp_config, exp_control).
-- Objeto permanente en bdm_datos. Idempotente (CREATE OR REPLACE).
-- Codificacion: UTF-8 sin BOM, ASCII sin acentos. Nunca GRANT ... TO PUBLIC.
-- ------------------------------------------------------------
-- EL CONTRATO CON EL FRAMEWORK BATCH, que es el motivo de este fichero:
-- el Framework NO hace UNLOAD, no hace SELECT y no lee tablas: solo emite
-- CALL. El fichero lo escribe el SP, y el Glue lo busca EXACTAMENTE en
--   s3://<bucket_salida>/<prefijo_salida>
--      <nemotecnico><solicitud>-<facturacion>-<fecha>_<sufijo>/
--      <nemotecnico><solicitud>.<sufijo sin puntos>
-- Si la carpeta no existe o esta vacia, el Glue registra
-- "No files found in folder" y el fichero nunca llega a destino.
--
-- PARALLEL ON a proposito: produce nombres <slice4>_part_<nn>, los unicos que
-- el Glue sabe ordenar (su regex es (\d{4})_part_(\d+)). Con PARALLEL OFF el
-- nombre no casa y el orden de concatenacion queda indefinido.
-- FORMAT AS CSV y no ADDQUOTES: entrecomilla y duplica comillas segun
-- RFC 4180, que es lo que necesitan direcciones y nombres con el delimitador
-- o una comilla dentro. Con CSV el NULL sale como campo vacio, que es lo que
-- muestran las plantillas en las columnas sin poblar.
-- HEADER obliga a cabeceras: true en el YAML del proceso. Si no coinciden, se
-- duplican cabeceras a mitad de fichero o se pierde la primera fila de datos.
-- NONATOMIC: el UNLOAD no admite transaccion implicita.
--
-- Rollback: DROP PROCEDURE nombre(<firma exacta>) SIN IF EXISTS; el INOUT
-- BIGINT se escribe BIGINT.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS bdm_datos;

CREATE OR REPLACE PROCEDURE bdm_datos.exp_unload(
    p_corrida_id  BIGINT,    -- corrida abierta por exp_control_abrir
    p_select      VARCHAR,   -- consulta que alimenta el UNLOAD
    p_sufijo      VARCHAR,   -- p. ej. PP500001.CONDATOS
    p_solicitud   VARCHAR,   -- in_solicitud
    p_nemotecnico VARCHAR,   -- in_nemotecnico (client_id)
    p_facturacion VARCHAR,   -- in_id_facturacion (billing_id)
    p_fecha       VARCHAR,   -- in_fecha_ejecucion (year_month)
    p_filas       INOUT BIGINT  -- SALIDA: filas entregadas al UNLOAD
)
NONATOMIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_bucket      VARCHAR(200);
    v_prefijo     VARCHAR(200);
    v_iam         VARCHAR(500);
    v_delim       VARCHAR(10);
    v_maxfile     VARCHAR(20);
    v_maxfile_int INTEGER;
    v_faltante    VARCHAR(40);
    v_carpeta     VARCHAR(500);
    v_ruta        VARCHAR(1000);
    v_delim_lit   VARCHAR(20);
    v_sql         VARCHAR(65535);
BEGIN
    -- Un solo barrido de exp_config. El ROW_NUMBER da precedencia a la fila
    -- del ambiente concreto sobre la fila 'TODOS'.
    WITH cfg AS (
        SELECT c.parametro,
               c.valor,
               ROW_NUMBER() OVER (
                   PARTITION BY c.parametro
                   ORDER BY CASE WHEN c.ambiente = 'TODOS' THEN 1 ELSE 0 END
               ) AS rn
          FROM bdm_datos.exp_config c
         WHERE c.ambiente IN (current_database(), 'TODOS')
    )
    SELECT MAX(CASE WHEN parametro = 'bucket_salida'  THEN valor END),
           MAX(CASE WHEN parametro = 'prefijo_salida' THEN valor END),
           MAX(CASE WHEN parametro = 'iam_role'       THEN valor END),
           MAX(CASE WHEN parametro = 'delimitador'    THEN valor END),
           MAX(CASE WHEN parametro = 'maxfilesize_mb' THEN valor END)
      INTO v_bucket, v_prefijo, v_iam, v_delim, v_maxfile
      FROM cfg
     WHERE rn = 1;

    -- Sin estos cinco no hay fichero. Se nombra el que falta, en una variable:
    -- RAISE en Redshift solo admite variables, no expresiones.
    v_faltante := NULL;
    IF NULLIF(TRIM(COALESCE(v_bucket, '')), '') IS NULL THEN
        v_faltante := 'bucket_salida';
    ELSIF NULLIF(TRIM(COALESCE(v_prefijo, '')), '') IS NULL THEN
        v_faltante := 'prefijo_salida';
    ELSIF NULLIF(TRIM(COALESCE(v_iam, '')), '') IS NULL THEN
        v_faltante := 'iam_role';
    ELSIF NULLIF(TRIM(COALESCE(v_delim, '')), '') IS NULL THEN
        v_faltante := 'delimitador';
    ELSIF NULLIF(TRIM(COALESCE(v_maxfile, '')), '') IS NULL THEN
        v_faltante := 'maxfilesize_mb';
    END IF;
    IF v_faltante IS NOT NULL THEN
        RAISE EXCEPTION 'exp_unload: parametro de configuracion ausente en bdm_datos.exp_config: %', v_faltante;
    END IF;

    -- Validar antes de castear: Redshift no ofrece TRY_CAST y un CAST
    -- invalido aborta la sentencia.
    IF REGEXP_COUNT(v_maxfile, '^[0-9]+$') = 0 THEN
        RAISE EXCEPTION 'exp_unload: maxfilesize_mb no es entero: %', v_maxfile;
    END IF;
    v_maxfile_int := v_maxfile::INTEGER;

    -- Carpeta y prefijo de fichero, exactamente como los calcula el Builder.
    v_carpeta := p_nemotecnico || p_solicitud || '-' || p_facturacion
              || '-' || p_fecha || '_' || p_sufijo;
    v_ruta := 's3://' || v_bucket || '/' || v_prefijo || v_carpeta || '/'
           || p_nemotecnico || p_solicitud || '.' || REPLACE(p_sufijo, '.', '');

    -- Conteo antes del UNLOAD: es la evidencia que queda en exp_control.
    EXECUTE 'SELECT COUNT(*) FROM (' || p_select || ') t' INTO p_filas;

    -- Las comillas simples embebidas se duplican para poder meter la consulta
    -- dentro del string del UNLOAD.
    v_delim_lit := REPLACE(v_delim, '''', '''''');
    v_sql := 'UNLOAD (''' || REPLACE(p_select, '''', '''''') || ''')'
          || ' TO ''' || v_ruta || ''''
          || ' IAM_ROLE ''' || v_iam || ''''
          || ' FORMAT AS CSV'
          || ' DELIMITER AS ''' || v_delim_lit || ''''
          || ' HEADER'
          || ' PARALLEL ON'
          || ' ALLOWOVERWRITE'
          || ' MAXFILESIZE ' || v_maxfile_int::VARCHAR || ' MB';

    EXECUTE v_sql;

    UPDATE bdm_datos.exp_control
       SET ruta_s3 = v_ruta
     WHERE corrida_id = p_corrida_id;

    RAISE INFO 'exp_unload: % filas a %', p_filas, v_ruta;
END;
$$;
