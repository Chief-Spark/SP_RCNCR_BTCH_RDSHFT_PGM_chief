-- Rollback de sp_cargar_dup.sql (carga del .dup de PESVNO para DOC_REPETIDOS).
-- Redshift NO soporta DROP PROCEDURE IF EXISTS: firma EXACTA del CREATE.
DROP PROCEDURE bdm_datos.sp_cargar_dup(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR);
