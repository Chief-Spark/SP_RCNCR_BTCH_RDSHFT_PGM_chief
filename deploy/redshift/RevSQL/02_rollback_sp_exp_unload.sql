-- ============================================================
-- 02_rollback_sp_exp_unload.sql
-- Contrapartida de 02_sp_exp_unload.sql.
-- ------------------------------------------------------------
-- Redshift NO soporta DROP PROCEDURE IF EXISTS. La firma repite la del
-- CREATE caracter por caracter; el INOUT BIGINT se escribe BIGINT.
-- ============================================================

DROP PROCEDURE bdm_datos.exp_unload(BIGINT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, BIGINT);
