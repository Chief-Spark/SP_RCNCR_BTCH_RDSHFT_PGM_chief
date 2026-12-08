-- HU SLCOPRBA-2263 (SLCOPRBA-2265) - COPY novedades Reconocer a Bureau
-- Se despliega con la rama de SLCOPRBA-1581 (PGM SP Batch)
-- Rollback de sp_registrar_ctl_novedad.sql
-- Redshift NO soporta DROP PROCEDURE IF EXISTS: firma EXACTA del CREATE.
DROP PROCEDURE bdm_datos.sp_registrar_ctl_novedad(VARCHAR, VARCHAR);
