# Explotacion Reconocer -- repo PGM (sp_rcncr_btch_rdshft_pgm_chief)

Segundo de los tres repos de despliegue a Redshift de la **Explotacion
Reconocer**: dado un `.val` con una lista de documentos, producir los CSV de
los seis productos (Esencial, Ampliado, Avanzado, Conocimiento del cliente,
Digital, Entorno).

| Orden | Repo | `type` | Que contiene |
|---|---|---|---|
| 1 | `sp_rcncr_btch_rdshft_strct_chief` | `struct` | Solo DDL: config, control y solicitud |
| **2** | `sp_rcncr_btch_rdshft_pgm_chief` | `program` | **Este.** Solo procedimientos |
| 3 | `sp_rcncr_btch_rdshft_dt_chief` | `data` | Runners y validaciones |

**`strct` se despliega ANTES.** Si se invierte, el `CREATE PROCEDURE` pasa
igual (Redshift difiere la semantica) y revienta en la primera invocacion con
`relation ... does not exist`.

## LOS 18 SP SON GENERADOS. NO EDITARLOS A MANO.

Los ficheros `N_M_sp_*.sql` los produce `tools/gen_sps_explotacion.py` a
partir de `tools/contrato_columnas.json`, que a su vez lo extrae
`tools/extraer_contrato.py` de los seis Excel de producto. Son entre 9 y 198
columnas por fichero, en un orden que lo fija el Excel: transcribirlas a mano
es garantizar un desajuste.

```bash
# 1. Re-extraer el contrato (solo si cambian los Excel)
python3 tools/extraer_contrato.py <carpeta_con_los_xlsx> tools/contrato_columnas.json

# 2. Regenerar los 18 SP, sus reversos y los dos .par
python3 tools/gen_sps_explotacion.py tools/contrato_columnas.json deploy/redshift

# 3. Verificar que lo generado cuadra con el contrato, y publicar el mapa
python3 tools/verificar_contrato.py tools/contrato_columnas.json deploy/redshift docs

# 4. Chequeos de despliegue
./validar.sh
```

`verificar_contrato.py` compara **numero Y ORDEN** de columnas contra el
Excel. Es el unico chequeo que detecta un reordenamiento: ni Jenkins ni
`validar.sh` lo verian, porque el despliegue pasa y el CSV sale mal.

`tools/` no viaja a Bitbucket.

## Que contiene el paquete

Cuatro ficheros de infraestructura y los 18 SP:

| Fichero | Para que |
|---|---|
| `00_fn_exp_resolver_param.sql` | normaliza MODO/LOTE/FECHA. UDF SQL, no plpgsql: las UDF SQL de Redshift no admiten `SELECT ... FROM` (`0A000`) |
| `01_sp_exp_control_abrir_cerrar.sql` | abre y cierra la fila de `exp_control` |
| `02_sp_exp_unload.sql` | **el unico sitio** que compone la ruta S3 y ejecuta el `UNLOAD` |
| `03_sp_exp_cargar_solicitud.sql` | nivel 1 de los 7 procesos: carga el `.val` y resuelve cada documento |
| 18 x `N_M_sp_<producto>_<variante>.sql` | una hoja de Excel cada uno |

**El cargador es uno para los siete productos.** El codigo de proceso se
deduce de `in_path_archivo`, que trae la carpeta S3 del `.val`
(`PP500001esencial` -> `PP500001`), asi que el nivel 1 de los 7 YAML nombra el
mismo procedimiento.

## El contrato con el Framework Batch, que es lo que mas sorprende

**El Framework no hace `UNLOAD`, no hace `SELECT` y no lee tablas: solo emite
`CALL`.** El fichero lo escribe el SP, y el Glue lo busca exactamente en:

```
s3://<bucket_salida>/<prefijo_salida>
   <nemotecnico><solicitud>-<facturacion>-<fecha>_<sufijo>/
   <nemotecnico><solicitud>.<sufijo sin puntos>
```

Si la carpeta no existe o esta vacia, el Glue registra
`No files found in folder` y el fichero nunca llega a destino.

- `PARALLEL ON` es deliberado: produce nombres `<slice4>_part_<nn>`, los
  unicos que el Glue sabe ordenar (su regex es `(\d{4})_part_(\d+)`).
- `HEADER` obliga a `cabeceras: true` en el YAML. Si no coinciden, se duplican
  cabeceras a mitad de fichero o se pierde la primera fila de datos.
