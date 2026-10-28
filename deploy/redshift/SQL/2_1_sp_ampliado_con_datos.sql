-- ============================================================
-- 2_1_sp_ampliado_con_datos.sql
-- Explotacion Reconocer / producto AMPLIADO, hoja "Con datos ubicacion".
-- 198 columnas, en el orden y con el origen que define Reconocer_Ampliado.xlsx.
-- Entrada : bdm_datos.exp_solicitud_resuelta (estado CON_UBICACION),
--           poblada por bdm_tempo.sp_exp_cargar_solicitud desde el .val.
-- Origen  : bdm_datos.mat_* (las 7 tablas dominio).
-- Salida  : UNLOAD CSV a mergeTemp/..._PP500002.CONDATOS/
-- (repo pgm / sp_rcncr_btch_rdshft_pgm_chief)
--
-- Objeto en bdm_tempo. Idempotente (CREATE OR REPLACE).
-- Codificacion: UTF-8 sin BOM, ASCII sin acentos. Nunca GRANT ... TO PUBLIC.
-- GENERADO por tools/gen_sps_explotacion.py -- no editar a mano: regenerar.
-- ------------------------------------------------------------
-- NONATOMIC en toda la cadena de CALL; mezclar modos de transaccion rompe con
--   "P0001: created in one transaction mode cannot be invoked from another".
-- Rollback: DROP PROCEDURE bdm_tempo.sp_ampliado_con_datos(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) SIN IF EXISTS
--   (Redshift da "syntax error at or near EXISTS").
-- ============================================================

