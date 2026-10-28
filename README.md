# SP_RCNCR_BTCH_RDSHFT_PGM_chief — Explotación Reconocer

Paquete **`type: program`**, **`order: 2`**. Segundo de los tres repositorios
de despliegue a Redshift de la Explotación Reconocer. **`strct` se despliega
antes.**

La Explotación toma un `.val` con una lista de documentos (tipo y número) y
produce, por cada uno de los seis productos, los tres CSV que el job Glue del
Framework Batch consolida.

## Los 18 procedimientos

| Producto | Código | Con datos | Sin datos | Inconsistencias |
|---|---|---|---|---|
| Esencial | `PP500001` | 118 col. | 14 col. | 9 col. |
| Ampliado | `PP500002` | 198 col. | 14 col. | 11 col. |
| Avanzado | `PP500003` | 163 col. | 14 col. | 11 col. |
| Conocimiento del cliente | `PP500004` | 79 col. | 12 col. | 11 col. |
| Digital | `PP500005` | 72 col. | 14 col. | 11 col. |
| Entorno | `PP500006` | 93 col. | 14 col. | 11 col. |

Todos en `bdm_tempo`, con la firma de seis `VARCHAR` del Framework Batch y el
nombre que ya figuraba en los YAML de proceso
(`bdm_tempo.sp_esencial_con_datos`, …). **Validación (producto 7) queda
fuera**; su YAML existe pero sus tres SP no.

Más cuatro ficheros de infraestructura:

| Script | Para qué |
|---|---|
| `00_fn_exp_resolver_param.sql` | normaliza MODO/LOTE/FECHA |
| `01_sp_exp_control_abrir_cerrar.sql` | abre y cierra la fila de `exp_control` |
| `02_sp_exp_unload.sql` | **el único sitio** que compone la ruta S3 y ejecuta el `UNLOAD` |
| `03_sp_exp_cargar_solicitud.sql` | nivel 1 de los 7 procesos: carga el `.val` y resuelve cada documento |

El cargador es **uno para los siete productos**: el código de proceso lo
deduce de `in_path_archivo`, que trae la carpeta S3 del `.val`.

## Los 18 SP son generados — no editarlos a mano

Entre 9 y 198 columnas por fichero, en un orden que fija el Excel.
Transcribirlas a mano es garantizar un desajuste, así que se generan:

```bash
# 1. Extraer el contrato de los seis Excel (solo si los Excel cambian)
python3 tools/extraer_contrato.py <carpeta_con_los_xlsx> tools/contrato_columnas.json

# 2. Regenerar los 18 SP, sus reversos y los dos .par
python3 tools/gen_sps_explotacion.py tools/contrato_columnas.json deploy/redshift

# 3. Verificar contra el contrato y publicar el mapa de columnas
python3 tools/verificar_contrato.py tools/contrato_columnas.json deploy/redshift docs

# 4. Chequeos de despliegue
./validar.sh
```

El paso 3 compara **número y orden** de columnas contra los Excel. Es el único
chequeo que detecta un reordenamiento: ni Jenkins ni `validar.sh` lo verían,
porque el despliegue pasa y el CSV sale mal. `tools/` no viaja a Bitbucket.

## Uso

Los `CALL` de prueba están en el repo `dt`
(`run_explotacion_<producto>.sql`). En producción los emite el Framework:

```sql
CALL bdm_tempo.sp_exp_cargar_solicitud('1','9999','PP500001esencial','reconocerval','20261028','2610');
CALL bdm_tempo.sp_esencial_con_datos  ('1','9999','PP500001esencial','reconocerval','20261028','2610');
```

## La salida: qué escribe cada SP, y dónde

**El Framework no hace `UNLOAD`, no hace `SELECT` y no lee tablas: solo emite
`CALL`.** El fichero lo escribe el SP, y el Glue lo busca exactamente en:

```
s3://<bucket_salida>/<prefijo_salida>
   <nemotecnico><solicitud>-<facturacion>-<fecha>_<sufijo>/
   <nemotecnico><solicitud>.<sufijo sin puntos>
```

con `<sufijo>` = `PP5000NN.CONDATOS` | `.SINDATOS` | `.INCONSIS`. Si la carpeta
no existe o está vacía, el Glue registra `No files found in folder` y el
fichero nunca llega a destino.

