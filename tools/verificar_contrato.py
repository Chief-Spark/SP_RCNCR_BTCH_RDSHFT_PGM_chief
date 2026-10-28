#!/usr/bin/env python3
"""Verifica que los 18 SP reproducen el contrato de los Excel, y publica el
mapa de columnas.

Es el chequeo que de verdad prueba "reproducible": lee la lista del SELECT
final de cada SP generado y la compara, en numero Y EN ORDEN, con la hoja de
Excel correspondiente. Un reordenamiento silencioso de columnas es el fallo
que ni Jenkins ni validar.sh verian: el despliegue pasa y el CSV sale mal.

De paso escribe docs/MAPA_COLUMNAS.md, que es lo que necesita quien consuma el
CSV: la cabecera que emite el UNLOAD esta en snake_case y no con la prosa de
la fila 2 del Excel, porque esa prosa tiene nombres repetidos (en Esencial,
'Fecha repordato desde' aparece 10 veces) y Redshift no admite dos columnas
con el mismo nombre.

Uso: python3 verificar_contrato.py contrato_columnas.json ../deploy/redshift [../docs]
"""
import json
import os
import re
import sys

# Se reutiliza la clasificacion del generador para poder comparar la SECUENCIA
# de identificadores, no solo el conteo. Asi el chequeo detecta un fichero
# editado a mano o quedado atras respecto al contrato, que es el riesgo real:
# los .sql son artefactos versionados.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_sps_explotacion import clasificar  # noqa: E402

ORDEN_PRODUCTO = {
    "esencial": 1, "ampliado": 2, "avanzado": 3,
    "conocimiento_cliente": 4, "digital": 5, "entorno": 6,
}
ORDEN_VARIANTE = {"con_datos": 1, "sin_datos": 2, "inconsistencias": 3}
TITULO_HOJA = {
    "con_datos": "Con datos ubicacion",
    "sin_datos": "Sin datos de ubicacion",
    "inconsistencias": "Inconsistencias",
}


def columnas_del_sp(ruta_sql, clave):
    """Identificadores del SELECT que alimenta la tabla _out, en orden."""
    with open(ruta_sql, encoding="utf-8") as fichero:
        texto = fichero.read()

    marca = f"CREATE TABLE bdm_tempo.stg_exp_{clave}_out"
    inicio = texto.find(marca)
    if inicio < 0:
        raise SystemExit(f"{ruta_sql}: no se encontro la tabla de salida")
    corte = texto.find(f"FROM bdm_tempo.stg_exp_{clave}_doc d", inicio)
    if corte < 0:
        raise SystemExit(f"{ruta_sql}: no se encontro el FROM de la tabla de salida")

    bloque = texto[inicio:corte]
    # Una columna por linea, siempre terminada en 'AS <identificador>'
    return re.findall(r"\bAS\s+([a-z0-9_]+)\s*,?\s*$", bloque, re.MULTILINE)


def main():
    contrato_json = sys.argv[1]
    base_sql = sys.argv[2]
    base_docs = sys.argv[3] if len(sys.argv) > 3 else None

    with open(contrato_json, encoding="utf-8") as fichero:
        contrato = json.load(fichero)

    errores = []
    lineas_doc = [
        "# Mapa de columnas de la Explotacion Reconocer",
        "",
        "Generado por `tools/verificar_contrato.py`. **No editar a mano.**",
        "",
        "Relaciona cada columna del Excel de producto con el nombre que lleva en",
        "la cabecera del CSV que emite el `UNLOAD`. El orden de esta tabla es el",
        "orden de las columnas del CSV.",
        "",
        "La cabecera va en snake_case y no con la prosa de la fila 2 del Excel",
        "porque esa prosa repite nombres -- en Esencial, `Fecha repordato desde`",
        "aparece diez veces -- y Redshift no admite dos columnas homonimas.",
        "",
    ]

    for producto in sorted(ORDEN_PRODUCTO, key=ORDEN_PRODUCTO.get):
        datos = contrato[producto]
        for variante in ("con_datos", "sin_datos", "inconsistencias"):
            esperadas = datos["hojas"][variante]
            clave = f"{producto}_{variante}"
            fichero = (f"{ORDEN_PRODUCTO[producto]}_{ORDEN_VARIANTE[variante]}"
                       f"_sp_{producto}_{variante}.sql")
            obtenidas = columnas_del_sp(f"{base_sql}/SQL/{fichero}", clave)

            salida, _, _, _ = clasificar(esperadas, variante)
            previstas = [ident for ident, _ in salida]

            fallos_fichero = []
            if len(obtenidas) != len(esperadas):
                fallos_fichero.append(f"{len(obtenidas)} columnas en el SP "
                                      f"y {len(esperadas)} en el Excel")
            if len(set(obtenidas)) != len(obtenidas):
                repetidas = sorted({c for c in obtenidas if obtenidas.count(c) > 1})
                fallos_fichero.append(f"identificadores repetidos: {repetidas}")
            if obtenidas != previstas:
                for indice, (visto, previsto) in enumerate(zip(obtenidas, previstas), 1):
                    if visto != previsto:
                        fallos_fichero.append(
                            f"columna {indice}: el SP tiene {visto!r} y el "
                            f"contrato pide {previsto!r}")
                        break
                else:
                    fallos_fichero.append("la secuencia de columnas no coincide")

            errores += [f"{fichero}: {m}" for m in fallos_fichero]
            estado = "FALLO" if fallos_fichero else "OK"
            print(f"  {estado:5s} {fichero:48s} {len(obtenidas):3d}/{len(esperadas):3d} columnas")

            lineas_doc += [
                f"## {datos['codigo']} / {producto} / hoja \"{TITULO_HOJA[variante]}\"",
                "",
                f"{len(esperadas)} columnas. Fuente: `{datos['excel']}`.",
                "",
                "| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |",
                "|---|---|---|---|---|---|",
            ]
            for indice, (columna, ident) in enumerate(zip(esperadas, obtenidas), 1):
                origen = columna["origen"] or "(sin origen)"
                lineas_doc.append(
                    f"| {indice} | {columna['celda']} | {columna['grupo']} "
                    f"| {columna['nombre']} | `{ident}` | `{origen}` |")
            lineas_doc.append("")

    if base_docs:
        os.makedirs(base_docs, exist_ok=True)
        destino = f"{base_docs}/MAPA_COLUMNAS.md"
        with open(destino, "w", encoding="utf-8", newline="\n") as fichero:
            fichero.write("\n".join(lineas_doc))
        print(f"\nmapa de columnas en {destino}")

    if errores:
        print("\n".join(f"FALLO : {e}" for e in errores))
        raise SystemExit(1)
    print("\ncontrato verificado: 18 SP cuadran en numero y orden con los 6 Excel")


if __name__ == "__main__":
    main()
