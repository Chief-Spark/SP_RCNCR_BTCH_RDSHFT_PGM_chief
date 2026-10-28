#!/usr/bin/env python3
"""Extrae el contrato de columnas de los 6 Excel de producto Reconocer.

Entrada : carpeta con los ficheros Reconocer_*.xlsx
Salida  : contrato_columnas.json

Estructura de las hojas (verificada contra los 6 ficheros):
  'Con datos ubicacion' / 'Sin datos de ubicacion'
      fila 1 = grupo, fila 2 = nombre de columna, fila 3 = origen ALIAS.COLUMNA
  'Inconsistencias'
      fila 1 = nombre de columna, fila 2 = origen
Las columnas con nombre vacio son resto de formato y NO son contrato.

Uso: python3 extraer_contrato.py <carpeta_excel> <salida.json>
"""
import json
import re
import sys

import openpyxl
from openpyxl.utils import get_column_letter

# Nombre de fichero -> (codigo de proceso, clave interna)
PRODUCTOS = [
    ("Reconocer_Esencial.xlsx",                  "PP500001", "esencial"),
    ("Reconocer_Ampliado.xlsx",                  "PP500002", "ampliado"),
    ("Reconocer_Avanzado.xlsx",                  "PP500003", "avanzado"),
    ("Reconocer_Conocimiento del cliente.xlsx",  "PP500004", "conocimiento_cliente"),
    ("Reconocer_Digital.xlsx",                   "PP500005", "digital"),
    ("Reconocer_Entorno.xlsx",                   "PP500006", "entorno"),
]

HOJAS = {
    "Con datos ubicación":    "con_datos",
    "Sin datos de ubicación": "sin_datos",
    "Inconsistencias":        "inconsistencias",
}


def limpiar(valor):
    if valor is None:
        return ""
    return re.sub(r"\s+", " ", str(valor)).strip()


def leer_hoja(ws, es_inconsistencias):
    filas = [list(f) for f in ws.iter_rows(min_row=1, max_row=3, values_only=True)]
    if not filas:
        return []
    ancho = max(len(f) for f in filas)

    def celda(indice_fila, columna):
        if indice_fila >= len(filas):
            return ""
        fila = filas[indice_fila]
        return limpiar(fila[columna]) if columna < len(fila) else ""

    # Inconsistencias no tiene fila de grupo
    idx_grupo, idx_nombre, idx_origen = (None, 0, 1) if es_inconsistencias else (0, 1, 2)

    columnas = []
    grupo_actual = ""
    for columna in range(ancho):
        if idx_grupo is not None:
            grupo = celda(idx_grupo, columna)
            if grupo:
                grupo_actual = grupo
        nombre = celda(idx_nombre, columna)
        if not nombre:
            continue  # resto de formato: sin cabecera no hay contrato
        columnas.append({
            "celda":  get_column_letter(columna + 1),
            "grupo":  grupo_actual,
            "nombre": nombre,
            "origen": celda(idx_origen, columna),
        })
    return columnas


def main():
    carpeta, salida = sys.argv[1], sys.argv[2]
    contrato = {}
    for fichero, codigo, clave in PRODUCTOS:
        libro = openpyxl.load_workbook(f"{carpeta}/{fichero}", read_only=True, data_only=True)
        hojas = {}
        for titulo, destino in HOJAS.items():
            if titulo not in libro.sheetnames:
                raise SystemExit(f"{fichero}: falta la hoja {titulo!r}")
            hojas[destino] = leer_hoja(libro[titulo], destino == "inconsistencias")
        libro.close()
        contrato[clave] = {"codigo": codigo, "excel": fichero, "hojas": hojas}

    with open(salida, "w", encoding="utf-8") as destino:
        json.dump(contrato, destino, ensure_ascii=False, indent=1, sort_keys=False)

    for clave, datos in contrato.items():
        conteos = " ".join(f"{h}={len(c)}" for h, c in datos["hojas"].items())
        print(f"{datos['codigo']} {clave:22s} {conteos}")


if __name__ == "__main__":
    main()
