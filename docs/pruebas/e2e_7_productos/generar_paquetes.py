#!/usr/bin/env python3
"""Paquetes de entrada del Framework Batch para los 7 productos de Reconocer, emulando la salida de PESVNO.

Entrada: la muestra de personas reales de DEV (UNLOAD e2e7_muestra_000.gz, ver README.md):
  tipo;numero;grupo;nombre;fecha_exp;lugar_exp;depto_exp;genero;rango_edad;dir1;ciudad_dir1;depto_dir1;tel1;cel1;email1
  grupo = CON (tiene filas en mat_info_ubicacion) o SIN.

Salida, por producto PP10010000NN (01 Ampliado ... 07 Validacion), paquete datval<solicitud>-10010000NN-<fecha>:
  .val          personas CON y SIN + documentos que no estan en las MAT (ancho fijo 104, como el ejemplo del Framework)
  .inc          4 registros por causal de PESVNO (01 a 07), formato ';' de pesvno.py
  .BASEENTRADA  01-06: tipo;numero;;;;;; (8 columnas, como el ejemplo PP0742)
                07:    10 columnas de Validacion, con coincidencias exactas, variantes y lineas erroneas
  .PAR          DB_DEBUG=1
  esperado.json lo que debe salir en cada hoja

Maximo 200 documentos por producto (.val + .inc). Las personas no se repiten entre productos mientras alcancen.
"""

import argparse
import csv
import json
import os
import random
import sys
import unicodedata
from collections import defaultdict

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "carga_3m"))
from generar_direcciones import Direcciones, cargar_municipios  # noqa: E402

PRODUCTOS = {
    "01": "Ampliado", "02": "Avanzado", "03": "Conocimiento del cliente", "04": "Digital",
    "05": "Entorno", "06": "Esencial", "07": "Validacion",
}
# Personas por producto: (grupo, tipo) -> cantidad. Lo que no alcance se completa con tipo 1.
CUPO = {
    ("CON", "1"): 30, ("CON", "2"): 25, ("CON", "4"): 25, ("CON", "3"): 1, ("CON", "5"): 5, ("CON", "7"): 4,
    ("CON", "8"): 10, ("CON", "9"): 1,
    ("SIN", "1"): 15, ("SIN", "2"): 12, ("SIN", "4"): 12, ("SIN", "5"): 3, ("SIN", "6"): 3, ("SIN", "8"): 3,
    ("SIN", "9"): 3,
}
NO_EN_MAT = 3          # documentos validos en el .val que no existen en mat_info_basica
INC_POR_CAUSAL = 4     # 7 causales x 4 = 28
MAX_DOCS = 200

# YAML de PESVNO (pesvno.py, validar_configuracion). La carpeta de entrada no es 'pesvno', asi que la lambda
# elige destino 'redshift' y PESVNO deja .val/.inc/.dup en la MISMA carpeta del source-repository.
YAML_PESVNO = """version: 1.0
opciones:
  validar: 1
  particulas: 0
  derechos: 1
salidas:
  modo: derive
  derive:
    extension_val: .val
    extension_inc: .inc
    extension_dup: .dup
destino: redshift
"""

# Causales de PESVNO (pesvno.py): tipo del documento y estado de vigencia con que se emiten.
CAUSALES = {
    1: ("Nombre no coincide (no CC)", ["2", "4"], "00"),
    2: ("Nombre no coincide con Registraduria (CC)", ["1"], "00"),
    3: ("NIT o CE no existe", ["2", "4"], "00"),
    4: ("Identificacion no existe (CC)", ["1"], "00"),
    5: ("Documento no valido / sin numero", ["X"], "00"),
    6: ("Identificacion NO vigente", ["1"], "21"),
    7: ("Persona fallecida", ["1"], "12"),
}


def ascii(texto):
    # La muestra trae algunos bytes invalidos (casi siempre una Ñ): se leen como U+FFFD y se cambian por N.
    texto = (texto or "").replace("\ufffd", "N")
    texto = "".join(c for c in unicodedata.normalize("NFD", texto or "") if unicodedata.category(c) != "Mn")
    return texto.replace(";", ",").replace("\t", " ").replace("\n", " ").strip()


def campo(valor, n, der=False, relleno=" "):
    valor = ascii(valor)
    return (valor.rjust(n, relleno) if der else valor.ljust(n, relleno))[:n]