CREATE OR REPLACE PROCEDURE bdm_tempo.sp_ampliado_con_datos(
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

    CALL bdm_datos.exp_control_abrir('PP500002', 'CONDATOS',
         in_solicitud, v_lote, v_fecha, v_corrida_id);

    BEGIN
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_doc;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_ubi;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_piv;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_out;

      -- 1) Documentos de la solicitud en esta hoja. Los tres estados son
      --    disjuntos, asi que las tres salidas particionan el .val.
      CREATE TABLE bdm_tempo.stg_exp_ampliado_con_datos_doc
      DISTSTYLE KEY DISTKEY(info_basica)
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
        AND r.producto  = 'PP500002'
        AND r.estado    = 'CON_UBICACION';

      -- 2) Ubicaciones de esos documentos, rankeadas dentro de cada canal.
      --    El orden es UBICA.ORDEN, que es el que escribe el Ordenamiento.
      --    NULLS LAST explicito: en Redshift el defecto de DESC es NULLS FIRST.
      CREATE TABLE bdm_tempo.stg_exp_ampliado_con_datos_ubi
      DISTSTYLE KEY DISTKEY(info_basica)
      SORTKEY(info_basica, clase)
      AS
      SELECT u.info_basica,
             u.clase,
             ROW_NUMBER() OVER (PARTITION BY u.info_basica, u.clase
                                ORDER BY u.orden NULLS LAST, u.id) AS rn,
             u.ciudad,
             u.codigo_dane,
             u.dato,
             u.departamento,
             u.estrato,
             u.tipo,
             u.zona,
             ag.ubicacion_numentidades,
             ag.ubicacion_ultreporte
      FROM bdm_tempo.stg_exp_ampliado_con_datos_doc d
      JOIN bdm_datos.mat_info_ubicacion u
        ON u.info_basica = d.info_basica
      LEFT JOIN bdm_datos.mat_ubicacion_agregada ag
        ON  ag.info_basica     = u.info_basica
        AND ag.ubicacion_dato  = u.dato
        AND ag.ubicacion_clase = u.clase;

      -- 3) Pivote a una fila por documento.
      --    Obligado MAX(CASE ...): una subconsulta escalar correlacionada en la
      --    lista del SELECT la rechaza Redshift EN EJECUCION con
      --    "XX000: This type of correlated subquery pattern is not supported".
      CREATE TABLE bdm_tempo.stg_exp_ampliado_con_datos_piv
      DISTSTYLE KEY DISTKEY(info_basica)
      AS
      SELECT u.info_basica,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.ciudad END) AS ciudad_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.departamento END) AS departamento_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.dato END) AS numero_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.tipo END) AS tipo_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.ciudad END) AS ciudad_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.departamento END) AS departamento_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.dato END) AS numero_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.tipo END) AS tipo_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.ciudad END) AS ciudad_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.departamento END) AS departamento_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.dato END) AS numero_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.tipo END) AS tipo_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 4 THEN u.ciudad END) AS ciudad_telefono_4,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 4 THEN u.departamento END) AS departamento_telefono_4,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 4 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_4,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 4 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_4,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 4 THEN u.dato END) AS numero_telefono_4,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 4 THEN u.tipo END) AS tipo_telefono_4,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 4 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_4,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 4 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_4,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 5 THEN u.ciudad END) AS ciudad_telefono_5,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 5 THEN u.departamento END) AS departamento_telefono_5,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 5 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_5,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 5 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_5,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 5 THEN u.dato END) AS numero_telefono_5,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 5 THEN u.tipo END) AS tipo_telefono_5,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 5 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_5,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 5 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_5,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 6 THEN u.ciudad END) AS ciudad_telefono_6,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 6 THEN u.departamento END) AS departamento_telefono_6,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 6 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_6,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 6 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_6,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 6 THEN u.dato END) AS numero_telefono_6,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 6 THEN u.tipo END) AS tipo_telefono_6,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 6 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_6,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 6 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_6,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 7 THEN u.ciudad END) AS ciudad_telefono_7,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 7 THEN u.departamento END) AS departamento_telefono_7,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 7 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_7,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 7 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_7,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 7 THEN u.dato END) AS numero_telefono_7,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 7 THEN u.tipo END) AS tipo_telefono_7,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 7 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_7,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 7 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_7,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 8 THEN u.ciudad END) AS ciudad_telefono_8,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 8 THEN u.departamento END) AS departamento_telefono_8,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 8 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_8,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 8 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_8,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 8 THEN u.dato END) AS numero_telefono_8,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 8 THEN u.tipo END) AS tipo_telefono_8,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 8 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_8,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 8 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_8,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 9 THEN u.ciudad END) AS ciudad_telefono_9,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 9 THEN u.departamento END) AS departamento_telefono_9,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 9 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_9,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 9 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_9,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 9 THEN u.dato END) AS numero_telefono_9,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 9 THEN u.tipo END) AS tipo_telefono_9,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 9 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_9,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 9 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_9,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 10 THEN u.ciudad END) AS ciudad_telefono10,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 10 THEN u.departamento END) AS departamento_telefono10,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 10 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono10,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 10 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono10,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 10 THEN u.dato END) AS numero_telefono10,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 10 THEN u.tipo END) AS tipo_telefono10,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 10 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono10,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 10 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono10,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.ciudad END) AS ciudad_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.departamento END) AS departamento_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.dato END) AS direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.tipo END) AS tipo_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.zona END) AS zona_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.estrato END) AS estrato_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.ciudad END) AS ciudad_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.departamento END) AS departamento_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.dato END) AS direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.tipo END) AS tipo_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.zona END) AS zona_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.estrato END) AS estrato_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.ciudad END) AS ciudad_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.departamento END) AS departamento_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.dato END) AS direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.tipo END) AS tipo_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.zona END) AS zona_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.estrato END) AS estrato_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 4 THEN u.ciudad END) AS ciudad_direccion_4,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 4 THEN u.departamento END) AS departamento_direccion_4,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 4 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_4,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 4 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_4,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 4 THEN u.dato END) AS direccion_4,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 4 THEN u.tipo END) AS tipo_direccion_4,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 4 THEN u.zona END) AS zona_4,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 4 THEN u.estrato END) AS estrato_direccion_4,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 4 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_4,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 4 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_4,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 5 THEN u.ciudad END) AS ciudad_direccion_5,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 5 THEN u.departamento END) AS departamento_direccion_5,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 5 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_5,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 5 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_5,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 5 THEN u.dato END) AS direccion_5,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 5 THEN u.tipo END) AS tipo_direccion_5,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 5 THEN u.zona END) AS zona_5,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 5 THEN u.estrato END) AS estrato_direccion_5,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 5 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_5,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 5 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_5,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 6 THEN u.ciudad END) AS ciudad_direccion_6,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 6 THEN u.departamento END) AS departamento_direccion_6,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 6 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_6,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 6 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_6,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 6 THEN u.dato END) AS direccion_6,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 6 THEN u.tipo END) AS tipo_direccion_6,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 6 THEN u.zona END) AS zona_6,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 6 THEN u.estrato END) AS estrato_direccion_6,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 6 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_6,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 6 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_6,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 7 THEN u.ciudad END) AS ciudad_direccion_7,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 7 THEN u.departamento END) AS departamento_direccion_7,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 7 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_7,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 7 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_7,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 7 THEN u.dato END) AS direccion_7,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 7 THEN u.tipo END) AS tipo_direccion_7,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 7 THEN u.zona END) AS zona_7,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 7 THEN u.estrato END) AS estrato_direccion_7,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 7 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_7,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 7 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_7,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 8 THEN u.ciudad END) AS ciudad_direccion_8,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 8 THEN u.departamento END) AS departamento_direccion_8,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 8 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_8,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 8 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_8,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 8 THEN u.dato END) AS direccion_8,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 8 THEN u.tipo END) AS tipo_direccion_8,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 8 THEN u.zona END) AS zona_8,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 8 THEN u.estrato END) AS estrato_direccion_8,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 8 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_8,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 8 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_8,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 9 THEN u.ciudad END) AS ciudad_direccion_9,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 9 THEN u.departamento END) AS departamento_direccion_9,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 9 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_9,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 9 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_9,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 9 THEN u.dato END) AS direccion_9,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 9 THEN u.tipo END) AS tipo_direccion_9,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 9 THEN u.zona END) AS zona_9,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 9 THEN u.estrato END) AS estrato_direccion_9,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 9 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_9,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 9 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_9,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 10 THEN u.ciudad END) AS ciudad_direccion10,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 10 THEN u.departamento END) AS departamento_direccion10,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 10 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion10,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 10 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion10,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 10 THEN u.dato END) AS direccion_10,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 10 THEN u.tipo END) AS tipo_direccion10,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 10 THEN u.zona END) AS zona_10,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 10 THEN u.estrato END) AS estrato_direccion10,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 10 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion10,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 10 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion10,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 1 THEN u.dato END) AS correo_1,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 1 THEN u.ubicacion_numentidades END) AS correo_1_numero,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 2 THEN u.dato END) AS correo_2,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 2 THEN u.ubicacion_numentidades END) AS correo_2_numero
      FROM bdm_tempo.stg_exp_ampliado_con_datos_ubi u
      GROUP BY u.info_basica;

      -- 6) Salida final. Los nombres de columna de esta tabla son la fila de
      --    cabecera del CSV, en el mismo orden que el Excel.
      CREATE TABLE bdm_tempo.stg_exp_ampliado_con_datos_out
      DISTSTYLE EVEN
      AS
      SELECT
             d.tipo_id AS tipo_id,
             d.numero_id AS numero_id,
             b.primer_apellido AS primer_apellido,
             b.segundo_apellido AS segundo_apellido,
             b.primer_nombre AS primer_nombre,
             b.segundo_nombre AS segundo_nombre,
             b.nombre_completo AS nombre_completo,
             b.fecha_expedicion AS fecha_expedicion,
             b.lugar_expedicion AS ciudad_expedicion,
             b.departamento_expedicion AS departamento_expedicion,
             b.genero AS genero,
             b.rango_edad AS rango_edad,
             b.ciiu AS ciiu,
             b.actividad_economica AS actividad_economica,
             p.ciudad_telefono_1 AS ciudad_telefono_1,
             p.departamento_telefono_1 AS departamento_telefono_1,
             p.codigo_dane_ciudad_telefono_1 AS codigo_dane_ciudad_telefono_1,
             p.codigo_dane_departamento_telefono_1 AS codigo_dane_departamento_telefono_1,
             p.numero_telefono_1 AS numero_telefono_1,
             p.tipo_telefono_1 AS tipo_telefono_1,
             p.fecha_ultima_actualizacion_telefono_1 AS fecha_ultima_actualizacion_telefono_1,
             p.numero_de_entidades_reporta_telefono_1 AS numero_de_entidades_reporta_telefono_1,
             p.ciudad_telefono_2 AS ciudad_telefono_2,
             p.departamento_telefono_2 AS departamento_telefono_2,
             p.codigo_dane_ciudad_telefono_2 AS codigo_dane_ciudad_telefono_2,
             p.codigo_dane_departamento_telefono_2 AS codigo_dane_departamento_telefono_2,
             p.numero_telefono_2 AS numero_telefono_2,
             p.tipo_telefono_2 AS tipo_telefono_2,
             p.fecha_ultima_actualizacion_telefono_2 AS fecha_ultima_actualizacion_telefono_2,
             p.numero_de_entidades_reporta_telefono_2 AS numero_de_entidades_reporta_telefono_2,
             p.ciudad_telefono_3 AS ciudad_telefono_3,
             p.departamento_telefono_3 AS departamento_telefono_3,
             p.codigo_dane_ciudad_telefono_3 AS codigo_dane_ciudad_telefono_3,
             p.codigo_dane_departamento_telefono_3 AS codigo_dane_departamento_telefono_3,
             p.numero_telefono_3 AS numero_telefono_3,
             p.tipo_telefono_3 AS tipo_telefono_3,
             p.fecha_ultima_actualizacion_telefono_3 AS fecha_ultima_actualizacion_telefono_3,
             p.numero_de_entidades_reporta_telefono_3 AS numero_de_entidades_reporta_telefono_3,
             p.ciudad_telefono_4 AS ciudad_telefono_4,
             p.departamento_telefono_4 AS departamento_telefono_4,
             p.codigo_dane_ciudad_telefono_4 AS codigo_dane_ciudad_telefono_4,
             p.codigo_dane_departamento_telefono_4 AS codigo_dane_departamento_telefono_4,
             p.numero_telefono_4 AS numero_telefono_4,
             p.tipo_telefono_4 AS tipo_telefono_4,
             p.fecha_ultima_actualizacion_telefono_4 AS fecha_ultima_actualizacion_telefono_4,
             p.numero_de_entidades_reporta_telefono_4 AS numero_de_entidades_reporta_telefono_4,
             p.ciudad_telefono_5 AS ciudad_telefono_5,
             p.departamento_telefono_5 AS departamento_telefono_5,
             p.codigo_dane_ciudad_telefono_5 AS codigo_dane_ciudad_telefono_5,
             p.codigo_dane_departamento_telefono_5 AS codigo_dane_departamento_telefono_5,
             p.numero_telefono_5 AS numero_telefono_5,
             p.tipo_telefono_5 AS tipo_telefono_5,
             p.fecha_ultima_actualizacion_telefono_5 AS fecha_ultima_actualizacion_telefono_5,
             p.numero_de_entidades_reporta_telefono_5 AS numero_de_entidades_reporta_telefono_5,
             p.ciudad_telefono_6 AS ciudad_telefono_6,
             p.departamento_telefono_6 AS departamento_telefono_6,
             p.codigo_dane_ciudad_telefono_6 AS codigo_dane_ciudad_telefono_6,
             p.codigo_dane_departamento_telefono_6 AS codigo_dane_departamento_telefono_6,
             p.numero_telefono_6 AS numero_telefono_6,
             p.tipo_telefono_6 AS tipo_telefono_6,
             p.fecha_ultima_actualizacion_telefono_6 AS fecha_ultima_actualizacion_telefono_6,
             p.numero_de_entidades_reporta_telefono_6 AS numero_de_entidades_reporta_telefono_6,
             p.ciudad_telefono_7 AS ciudad_telefono_7,
             p.departamento_telefono_7 AS departamento_telefono_7,
             p.codigo_dane_ciudad_telefono_7 AS codigo_dane_ciudad_telefono_7,
             p.codigo_dane_departamento_telefono_7 AS codigo_dane_departamento_telefono_7,
             p.numero_telefono_7 AS numero_telefono_7,
             p.tipo_telefono_7 AS tipo_telefono_7,
             p.fecha_ultima_actualizacion_telefono_7 AS fecha_ultima_actualizacion_telefono_7,
             p.numero_de_entidades_reporta_telefono_7 AS numero_de_entidades_reporta_telefono_7,
             p.ciudad_telefono_8 AS ciudad_telefono_8,
             p.departamento_telefono_8 AS departamento_telefono_8,
             p.codigo_dane_ciudad_telefono_8 AS codigo_dane_ciudad_telefono_8,
             p.codigo_dane_departamento_telefono_8 AS codigo_dane_departamento_telefono_8,
             p.numero_telefono_8 AS numero_telefono_8,
             p.tipo_telefono_8 AS tipo_telefono_8,
             p.fecha_ultima_actualizacion_telefono_8 AS fecha_ultima_actualizacion_telefono_8,
             p.numero_de_entidades_reporta_telefono_8 AS numero_de_entidades_reporta_telefono_8,
             p.ciudad_telefono_9 AS ciudad_telefono_9,
             p.departamento_telefono_9 AS departamento_telefono_9,
             p.codigo_dane_ciudad_telefono_9 AS codigo_dane_ciudad_telefono_9,
             p.codigo_dane_departamento_telefono_9 AS codigo_dane_departamento_telefono_9,
             p.numero_telefono_9 AS numero_telefono_9,
             p.tipo_telefono_9 AS tipo_telefono_9,
             p.fecha_ultima_actualizacion_telefono_9 AS fecha_ultima_actualizacion_telefono_9,
             p.numero_de_entidades_reporta_telefono_9 AS numero_de_entidades_reporta_telefono_9,
             p.ciudad_telefono10 AS ciudad_telefono10,
             p.departamento_telefono10 AS departamento_telefono10,
             p.codigo_dane_ciudad_telefono10 AS codigo_dane_ciudad_telefono10,
             p.codigo_dane_departamento_telefono10 AS codigo_dane_departamento_telefono10,
             p.numero_telefono10 AS numero_telefono10,
             p.tipo_telefono10 AS tipo_telefono10,
             p.fecha_ultima_actualizacion_telefono10 AS fecha_ultima_actualizacion_telefono10,
             p.numero_de_entidades_reporta_telefono10 AS numero_de_entidades_reporta_telefono10,
             p.ciudad_direccion_1 AS ciudad_direccion_1,
             p.departamento_direccion_1 AS departamento_direccion_1,
             p.codigo_dane_ciudad_direccion_1 AS codigo_dane_ciudad_direccion_1,
             p.codigo_dane_departamento_direccion_1 AS codigo_dane_departamento_direccion_1,
             p.direccion_1 AS direccion_1,
             p.tipo_direccion_1 AS tipo_direccion_1,
             p.zona_1 AS zona_1,
             p.estrato_direccion_1 AS estrato_direccion_1,
             p.fecha_ultima_actualizacion_direccion_1 AS fecha_ultima_actualizacion_direccion_1,
             p.numero_de_entidades_reporta_direccion_1 AS numero_de_entidades_reporta_direccion_1,
             p.ciudad_direccion_2 AS ciudad_direccion_2,
             p.departamento_direccion_2 AS departamento_direccion_2,
             p.codigo_dane_ciudad_direccion_2 AS codigo_dane_ciudad_direccion_2,
             p.codigo_dane_departamento_direccion_2 AS codigo_dane_departamento_direccion_2,
             p.direccion_2 AS direccion_2,
             p.tipo_direccion_2 AS tipo_direccion_2,
             p.zona_2 AS zona_2,
             p.estrato_direccion_2 AS estrato_direccion_2,
             p.fecha_ultima_actualizacion_direccion_2 AS fecha_ultima_actualizacion_direccion_2,
             p.numero_de_entidades_reporta_direccion_2 AS numero_de_entidades_reporta_direccion_2,
             p.ciudad_direccion_3 AS ciudad_direccion_3,
             p.departamento_direccion_3 AS departamento_direccion_3,
             p.codigo_dane_ciudad_direccion_3 AS codigo_dane_ciudad_direccion_3,
             p.codigo_dane_departamento_direccion_3 AS codigo_dane_departamento_direccion_3,
             p.direccion_3 AS direccion_3,
             p.tipo_direccion_3 AS tipo_direccion_3,
             p.zona_3 AS zona_3,
             p.estrato_direccion_3 AS estrato_direccion_3,
             p.fecha_ultima_actualizacion_direccion_3 AS fecha_ultima_actualizacion_direccion_3,
             p.numero_de_entidades_reporta_direccion_3 AS numero_de_entidades_reporta_direccion_3,
             p.ciudad_direccion_4 AS ciudad_direccion_4,
             p.departamento_direccion_4 AS departamento_direccion_4,
             p.codigo_dane_ciudad_direccion_4 AS codigo_dane_ciudad_direccion_4,
             p.codigo_dane_departamento_direccion_4 AS codigo_dane_departamento_direccion_4,
             p.direccion_4 AS direccion_4,
             p.tipo_direccion_4 AS tipo_direccion_4,
             p.zona_4 AS zona_4,
             p.estrato_direccion_4 AS estrato_direccion_4,
             p.fecha_ultima_actualizacion_direccion_4 AS fecha_ultima_actualizacion_direccion_4,
             p.numero_de_entidades_reporta_direccion_4 AS numero_de_entidades_reporta_direccion_4,
             p.ciudad_direccion_5 AS ciudad_direccion_5,
             p.departamento_direccion_5 AS departamento_direccion_5,
             p.codigo_dane_ciudad_direccion_5 AS codigo_dane_ciudad_direccion_5,
             p.codigo_dane_departamento_direccion_5 AS codigo_dane_departamento_direccion_5,
             p.direccion_5 AS direccion_5,
             p.tipo_direccion_5 AS tipo_direccion_5,
             p.zona_5 AS zona_5,
             p.estrato_direccion_5 AS estrato_direccion_5,
             p.fecha_ultima_actualizacion_direccion_5 AS fecha_ultima_actualizacion_direccion_5,
             p.numero_de_entidades_reporta_direccion_5 AS numero_de_entidades_reporta_direccion_5,
             p.ciudad_direccion_6 AS ciudad_direccion_6,
             p.departamento_direccion_6 AS departamento_direccion_6,
             p.codigo_dane_ciudad_direccion_6 AS codigo_dane_ciudad_direccion_6,
             p.codigo_dane_departamento_direccion_6 AS codigo_dane_departamento_direccion_6,
             p.direccion_6 AS direccion_6,
             p.tipo_direccion_6 AS tipo_direccion_6,
             p.zona_6 AS zona_6,
             p.estrato_direccion_6 AS estrato_direccion_6,
             p.fecha_ultima_actualizacion_direccion_6 AS fecha_ultima_actualizacion_direccion_6,
             p.numero_de_entidades_reporta_direccion_6 AS numero_de_entidades_reporta_direccion_6,
             p.ciudad_direccion_7 AS ciudad_direccion_7,
             p.departamento_direccion_7 AS departamento_direccion_7,
             p.codigo_dane_ciudad_direccion_7 AS codigo_dane_ciudad_direccion_7,
             p.codigo_dane_departamento_direccion_7 AS codigo_dane_departamento_direccion_7,
             p.direccion_7 AS direccion_7,
             p.tipo_direccion_7 AS tipo_direccion_7,
             p.zona_7 AS zona_7,
             p.estrato_direccion_7 AS estrato_direccion_7,
             p.fecha_ultima_actualizacion_direccion_7 AS fecha_ultima_actualizacion_direccion_7,
             p.numero_de_entidades_reporta_direccion_7 AS numero_de_entidades_reporta_direccion_7,
             p.ciudad_direccion_8 AS ciudad_direccion_8,
             p.departamento_direccion_8 AS departamento_direccion_8,
             p.codigo_dane_ciudad_direccion_8 AS codigo_dane_ciudad_direccion_8,
             p.codigo_dane_departamento_direccion_8 AS codigo_dane_departamento_direccion_8,
             p.direccion_8 AS direccion_8,
             p.tipo_direccion_8 AS tipo_direccion_8,
             p.zona_8 AS zona_8,
             p.estrato_direccion_8 AS estrato_direccion_8,
             p.fecha_ultima_actualizacion_direccion_8 AS fecha_ultima_actualizacion_direccion_8,
             p.numero_de_entidades_reporta_direccion_8 AS numero_de_entidades_reporta_direccion_8,
             p.ciudad_direccion_9 AS ciudad_direccion_9,
             p.departamento_direccion_9 AS departamento_direccion_9,
             p.codigo_dane_ciudad_direccion_9 AS codigo_dane_ciudad_direccion_9,
             p.codigo_dane_departamento_direccion_9 AS codigo_dane_departamento_direccion_9,
             p.direccion_9 AS direccion_9,
             p.tipo_direccion_9 AS tipo_direccion_9,
             p.zona_9 AS zona_9,
             p.estrato_direccion_9 AS estrato_direccion_9,
             p.fecha_ultima_actualizacion_direccion_9 AS fecha_ultima_actualizacion_direccion_9,
             p.numero_de_entidades_reporta_direccion_9 AS numero_de_entidades_reporta_direccion_9,
             p.ciudad_direccion10 AS ciudad_direccion10,
             p.departamento_direccion10 AS departamento_direccion10,
             p.codigo_dane_ciudad_direccion10 AS codigo_dane_ciudad_direccion10,
             p.codigo_dane_departamento_direccion10 AS codigo_dane_departamento_direccion10,
             p.direccion_10 AS direccion_10,
             p.tipo_direccion10 AS tipo_direccion10,
             p.zona_10 AS zona_10,
             p.estrato_direccion10 AS estrato_direccion10,
             p.fecha_ultima_actualizacion_direccion10 AS fecha_ultima_actualizacion_direccion10,
             p.numero_de_entidades_reporta_direccion10 AS numero_de_entidades_reporta_direccion10,
             p.correo_1 AS correo_1,
             p.correo_1_numero AS correo_1_numero,
             p.correo_2 AS correo_2,
             p.correo_2_numero AS correo_2_numero
      FROM bdm_tempo.stg_exp_ampliado_con_datos_doc d
      LEFT JOIN bdm_datos.mat_info_basica b
        ON b.id = d.info_basica
      LEFT JOIN bdm_tempo.stg_exp_ampliado_con_datos_piv p
        ON p.info_basica = d.info_basica;

      -- 7) UNLOAD a la carpeta que el Glue del Framework Batch lee.
      CALL bdm_datos.exp_unload(
           v_corrida_id,
           'SELECT * FROM bdm_tempo.stg_exp_ampliado_con_datos_out',
           'PP500002.CONDATOS',
           in_solicitud, in_nemotecnico, in_id_facturacion, in_fecha_ejecucion,
           v_filas);

      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_doc;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_ubi;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_piv;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_out;

          CALL bdm_datos.exp_control_cerrar(v_corrida_id, 'completado', v_filas);

    EXCEPTION WHEN OTHERS THEN
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_doc;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_ubi;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_piv;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_ampliado_con_datos_out;
      CALL bdm_datos.exp_control_cerrar(v_corrida_id, 'fallido', 0);
      RAISE;
    END;
END;
$$;
