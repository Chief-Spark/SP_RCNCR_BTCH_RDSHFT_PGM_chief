-- Pruebas manuales (DESARROLLO) de bdm_tempo.sp_validacion_cargar_baseentrada (producto Validacion, PP1001000007).
-- No forma parte del deploy (no esta en deploy.par).
--
-- Parametros de prueba: in_path_archivo PP1001000007, nemotecnico tstval, solicitud 9990001,
-- id_facturacion 1001000007, fecha 2612 -> paquete tstval9990001-1001000007-2612.
-- Tablas que crea el SP: bdm_tempo.pp1001_9990001_baseentrada y bdm_tempo.pp1001_9990001_baseentrada_inc.
--
-- Preparacion (fuera de SQL):
--   Subir docs/pruebas/insumos/tstval9990001-1001000007-2612.BASEENTRADA a
--   s3://dev-651706752126-fwdynbtch-dynamic-batch-source-repository/PP1001000007/tstval9990001-1001000007-2612.BASEENTRADA
--   (subir solo el .BASEENTRADA: el flujo del framework lo dispara el .val, no este archivo).
--
-- Casos del archivo de prueba (la primera linea es un encabezado y la descarta el filtro ^[0-9];[0-9]):
--   C1  1;0000123  persona del .val, numero con ceros a la izquierda             -> valida, en_val 1, va al EMR
--   C1b 1;123      misma persona con otra direccion (no se deduplica)            -> valida, en_val 1, va al EMR
--   C2  1;456789   persona fuera del .val                                        -> valida, en_val 0, no va al EMR
--   C3  1;111      linea con 9 columnas                                           -> _inc
--   C4  1;ABC123   documento no numerico                                          -> _inc (no aborta la carga)
--   C5  1;789      persona del .val sin direccion                                -> valida, en_val 1, no va al EMR
--   C6  2;8600123456 NIT que empieza en 860 (regla del paso 5: '00' + 9 digitos) -> valida, en_val 1, va al EMR
-- Resultado esperado: 5 validas, 2 en _inc, 3 filas en el Parquet (C1, C1b, C6).

------------------------------------------------------------------------------------------
-- 1. Prueba de error: sin tabla _val el SP debe fallar con "no existe la tabla del .val"
------------------------------------------------------------------------------------------
DROP TABLE IF EXISTS bdm_tempo.pp1001_9990001_val;
CALL bdm_tempo.sp_validacion_cargar_baseentrada('9990001', '900000000', 'PP1001000007', 'tstval', '1001000007', '2612');

------------------------------------------------------------------------------------------
-- 2. Tabla _val de prueba. Imita las dos columnas que el SP usa de la salida de bdm_datos.sp_cargar_validos.
--    Alternativa: subir un .val real y ejecutar bdm_datos.sp_cargar_validos con los mismos parametros.
------------------------------------------------------------------------------------------
CREATE TABLE bdm_tempo.pp1001_9990001_val (
    tipo_id VARCHAR(1),
    numero_id VARCHAR(11)
);
INSERT INTO bdm_tempo.pp1001_9990001_val VALUES
 ('1', '00000000123'),
 ('1', '00000000789'),
 ('2', '00860012345');

------------------------------------------------------------------------------------------
-- 3. Ejecucion
------------------------------------------------------------------------------------------
CALL bdm_tempo.sp_validacion_cargar_baseentrada('9990001', '900000000', 'PP1001000007', 'tstval', '1001000007', '2612');
-- El RAISE INFO final debe decir: lineas 8 validas 5 inconsistentes 2 direcciones al EMR 3

------------------------------------------------------------------------------------------
-- 4. Verificaciones
------------------------------------------------------------------------------------------
-- 4.a Validas: 5 filas. en_val = 1 para 123 (dos filas), 789 y 860012345; en_val = 0 para 456789.
SELECT id_registro, tipo_id, numero_id, direccion, ciudad_direccion, departamento_direccion,
       telefono, celular, email, en_val
FROM bdm_tempo.pp1001_9990001_baseentrada
ORDER BY id_registro;

-- 4.b Inconsistencias: 2 filas (111 con n_campos 9 y ABC123).
SELECT id_registro, n_campos, tipo_id, numero_id, direccion
FROM bdm_tempo.pp1001_9990001_baseentrada_inc
ORDER BY id_registro;

-- 4.c Lineas que deben quedar en el Parquet: 3 (mas una por cada persona adicional si un documento tiene
--     varias personas en mat_info_basica).
SELECT id_registro, direccion, ciudad_direccion, departamento_direccion
FROM bdm_tempo.pp1001_9990001_baseentrada
WHERE en_val = 1 AND direccion IS NOT NULL
ORDER BY id_registro;

-- 4.d Parquet en S3 (consola o CLI):
--   s3://dev-651706752126-fwdynbtch-dynamic-batch-result-repository/emrTemp/PP1001000007/tstval9990001-1001000007-2612/entrada/
--   Columnas: id_registro, persona_id, direccion, ciudad_direccion, departamento_direccion,
--   direccion_reconocer_1, direccion_reconocer_2, direccion_reconocer_3. Personas ficticias: persona_id y
--   direccion_reconocer_N nulos.

-- 4.e Idempotencia: repetir el paso 3. Los id_registro de 4.a deben ser los mismos y en entrada/ no deben
--     quedar archivos de la corrida anterior (CLEANPATH).

------------------------------------------------------------------------------------------
-- 5. Archivo vacio: subir un .BASEENTRADA vacio como
--    s3://dev-651706752126-fwdynbtch-dynamic-batch-source-repository/PP1001000007/tstval9990002-1001000007-2612.BASEENTRADA
--    El SP no debe fallar y las tablas deben quedar vacias.
--    ANOTAR que deja el UNLOAD sin filas en .../emrTemp/PP1001000007/tstval9990002-1001000007-2612/entrada/
--    (nada, o un Parquet sin filas): el script del EMR debe tolerar ambos casos.
------------------------------------------------------------------------------------------
DROP TABLE IF EXISTS bdm_tempo.pp1001_9990002_val;
CREATE TABLE bdm_tempo.pp1001_9990002_val (tipo_id VARCHAR(1), numero_id VARCHAR(11));
CALL bdm_tempo.sp_validacion_cargar_baseentrada('9990002', '900000000', 'PP1001000007', 'tstval', '1001000007', '2612');
SELECT COUNT(*) FROM bdm_tempo.pp1001_9990002_baseentrada;
SELECT COUNT(*) FROM bdm_tempo.pp1001_9990002_baseentrada_inc;

------------------------------------------------------------------------------------------
-- 6. Limpieza
------------------------------------------------------------------------------------------
-- DROP TABLE IF EXISTS bdm_tempo.pp1001_9990001_val;
-- DROP TABLE IF EXISTS bdm_tempo.pp1001_9990001_baseentrada;
-- DROP TABLE IF EXISTS bdm_tempo.pp1001_9990001_baseentrada_inc;
-- DROP TABLE IF EXISTS bdm_tempo.pp1001_9990002_val;
-- DROP TABLE IF EXISTS bdm_tempo.pp1001_9990002_baseentrada;
-- DROP TABLE IF EXISTS bdm_tempo.pp1001_9990002_baseentrada_inc;
