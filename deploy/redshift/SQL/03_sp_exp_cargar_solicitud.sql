-- ============================================================
-- 03_sp_exp_cargar_solicitud.sql
-- bdm_tempo.sp_exp_cargar_solicitud: nivel 1 de los 7 procesos de
-- explotacion. Carga el .val con la lista de documentos que pidio el cliente
-- y resuelve cada uno contra las tablas MAT.
-- (repo pgm / sp_rcncr_btch_rdshft_pgm_chief)
-- Prerrequisito: _strct desplegado (exp_config, exp_solicitud,
--   exp_solicitud_resuelta, exp_control, exp_causal_inconsistencia).
-- Objeto en bdm_tempo. Idempotente (CREATE OR REPLACE).
-- Codificacion: UTF-8 sin BOM, ASCII sin acentos. Nunca GRANT ... TO PUBLIC.
-- ------------------------------------------------------------
-- UNO PARA LOS SIETE PRODUCTOS: el codigo de proceso se deduce de
-- in_path_archivo, que trae la carpeta S3 del .val (PP500001esencial ->
-- PP500001). Asi el nivel 1 de los 7 YAML nombra este mismo procedimiento.
--
-- TRES ESTADOS DISJUNTOS, que es lo que hace verificable el entregable:
--   CON_UBICACION  -> hoja "Con datos ubicacion"
--   SIN_UBICACION  -> hoja "Sin datos de ubicacion"
--   INCONSISTENTE  -> hoja "Inconsistencias"
-- Su union es el .val completo, asi que el gate de QA es una resta.
--
-- EL LAYOUT DEL .val VIVE EN exp_config, NO AQUI. No se usa
-- COPY ... FIXEDWIDTH: eso incrustaria las posiciones en el codigo. Se carga
-- la linea cruda en una sola columna y se corta con SUBSTRING por las
-- posiciones del parametro val_posiciones, de modo que un layout distinto es
-- un UPDATE y no un redespliegue.
-- OJO: las posiciones por defecto son las del .val de PP0742 versionado en el
-- framework (tipo 1,1 / numero 2,11 / nombre 13,45). El layout real del .val
-- de Reconocer esta PENDIENTE DE CONFIRMAR.
--
-- NI TRIMBLANKS NI IGNOREHEADER en el COPY: TRIMBLANKS recorta el relleno y
-- descolocaria el ultimo campo; el .val no lleva cabecera.
-- La tabla cruda se nombra por solicitud para que dos productos puedan
-- cargarse a la vez sin pisarse.
--
-- Rollback: DROP PROCEDURE nombre(<firma exacta>) SIN IF EXISTS.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS bdm_tempo;

