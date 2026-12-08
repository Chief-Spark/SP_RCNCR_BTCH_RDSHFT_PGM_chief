-- HU SLCOPRBA-2263 (SLCOPRBA-2265) - COPY novedades Reconocer a Bureau
-- Se despliega con la rama de SLCOPRBA-1581 (PGM SP Batch)
-- Rollback de sp_cargar_novedad.sql
-- Redshift NO soporta DROP PROCEDURE IF EXISTS: firma EXACTA del CREATE.
DROP PROCEDURE bdm_datos.sp_cargar_novedad(VARCHAR, VARCHAR);