def linea_val(p):
    edad = "040"
    rango = {"18 - 25": "18-25", "26 - 35": "26-35", "36 - 45": "36-45", "46 - 55": "46-55",
             "56 - 65": "56-65"}.get(p.get("rango_edad", ""), "36-45")
    linea = (campo(p["tipo"], 1) + campo(p["numero"].lstrip("0") or "0", 11, True, "0") + campo(p["nombre"], 45)
             + campo(p.get("fecha_exp") or "20000101", 8) + campo(p.get("lugar_exp"), 15) + campo(p.get("depto_exp"), 15)
             + "00" + campo(p.get("genero") or "M", 1) + edad + rango[:3])
    assert len(linea) == 104, (len(linea), linea)
    return linea


def linea_inc(tipo, numero, nombre, nombre_oficial, vigencia, causal):
    return ";".join([
        campo(tipo, 1), campo(numero.lstrip("0") or "0", 11, True, "0"), campo(nombre, 45), campo(nombre_oficial, 45),
        campo("20000101", 8), campo("", 15), campo("", 15), vigencia, f"{causal:02d}", "",
    ])


def cargar_muestra(ruta):
    vistos = set()
    por_grupo = defaultdict(list)
    with open(ruta, encoding="utf-8", errors="replace") as f:
        for p in csv.DictReader(f, delimiter=";"):
            llave = (p["tipo"].strip(), p["numero"].strip().lstrip("0"))
            if not llave[0].isdigit() or not llave[1].isdigit() or len(llave[1]) > 11 or llave in vistos:
                continue
            vistos.add(llave)
            p["tipo"], p["numero"] = llave
            por_grupo[(p["grupo"], p["tipo"])].append(p)
    return por_grupo


def tomar(r, bolsa, n, usados):
    libres = [p for p in bolsa if (p["tipo"], p["numero"]) not in usados]
    if len(libres) < n:  # se agotaron: se reutilizan personas de otros productos
        libres = libres + [p for p in bolsa if p not in libres]
    elegidos = r.sample(libres, min(n, len(libres)))
    usados.update((p["tipo"], p["numero"]) for p in elegidos)
    return elegidos


