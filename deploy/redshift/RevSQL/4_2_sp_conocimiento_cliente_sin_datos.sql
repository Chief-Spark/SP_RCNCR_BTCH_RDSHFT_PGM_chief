-- ============================================================
-- 4_2_sp_conocimiento_cliente_sin_datos.sql (rollback)
-- Elimina bdm_tempo.sp_conocimiento_cliente_sin_datos.
-- Redshift NO soporta DROP PROCEDURE IF EXISTS: la firma repite la del CREATE
-- caracter por caracter.
-- ============================================================

DROP PROCEDURE bdm_tempo.sp_conocimiento_cliente_sin_datos(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR);
