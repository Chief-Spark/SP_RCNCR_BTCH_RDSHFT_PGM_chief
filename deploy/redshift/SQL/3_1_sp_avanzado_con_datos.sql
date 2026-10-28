-- ============================================================
-- 3_1_sp_avanzado_con_datos.sql
-- Explotacion Reconocer / producto AVANZADO, hoja "Con datos ubicacion".
-- 163 columnas, en el orden y con el origen que define Reconocer_Avanzado.xlsx.
-- Entrada : bdm_datos.exp_solicitud_resuelta (estado CON_UBICACION),
--           poblada por bdm_tempo.sp_exp_cargar_solicitud desde el .val.
-- Origen  : bdm_datos.mat_* (las 7 tablas dominio).
-- Salida  : UNLOAD CSV a mergeTemp/..._PP500003.CONDATOS/
-- (repo pgm / sp_rcncr_btch_rdshft_pgm_chief)
--
-- Objeto en bdm_tempo. Idempotente (CREATE OR REPLACE).
-- Codificacion: UTF-8 sin BOM, ASCII sin acentos. Nunca GRANT ... TO PUBLIC.
-- GENERADO por tools/gen_sps_explotacion.py -- no editar a mano: regenerar.
-- ------------------------------------------------------------
-- NONATOMIC en toda la cadena de CALL; mezclar modos de transaccion rompe con
--   "P0001: created in one transaction mode cannot be invoked from another".
-- Rollback: DROP PROCEDURE bdm_tempo.sp_avanzado_con_datos(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) SIN IF EXISTS
--   (Redshift da "syntax error at or near EXISTS").
-- ============================================================

