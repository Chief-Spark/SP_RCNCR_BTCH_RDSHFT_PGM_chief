-- ============================================================
-- 00_rollback_fn_exp_resolver_param.sql
-- Contrapartida de 00_fn_exp_resolver_param.sql.
-- ------------------------------------------------------------
-- Redshift NO soporta DROP FUNCTION IF EXISTS (syntax error at or near
-- "EXISTS"). La firma repite la del CREATE OR REPLACE FUNCTION.
-- NO se hace DROP SCHEMA ... CASCADE: bdm_datos es compartido.
-- ============================================================

DROP FUNCTION bdm_datos.exp_resolver_param(VARCHAR, VARCHAR);
