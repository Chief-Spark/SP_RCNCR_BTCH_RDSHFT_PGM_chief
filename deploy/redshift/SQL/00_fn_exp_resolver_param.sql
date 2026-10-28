-- ============================================================
-- 00_fn_exp_resolver_param.sql
-- Normaliza los parametros del Framework Batch para la Explotacion:
--   MODO  <- in_nemotecnico     LOTE <- in_id_facturacion
--   FECHA <- in_fecha_ejecucion
-- (repo pgm / sp_rcncr_btch_rdshft_pgm_chief)
-- Cluster consumidor: Redshift Productor.
-- Objeto permanente en bdm_datos. Idempotente (CREATE OR REPLACE).
-- Codificacion: UTF-8 sin BOM, ASCII sin acentos. Nunca GRANT ... TO PUBLIC.
-- ------------------------------------------------------------
-- Es una UDF SQL, no plpgsql: las UDF SQL de Redshift NO admiten
-- SELECT ... FROM (error 0A000), por eso aqui solo hay un CASE sin FROM.
-- Rollback de FUNCIONES: DROP FUNCTION nombre(TIPOS) SIN IF EXISTS.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS bdm_datos;

CREATE OR REPLACE FUNCTION bdm_datos.exp_resolver_param(
    p_clave    VARCHAR,   -- 'MODO' | 'LOTE' | 'FECHA'
    p_valor_in VARCHAR    -- valor crudo del parametro Framework Batch
)
RETURNS VARCHAR
STABLE
AS $$
    SELECT CASE UPPER(TRIM($1))
        -- MODO: por defecto FULL; el dominio lo valida quien llama
        WHEN 'MODO' THEN
            CASE
                WHEN $2 IS NULL OR TRIM($2) = '' THEN 'FULL'
                ELSE UPPER(TRIM($2))
            END
        -- LOTE: tal cual (trim). Llega como billing_id del nombre del .val
        WHEN 'LOTE' THEN NULLIF(TRIM($2), '')
        -- FECHA: llega como YYMM del nombre del .val, NO como fecha ISO.
        -- Se devuelve en crudo: castearla a DATE aqui reventaria.
        WHEN 'FECHA' THEN
            CASE
                WHEN $2 IS NULL OR TRIM($2) = '' THEN TO_CHAR(CURRENT_DATE, 'YYYYMM')
                ELSE TRIM($2)
            END
    END
$$ LANGUAGE sql;