CREATE OR REPLACE PROCEDURE bdm_tempo.sp_avanzado_con_datos(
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
    v_pto_suc    VARCHAR(30);
    v_pto_com    VARCHAR(30);
BEGIN
    v_lote  := bdm_datos.exp_resolver_param('LOTE',  in_id_facturacion);
    v_fecha := bdm_datos.exp_resolver_param('FECHA', in_fecha_ejecucion);

    CALL bdm_datos.exp_control_abrir('PP500003', 'CONDATOS',
         in_solicitud, v_lote, v_fecha, v_corrida_id);

    BEGIN
      -- Codigos de tipo de punto de interes, por ambiente.
      SELECT cfg.valor INTO v_pto_suc
        FROM bdm_datos.exp_config cfg
       WHERE cfg.parametro = 'ptoin_tipo_sucursal'
         AND cfg.ambiente IN (current_database(), 'TODOS')
       ORDER BY CASE WHEN cfg.ambiente = 'TODOS' THEN 1 ELSE 0 END
       LIMIT 1;
      SELECT cfg.valor INTO v_pto_com
        FROM bdm_datos.exp_config cfg
       WHERE cfg.parametro = 'ptoin_tipo_competidor'
         AND cfg.ambiente IN (current_database(), 'TODOS')
       ORDER BY CASE WHEN cfg.ambiente = 'TODOS' THEN 1 ELSE 0 END
       LIMIT 1;

      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_doc;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_ubi;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_piv;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_pto;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_mov;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_out;

      -- 1) Documentos de la solicitud en esta hoja. Los tres estados son
      --    disjuntos, asi que las tres salidas particionan el .val.
      CREATE TABLE bdm_tempo.stg_exp_avanzado_con_datos_doc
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
        AND r.producto  = 'PP500003'
        AND r.estado    = 'CON_UBICACION';

      -- 2) Ubicaciones de esos documentos, rankeadas dentro de cada canal.
      --    El orden es UBICA.ORDEN, que es el que escribe el Ordenamiento.
      --    NULLS LAST explicito: en Redshift el defecto de DESC es NULLS FIRST.
      CREATE TABLE bdm_tempo.stg_exp_avanzado_con_datos_ubi
      DISTSTYLE KEY DISTKEY(info_basica)
      SORTKEY(info_basica, clase)
      AS
      SELECT u.info_basica,
             u.clase,
             ROW_NUMBER() OVER (PARTITION BY u.info_basica, u.clase
                                ORDER BY u.orden NULLS LAST, u.id) AS rn,
             u.barrio,
             u.ciudad,
             u.cod_dw_ubic,
             u.codigo_dane,
             u.dato,
             u.departamento,
             u.estrato,
             u.indicativo,
             u.localidad,
             u.tipo,
             u.zona,
             ag.fuente,
             ag.ubicacion_numentidades,
             ag.ubicacion_ultreporte,
             c.mejor_dia_gestion,
             c.mejor_hora_gestion,
             c.mejor_resultado_3meses,
             c.mejor_resultado_6meses,
             c.sector
      FROM bdm_tempo.stg_exp_avanzado_con_datos_doc d
      JOIN bdm_datos.mat_info_ubicacion u
        ON u.info_basica = d.info_basica
      LEFT JOIN bdm_datos.mat_ubicacion_agregada ag
        ON  ag.info_basica     = u.info_basica
        AND ag.ubicacion_dato  = u.dato
        AND ag.ubicacion_clase = u.clase
      LEFT JOIN bdm_datos.mat_info_contactabilidad c
        ON c.ubicacion_id = u.id;

      -- 3) Pivote a una fila por documento.
      --    Obligado MAX(CASE ...): una subconsulta escalar correlacionada en la
      --    lista del SELECT la rechaza Redshift EN EJECUCION con
      --    "XX000: This type of correlated subquery pattern is not supported".
      CREATE TABLE bdm_tempo.stg_exp_avanzado_con_datos_piv
      DISTSTYLE KEY DISTKEY(info_basica)
      AS
      SELECT u.info_basica,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.dato END) AS direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.estrato END) AS estrato_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.tipo END) AS tipo_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.zona END) AS zona_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.localidad END) AS localidad_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.barrio END) AS barrio_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.departamento END) AS departamento_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.ciudad END) AS ciudad_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.fuente END) AS fuente_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.dato END) AS direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.estrato END) AS estrato_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.tipo END) AS tipo_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.zona END) AS zona_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.localidad END) AS localidad_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.barrio END) AS barrio_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.departamento END) AS departamento_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.ciudad END) AS ciudad_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.fuente END) AS fuente_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.dato END) AS direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.estrato END) AS estrato_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.tipo END) AS tipo_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.zona END) AS zona_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.localidad END) AS localidad_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.barrio END) AS barrio_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.departamento END) AS departamento_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.ciudad END) AS ciudad_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.codigo_dane END) AS codigo_dane_ciudad_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.codigo_dane END) AS codigo_dane_departamento_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.fuente END) AS fuente_direccion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.mejor_hora_gestion END) AS mejor_hora_para_la_gestion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.mejor_resultado_3meses END) AS mejor_resultado_ultimos_3_meses_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.mejor_resultado_6meses END) AS mejor_resultado_ultimos_6_meses_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.sector END) AS fuente_gestion_df_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.mejor_hora_gestion END) AS mejor_hora_para_la_gestion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.mejor_resultado_3meses END) AS mejor_resultado_ultimos_3_meses_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.mejor_resultado_6meses END) AS mejor_resultado_ultimos_6_meses_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.sector END) AS fuente_gestion_df_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.mejor_hora_gestion END) AS mejor_hora_para_la_gestion_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.mejor_resultado_3meses END) AS mejor_resultado_ultimos_3_meses_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.mejor_resultado_6meses END) AS mejor_resultado_ultimos_6_meses_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.sector END) AS fuente_gestion_df_3,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 1 THEN u.cod_dw_ubic END) AS cod_dw_ubic_direccion_1,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 2 THEN u.cod_dw_ubic END) AS cod_dw_ubic_direccion_2,
             MAX(CASE WHEN u.clase = 'DIR' AND u.rn = 3 THEN u.cod_dw_ubic END) AS cod_dw_ubic_direccion_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.indicativo END) AS indicativo_telefono_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.dato END) AS numero_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.tipo END) AS tipo_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.ciudad END) AS ciudad_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.departamento END) AS departamento_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.fuente END) AS fuente_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.indicativo END) AS indicativo_telefono_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.dato END) AS numero_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.tipo END) AS tipo_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.ciudad END) AS ciudad_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.departamento END) AS departamento_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.fuente END) AS fuente_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.indicativo END) AS indicativo_telefono_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.dato END) AS numero_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.tipo END) AS tipo_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.ciudad END) AS ciudad_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.departamento END) AS departamento_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.codigo_dane END) AS codigo_dane_ciudad_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.codigo_dane END) AS codigo_dane_departamento_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.ubicacion_ultreporte END) AS fecha_ultima_actualizacion_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.ubicacion_numentidades END) AS numero_de_entidades_reporta_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.fuente END) AS fuente_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.mejor_dia_gestion END) AS mejor_dia_para_la_gestion_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.mejor_hora_gestion END) AS mejor_hora_para_la_gestion_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.mejor_resultado_3meses END) AS mejor_resultado_ultimos_3_meses_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.mejor_resultado_6meses END) AS mejor_resultado_ultimos_6_meses_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 1 THEN u.sector END) AS fuente_gestion_df_telefono_1,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.mejor_dia_gestion END) AS mejor_dia_para_la_gestion_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.mejor_hora_gestion END) AS mejor_hora_para_la_gestion_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.mejor_resultado_3meses END) AS mejor_resultado_ultimos_3_meses_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.mejor_resultado_6meses END) AS mejor_resultado_ultimos_6_meses_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 2 THEN u.sector END) AS fuente_gestion_df_telefono_2,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.mejor_dia_gestion END) AS mejor_dia_para_la_gestion_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.mejor_hora_gestion END) AS mejor_hora_para_la_gestion_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.mejor_resultado_3meses END) AS mejor_resultado_ultimos_3_meses_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.mejor_resultado_6meses END) AS mejor_resultado_ultimos_6_meses_telefono_3,
             MAX(CASE WHEN u.clase = 'TEL' AND u.rn = 3 THEN u.sector END) AS fuente_gestion_df_telefono_3,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 1 THEN u.dato END) AS celular_1,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 1 THEN u.ubicacion_ultreporte END) AS celular_1_fecha_ultima_actualizacion,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 1 THEN u.ubicacion_numentidades END) AS celular_1_numero_de_entidades_reporta,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 1 THEN u.fuente END) AS celular_1_fuente,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 1 THEN u.dato END) AS correo_1,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 1 THEN u.ubicacion_ultreporte END) AS correo_1_fecha_ultima_actualizacion,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 1 THEN u.ubicacion_numentidades END) AS correo_1_numero_de_entidades_reporta,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 1 THEN u.fuente END) AS correo_1_fuente,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 2 THEN u.dato END) AS celular_2,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 2 THEN u.ubicacion_ultreporte END) AS celular_2_fecha_ultima_actualizacion,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 2 THEN u.ubicacion_numentidades END) AS celular_2_numero_de_entidades_reporta,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 2 THEN u.fuente END) AS celular_2_fuente,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 2 THEN u.dato END) AS correo_2,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 2 THEN u.ubicacion_ultreporte END) AS correo_2_fecha_ultima_actualizacion,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 2 THEN u.ubicacion_numentidades END) AS correo_2_numero_de_entidades_reporta,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 2 THEN u.fuente END) AS correo_2_fuente,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 1 THEN u.mejor_dia_gestion END) AS mejor_dia_para_la_gestion_celular_1,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 1 THEN u.mejor_hora_gestion END) AS mejor_hora_para_la_gestion_celular_1,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 1 THEN u.mejor_resultado_3meses END) AS mejor_resultado_ultimos_3_meses_celular_1,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 1 THEN u.mejor_resultado_6meses END) AS mejor_resultado_ultimos_6_meses_celular_1,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 1 THEN u.sector END) AS fuente_gestion_df_telefono_celular_1,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 2 THEN u.mejor_dia_gestion END) AS mejor_dia_para_la_gestion_celular_2,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 2 THEN u.mejor_hora_gestion END) AS mejor_hora_para_la_gestion_celular_2,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 2 THEN u.mejor_resultado_3meses END) AS mejor_resultado_ultimos_3_meses_celular_2,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 2 THEN u.mejor_resultado_6meses END) AS mejor_resultado_ultimos_6_meses_celular_2,
             MAX(CASE WHEN u.clase = 'CEL' AND u.rn = 2 THEN u.sector END) AS fuente_gestion_df_telefono_celular_2,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 1 THEN u.mejor_dia_gestion END) AS mejor_dia_para_la_gestion_correo_1,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 1 THEN u.mejor_hora_gestion END) AS mejor_hora_para_la_gestion_correo_1,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 1 THEN u.mejor_resultado_3meses END) AS mejor_resultado_ultimos_3_meses_correo_1,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 1 THEN u.mejor_resultado_6meses END) AS mejor_resultado_ultimos_6_meses_correo_1,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 1 THEN u.sector END) AS fuente_gestion_df_telefono_correo_1,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 2 THEN u.mejor_dia_gestion END) AS mejor_dia_para_la_gestion_correo_2,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 2 THEN u.mejor_hora_gestion END) AS mejor_hora_para_la_gestion_correo_2,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 2 THEN u.mejor_resultado_3meses END) AS mejor_resultado_ultimos_3_meses_correo_2,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 2 THEN u.mejor_resultado_6meses END) AS mejor_resultado_ultimos_6_meses_correo_2,
             MAX(CASE WHEN u.clase = 'EMAIL' AND u.rn = 2 THEN u.sector END) AS fuente_gestion_df_telefono_correo_2
      FROM bdm_tempo.stg_exp_avanzado_con_datos_ubi u
      GROUP BY u.info_basica;

      -- 4) Puntos de interes de esas ubicaciones, rankeados por distancia.
      --    La union es por cod_dw_ubic, NO por la relacion persona-ubicacion.
      --    Los codigos de tipo sucursal/competidor salen de exp_config: el
      --    catalogo homologado todavia no se ha entregado.
      CREATE TABLE bdm_tempo.stg_exp_avanzado_con_datos_pto
      DISTSTYLE KEY DISTKEY(ubicacion_id)
      AS
      SELECT pi.ubicacion_id,
             CASE WHEN pi.tipo = v_pto_suc THEN 'SUC'
                  WHEN pi.tipo = v_pto_com THEN 'COM'
                  ELSE 'OTR' END AS grupo_pto,
             ROW_NUMBER() OVER (
               PARTITION BY pi.ubicacion_id, CASE WHEN pi.tipo = v_pto_suc THEN 'SUC'
                  WHEN pi.tipo = v_pto_com THEN 'COM'
                  ELSE 'OTR' END
               ORDER BY pi.distancia NULLS LAST, pi.id) AS rn_grupo,
             ROW_NUMBER() OVER (
               PARTITION BY pi.ubicacion_id
               ORDER BY pi.distancia NULLS LAST, pi.id) AS rn_todo,
             pi.nombre,
             pi.distancia,
             pi.descripcion_tipo_punto_interes
      FROM bdm_datos.mat_info_punto_interes pi
      JOIN (SELECT DISTINCT cod_dw_ubic
              FROM bdm_tempo.stg_exp_avanzado_con_datos_ubi
             WHERE cod_dw_ubic IS NOT NULL) s
        ON s.cod_dw_ubic = pi.ubicacion_id;

      -- 5) Ultima novedad de movilidad de cada documento.
      CREATE TABLE bdm_tempo.stg_exp_avanzado_con_datos_mov
      DISTSTYLE KEY DISTKEY(info_basica_id)
      AS
      SELECT t.info_basica_id, t.fecha, t.descripcion
      FROM (
        SELECT m.info_basica_id,
               m.fecha,
               m.descripcion,
               ROW_NUMBER() OVER (PARTITION BY m.info_basica_id
                                  ORDER BY m.fecha DESC NULLS LAST, m.id DESC) AS rn
        FROM bdm_datos.mat_info_movilidad m
        JOIN bdm_tempo.stg_exp_avanzado_con_datos_doc d
          ON d.info_basica = m.info_basica_id
      ) t
      WHERE t.rn = 1;

      -- 6) Salida final. Los nombres de columna de esta tabla son la fila de
      --    cabecera del CSV, en el mismo orden que el Excel.
      CREATE TABLE bdm_tempo.stg_exp_avanzado_con_datos_out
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
             p.direccion_1 AS direccion_1,
             p.estrato_direccion_1 AS estrato_direccion_1,
             p.tipo_direccion_1 AS tipo_direccion_1,
             p.zona_1 AS zona_1,
             p.localidad_direccion_1 AS localidad_direccion_1,
             p.barrio_direccion_1 AS barrio_direccion_1,
             p.departamento_direccion_1 AS departamento_direccion_1,
             p.ciudad_direccion_1 AS ciudad_direccion_1,
             p.codigo_dane_ciudad_direccion_1 AS codigo_dane_ciudad_direccion_1,
             p.codigo_dane_departamento_direccion_1 AS codigo_dane_departamento_direccion_1,
             p.fecha_ultima_actualizacion_direccion_1 AS fecha_ultima_actualizacion_direccion_1,
             p.numero_de_entidades_reporta_direccion_1 AS numero_de_entidades_reporta_direccion_1,
             p.fuente_direccion_1 AS fuente_direccion_1,
             p.direccion_2 AS direccion_2,
             p.estrato_direccion_2 AS estrato_direccion_2,
             p.tipo_direccion_2 AS tipo_direccion_2,
             p.zona_2 AS zona_2,
             p.localidad_direccion_2 AS localidad_direccion_2,
             p.barrio_direccion_2 AS barrio_direccion_2,
             p.departamento_direccion_2 AS departamento_direccion_2,
             p.ciudad_direccion_2 AS ciudad_direccion_2,
             p.codigo_dane_ciudad_direccion_2 AS codigo_dane_ciudad_direccion_2,
             p.codigo_dane_departamento_direccion_2 AS codigo_dane_departamento_direccion_2,
             p.fecha_ultima_actualizacion_direccion_2 AS fecha_ultima_actualizacion_direccion_2,
             p.numero_de_entidades_reporta_direccion_2 AS numero_de_entidades_reporta_direccion_2,
             p.fuente_direccion_2 AS fuente_direccion_2,
             p.direccion_3 AS direccion_3,
             p.estrato_direccion_3 AS estrato_direccion_3,
             p.tipo_direccion_3 AS tipo_direccion_3,
             p.zona_3 AS zona_3,
             p.localidad_direccion_3 AS localidad_direccion_3,
             p.barrio_direccion_3 AS barrio_direccion_3,
             p.departamento_direccion_3 AS departamento_direccion_3,
             p.ciudad_direccion_3 AS ciudad_direccion_3,
             p.codigo_dane_ciudad_direccion_3 AS codigo_dane_ciudad_direccion_3,
             p.codigo_dane_departamento_direccion_3 AS codigo_dane_departamento_direccion_3,
             p.fecha_ultima_actualizacion_direccion_3 AS fecha_ultima_actualizacion_direccion_3,
             p.numero_de_entidades_reporta_direccion_3 AS numero_de_entidades_reporta_direccion_3,
             p.fuente_direccion_3 AS fuente_direccion_3,
             p.mejor_hora_para_la_gestion_1 AS mejor_hora_para_la_gestion_1,
             p.mejor_resultado_ultimos_3_meses_1 AS mejor_resultado_ultimos_3_meses_1,
             p.mejor_resultado_ultimos_6_meses_1 AS mejor_resultado_ultimos_6_meses_1,
             p.fuente_gestion_df_1 AS fuente_gestion_df_1,
             p.mejor_hora_para_la_gestion_2 AS mejor_hora_para_la_gestion_2,
             p.mejor_resultado_ultimos_3_meses_2 AS mejor_resultado_ultimos_3_meses_2,
             p.mejor_resultado_ultimos_6_meses_2 AS mejor_resultado_ultimos_6_meses_2,
             p.fuente_gestion_df_2 AS fuente_gestion_df_2,
             p.mejor_hora_para_la_gestion_3 AS mejor_hora_para_la_gestion_3,
             p.mejor_resultado_ultimos_3_meses_3 AS mejor_resultado_ultimos_3_meses_3,
             p.mejor_resultado_ultimos_6_meses_3 AS mejor_resultado_ultimos_6_meses_3,
             p.fuente_gestion_df_3 AS fuente_gestion_df_3,
             pt_suc_1_d1.distancia AS distancia_sucursal_1_direccion1,
             pt_com_1_d1.distancia AS distancia_competidor_1_direccion1,
             pt_suc_1_d2.distancia AS distancia_sucursal_1_direccion2,
             pt_com_1_d2.distancia AS distancia_competidor_1_direccion2,
             pt_suc_1_d3.distancia AS distancia_sucursal_1_direccion3,
             pt_com_1_d3.distancia AS distancia_competidor_1_direccion3,
             pt_tod_1_d1.nombre AS punto_interes_1_direccion1,
             pt_tod_1_d1.descripcion_tipo_punto_interes AS tipo_punto_interes_1_direccion1,
             pt_tod_1_d1.distancia AS distancia_punto_interes_1_direccion1,
             pt_tod_1_d2.nombre AS punto_interes_1_direccion2,
             pt_tod_1_d2.descripcion_tipo_punto_interes AS tipo_punto_interes_1_direccion2,
             pt_tod_1_d2.distancia AS distancia_punto_interes_1_direccion2,
             pt_tod_1_d3.nombre AS punto_interes_1_direccion3,
             pt_tod_1_d3.descripcion_tipo_punto_interes AS tipo_punto_interes_1_direccion3,
             pt_tod_1_d3.distancia AS distancia_punto_interes_1_direccion3,
             mv.fecha AS fecha_1,
             mv.descripcion AS descripcion_1,
             p.indicativo_telefono_telefono_1 AS indicativo_telefono_telefono_1,
             p.numero_telefono_1 AS numero_telefono_1,
             p.tipo_telefono_1 AS tipo_telefono_1,
             p.ciudad_telefono_1 AS ciudad_telefono_1,
             p.departamento_telefono_1 AS departamento_telefono_1,
             p.codigo_dane_ciudad_telefono_1 AS codigo_dane_ciudad_telefono_1,
             p.codigo_dane_departamento_telefono_1 AS codigo_dane_departamento_telefono_1,
             p.fecha_ultima_actualizacion_telefono_1 AS fecha_ultima_actualizacion_telefono_1,
             p.numero_de_entidades_reporta_telefono_1 AS numero_de_entidades_reporta_telefono_1,
             p.fuente_telefono_1 AS fuente_telefono_1,
             p.indicativo_telefono_telefono_2 AS indicativo_telefono_telefono_2,
             p.numero_telefono_2 AS numero_telefono_2,
             p.tipo_telefono_2 AS tipo_telefono_2,
             p.ciudad_telefono_2 AS ciudad_telefono_2,
             p.departamento_telefono_2 AS departamento_telefono_2,
             p.codigo_dane_ciudad_telefono_2 AS codigo_dane_ciudad_telefono_2,
             p.codigo_dane_departamento_telefono_2 AS codigo_dane_departamento_telefono_2,
             p.fecha_ultima_actualizacion_telefono_2 AS fecha_ultima_actualizacion_telefono_2,
             p.numero_de_entidades_reporta_telefono_2 AS numero_de_entidades_reporta_telefono_2,
             p.fuente_telefono_2 AS fuente_telefono_2,
             p.indicativo_telefono_telefono_3 AS indicativo_telefono_telefono_3,
             p.numero_telefono_3 AS numero_telefono_3,
             p.tipo_telefono_3 AS tipo_telefono_3,
             p.ciudad_telefono_3 AS ciudad_telefono_3,
             p.departamento_telefono_3 AS departamento_telefono_3,
             p.codigo_dane_ciudad_telefono_3 AS codigo_dane_ciudad_telefono_3,
             p.codigo_dane_departamento_telefono_3 AS codigo_dane_departamento_telefono_3,
             p.fecha_ultima_actualizacion_telefono_3 AS fecha_ultima_actualizacion_telefono_3,
             p.numero_de_entidades_reporta_telefono_3 AS numero_de_entidades_reporta_telefono_3,
             p.fuente_telefono_3 AS fuente_telefono_3,
             p.mejor_dia_para_la_gestion_telefono_1 AS mejor_dia_para_la_gestion_telefono_1,
             p.mejor_hora_para_la_gestion_telefono_1 AS mejor_hora_para_la_gestion_telefono_1,
             p.mejor_resultado_ultimos_3_meses_telefono_1 AS mejor_resultado_ultimos_3_meses_telefono_1,
             p.mejor_resultado_ultimos_6_meses_telefono_1 AS mejor_resultado_ultimos_6_meses_telefono_1,
             p.fuente_gestion_df_telefono_1 AS fuente_gestion_df_telefono_1,
             p.mejor_dia_para_la_gestion_telefono_2 AS mejor_dia_para_la_gestion_telefono_2,
             p.mejor_hora_para_la_gestion_telefono_2 AS mejor_hora_para_la_gestion_telefono_2,
             p.mejor_resultado_ultimos_3_meses_telefono_2 AS mejor_resultado_ultimos_3_meses_telefono_2,
             p.mejor_resultado_ultimos_6_meses_telefono_2 AS mejor_resultado_ultimos_6_meses_telefono_2,
             p.fuente_gestion_df_telefono_2 AS fuente_gestion_df_telefono_2,
             p.mejor_dia_para_la_gestion_telefono_3 AS mejor_dia_para_la_gestion_telefono_3,
             p.mejor_hora_para_la_gestion_telefono_3 AS mejor_hora_para_la_gestion_telefono_3,
             p.mejor_resultado_ultimos_3_meses_telefono_3 AS mejor_resultado_ultimos_3_meses_telefono_3,
             p.mejor_resultado_ultimos_6_meses_telefono_3 AS mejor_resultado_ultimos_6_meses_telefono_3,
             p.fuente_gestion_df_telefono_3 AS fuente_gestion_df_telefono_3,
             p.celular_1 AS celular_1,
             p.celular_1_fecha_ultima_actualizacion AS celular_1_fecha_ultima_actualizacion,
             p.celular_1_numero_de_entidades_reporta AS celular_1_numero_de_entidades_reporta,
             p.celular_1_fuente AS celular_1_fuente,
             p.correo_1 AS correo_1,
             p.correo_1_fecha_ultima_actualizacion AS correo_1_fecha_ultima_actualizacion,
             p.correo_1_numero_de_entidades_reporta AS correo_1_numero_de_entidades_reporta,
             p.correo_1_fuente AS correo_1_fuente,
             p.celular_2 AS celular_2,
             p.celular_2_fecha_ultima_actualizacion AS celular_2_fecha_ultima_actualizacion,
             p.celular_2_numero_de_entidades_reporta AS celular_2_numero_de_entidades_reporta,
             p.celular_2_fuente AS celular_2_fuente,
             p.correo_2 AS correo_2,
             p.correo_2_fecha_ultima_actualizacion AS correo_2_fecha_ultima_actualizacion,
             p.correo_2_numero_de_entidades_reporta AS correo_2_numero_de_entidades_reporta,
             p.correo_2_fuente AS correo_2_fuente,
             p.mejor_dia_para_la_gestion_celular_1 AS mejor_dia_para_la_gestion_celular_1,
             p.mejor_hora_para_la_gestion_celular_1 AS mejor_hora_para_la_gestion_celular_1,
             p.mejor_resultado_ultimos_3_meses_celular_1 AS mejor_resultado_ultimos_3_meses_celular_1,
             p.mejor_resultado_ultimos_6_meses_celular_1 AS mejor_resultado_ultimos_6_meses_celular_1,
             p.fuente_gestion_df_telefono_celular_1 AS fuente_gestion_df_telefono_celular_1,
             p.mejor_dia_para_la_gestion_celular_2 AS mejor_dia_para_la_gestion_celular_2,
             p.mejor_hora_para_la_gestion_celular_2 AS mejor_hora_para_la_gestion_celular_2,
             p.mejor_resultado_ultimos_3_meses_celular_2 AS mejor_resultado_ultimos_3_meses_celular_2,
             p.mejor_resultado_ultimos_6_meses_celular_2 AS mejor_resultado_ultimos_6_meses_celular_2,
             p.fuente_gestion_df_telefono_celular_2 AS fuente_gestion_df_telefono_celular_2,
             p.mejor_dia_para_la_gestion_correo_1 AS mejor_dia_para_la_gestion_correo_1,
             p.mejor_hora_para_la_gestion_correo_1 AS mejor_hora_para_la_gestion_correo_1,
             p.mejor_resultado_ultimos_3_meses_correo_1 AS mejor_resultado_ultimos_3_meses_correo_1,
             p.mejor_resultado_ultimos_6_meses_correo_1 AS mejor_resultado_ultimos_6_meses_correo_1,
             p.fuente_gestion_df_telefono_correo_1 AS fuente_gestion_df_telefono_correo_1,
             p.mejor_dia_para_la_gestion_correo_2 AS mejor_dia_para_la_gestion_correo_2,
             p.mejor_hora_para_la_gestion_correo_2 AS mejor_hora_para_la_gestion_correo_2,
             p.mejor_resultado_ultimos_3_meses_correo_2 AS mejor_resultado_ultimos_3_meses_correo_2,
             p.mejor_resultado_ultimos_6_meses_correo_2 AS mejor_resultado_ultimos_6_meses_correo_2,
             p.fuente_gestion_df_telefono_correo_2 AS fuente_gestion_df_telefono_correo_2
      FROM bdm_tempo.stg_exp_avanzado_con_datos_doc d
      LEFT JOIN bdm_datos.mat_info_basica b
        ON b.id = d.info_basica
      LEFT JOIN bdm_tempo.stg_exp_avanzado_con_datos_piv p
        ON p.info_basica = d.info_basica
      LEFT JOIN bdm_tempo.stg_exp_avanzado_con_datos_mov mv
        ON mv.info_basica_id = d.info_basica
      LEFT JOIN bdm_tempo.stg_exp_avanzado_con_datos_pto pt_com_1_d1
        ON  pt_com_1_d1.ubicacion_id = p.cod_dw_ubic_direccion_1
        AND pt_com_1_d1.grupo_pto    = 'COM'
        AND pt_com_1_d1.rn_grupo     = 1
      LEFT JOIN bdm_tempo.stg_exp_avanzado_con_datos_pto pt_com_1_d2
        ON  pt_com_1_d2.ubicacion_id = p.cod_dw_ubic_direccion_2
        AND pt_com_1_d2.grupo_pto    = 'COM'
        AND pt_com_1_d2.rn_grupo     = 1
      LEFT JOIN bdm_tempo.stg_exp_avanzado_con_datos_pto pt_com_1_d3
        ON  pt_com_1_d3.ubicacion_id = p.cod_dw_ubic_direccion_3
        AND pt_com_1_d3.grupo_pto    = 'COM'
        AND pt_com_1_d3.rn_grupo     = 1
      LEFT JOIN bdm_tempo.stg_exp_avanzado_con_datos_pto pt_suc_1_d1
        ON  pt_suc_1_d1.ubicacion_id = p.cod_dw_ubic_direccion_1
        AND pt_suc_1_d1.grupo_pto    = 'SUC'
        AND pt_suc_1_d1.rn_grupo     = 1
      LEFT JOIN bdm_tempo.stg_exp_avanzado_con_datos_pto pt_suc_1_d2
        ON  pt_suc_1_d2.ubicacion_id = p.cod_dw_ubic_direccion_2
        AND pt_suc_1_d2.grupo_pto    = 'SUC'
        AND pt_suc_1_d2.rn_grupo     = 1
      LEFT JOIN bdm_tempo.stg_exp_avanzado_con_datos_pto pt_suc_1_d3
        ON  pt_suc_1_d3.ubicacion_id = p.cod_dw_ubic_direccion_3
        AND pt_suc_1_d3.grupo_pto    = 'SUC'
        AND pt_suc_1_d3.rn_grupo     = 1
      LEFT JOIN bdm_tempo.stg_exp_avanzado_con_datos_pto pt_tod_1_d1
        ON  pt_tod_1_d1.ubicacion_id = p.cod_dw_ubic_direccion_1
        AND pt_tod_1_d1.rn_todo      = 1
      LEFT JOIN bdm_tempo.stg_exp_avanzado_con_datos_pto pt_tod_1_d2
        ON  pt_tod_1_d2.ubicacion_id = p.cod_dw_ubic_direccion_2
        AND pt_tod_1_d2.rn_todo      = 1
      LEFT JOIN bdm_tempo.stg_exp_avanzado_con_datos_pto pt_tod_1_d3
        ON  pt_tod_1_d3.ubicacion_id = p.cod_dw_ubic_direccion_3
        AND pt_tod_1_d3.rn_todo      = 1;

      -- 7) UNLOAD a la carpeta que el Glue del Framework Batch lee.
      CALL bdm_datos.exp_unload(
           v_corrida_id,
           'SELECT * FROM bdm_tempo.stg_exp_avanzado_con_datos_out',
           'PP500003.CONDATOS',
           in_solicitud, in_nemotecnico, in_id_facturacion, in_fecha_ejecucion,
           v_filas);

      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_doc;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_ubi;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_piv;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_pto;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_mov;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_out;

          CALL bdm_datos.exp_control_cerrar(v_corrida_id, 'completado', v_filas);

    EXCEPTION WHEN OTHERS THEN
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_doc;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_ubi;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_piv;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_pto;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_mov;
      DROP TABLE IF EXISTS bdm_tempo.stg_exp_avanzado_con_datos_out;
      CALL bdm_datos.exp_control_cerrar(v_corrida_id, 'fallido', 0);
      RAISE;
    END;
END;
$$;