- `FORMAT AS CSV` y no `ADDQUOTES`: entrecomilla segun RFC 4180, que es lo que
  necesitan direcciones y nombres con el delimitador o una comilla dentro.

## El pivote, y por que no se escribe de la forma obvia

"La ciudad del Telefono 3 de este documento" pide una subconsulta escalar
correlacionada en la lista del `SELECT`, y Redshift la rechaza **en
ejecucion** con `XX000: This type of correlated subquery pattern is not
supported`: compila, se despliega verde y revienta en el primer `CALL`.

El patron obligado son dos pasos: una tabla de staging con
`ROW_NUMBER() OVER (PARTITION BY info_basica, clase ORDER BY orden NULLS LAST, id)`
y despues un pivote con `MAX(CASE WHEN clase = 'TEL' AND rn = 3 THEN ... END)`.

## Lo que se decidio y conviene no volver a discutir

- **El ranking de las ranuras sale de `UBICA.ORDEN`, no de
  `score_ordenamiento`.** Es lo que dice la celda del Excel. Consecuencia
  conocida: en la via real `mat_info_ubicacion.clase` es `DIR` en el 100%, asi
  que hoy las ranuras de TEL, CEL y EMAIL saldran vacias. La alternativa
  (`score_ordenamiento` + `bdm_tempo.v_xpm_contacto_canal`, unidas por
  `(cod_dw_persona_ubic, canal)`, con `EMA` != `EMAIL`) se descarto por
  apartarse del contrato.
- **`Tipo id` y `Numero id` salen de la solicitud**, no de las MAT: asi la
  fila existe aunque `BASIC` no resuelva, y las tres hojas particionan el
  `.val`. El Excel es incoherente en esas dos columnas (`BASIC.*` en Esencial,
  `UBICA.*` en los otros cinco).
- **Los SP viven en `bdm_tempo`** (es lo que nombran los YAML) y las `mat_*`
  se leen de `bdm_datos`. Cada SP referencia las MAT con **esquema explicito**
  y nunca via `search_path`, de modo que si en el Productor cuelgan de
  `bdm_tempo` el cambio es un reemplazo de literal en los 18 ficheros.

## Puntos abiertos, escritos para no re-descubrirlos

- **`Codigo DANE ciudad` y `Codigo DANE departamento`** apuntan en el Excel a
  la **misma** `UBICA.CODIGO_DANE`. Se proyecta el mismo valor en las dos,
  literal al contrato. Lo probable es que el departamento sean los 2 primeros
  digitos del DANE de 5. **Sin confirmar.**
- **Las causales de inconsistencia son una propuesta**: el Excel no las
  define. Solo `NO_RESUELTO` y `NOM_VACIO` son bloqueantes, y lo son por el
  dato real: `fecha_expedicion` falta en el 98,5% de QA y `genero` en el 34%,
  asi que bloquear por ellas vaciaria las otras dos hojas. Cambiarlo es un
  `UPDATE` de `exp_causal_inconsistencia.bloqueante`.
- **Sarlaft (5 ingresos + 2 egresos de Conocimiento) sale NULL**: el Excel
  dice "Por definir" y no hay origen.
- **`CONTA.*` sale NULL** salvo `FECHA_ULTIMO_CONTACTO` y `REPORTADO_POR`: el
  hecho no se midio. Afecta a 47 columnas de Avanzado.
- **`MOVIL.*` y `PTOIN.*` salen NULL**: ambas tablas tienen 0 filas hoy. Los
  `JOIN` son `LEFT` a proposito.
- **`ACTEC` (`mat_info_actividad_economica`) no la usa ningun Excel.** `CIIU` y
  `Actividad economica` salen de `BASIC`.
## Reglas que no se negocian

1. **Rama `claude/quirky-cori-369c2q`.** Nunca empujar a otra sin permiso
   explicito. No crear pull requests salvo peticion expresa.
2. **La firma de los SP que invoca el Framework Batch son SEIS parametros
   VARCHAR**, en este orden: `in_solicitud`, `in_nit_suscriptor`,
   `in_path_archivo`, `in_nemotecnico` (client_id), `in_id_facturacion`
   (billing_id) e `in_fecha_ejecucion` (year_month). Los tres primeros no se
   usan en la explotacion y aun asi forman parte de la firma. El `CALL` que
   arma el Framework es POSICIONAL
   (`tf_fw_dynbtch_chief`, `step_function_definition_builder.py:93`): cambiar
   el orden cambia el significado de cada parametro.
