#!/usr/bin/env python3
"""Corre la logica del paso EMR de PP1001000007 en Spark local sobre un .BASEENTRADA sintetico.

Sirve para medir antes de gastar una corrida en AWS. Usa sin cambios estandarizar() y leer_entrada()
de tf_fw_dynbtch_chief/src/dynamicBatchEmr/estandarizar_direcciones.py.

Requisitos: pip install pyspark==3.5.1, Java 17, y el JAR address-standardization + jackson.
  python3 probar_emr_local.py --baseentrada salida/<paquete>.BASEENTRADA \
      --job-dir ../../../../tf_fw_dynbtch_chief/src/dynamicBatchEmr \
      --jars address-standardization-j17-1.1.3.jar,jackson-databind.jar,jackson-core.jar,jackson-annotations.jar
"""
import argparse
import os
import sys
import time

p = argparse.ArgumentParser()
p.add_argument("--baseentrada", required=True)
p.add_argument("--job-dir", required=True)
p.add_argument("--jars", required=True)
p.add_argument("--nucleos", default="4")
p.add_argument("--archivos-entrada", type=int, default=8, help="Archivos Parquet de entrada (imita los slices del UNLOAD)")
p.add_argument("--trabajo", default="/tmp/pp7_emr_local")
a = p.parse_args()

sys.path.insert(0, os.path.abspath(a.job_dir))
from pyspark.sql import SparkSession, functions as F  # noqa: E402
import estandarizar_direcciones as job  # noqa: E402

spark = (SparkSession.builder.master(f"local[{a.nucleos}]").config("spark.jars", a.jars)
         .config("spark.driver.memory", "4g").config("spark.ui.enabled", "false").getOrCreate())
spark.sparkContext.setLogLevel("ERROR")
entrada, salida = os.path.join(a.trabajo, "entrada"), os.path.join(a.trabajo, "salida")

# Mismo esquema que el UNLOAD de sp_validacion_cargar_baseentrada (persona_id y direccion_reconocer_N nulos:
# los documentos sinteticos no existen en mat_info_basica).
raw = spark.read.option("sep", ";").option("header", True).csv(a.baseentrada)
nulo = F.lit(None).cast("string")
(raw.where(F.col("direccion").isNotNull())
    .select(F.monotonically_increasing_id().alias("id_registro"), F.lit(None).cast("bigint").alias("persona_id"),
            "direccion", "ciudad_direccion", "departamento_direccion",
            nulo.alias("direccion_reconocer_1"), nulo.alias("direccion_reconocer_2"), nulo.alias("direccion_reconocer_3"))
    .repartition(a.archivos_entrada).write.mode("overwrite").parquet(entrada))

t = time.time()
df = job.leer_entrada(spark, entrada)
print(f"filas {df.count()} particiones {df.rdd.getNumPartitions()}")
job.estandarizar(df).write.mode("overwrite").parquet(salida)
print(f"estandarizacion + similitud + escritura: {time.time() - t:.1f} s con {a.nucleos} nucleos")
out = spark.read.parquet(salida)
out.groupBy("contactstandardizedscore").count().orderBy(F.desc("count")).show(15)