El `UNLOAD` va con `FORMAT AS CSV`, `HEADER`, `PARALLEL ON`, `ALLOWOVERWRITE`
y el delimitador de `exp_config` (`;` por defecto). `PARALLEL ON` es
deliberado: produce nombres `<slice4>_part_<nn>`, los únicos que el Glue sabe
ordenar.

## La cabecera del CSV no es la prosa del Excel

Va en `snake_case`. No puede ser la fila 2 del Excel porque esa fila repite
nombres — en Esencial, `Fecha repordato desde` aparece diez veces — y Redshift
no admite dos columnas homónimas. **La correspondencia completa está en
`docs/MAPA_COLUMNAS.md`**, con la celda, el grupo, el nombre del Excel, la
columna del CSV y el origen `ALIAS.COLUMNA` de cada una de las 869 columnas.

## Límites conocidos, para no descubrirlos en producción

- **El Glue del Framework no produce `.xlsx`: concatena bytes.** La salida son
  tres CSV por producto. El libro de tres hojas que muestran los Excel
  necesita un paso fuera de este Framework.
- **Las ranuras de teléfono, celular y correo saldrán vacías hoy.** El ranking
  sale de `UBICA.ORDEN`, que es lo que dice la celda del Excel, y en la vía
  real `mat_info_ubicacion.clase` es `DIR` en el 100%.
- **`CONTA.*` sale NULL** salvo `FECHA_ULTIMO_CONTACTO` y `REPORTADO_POR`: el
  hecho no se midió. Son 47 columnas de Avanzado.
- **`MOVIL.*` y `PTOIN.*` salen NULL**: ambas tablas tienen 0 filas hoy.
- **Sarlaft (7 columnas de Conocimiento) sale NULL**: el Excel dice "Por
  definir" y no hay origen.
- **`Codigo DANE ciudad` y `Codigo DANE departamento`** apuntan en el Excel a
  la misma columna, y así se proyectan. Lo probable es que el departamento
  sean los 2 primeros dígitos del DANE de 5; sin confirmar.
- **El layout del `.val` de Reconocer está pendiente**: `exp_config` lleva de
  semilla el de PP0742. Si difiere, es un `UPDATE`, no un redespliegue.

## Dos prerrequisitos que no están en el código

1. **`mnemotecnicos.csv`** (bucket de definiciones del Framework) necesita una
   fila por `client_id`, o el Builder aborta con `NITNotFoundError`. El
   `client_id` debe casar `([\D]+val)`: **sin dígitos antes de `val`**.
2. **El destino `RECONOCER` está comentado** en
   `tf_fw_dynbtch_chief/develop/terraform.tfvars:79-89`. Sin descomentarlo,
   `pipeline: RECONOCER` no resuelve y el Builder cae al default `ALPHA`,
   donde estos SP no existen. Requiere que exista el rol remoto y un
   `terraform apply`.

## Antes de empujar

```bash
python3 tools/verificar_contrato.py tools/contrato_columnas.json deploy/redshift docs
./validar.sh
```

## Traslado a Bitbucket

GitHub es el repositorio de trabajo; **Bitbucket es el de despliegue y es el que
Jenkins construye**. Al trasladar viaja **solo**:

```
deploy/redshift/
.jenkins.yml
```

No viajan `docs/`, `tools/`, `validar.sh`, `README.md` ni `CLAUDE.md`.

Después de empujar a Bitbucket, verifica el **remoto**, no el índice local:

```bash
git ls-tree -r --name-only origin/<rama> -- deploy/redshift | wc -l
```

`git ls-files` lee tu índice local y **no sirve**: Jenkins construye lo que hay
en el remoto.

El orden de despliegue en Jenkins es `strct` → `pgm` → `dt`, y no es una
convención: si se invierte, el `CREATE PROCEDURE` pasa igual (Redshift difiere
la semántica) y revienta en la primera invocación con
`relation ... does not exist`.

## Documentación

- `CLAUDE.md` — bitácora: convenciones, trampas de Redshift, decisiones
  tomadas y puntos abiertos.
- `docs/MAPA_COLUMNAS.md` — las 869 columnas de los seis Excel con su columna
  de CSV y su origen.