CREATE OR REPLACE PROCEDURE bdm_tempo.sp_exp_cargar_solicitud(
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
    v_producto     VARCHAR(20);
    v_corrida_id   BIGINT;
    v_lote         VARCHAR(50);
    v_fecha        VARCHAR(20);
    v_bucket       VARCHAR(200);
    v_iam          VARCHAR(500);
    v_posiciones   VARCHAR(100);
    v_faltante     VARCHAR(40);
    v_pos_tipo     INTEGER;
    v_len_tipo     INTEGER;
    v_pos_numero   INTEGER;
    v_len_numero   INTEGER;
    v_pos_nombre   INTEGER;
    v_len_nombre   INTEGER;
    v_sufijo_tabla VARCHAR(60);
    v_tabla        VARCHAR(120);
    v_ruta         VARCHAR(1000);
    v_sql          VARCHAR(65535);
    v_bloq_nombre  INTEGER;
    v_filas        BIGINT := 0;
BEGIN
    v_lote  := bdm_datos.exp_resolver_param('LOTE',  in_id_facturacion);
    v_fecha := bdm_datos.exp_resolver_param('FECHA', in_fecha_ejecucion);

    -- Mismo criterio que el FOLDER_PATTERN del Framework: PP/PE y digitos.
    v_producto := UPPER(COALESCE(REGEXP_SUBSTR(in_path_archivo, '[pPeE]{2}[0-9]+'), ''));
    IF v_producto = '' THEN
        RAISE EXCEPTION 'sp_exp_cargar_solicitud: in_path_archivo no contiene PP/PE seguido de digitos: %', in_path_archivo;
    END IF;

    CALL bdm_datos.exp_control_abrir(v_producto, 'CARGA', in_solicitud,
         v_lote, v_fecha, v_corrida_id);

    BEGIN
        -- Un solo barrido de exp_config; la fila del ambiente concreto gana a
        -- la fila 'TODOS'.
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
        SELECT MAX(CASE WHEN parametro = 'bucket_origen'  THEN valor END),
               MAX(CASE WHEN parametro = 'iam_role'       THEN valor END),
               MAX(CASE WHEN parametro = 'val_posiciones' THEN valor END)
          INTO v_bucket, v_iam, v_posiciones
          FROM cfg
         WHERE rn = 1;

        v_faltante := NULL;
        IF NULLIF(TRIM(COALESCE(v_bucket, '')), '') IS NULL THEN
            v_faltante := 'bucket_origen';
        ELSIF NULLIF(TRIM(COALESCE(v_iam, '')), '') IS NULL THEN
            v_faltante := 'iam_role';
        ELSIF NULLIF(TRIM(COALESCE(v_posiciones, '')), '') IS NULL THEN
            v_faltante := 'val_posiciones';
        END IF;
        IF v_faltante IS NOT NULL THEN
            RAISE EXCEPTION 'sp_exp_cargar_solicitud: parametro de configuracion ausente en bdm_datos.exp_config: %', v_faltante;
        END IF;

        -- Validar antes de castear: Redshift no ofrece TRY_CAST y un CAST
        -- invalido aborta la sentencia.
        IF REGEXP_COUNT(v_posiciones, '^[0-9]+(,[0-9]+){5}$') = 0 THEN
            RAISE EXCEPTION 'sp_exp_cargar_solicitud: val_posiciones debe ser 6 enteros separados por comas (pos_tipo,len_tipo,pos_numero,len_numero,pos_nombre,len_nombre): %', v_posiciones;
        END IF;
        v_pos_tipo   := SPLIT_PART(v_posiciones, ',', 1)::INTEGER;
        v_len_tipo   := SPLIT_PART(v_posiciones, ',', 2)::INTEGER;
        v_pos_numero := SPLIT_PART(v_posiciones, ',', 3)::INTEGER;
        v_len_numero := SPLIT_PART(v_posiciones, ',', 4)::INTEGER;
        v_pos_nombre := SPLIT_PART(v_posiciones, ',', 5)::INTEGER;
        v_len_nombre := SPLIT_PART(v_posiciones, ',', 6)::INTEGER;

        v_sufijo_tabla := REGEXP_REPLACE(COALESCE(in_solicitud, ''), '[^0-9A-Za-z]', '');
        IF v_sufijo_tabla = '' THEN
            RAISE EXCEPTION 'sp_exp_cargar_solicitud: in_solicitud vacio o sin caracteres alfanumericos: %', in_solicitud;
        END IF;
        v_tabla := 'bdm_tempo.stg_exp_val_' || v_sufijo_tabla;

        -- El nombre del .val lo reconstruye el SP: el Framework no lo pasa.
        v_ruta := 's3://' || v_bucket || '/' || in_path_archivo || '/'
               || in_nemotecnico || in_solicitud || '-' || in_id_facturacion
               || '-' || in_fecha_ejecucion || '.val';

        EXECUTE 'DROP TABLE IF EXISTS ' || v_tabla;
        EXECUTE 'CREATE TABLE ' || v_tabla || ' (linea VARCHAR(2000)) DISTSTYLE EVEN';
        EXECUTE 'COPY ' || v_tabla || ' (linea) FROM ''' || v_ruta || ''''
             || ' IAM_ROLE ''' || v_iam || ''''
             || ' DELIMITER AS ''\001'''
             || ' ACCEPTINVCHARS';

        -- Idempotencia: el pipeline ejecuta DPLY dos veces por build, asi que
        -- DELETE acotado + INSERT. Un INSERT suelto duplicaria.
        DELETE FROM bdm_datos.exp_solicitud
         WHERE solicitud = in_solicitud
           AND producto  = v_producto;

        -- El numero se normaliza sin ceros a la izquierda para poder cruzarlo
        -- como texto con mat_info_basica.numero_identificacion, que es BIGINT.
        v_sql := 'INSERT INTO bdm_datos.exp_solicitud'
              || ' (solicitud, producto, tipo_id, numero_id, nombre_solicitud,'
              || '  fecha_carga, usuario_bd)'
              || ' SELECT ' || QUOTE_LITERAL(in_solicitud)
              || ', ' || QUOTE_LITERAL(v_producto)
              -- CAST explicito al ancho destino: VARCHAR(n) en Redshift son n
              -- BYTES y el motor NO trunca al insertar, lanza
              -- "XX000: Value too long for type character varying(n)". Si
              -- val_posiciones declara un campo mas ancho que su columna, el
              -- CAST lo acota aqui en lugar de tumbar la corrida.
              || ', CAST(NULLIF(TRIM(SUBSTRING(c.linea, ' || v_pos_tipo || ', ' || v_len_tipo || ')), '''') AS VARCHAR(10))'
              || ', CAST(NULLIF(LTRIM(TRIM(SUBSTRING(c.linea, ' || v_pos_numero || ', ' || v_len_numero || ')), ''0''), '''') AS VARCHAR(30))'
              || ', CAST(NULLIF(TRIM(SUBSTRING(c.linea, ' || v_pos_nombre || ', ' || v_len_nombre || ')), '''') AS VARCHAR(200))'
              || ', GETDATE(), CURRENT_USER'
              || ' FROM ' || v_tabla || ' c'
              || ' WHERE NULLIF(TRIM(c.linea), '''') IS NOT NULL';
        EXECUTE v_sql;

        -- Solo las causales marcadas bloqueantes mueven un documento a la
        -- hoja de inconsistencias. Las informativas se quedan donde estan:
        -- fecha_expedicion falta en el 98,5% de QA, y bloquear por eso
        -- vaciaria las otras dos hojas.
        SELECT MAX(bloqueante)
          INTO v_bloq_nombre
          FROM bdm_datos.exp_causal_inconsistencia
         WHERE codigo = 'NOM_VACIO';
        v_bloq_nombre := COALESCE(v_bloq_nombre, 0);

        DELETE FROM bdm_datos.exp_solicitud_resuelta
         WHERE solicitud = in_solicitud
           AND producto  = v_producto;

        INSERT INTO bdm_datos.exp_solicitud_resuelta (
            solicitud, producto, tipo_id, numero_id, nombre_solicitud,
            info_basica, estado, causal_codigo, fecha_carga, usuario_bd
        )
        SELECT r.solicitud,
               r.producto,
               r.tipo_id,
               r.numero_id,
               r.nombre_solicitud,
               r.info_basica,
               CASE WHEN r.info_basica IS NULL                    THEN 'INCONSISTENTE'
                    WHEN r.falta_nombre = 1 AND v_bloq_nombre = 1 THEN 'INCONSISTENTE'
                    WHEN COALESCE(uc.n_ubicaciones, 0) > 0        THEN 'CON_UBICACION'
                    ELSE 'SIN_UBICACION' END AS estado,
               CASE WHEN r.info_basica IS NULL THEN 'NO_RESUELTO'
                    WHEN r.falta_nombre = 1    THEN 'NOM_VACIO'
                    ELSE NULL END AS causal_codigo,
               GETDATE(),
               CURRENT_USER
        FROM (
            SELECT s.solicitud,
                   s.producto,
                   s.tipo_id,
                   s.numero_id,
                   s.nombre_solicitud,
                   b.id AS info_basica,
                   CASE WHEN COALESCE(NULLIF(TRIM(b.nombre_completo), ''),
                                      NULLIF(TRIM(b.razon_social), '')) IS NULL
                        THEN 1 ELSE 0 END AS falta_nombre,
                   -- Una sola fila por documento pedido. El desempate prefiere
                   -- la persona cuyo tipo de documento coincide, sin depender
                   -- de cual de las dos columnas lo trae informado.
                   ROW_NUMBER() OVER (
                       PARTITION BY s.tipo_id, s.numero_id
                       ORDER BY CASE
                                  WHEN NULLIF(TRIM(b.cod_tipo_ident_fte), '')   = s.tipo_id THEN 0
                                  WHEN NULLIF(TRIM(b.tipo_identificacion), '')  = s.tipo_id THEN 1
                                  ELSE 2
                                END,
                                b.id
                   ) AS rn
              FROM bdm_datos.exp_solicitud s
              -- Comparacion texto a texto: un CAST del .val a BIGINT abortaria
              -- la sentencia completa con un solo documento no numerico.
              LEFT JOIN bdm_datos.mat_info_basica b
                ON CAST(b.numero_identificacion AS VARCHAR(30)) = s.numero_id
             WHERE s.solicitud = in_solicitud
               AND s.producto  = v_producto
        ) r
        -- Agregado y no EXISTS: Redshift no admite EXISTS en la lista del
        -- SELECT, solo en el WHERE.
        LEFT JOIN (
            SELECT u.info_basica,
                   COUNT(*) AS n_ubicaciones
              FROM bdm_datos.mat_info_ubicacion u
             WHERE NULLIF(TRIM(u.dato), '') IS NOT NULL
             GROUP BY u.info_basica
        ) uc
          ON uc.info_basica = r.info_basica
        WHERE r.rn = 1;

        SELECT COUNT(*)
          INTO v_filas
          FROM bdm_datos.exp_solicitud_resuelta
         WHERE solicitud = in_solicitud
           AND producto  = v_producto;

        EXECUTE 'DROP TABLE IF EXISTS ' || v_tabla;

        CALL bdm_datos.exp_control_cerrar(v_corrida_id, 'completado', v_filas);

        RAISE INFO 'sp_exp_cargar_solicitud: % documentos resueltos para %', v_filas, v_producto;

    EXCEPTION WHEN OTHERS THEN
        IF v_tabla IS NOT NULL THEN
            EXECUTE 'DROP TABLE IF EXISTS ' || v_tabla;
        END IF;
        CALL bdm_datos.exp_control_cerrar(v_corrida_id, 'fallido', 0);
        RAISE;
    END;
END;
$$;
