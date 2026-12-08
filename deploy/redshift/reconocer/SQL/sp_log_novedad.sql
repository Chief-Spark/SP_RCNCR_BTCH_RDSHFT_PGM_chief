-- HU SLCOPRBA-2263 (SLCOPRBA-2265) - COPY novedades Reconocer a Bureau
-- Se despliega con la rama de SLCOPRBA-1581 (PGM SP Batch)
-- ============================================================
-- sp_log_novedad  (Redshift Bureau / procesosbatch, base dba_batch)
-- Lo llama la Step Function <prefijo>-upload-bureau-sfn cuando un paso
-- falla, antes de terminar en falla:
--   CALL bdm_datos.sp_log_novedad(:run_id, :tabla, :error, :causa)
--
-- Por que existe: sp_registrar_ctl_novedad y sp_cargar_novedad ya escriben
-- su propio ERROR en bdm_datos.ctl_novedad_carga, pero hay fallos que ellos
-- no alcanzan a ver: la orden se aborta o vence el tiempo de la Step
-- Function (la fila se queda EN_PROCESO), o el CALL ni siquiera empieza
-- (credenciales, Data API). Este SP deja constancia de esos casos.
--
-- Regla, sobre el ultimo intento de (run_id, tabla):
--   EN_PROCESO        -> pasa a ERROR con el error de la Step Function.
--   ERROR             -> no hace nada: el SP ya dejo el mensaje.
--   OK o sin intento  -> inserta un intento nuevo en ERROR.
-- tabla vacia -> 'corrida' (fallo fuera del paso de una tabla).
-- Siempre deja origen = 'SFN' en lo que escribe.
--
-- Los valores solo se usan como datos (sin SQL dinamico).
-- NONATOMIC, como los otros dos. Idempotente (CREATE OR REPLACE).
-- UTF-8 sin BOM. ASCII sin acentos. Nunca GRANT ... TO PUBLIC.
-- ============================================================

CREATE OR REPLACE PROCEDURE bdm_datos.sp_log_novedad(
    in_run_id  VARCHAR,
    in_tabla   VARCHAR,
    in_error   VARCHAR,
    in_causa   VARCHAR
)
NONATOMIC
LANGUAGE plpgsql
AS $$
DECLARE
  v_run_id   VARCHAR(64);
  v_tabla    VARCHAR(64);
  v_mensaje  VARCHAR(4000);
  v_intento  INTEGER;
  v_estado   VARCHAR(20);
  v_inicio   TIMESTAMP;
  v_tipo     VARCHAR(10);
  v_msg      VARCHAR(4000);
BEGIN
  v_run_id  := LEFT(TRIM(COALESCE(in_run_id, '')), 64);
  v_tabla   := LEFT(LOWER(TRIM(COALESCE(in_tabla, ''))), 64);
  IF v_tabla = '' THEN
    v_tabla := 'corrida';
  END IF;
  v_mensaje := LEFT('SFN ' || COALESCE(NULLIF(TRIM(in_error), ''), 'Error') || ': '
                   || COALESCE(in_causa, ''), 4000);

  SELECT intento, estado, inicio INTO v_intento, v_estado, v_inicio
  FROM bdm_datos.ctl_novedad_carga
  WHERE run_id = v_run_id AND tabla = v_tabla
  ORDER BY intento DESC
  LIMIT 1;

  IF v_estado = 'EN_PROCESO' THEN
    UPDATE bdm_datos.ctl_novedad_carga
    SET estado       = 'ERROR',
        origen       = 'SFN',
        mensaje      = v_mensaje,
        fin          = GETDATE(),
        duracion_seg = DATEDIFF(second, v_inicio, GETDATE())
    WHERE run_id = v_run_id AND tabla = v_tabla AND intento = v_intento;
  ELSIF v_estado = 'ERROR' THEN
    v_msg := 'sp_log_novedad: ' || v_tabla || ' ya tiene su ERROR registrado';
    RAISE INFO '%', v_msg;
  ELSE
    -- SQL dinamico: ctl_novedad tiene una columna SUPER y el SQL estatico
    -- de PL/pgSQL sobre ella falla ("array value must start with {").
    EXECUTE 'SELECT tipo_carga FROM bdm_datos.ctl_novedad WHERE run_id = '
         || QUOTE_LITERAL(v_run_id) INTO v_tipo;
    INSERT INTO bdm_datos.ctl_novedad_carga (
      run_id, tabla, intento, tipo_carga, estado, origen, mensaje, inicio, fin, duracion_seg, usuario_bd)
    VALUES (
      v_run_id, v_tabla, COALESCE(v_intento, 0) + 1, v_tipo, 'ERROR', 'SFN', v_mensaje,
      GETDATE(), GETDATE(), 0, CURRENT_USER);
  END IF;

  v_msg := 'sp_log_novedad run_id=' || v_run_id || ' tabla=' || v_tabla;
  RAISE INFO '%', v_msg;
END;
$$;

GRANT EXECUTE ON PROCEDURE bdm_datos.sp_log_novedad(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO ROLE edf_users;
