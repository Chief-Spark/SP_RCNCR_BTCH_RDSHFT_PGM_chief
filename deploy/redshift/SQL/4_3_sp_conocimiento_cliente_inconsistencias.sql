-- ============================================================
-- 4_3_sp_conocimiento_cliente_inconsistencias.sql
-- Explotacion Reconocer / producto CONOCIMIENTO_CLIENTE, hoja "Inconsistencias".
-- 11 columnas, en el orden y con el origen que define Reconocer_Conocimiento del cliente.xlsx.
-- Entrada : bdm_datos.exp_solicitud_resuelta (estado INCONSISTENTE),
--           poblada por bdm_tempo.sp_exp_cargar_solicitud desde el .val.
-- Origen  : bdm_datos.mat_* (las 7 tablas dominio).
-- Salida  : UNLOAD CSV a mergeTemp/..._PP500004.INCONSIS/
-- (repo pgm / sp_rcncr_btch_rdshft_pgm_chief)
--
-- Objeto en bdm_tempo. Idempotente (CREATE OR REPLACE).
-- Codificacion: UTF-8 sin BOM, ASCII sin acentos. Nunca GRANT ... TO PUBLIC.
-- GENERADO por tools/gen_sps_explotacion.py -- no editar a mano: regenerar.
-- ------------------------------------------------------------
-- NONATOMIC en toda la cadena de CALL; mezclar modos de transaccion rompe con
--   "P0001: created in one transaction mode cannot be invoked from another".
-- Rollback: DROP PROCEDURE bdm_tempo.sp_conocimiento_cliente_inconsistencias(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) SIN IF EXISTS
--   (Redshift da "syntax error at or near EXISTS").
-- ============================================================

CREATE OR REPLACE PROCEDURE bdm_tempo.sp_conocimiento_cliente_inconsistencias(
    in_solicitud         VARCHAR,   -- 1. execution_id
    in_nit_suscriptor    VARCHAR,   -- 2. nit del suscriptor
    in_path_archivo      VARCHAR,   -- 3. folder_path del .val
    in_nemotecnico       VARCHAR,   -- 4. client_id
    in_id_facturacion    VARCHAR,   -- 5. billing_id (LOTE)
    in_fecha_ejecucion   VARCHAR    -- 6. year_month (FECHA)
)
NONATOMIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_corrida_id BIGINT;
    v_filas      BIGINT := 0;
    v_lote       VARCHAR(50);
    v_fecha      VARCHAR(20);
BEGIN
    v_lote  := bdm_datos.exp_resolver_param('LOTE',  in_id_facturacion);
    v_fecha := bdm_datos.exp_resolver_param('FECHA', in_fecha_ejecucion);

    CALL bdm_datos.exp_control_abrir('PP500004', 'INCONSIS',
         in_solicitud, v_lote, v_fecha, v_corrida_id);

    BEGIN
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_conocimiento_cliente_inconsistencias_doc;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_conocimiento_cliente_inconsistencias_out;

      -- 1) Documentos de la solicitud en esta hoja. Los tres estados son
      --    disjuntos, asi que las tres salidas particionan el .val.
      CREATE TABLE bdm_tempo.stg_exp_conocimiento_cliente_inconsistencias_doc
      DISTSTYLE EVEN
      AS
      SELECT r.solicitud,
             r.producto,
             r.tipo_id,
             r.numero_id,
             r.info_basica,
             r.nombre_solicitud,
             r.causal_codigo
      FROM bdm_datos.exp_solicitud_resuelta r
      WHERE r.solicitud = in_solicitud
        AND r.producto  = 'PP500004'
        AND r.estado    = 'INCONSISTENTE';

      -- 6) Salida final. Los nombres de columna de esta tabla son la fila de
      --    cabecera del CSV, en el mismo orden que el Excel.
      CREATE TABLE bdm_tempo.stg_exp_conocimiento_cliente_inconsistencias_out
      DISTSTYLE EVEN
      AS
      SELECT
             d.solicitud AS id_solicitud,
             d.producto AS id_plantilla,
             d.tipo_id AS tipo_id,
             d.numero_id AS numero_id,
             b.nombre_completo AS nombre_completo,
             COALESCE(b.razon_social, d.nombre_solicitud) AS nombre_entidad,
             b.fecha_expedicion AS fecha_expedicion,
             b.lugar_expedicion AS ciudad_expedicion,
             b.departamento_expedicion AS departamento_expedicion,
             cz.estado AS estado,
             cz.descripcion AS causal
      FROM bdm_tempo.stg_exp_conocimiento_cliente_inconsistencias_doc d
      LEFT JOIN bdm_datos.mat_info_basica b
        ON b.id = d.info_basica
      LEFT JOIN bdm_datos.exp_causal_inconsistencia cz
        ON cz.codigo = d.causal_codigo;

      -- 7) UNLOAD a la carpeta que el Glue del Framework Batch lee.
      CALL bdm_datos.exp_unload(
           v_corrida_id,
           'SELECT * FROM bdm_tempo.stg_exp_conocimiento_cliente_inconsistencias_out',
           'PP500004.INCONSIS',
           in_solicitud, in_nemotecnico, in_id_facturacion, in_fecha_ejecucion,
           v_filas);

      DROP TABLE IF EXISTS bdm_tempo.stg_exp_conocimiento_cliente_inconsistencias_doc;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_conocimiento_cliente_inconsistencias_out;

          CALL bdm_datos.exp_control_cerrar(v_corrida_id, 'completado', v_filas);

    EXCEPTION WHEN OTHERS THEN
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_conocimiento_cliente_inconsistencias_doc;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_conocimiento_cliente_inconsistencias_out;
      CALL bdm_datos.exp_control_cerrar(v_corrida_id, 'fallido', 0);
      RAISE;
    END;
END;
$$;