def lineas_validacion(r, gen, municipio, personas, inc_docs, no_mat):
    """Base de entrada de Validacion (10 columnas). Devuelve lineas y conteos esperados."""
    out, casos = [], defaultdict(int)

    def fila(tipo, num, dire="", ciu="", dep="", tel="", dtel="", ctel="", cel="", mail=""):
        out.append(";".join(ascii(x) for x in (tipo, num, dire, ciu, dep, tel, dtel, ctel, cel, mail)))

    for i, p in enumerate(personas):
        m = municipio(r)
        if p["grupo"] == "CON" and p.get("dir1"):
            # Coincidencia exacta con lo que Reconocer tiene en posicion 1.
            fila(p["tipo"], p["numero"], p["dir1"], p.get("ciudad_dir1"), p.get("depto_dir1"),
                 p.get("tel1"), p.get("depto_dir1") if p.get("tel1") else "", p.get("ciudad_dir1") if p.get("tel1") else "",
                 p.get("cel1"), p.get("email1"))
            casos["exacta"] += 1
            # Variante: misma direccion escrita distinto + telefono/correo que no coinciden.
            if i % 2 == 0:
                fila(p["tipo"], p["numero"], ascii(p["dir1"]).lower().replace(" ", "  ", 1), p.get("ciudad_dir1"), "",
                     "6015550000", "", "", "3005550000", "otro" + str(i) + "@example.com")
                casos["variante"] += 1
        else:
            fila(p["tipo"], p["numero"], gen.urbana_complemento(m), m["municipio"], m["departamento"],
                 "", "", "", "3105551234", "")
            casos["sin_ubicacion_o_sin_dir"] += 1
        if i % 5 == 0:  # linea con datos vacios: % y posicion quedan vacios
            fila(p["tipo"], p["numero"])
            casos["vacia"] += 1
    for p in no_mat:
        fila(p["tipo"], p["numero"], gen.urbana_estandar(municipio(r)), "BOGOTA", "BOGOTA")
        casos["no_en_mat"] += 1
    for t, n in inc_docs[:3]:  # documentos del .inc: no estan en el .val (en_val = 0)
        fila(t, n, gen.urbana_estandar(municipio(r)), "MEDELLIN", "ANTIOQUIA")
        casos["fuera_del_val"] += 1
    out.append("1;123;CALLE 1 # 2-3;BOGOTA")                      # 4 columnas -> _baseentrada_inc
    out.append("1;ABC123;CALLE 1 # 2-3;BOGOTA;BOGOTA;;;;;")        # documento no numerico -> _inc
    casos["a_baseentrada_inc"] = 2
    return out, dict(casos)


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--muestra", required=True)
    ap.add_argument("--salida", default="paquetes_e2e7")
    ap.add_argument("--nemotecnico", default="datval")
    ap.add_argument("--solicitud-base", type=int, default=9994000, help="solicitud = base + numero de producto")
    ap.add_argument("--fecha", default="2612")
    ap.add_argument("--semilla", type=int, default=7)
    ap.add_argument("--pesvno", action="store_true",
                    help="Entrada de PESVNO (.prn + .yaml) en lugar de su salida (.val + .inc)")
    a = ap.parse_args(argv)

    r = random.Random(a.semilla)
    por_grupo = cargar_muestra(a.muestra)
    gen = Direcciones(r)
    municipio = cargar_municipios(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "carga_3m", "municipios.csv"))
    usados = set()
    resumen = {}

    for cod, nombre in PRODUCTOS.items():
        producto = f"PP10010000{cod}"
        paquete = f"{a.nemotecnico}{a.solicitud_base + int(cod)}-10010000{cod}-{a.fecha}"
        carpeta = os.path.join(a.salida, producto)
        os.makedirs(carpeta, exist_ok=True)

        personas = []
        for (grupo, tipo), n in CUPO.items():
            elegidos = tomar(r, por_grupo.get((grupo, tipo), []), n, usados)
            faltan = n - len(elegidos)
            if faltan > 0:
                elegidos += tomar(r, por_grupo.get((grupo, "1"), []), faltan, usados)
            personas += elegidos
        no_mat = [{"tipo": "1", "numero": f"98{int(cod):02d}{k:07d}", "nombre": "SIN REGISTRO MAT", "grupo": "NO_MAT"}
                  for k in range(1, NO_EN_MAT + 1)]

        # .inc: documentos que no van en el .val. Causales 1-4, 6, 7 con personas reales sobrantes; 5 sin numero valido.
        inc_lineas, inc_docs, prn_errores = [], [], []
        sobrantes = [p for k, b in por_grupo.items() for p in b if (p["tipo"], p["numero"]) not in usados]
        r.shuffle(sobrantes)
        for causal, (_, tipos, vig) in CAUSALES.items():
            for k in range(INC_POR_CAUSAL):
                if causal == 5:
                    tipo, num, nom = "0", "0", "DOCUMENTO NO VALIDO"
                else:
                    cand = next((p for p in sobrantes if p["tipo"] in tipos), None)
                    if cand is None:
                        cand = {"tipo": tipos[0], "numero": f"97{causal}{int(cod):02d}{k:06d}", "nombre": "SIN NOMBRE"}
                    else:
                        sobrantes.remove(cand)
                        usados.add((cand["tipo"], cand["numero"]))
                    tipo, num, nom = cand["tipo"], cand["numero"], cand.get("nombre") or "SIN NOMBRE"
                    if causal in (3, 4):  # no existe en la fuente oficial: numero que no esta en ninguna base
                        num = f"96{causal}{int(cod):02d}{k:06d}"
                        if tipo == "4":
                            # sp_cargar_inc (regla Teradata) lee tipo 4 + 11 digitos que empiezan por 5-9
                            # como tipo = primer digito: la CE falsa lleva 10 digitos y empieza por 3.
                            num = f"3{causal}{int(cod):02d}{k:06d}"
                oficial = "NOMBRE DISTINTO REGISTRADURIA" if causal in (1, 2) else nom
                inc_lineas.append(linea_inc(tipo, num, nom, oficial, vig, causal))
                inc_docs.append((tipo, num))
                # En el .prn la causal se provoca: nombre cambiado (01/02), numero inexistente (03/04),
                # tipo invalido (05). 06 y 07 dependen del estado real en la Registraduria: no se pueden forzar.
                if causal in (1, 2):
                    prn_errores.append((tipo, num, "ZZPRUEBA YYNOMBRE XXDISTINTO"))
                elif causal in (3, 4):
                    prn_errores.append((tipo, num, nom))
                elif causal == 5:
                    prn_errores.append(("A", f"95{int(cod):02d}{k:07d}", "DOCUMENTO TIPO INVALIDO"))

        total = len(personas) + len(no_mat) + len(inc_lineas)
        if total > MAX_DOCS:
            raise SystemExit(f"{producto}: {total} documentos, mas de {MAX_DOCS}")

        val = personas + no_mat
        if a.pesvno:
            # .prn formato 1-11-45: tipo (1) + numero (11, ceros a la izquierda) + nombre (45). Sin encabezado.
            filas = [(p["tipo"], p["numero"], p.get("nombre") or "SIN NOMBRE") for p in personas]
            filas += prn_errores
            filas += [(p["tipo"], p["numero"], p.get("nombre") or "SIN NOMBRE") for p in personas[:2]]  # -> .dup
            with open(os.path.join(carpeta, paquete + ".prn"), "w", encoding="utf-8", newline="\n") as f:
                f.writelines(campo(t, 1) + campo(n.lstrip("0") or "0", 11, True, "0") + campo(nm, 45) + "\n"
                             for t, n, nm in filas)
            with open(os.path.join(carpeta, paquete + ".yaml"), "w", encoding="utf-8", newline="\n") as f:
                f.write(YAML_PESVNO)
        else:
            with open(os.path.join(carpeta, paquete + ".val"), "w", encoding="utf-8", newline="\n") as f:
                f.writelines(linea_val(p) + "\n" for p in val)
            with open(os.path.join(carpeta, paquete + ".inc"), "w", encoding="utf-8", newline="\n") as f:
                f.writelines(x + "\n" for x in inc_lineas)
        with open(os.path.join(carpeta, paquete + ".PAR"), "w", newline="\n") as f:
            f.write("DB_DEBUG=1\n")
        if cod == "07":
            be, casos = lineas_validacion(r, gen, municipio, personas, inc_docs, no_mat)
            encabezado = ("tipo_id;numero_id;direccion;ciudad_direccion;departamento_direccion;telefono;"
                          "departamento_telefono;ciudad_telefono;celular;email")
        else:
            be = [f"{p['tipo']};{(p['numero'].lstrip('0') or '0').zfill(11)};;;;;;" for p in val]
            casos = {"lineas": len(be)}
            encabezado = None
        with open(os.path.join(carpeta, paquete + ".BASEENTRADA"), "w", encoding="utf-8", newline="\n") as f:
            if encabezado:
                f.write(encabezado + "\n")
            f.writelines(x + "\n" for x in be)

        con = sum(1 for p in personas if p["grupo"] == "CON")
        sin = sum(1 for p in personas if p["grupo"] == "SIN")
        tipos = defaultdict(int)
        for p in val:
            tipos[p["tipo"]] += 1
        resumen[producto] = {
            "producto": nombre,
            "paquete": paquete,
            "documentos_total": total,
            "val": len(val),
            "personas_con_ubicacion": con,
            "personas_sin_ubicacion": sin,
            "val_no_en_mat": len(no_mat),
            "inc": len(inc_lineas),
            "inc_por_causal": {f"{c:02d} {d[0]}": INC_POR_CAUSAL for c, d in CAUSALES.items()},
            "tipos_en_val": dict(sorted(tipos.items())),
            "baseentrada": casos,
            "hojas_esperadas": {
                "Con datos ubicacion": f"{con} personas" + (" (una fila por linea de la base de entrada)" if cod == "07" else ""),
                "Sin datos de ubicacion": f"{sin} personas",
                "Inconsistencias": f"{len(inc_lineas)} registros del .inc",
                "Estadisticas": f"recibidos {len(val) + len(inc_lineas)}",
            },
        }

    os.makedirs(a.salida, exist_ok=True)
    with open(os.path.join(a.salida, "esperado.json"), "w", encoding="utf-8") as f:
        json.dump(resumen, f, ensure_ascii=False, indent=2)
    for prod, d in resumen.items():
        print(f"{prod} {d['producto']:<26} {d['paquete']}  val={d['val']} (CON {d['personas_con_ubicacion']}, "
              f"SIN {d['personas_sin_ubicacion']}, noMAT {d['val_no_en_mat']})  inc={d['inc']}  total={d['documentos_total']}")


if __name__ == "__main__":
    main(sys.argv[1:])
