-- ============================================================
-- 03_rollback_sp_exp_cargar_solicitud.sql
-- Contrapartida de 03_sp_exp_cargar_solicitud.sql.
-- ------------------------------------------------------------
-- Redshift NO soporta DROP PROCEDURE IF EXISTS. La firma repite la del
-- CREATE caracter por caracter.
-- ============================================================

DROP PROCEDURE bdm_tempo.sp_exp_cargar_solicitud(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR);
