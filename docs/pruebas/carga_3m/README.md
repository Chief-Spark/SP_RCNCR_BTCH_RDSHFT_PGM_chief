# Prueba de volumen del producto 7 (Validación, PP1001000007) con 3 millones de direcciones

Insumos sintéticos y pasos para lanzar el producto 7 completo desde el Framework Batch con
3.000.000 de direcciones y medir el paso de estandarización en EMR Serverless.

> "Producto 7" aquí es **PP1001000007 (Validación)**, el único de los siete que tiene paso EMR:
> estandariza las direcciones del cliente con `address-standardization-j17` y calcula la
> similitud contra las 3 direcciones de Reconocer. El `PP500007.yml` de la rama
> `claude/quirky-cori-369c2q` de `tf_fw_dynbtch_chief` es otra cosa (Explotación, sin EMR, y sus
> SP no existen).

## Archivos

| Archivo | Qué es |
|---|---|
| `generar_direcciones.py` | Generador (solo biblioteca estándar, determinista con `--semilla`) |
| `municipios.csv` | DIVIPOLA pública del DANE: 1.122 municipios y sus centros poblados (sacada de `stndrztn_chief/src/main/resources/colombia/dane_geografia_8.csv`) |
| `probar_emr_local.py` | Corre la lógica del job EMR (`estandarizar_direcciones.py`, sin cambios) en Spark local |

## 1. Generar

```bash
python3 generar_direcciones.py --filas 3000000 --salida salida
# muestra rápida para revisar a ojo:
python3 generar_direcciones.py --filas 1000 --salida muestra --etiquetas
```

Tarda unos 45 s y deja en `salida/` (paquete por defecto `datval9993001-1001000007-2612`):

| Archivo | Tamaño (3M) | Contenido |
|---|---|---|
| `<paquete>.val` | 314 MB | 2.984.827 documentos, ancho fijo de 104 (layout del ejemplo PP0742 del Framework) |
| `<paquete>.BASEENTRADA` | 299 MB | 3.000.000 de líneas de 10 columnas `;` + encabezado (lo descarta el filtro `^[0-9];[0-9]` del SP) |
| `<paquete>.inc` | 0 | vacío |
| `<paquete>.PAR` | 11 B | `DB_DEBUG=1` |
| `resumen.json` | | conteos por categoría y lo que debe decir el `RAISE INFO` de `sp_validacion_cargar_baseentrada` |

Con la semilla por defecto el SP debe reportar: **líneas 3.000.000, válidas 2.985.190,
inconsistentes 14.810, direcciones al EMR ≈ 2.940.697**.

### Qué trae

- **Sin datos de personas reales.** Documentos tipo 1 de 11 dígitos que empiezan por `99`
  (ninguna cédula real tiene 11 dígitos), así que no cruzan con `mat_info_basica`: `persona_id`
  y `direccion_reconocer_1..3` llegan nulos al EMR. Nombres armados al azar, teléfonos en rango
  `555`, correos `@example.com`.
- **Mezcla de formatos** (porcentaje aproximado): urbana estándar 38 %, con complementos (apto,
  torre, interior, conjunto, barrio) 18 %, con letra/BIS/SUR/ESTE 9 %, formato libre (sin espacios,
  minúsculas, puntos, dobles espacios) 7 %, rural (vereda, finca, km vía, corregimiento) 6 %,
  manzana/lote 3,5 %, incompleta 3,5 %, errores de digitación 3 %, avenida con nombre 2,5 %, con
  ciudad dentro del texto 2,5 %, solo barrio 2 %, con referencia ("cerca al parque") 2 %,
  sin dato ("NO REPORTA", "CONOCIDA") 1,5 %, vacía 1 %, caracteres raros/mojibake 0,8 %,
  muy larga (> 300) 0,2 %.
- **Ciudad del cliente en formatos distintos**: nombre con y sin tilde, código DANE con y sin cero,
  "BOGOTA D.C.", vacía. Reparto ponderado por población (Bogotá 16 %, Medellín 5 %, Cali 4,6 %...).
- **0,5 % de líneas con errores de estructura** que el SP manda a `_baseentrada_inc`: un `;` dentro
  de la dirección (11 columnas) o documento no numérico.
- **0,5 % de documentos fuera del `.val`** (`en_val = 0`, no van al EMR).

Opciones útiles: `--direcciones-por-documento 1.3` (varias direcciones por documento),
`--fuera-del-val`, `--solicitud` (cada corrida necesita una solicitud nueva), `--sin-inc`.

## 2. Cargar y lanzar desde el Framework (DEV)

Requisitos antes de lanzar:

1. `PP1001000007.yml` en el bucket de definiciones
   (`dev-651706752126-fwdynbtch-dynamic-batch-definition-repository`) con el paso EMR en el
   nivel 3 (`tipo: emr`, `emr_target: CONTACTDATASTDR_EXEC`, argumentos
   `--entrada emrTemp/PP1001000007/{package_id}/entrada/ --salida emrTemp/PP1001000007/{package_id}/salida/`).
   **Ese YAML no está en ningún repo**: confirmar el que está subido.
2. `estandarizar_direcciones.py`, `similitud_direcciones.py` y los 4 JAR en las rutas del destino
   `CONTACTDATASTDR_EXEC` de `develop/terraform.tfvars`.
3. Los SP `sp_validacion_*` desplegados en DEV.

