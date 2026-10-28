-- ============================================================
-- 3_3_sp_avanzado_inconsistencias.sql (rollback)
-- Elimina bdm_tempo.sp_avanzado_inconsistencias.
-- Redshift NO soporta DROP PROCEDURE IF EXISTS: la firma repite la del CREATE
-- caracter por caracter.
-- ============================================================

DROP PROCEDURE bdm_tempo.sp_avanzado_inconsistencias(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR);
