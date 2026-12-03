-- Pruebas manuales (DESARROLLO) de los SP bdm_tempo.sp_<producto>_inconsistencias que leen la tabla _INC.
-- No forma parte del deploy (no esta en deploy.par). Ejecutar todo en UNA sola sesion: tmp_resultado
-- es una tabla temporal de la sesion y queda disponible despues del CALL.
--
-- Codigo de proceso de prueba: TST001. Solicitud de prueba: 9990001.
-- La tabla _inc de prueba imita la salida de bdm_datos.sp_cargar_inc (mismas columnas).
-- Alternativa: subir un .inc real y ejecutar bdm_datos.sp_cargar_inc con los mismos parametros.

------------------------------------------------------------------------------------------
-- 0. Datos reales de mat_info_basica para armar los casos (reemplazar los marcadores <...>)
------------------------------------------------------------------------------------------
-- 0.a Una persona unica en mat_info_basica (para el caso C1):
-- SELECT id, cod_tipo_ident_fte, numero_identificacion, tipo_identificacion, nombre_completo,
--        fecha_expedicion, lugar_expedicion, departamento_expedicion
-- FROM bdm_tempo.mat_info_basica
-- WHERE id IS NOT NULL AND id NOT BETWEEN 9000000 AND 9999999 AND fecha_expedicion IS NOT NULL
-- LIMIT 5;
--
-- 0.b Una llave repetida en mat_info_basica (para el caso C3; si no hay, omitir C3):
-- SELECT cod_tipo_ident_fte, numero_identificacion, COUNT(*) AS filas
-- FROM bdm_tempo.mat_info_basica
-- WHERE id IS NOT NULL AND id NOT BETWEEN 9000000 AND 9999999
-- GROUP BY 1, 2 HAVING COUNT(*) > 1 LIMIT 5;
--
-- 0.c Confirmar que el numero del caso C2 NO existe en mat_info_basica:
-- SELECT COUNT(*) FROM bdm_tempo.mat_info_basica WHERE LTRIM(TRIM(CAST(numero_identificacion AS VARCHAR)), '0') = '99999999999';
-- (debe dar 0)

------------------------------------------------------------------------------------------
-- 1. Tabla _inc de prueba
------------------------------------------------------------------------------------------
DROP TABLE IF EXISTS bdm_tempo.tst001_9990001_inc;
CREATE TABLE bdm_tempo.tst001_9990001_inc (
    cod_dw_idx BIGINT,
    tipo_id VARCHAR(1),
    numero_id VARCHAR(11),
    nom_validar VARCHAR(45),
    nom_regis VARCHAR(45),
    fec_exp VARCHAR(8),
    mun_exp VARCHAR(15),
    dep_exp VARCHAR(15),
    estado VARCHAR(2),
    causal VARCHAR(2)
);

-- C1: persona que SI esta en mat_info_basica (usar tipo y numero de 0.a, numero con ceros a la izquierda).
-- C2: persona que NO esta en mat_info_basica; debe salir igual, con los datos del .inc.
-- C3: llave repetida en mat_info_basica (de 0.b); debe salir UNA sola vez.
-- C4: causales con estado de vigencia (06 y 07).
-- C5: fecha vacia en el .inc y persona fuera de mat_info_basica; fecha_expedicion debe salir NULL/vacia.
INSERT INTO bdm_tempo.tst001_9990001_inc VALUES
 (1, '<TIPO_C1>', '<NUMERO_C1_11_DIGITOS>', 'NOMBRE ENTRADA C1', 'NOMBRE OFICIAL C1', '20100101', 'BOGOTA', 'CUNDINAMARCA', '', '01'),
 (2, '1', '99999999999', 'NOMBRE ENTRADA C2', '',                  '20150315', 'CALI',   'VALLE',        '', '04'),
 (3, '<TIPO_C3>', '<NUMERO_C3_11_DIGITOS>', 'NOMBRE ENTRADA C3', '', '',         '',       '',             '', '03'),
 (4, '1', '99999999998', 'NOMBRE ENTRADA C4A', 'OFICIAL C4A',     '20000101', 'CALI',   'VALLE',        '12', '07'),
 (5, '1', '99999999997', 'NOMBRE ENTRADA C4B', 'OFICIAL C4B',     '20000101', 'CALI',   'VALLE',        '25', '06'),
 (6, '9', '99999999996', 'NOMBRE ENTRADA C5',  '',                '',         '',       '',             '',   '05');

------------------------------------------------------------------------------------------
-- 2. Prueba de error: sin tabla _inc el SP debe fallar con "no existe la tabla del .inc"
------------------------------------------------------------------------------------------
-- CALL bdm_tempo.sp_esencial_inconsistencias('9990002', '800142383', 'TST001/ruta', 'NEMO', '1', '20261202');
-- Esperado: ERROR  sp_esencial_inconsistencias: no existe la tabla del .inc bdm_tempo.tst001_9990002_inc