Subida (PowerShell). El `.val` va **de último** porque es el que dispara el flujo:

```powershell
& {
  $dir = "C:\ruta\a\salida"                      # carpeta donde quedo la salida del generador
  $pq  = "datval9993001-1001000007-2612"
  $dst = "s3://dev-651706752126-fwdynbtch-dynamic-batch-source-repository/PP1001000007"
  foreach ($ext in ".BASEENTRADA", ".inc", ".PAR") {
    aws s3 cp "$dir\$pq$ext" "$dst/$pq$ext"
    if ($LASTEXITCODE -ne 0) { Write-Host "PARA: fallo la subida de $ext" -ForegroundColor Red; return }
  }
  Write-Host "Insumos arriba. Subiendo el .val (dispara el Framework)..." -ForegroundColor Cyan
  aws s3 cp "$dir\$pq.val" "$dst/$pq.val"
  if ($LASTEXITCODE -ne 0) { Write-Host "PARA: fallo la subida del .val" -ForegroundColor Red; return }
  Write-Host "OK: .val subido $(Get-Date -Format o)" -ForegroundColor Green
}
```

## 3. Qué medir

| Dónde | Qué anotar |
|---|---|
| SF dinámica, historial | Duración de cada nivel: carga del `.val`, `sp_validacion_cargar_baseentrada`, paso EMR, `sp_validacion_cargar_estandarizacion`, hojas, Glue |
| `RAISE INFO` de `sp_validacion_cargar_baseentrada` | Que cuadre con `resumen.json` |
| EMR Studio / `get-job-run` (cuenta 147) | `totalExecutionDurationSeconds`, `billedResourceUtilization` (vCPU-h, GB-h), espera en cola (`SCHEDULED` → `RUNNING`), número de ejecutores, tareas del stage del `java_method` |
| S3 `emrTemp/PP1001000007/<paquete>/` | Número y tamaño de los Parquet de `entrada/` (los deja el UNLOAD, uno por slice) y de `salida/` |
| Redshift | Filas de `bdm_tempo.pp1001_9993001_dir_std` = direcciones al EMR |
| Glue output_merge / alistamiento | Duración y si entregó `.xlsx` o CSV (una hoja de más de 1.048.575 filas se entrega como CSV) |

## 4. Medición local (13-dic-2026)

Sobre los 3M generados, en una máquina de 4 núcleos:

- JAR solo (`SimpleAddressProcessor.standardizeRawToLocationJson`): **26.000 direcciones/s por
  núcleo**, 130.000/s con 4 hilos, cero excepciones en 400.000 llamadas concurrentes.
- Job completo en Spark local (`probar_emr_local.py`, `local[4]`): 2.970.186 filas estandarizadas,
  similitud calculada y Parquet escrito en **141 s**. Ninguna `contactstandardized` nula.

## 5. Diagnóstico de la lógica EMR para 3M

**Conclusión: el paso EMR aguanta 3M sin cambios.** El cómputo total es de unos 10 minutos-núcleo;
en EMR Serverless pesa más el arranque de la aplicación que el trabajo.

Lo que está bien:

- La estandarización corre dentro de la JVM con `java_method` (no hay UDF de Python ni ida y vuelta
  a Python por fila). El procesador es estático, se inicializa una vez por ejecutor (0,3 s) y es
  seguro con varios hilos.
- No hay `collect`, `toPandas` ni joins: es un `select` fila a fila más tres `levenshtein`.
- Lee y escribe Parquet; `overwrite` hace idempotente el reintento.

Riesgos y qué mirar:

1. **Paralelismo atado al número de archivos de entrada.** El UNLOAD deja un Parquet por slice de
   Redshift y Spark arma pocas tareas con archivos pequeños (en local: 8 archivos → 4 tareas).
   Con 4 tareas el job tarda unos 2,5 min; con 1 sola, unos 10. Si la medición lo muestra, el
   arreglo es un `repartition()` antes del `java_method` (cambio en `estandarizar_direcciones.py`,
   pendiente de aprobar).
2. **`spark_submit_parameters` no fija ejecutores ni memoria.** Corre con los valores por defecto
   de EMR Serverless (asignación dinámica). Para 3M sobra; conviene acotar
   `spark.dynamicAllocation.maxExecutors` para no chocar con la cuota de vCPU concurrentes de la
   cuenta 147 si coincide con otro job.
3. **`count()` antes de escribir** lee la entrada dos veces. Cuesta segundos; no vale la pena tocarlo.
4. **Timeout**: 7.200 s por intento (default del Framework) y hasta 4 intentos. Sobra.
5. **Costo**: del orden de centavos de dólar por corrida (unos minutos de driver + 3 ejecutores).

Los cuellos probables de la corrida completa están **fuera del EMR**:

- `COPY` de un `.BASEENTRADA` de 299 MB y un `.val` de 314 MB sin comprimir, cada uno en un solo
  archivo (Redshift no reparte un archivo único entre slices).
- `ROW_NUMBER() OVER (ORDER BY ...)` sin partición, dos veces sobre 3M (orden global).
- UNLOAD de las hojas con `PARALLEL OFF` (un solo archivo escrito en serie).
- Excel: si una hoja pasa de 1.048.575 filas, el alistamiento entrega CSV en lugar de `.xlsx`
  (comportamiento de `capacidad_excel.py`). Con documentos sintéticos que no están en las MAT,
  casi todo cae en una sola hoja.
