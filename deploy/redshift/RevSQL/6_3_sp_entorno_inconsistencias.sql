-- ============================================================
-- 6_3_sp_entorno_inconsistencias.sql (rollback)
-- Elimina bdm_tempo.sp_entorno_inconsistencias.
-- Redshift NO soporta DROP PROCEDURE IF EXISTS: la firma repite la del CREATE
-- caracter por caracter.
-- ============================================================

DROP PROCEDURE bdm_tempo.sp_entorno_inconsistencias(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR);
