-- ============================================================
-- 01_sp_exp_control_abrir_cerrar.sql
-- Control de corrida de la Explotacion Reconocer:
--   bdm_datos.exp_control_abrir  -> abre la fila 'en proceso'
--   bdm_datos.exp_control_cerrar -> la cierra (completado|fallido)
-- (repo pgm / sp_rcncr_btch_rdshft_pgm_chief)
-- Prerrequisito: _strct desplegado (bdm_datos.exp_control).
-- Objetos permanentes en bdm_datos. Idempotente (CREATE OR REPLACE).
-- Codificacion: UTF-8 sin BOM, ASCII sin acentos. Nunca GRANT ... TO PUBLIC.
-- ------------------------------------------------------------
-- NONATOMIC en toda la cadena de CALL; mezclar modos rompe con
--   "P0001: created in one transaction mode cannot be invoked from another".
-- Rollback: DROP PROCEDURE nombre(<firma exacta>) SIN IF EXISTS. El parametro
-- INOUT BIGINT se escribe BIGINT en el DROP.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS bdm_datos;

CREATE OR REPLACE PROCEDURE bdm_datos.exp_control_abrir(
    p_producto   VARCHAR,       -- codigo de proceso (PP500001 ... PP500007)
    p_hoja       VARCHAR,       -- CONDATOS | SINDATOS | INCONSIS | CARGA
    p_solicitud  VARCHAR,       -- in_solicitud
    p_lote       VARCHAR,       -- in_id_facturacion normalizado
    p_fecha      VARCHAR,       -- in_fecha_ejecucion normalizado (YYMM)
    p_corrida_id INOUT BIGINT   -- SALIDA: corrida_id generado por IDENTITY
)
NONATOMIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_inicio TIMESTAMP;
BEGIN
    -- Identifica la fila recien abierta: Redshift no expone lastval() util.
    v_inicio := GETDATE();

    INSERT INTO bdm_datos.exp_control (
        producto, hoja, solicitud, lote, fecha_proceso,
        estado, fecha_hora_inicio, usuario_bd
    )
    VALUES (
        p_producto, p_hoja, p_solicitud, p_lote, p_fecha,
        'en proceso', v_inicio, CURRENT_USER
    );

    SELECT MAX(corrida_id)
      INTO p_corrida_id
      FROM bdm_datos.exp_control
     WHERE estado            = 'en proceso'
       AND producto          = p_producto
       AND hoja              = p_hoja
       AND solicitud         = p_solicitud
       AND fecha_hora_inicio = v_inicio;
END;
$$;

CREATE OR REPLACE PROCEDURE bdm_datos.exp_control_cerrar(
    p_corrida_id BIGINT,    -- corrida a cerrar
    p_estado     VARCHAR,   -- 'completado' | 'fallido'
    p_filas      BIGINT     -- filas entregadas al UNLOAD
)
NONATOMIC
LANGUAGE plpgsql
AS $$
BEGIN
    -- WHERE explicito obligatorio: un UPDATE de nivel superior sin WHERE
    -- hace fallar el despliegue con REDSHIFT:232.
    UPDATE bdm_datos.exp_control
       SET estado         = p_estado,
           filas          = p_filas,
           fecha_hora_fin = GETDATE()
     WHERE corrida_id = p_corrida_id;
END;
$$;