3. **`NONATOMIC` en toda la cadena de `CALL`.** Mezclar modos rompe con
   `P0001: created in one transaction mode cannot be invoked from another`.
4. **El reverso de un procedimiento es
   `DROP PROCEDURE nombre(<firma exacta>);` SIN `IF EXISTS`** -- Redshift da
   `syntax error at or near "EXISTS"`. La firma del `DROP` repite la del
   `CREATE` caracter por caracter, y un `INOUT BIGINT` se escribe `BIGINT`.
   Tablas y vistas si usan `IF EXISTS`.
5. **UTF-8 sin BOM y ASCII sin acentos dentro de `deploy/`.** `docs/` y
   `README.md` quedan fuera a proposito (son prosa en castellano).
6. **Nunca `GRANT ... TO PUBLIC`. Nunca `DROP SCHEMA ... CASCADE`**:
   `bdm_datos` y `bdm_tempo` son compartidos.
7. **`./validar.sh` antes de empujar.** Sale distinto de cero si algo falla.

## El pipeline ejecuta DPLY DOS veces por build

`RLLBCK_PRECHECK -> DDL_1 -> DPLY -> DDL_2 -> RLLBCK_FINAL -> DDL_3 -> compare -> DPLY`

Entre las dos pasadas corre un rollback completo. Consecuencias: todo tiene
que ser idempotente (`CREATE OR REPLACE`, `CREATE TABLE IF NOT EXISTS`,
`INSERT ... WHERE NOT EXISTS`, `DELETE` acotado + `INSERT`), y la primera
pasada puede salir verde y la segunda fallar.

## El traslado a Bitbucket

GitHub es el repo de trabajo; **Bitbucket es el repo de despliegue y es el que
Jenkins construye**. Al trasladar va **solo** `deploy/redshift/` y el
`.jenkins.yml`. No van `docs/`, ni `tools/`, ni `validar.sh`, ni `README.md`,
ni este archivo.

Despues de empujar a Bitbucket, verificar el REMOTO y no el indice local:

```bash
git ls-tree -r --name-only origin/<rama> -- deploy/redshift | wc -l
```

`git ls-files` lee el indice local y no sirve: Jenkins construye lo que hay en
el remoto.

## Trampas de Redshift que el motor no avisa a tiempo

| Trampa | Que pasa |
|---|---|
| `DELTA`, `RAW`, `ENCODE`, `TOP`, `TAG`, `PERCENT`, `SYSDATE`, `DISTKEY`, `SORTKEY` son reservadas | `AS delta` compila en PostgreSQL y Redshift lo rechaza al desplegar |
| `RAISE` admite VARIABLES, no expresiones | `RAISE INFO %, COALESCE(a,b)` es error de sintaxis en el propio `CREATE` |
| Subconsulta escalar correlacionada en la lista del `SELECT` | se rechaza EN EJECUCION: `XX000: This type of correlated subquery pattern is not supported`. El despliegue pasa igual |
| `EXISTS` no vale en la lista del `SELECT` | en el `WHERE` si |
| `SUM()` sobre cero filas devuelve `NULL`, no 0 | guardar con `COUNT(*) = 0` primero |
| `ORDER BY ... DESC` pone `NULLS FIRST` por defecto | escribir `NULLS LAST` explicito |
| `COUNT(DISTINCT)` no vale como funcion de ventana | usar `MIN()/MAX() OVER` |
| `VARCHAR(n)` son n BYTES y `LEFT()` corta CARACTERES | acotar con `CAST` al ancho destino; el motor no trunca, lanza `XX000: Value too long` |
| `UPDATE ... FROM`: el destino no admite alias | |
| `REPLACE(x, NULL, '')` devuelve `NULL` | |
| `generate_series` es leader-node only | |
| El `DISTKEY` tiene que ser una columna de la lista del `SELECT`, no un alias | |
| El `CAST` de la primera rama de un `UNION ALL` fija el tipo del nodo | |
| Las UDF SQL no admiten `SELECT ... FROM` | error `0A000` |
| Una comilla simple sin escapar en un literal deja la tabla VACIA sin error | contar filas despues de desplegar |