------------------------------------------------------------------------------------------
-- 3. Ejecucion (repetir con cada uno de los 7 SP)
------------------------------------------------------------------------------------------
CALL bdm_tempo.sp_esencial_inconsistencias('9990001', '800142383', 'TST001/ruta', 'NEMO', '1', '20261202');
-- CALL bdm_tempo.sp_ampliado_inconsistencias('9990001', '800142383', 'TST001/ruta', 'NEMO', '1', '20261202');
-- CALL bdm_tempo.sp_avanzado_inconsistencias('9990001', '800142383', 'TST001/ruta', 'NEMO', '1', '20261202');
-- CALL bdm_tempo.sp_conocimiento_cliente_inconsistencias('9990001', '800142383', 'TST001/ruta', 'NEMO', '1', '20261202');
-- CALL bdm_tempo.sp_digital_inconsistencias('9990001', '800142383', 'TST001/ruta', 'NEMO', '1', '20261202');
-- CALL bdm_tempo.sp_entorno_inconsistencias('9990001', '800142383', 'TST001/ruta', 'NEMO', '1', '20261202');
-- CALL bdm_tempo.sp_validacion_inconsistencias('9990001', '800142383', 'TST001/ruta', 'NEMO', '1', '20261202');
-- Esperado en el mensaje INFO: filas exportadas 6 (o 5 si se omitio C3 y se quito esa fila).

------------------------------------------------------------------------------------------
-- 4. Verificaciones (misma sesion; tmp_resultado es lo que se exporto)
------------------------------------------------------------------------------------------
-- 4.1 Filas de salida = filas de la tabla _inc. Esperado: diferencia = 0.
SELECT (SELECT COUNT(*) FROM tmp_resultado) - (SELECT COUNT(*) FROM bdm_tempo.tst001_9990001_inc) AS diferencia;

-- 4.2 Ninguna fila del .inc se multiplica (C3). Esperado: 0 filas.
SELECT orden_inc, COUNT(*) FROM tmp_resultado GROUP BY orden_inc HAVING COUNT(*) > 1;

-- 4.3 causal y estado salen tal como vienen en el .inc. Esperado: 0 filas.
SELECT R.orden_inc, R.causal, I.causal AS causal_inc, R.estado, I.estado AS estado_inc
FROM tmp_resultado R
JOIN bdm_tempo.tst001_9990001_inc I ON I.cod_dw_idx = R.orden_inc
WHERE COALESCE(R.causal, '') <> COALESCE(I.causal, '')
   OR COALESCE(R.estado, '') <> COALESCE(I.estado, '');

-- 4.4 Persona fuera de mat_info_basica (C2, C5) sale con los datos del .inc. Revisar a ojo:
--     tipo_id/numero_id/nombre_completo/ciudad/departamento deben ser los del .inc.
SELECT * FROM tmp_resultado WHERE orden_inc IN (2, 6) ORDER BY orden_inc;

-- 4.5 Persona dentro de mat_info_basica (C1) sale enriquecida (fecha en DD/MM/YYYY, nombre de mat_info_basica).
SELECT * FROM tmp_resultado WHERE orden_inc = 1;

-- 4.6 Formato de fecha: el .inc trae fec_exp como yyyyMMdd (PESVNO usa date_format(..., 'yyyyMMdd'));
--     el SP lo convierte a DD/MM/YYYY, igual que las filas enriquecidas desde mat_info_basica.
--     Esperado: 0 filas (C2 debe salir 15/03/2015; C3 y C5 con fecha vacia salen sin fecha).
--     Ademas, tipo_id sale con el codigo (BASIC.cod_tipo_ident_fte, o INC.tipo_id si no hay match).
SELECT orden_inc, fecha_expedicion FROM tmp_resultado
WHERE fecha_expedicion IS NOT NULL AND fecha_expedicion !~ '^[0-9]{2}/[0-9]{2}/[0-9]{4}$';

-- 4.7 Orden de salida = cod_dw_idx: revisar el CSV en S3 (mergeTemp/NEMO9990001-1-20261202_PP<producto>.OUT99/).

------------------------------------------------------------------------------------------
-- 5. Caso .inc vacio: debe terminar sin error y exportar solo el encabezado
------------------------------------------------------------------------------------------
-- DELETE FROM bdm_tempo.tst001_9990001_inc;
-- CALL bdm_tempo.sp_esencial_inconsistencias('9990001', '800142383', 'TST001/ruta', 'NEMO', '1', '20261202');
-- SELECT COUNT(*) FROM tmp_resultado;  -- Esperado: 0 (y el archivo en S3 con solo la fila de encabezado)

------------------------------------------------------------------------------------------
-- 6. Limpieza
------------------------------------------------------------------------------------------
-- DROP TABLE IF EXISTS bdm_tempo.tst001_9990001_inc;
