-- ============================================================
-- 01_rollback_sp_exp_control_abrir_cerrar.sql
-- Contrapartida de 01_sp_exp_control_abrir_cerrar.sql.
-- ------------------------------------------------------------
-- Redshift NO soporta DROP PROCEDURE IF EXISTS. La firma coincide
-- EXACTAMENTE con la del CREATE, y el INOUT BIGINT se escribe BIGINT.
-- Orden INVERSO al de creacion: primero cerrar, luego abrir.
-- ============================================================

DROP PROCEDURE bdm_datos.exp_control_cerrar(BIGINT, VARCHAR, BIGINT);
DROP PROCEDURE bdm_datos.exp_control_abrir(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, BIGINT);
