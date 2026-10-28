-- ============================================================
-- 3_1_sp_avanzado_con_datos.sql (rollback)
-- Elimina bdm_tempo.sp_avanzado_con_datos.
-- Redshift NO soporta DROP PROCEDURE IF EXISTS: la firma repite la del CREATE
-- caracter por caracter.
-- ============================================================

DROP PROCEDURE bdm_tempo.sp_avanzado_con_datos(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR);
