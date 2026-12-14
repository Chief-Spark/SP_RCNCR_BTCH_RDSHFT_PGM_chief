#!/usr/bin/env python3
"""Generador de insumos sinteticos para la prueba de volumen del producto Validacion (PP1001000007).

Produce, para un paquete <nemotecnico><solicitud>-<facturacion>-<fecha>:

  <paquete>.val          documentos del universo, ancho fijo de 104 posiciones (mismo layout que el
                         ejemplo PP0742 del Framework: tipo 1 + numero 11 + nombre 45 + fecha 8 +
                         ciudad 15 + departamento 15 + cola 9).
  <paquete>.inc          vacio (el producto lo pide como obligatorio; sin inconsistencias de PESVNO).
  <paquete>.BASEENTRADA  una linea por direccion, 10 columnas separadas por ';' (contrato de
                         bdm_datos.sp_validacion_cargar_baseentrada):
                         tipo_id;numero_id;direccion;ciudad_direccion;departamento_direccion;
                         telefono;departamento_telefono;ciudad_telefono;celular;email
  <paquete>.PAR          DB_DEBUG=1 (igual al ejemplo del Framework).
  resumen.json           conteos por categoria de direccion y lo que deberia reportar el SP.
  etiquetas.csv          (opcional, --etiquetas) id_linea;tipo_id;numero_id;categoria para QA.

Ningun dato pertenece a personas reales:
  - Los documentos son tipo 1 con 11 digitos que empiezan por 99 (una cedula real tiene hasta 10
    digitos), asi que no cruzan con bdm_tempo.mat_info_basica.
  - Los nombres se arman al azar con nombres y apellidos comunes; los telefonos usan rangos de
    prueba y los correos el dominio reservado example.com.
  - Los municipios y centros poblados son la DIVIPOLA publica del DANE (municipios.csv).

Uso:
  python3 generar_direcciones.py --filas 3000000 --salida ./salida
  python3 generar_direcciones.py --filas 1000 --salida ./muestra --etiquetas   # prueba rapida

Solo usa la biblioteca estandar. Es determinista con --semilla.
"""

import argparse
import csv
import json
import os
import random
import sys
import time
import unicodedata
from collections import Counter

AQUI = os.path.dirname(os.path.abspath(__file__))

# ---------------------------------------------------------------------------------------------
# Catalogos
# ---------------------------------------------------------------------------------------------

# Peso aproximado por poblacion urbana; el resto de municipios reparte PESO_RESTO.
PESOS_CIUDAD = {
    "11001": 16.0, "05001": 5.2, "76001": 4.6, "08001": 2.6, "13001": 2.0, "54001": 1.5,
    "68001": 1.2, "73001": 1.1, "66001": 0.9, "17001": 0.9, "50001": 1.0, "52001": 0.8,
    "23001": 0.9, "41001": 0.7, "47001": 1.0, "20001": 1.0, "05088": 1.1, "25754": 1.6,
    "05360": 0.9, "76520": 0.7, "63001": 0.6, "19001": 0.6, "70001": 0.6, "15001": 0.4,
    "08758": 0.9, "68276": 0.6, "25473": 0.4, "05266": 0.5, "44001": 0.4, "27001": 0.3,
}
PESO_RESTO = 30.0

TIPOS_VIA = {
    # nombre canonico: (variantes de escritura, peso)
    "CALLE": (["CALLE", "CL", "CLL", "CALL", "CLLE", "Cl.", "calle", "Calle", "C"], 34),
    "CARRERA": (["CARRERA", "KR", "CRA", "CR", "KRA", "CARRER", "Cra.", "carrera", "K", "CRR"], 34),
    "DIAGONAL": (["DIAGONAL", "DG", "DIAG", "Dg.", "diagonal"], 7),
    "TRANSVERSAL": (["TRANSVERSAL", "TV", "TR", "TRANSV", "TRV", "Tv."], 7),
    "AVENIDA CALLE": (["AVENIDA CALLE", "AC", "AV CALLE", "AV. CL", "AV CL"], 5),
    "AVENIDA CARRERA": (["AVENIDA CARRERA", "AK", "AV CRA", "AV. KR", "AV KR"], 5),
    "CIRCULAR": (["CIRCULAR", "CQ", "CIR", "CRC"], 2),
    "AUTOPISTA": (["AUTOPISTA", "AU", "AUT"], 1),
}

AVENIDAS_CON_NOMBRE = [
    "AVENIDA BOYACA", "AV PRIMERO DE MAYO", "AVENIDA AMERICAS", "AV CIUDAD DE CALI", "AVENIDA EL DORADO",
    "AV LAS PALMAS", "AVENIDA SANTANDER", "AV PEDRO DE HEREDIA", "AVENIDA DEL RIO", "AV CIRCUNVALAR",
    "AVENIDA OLAYA HERRERA", "AV PASOANCHO", "AVENIDA GUAYABAL", "AV QUEBRADA SECA", "AVENIDA LIBERTADORES",
]

SEPARADORES_NUMERO = [
    (" # ", 40), (" #", 8), ("#", 6), (" NO ", 8), (" No. ", 6), (" N° ", 5), (" Nº ", 3), (" NRO ", 4),
    (" NUMERO ", 2), (" ", 12), (" - ", 3), (" N ", 3),
]
SEPARADORES_PLACA = [("-", 60), (" - ", 15), (" ", 18), ("–", 2), ("_", 1), ("/", 1), ("--", 1)]

LETRAS = list("ABCDEFGH")
CARDINALES = [("SUR", 70), ("ESTE", 18), ("OESTE", 3), ("NORTE", 4), ("S", 3), ("E", 2)]

COMPLEMENTOS = [
    (["APTO", "AP", "APARTAMENTO", "APT", "APTO."], lambda r: str(r.choice([r.randint(101, 1504), r.randint(1, 9) * 100 + r.randint(1, 8)])), 30),
    (["TORRE", "TO", "T", "TR"], lambda r: str(r.randint(1, 12)) if r.random() < 0.8 else r.choice(LETRAS), 10),
    (["INTERIOR", "INT", "IN"], lambda r: str(r.randint(1, 20)), 10),
    (["BLOQUE", "BL", "BLQ"], lambda r: str(r.randint(1, 30)) if r.random() < 0.7 else r.choice(LETRAS), 7),
    (["CASA", "CS", "CA"], lambda r: str(r.randint(1, 250)), 12),
    (["LOCAL", "LC", "LOC"], lambda r: str(r.randint(1, 120)), 6),
    (["OFICINA", "OF", "OFI"], lambda r: str(r.randint(101, 1210)), 5),
    (["PISO", "PI", "P"], lambda r: str(r.randint(1, 25)), 5),
    (["ETAPA", "ET"], lambda r: str(r.randint(1, 6)), 3),
    (["MANZANA", "MZ", "MZA"], lambda r: (r.choice(LETRAS) if r.random() < 0.5 else str(r.randint(1, 60))), 4),
    (["LOTE", "LT"], lambda r: str(r.randint(1, 40)), 2),
    (["SOTANO", "ST"], lambda r: str(r.randint(1, 3)), 1),
]

PALABRAS_LUGAR = [
    "PORVENIR", "ESPERANZA", "SAN JOSE", "SANTA FE", "LOS ALAMOS", "LAS PALMAS", "EL PRADO", "LA CASTELLANA",
    "VILLA DEL RIO", "LOS PINOS", "EL ROSARIO", "SAN ANTONIO", "LA FLORIDA", "EL RECREO", "LOS ROSALES",
    "VILLA MARIA", "LA PRIMAVERA", "BELLAVISTA", "EL CARMEN", "SAN MARTIN", "LAS AMERICAS", "EL JARDIN",
    "LOS LAURELES", "LA AURORA", "PRADOS DEL NORTE", "VILLA NUEVA", "EL CENTRO", "LA PAZ", "SAN FERNANDO",
    "ALTOS DE LA COLINA", "LA SABANA", "EL BOSQUE", "MONTEVERDE", "LA CAÑADA", "PEÑÓN", "CIUDAD JARDÍN",
    "SANTA BÁRBARA", "LA MARÍA", "NUEVO HORIZONTE", "MIRADOR DEL LAGO", "VILLA DEL SOL", "BRISAS DEL MAR",
]
PREFIJOS_CONJUNTO = [
    "CONJUNTO RESIDENCIAL", "CONJ", "CONJUNTO", "CR", "URBANIZACION", "URB", "EDIFICIO", "ED", "EDIF",
    "CONDOMINIO", "UNIDAD RESIDENCIAL", "AGRUPACION",
]
PREFIJOS_BARRIO = ["BARRIO", "BRR", "B/", "BR", "BARRIO", "SECTOR", "BARRIO"]
NOMBRES_FINCA = [
    "LA ESPERANZA", "EL DIVISO", "LAS DELICIAS", "VILLA LUZ", "EL PARAISO", "SAN ISIDRO", "LA PRADERA",
    "EL MIRADOR", "BUENOS AIRES", "LA PALMA", "EL RECUERDO", "VILLA CAROLINA", "LA FORTUNA", "LOS NARANJOS",
]
REFERENCIAS = [
    "CERCA AL PARQUE", "FRENTE A LA IGLESIA", "DIAGONAL AL COLEGIO", "AL LADO DE LA TIENDA", "POR EL ESTADIO",
    "ENTRADA POR LA PORTERIA", "ARRIBA DE LA DROGUERIA", "DETRAS DEL HOSPITAL", "JUNTO A LA ESTACION",
]
SIN_DATO = [
    "NO REPORTA", "SIN DIRECCION", "NO TIENE", "CONOCIDA", "N/A", "NA", "0", ".", "-", "XXX", "NINGUNA",
    "DIRECCION CONOCIDA", "SIN INFORMACION", "NO APLICA", "ACTUALIZAR",
]

NOMBRES = [
    "JUAN", "CARLOS", "LUIS", "JOSE", "ANDRES", "JORGE", "DIEGO", "MIGUEL", "SANTIAGO", "DAVID", "MARIA",
    "ANA", "LUISA", "CAROLINA", "PAOLA", "SANDRA", "DIANA", "LAURA", "CLAUDIA", "MONICA", "ALEJANDRA",
    "CAMILO", "FELIPE", "JULIAN", "OSCAR", "NATALIA", "VALENTINA", "DANIELA", "MARTHA", "GLORIA",
]
APELLIDOS = [
    "GOMEZ", "RODRIGUEZ", "MARTINEZ", "GARCIA", "LOPEZ", "GONZALEZ", "HERNANDEZ", "SANCHEZ", "RAMIREZ",
    "PEREZ", "DIAZ", "TORRES", "ROJAS", "VARGAS", "MORENO", "JIMENEZ", "CASTRO", "RUIZ", "ORTIZ", "SUAREZ",
    "MUÑOZ", "ROMERO", "HERRERA", "MEDINA", "AGUILAR", "CASTILLO", "OSPINA", "CARDONA", "RESTREPO", "PATIÑO",
]

# Categorias de direccion y su peso por defecto (porcentaje aproximado del total).
CATEGORIAS = [
    ("urbana_estandar", 38.0),        # CALLE 45 # 23-10
    ("urbana_complemento", 18.0),     # ... APTO 301 TORRE 2 / CONJUNTO ...
    ("urbana_letra_bis_cardinal", 9.0),  # CL 45A BIS B SUR # 23C-10
    ("urbana_formato_libre", 7.0),    # sin espacios, separadores raros, mayus/minus
    ("avenida_nombre", 2.5),          # AV BOYACA # 52-10
    ("manzana_lote", 3.5),            # MZ 12 CS 5 BARRIO ...
    ("rural", 6.0),                   # VEREDA, FINCA, KM VIA
    ("solo_barrio", 2.0),             # BARRIO EL PORVENIR
    ("con_referencia", 2.0),          # ... CERCA AL PARQUE
    ("con_ciudad_en_texto", 2.5),     # ... BOGOTA
    ("incompleta", 3.5),              # CALLE 45 / CALLE 45 # 23
    ("errores_digitacion", 3.0),      # CALEL, CARERRA, numeros pegados
    ("sin_dato", 1.5),                # NO REPORTA, CONOCIDA, N/A
    ("vacia", 1.0),                   # ''  -> no va al EMR
    ("caracteres_especiales", 0.8),   # mojibake, comillas, asteriscos
    ("muy_larga", 0.2),               # > 300 caracteres
]
# Lineas que el SP manda a _inc (no son direcciones, son errores de estructura del archivo).
CATEGORIAS_INC = [
    ("inc_columnas", 0.3),            # ';' dentro de la direccion -> 11 columnas
    ("inc_documento", 0.2),           # documento no numerico / tipo invalido
]


def sin_tildes(texto):
    return "".join(c for c in unicodedata.normalize("NFD", texto) if unicodedata.category(c) != "Mn")


def elegir(r, pares):
    """Elige de [(valor, peso), ...]."""
    total = sum(p for _, p in pares)
    x = r.random() * total
    for valor, peso in pares:
        x -= peso
        if x <= 0:
            return valor
    return pares[-1][0]


class Ponderado:
    """Seleccion ponderada rapida (tabla acumulada + bisect)."""

    def __init__(self, pares):
        import bisect
        self._bisect = bisect.bisect_right
        self.valores = [v for v, _ in pares]
        self.acum = []
        s = 0.0
        for _, p in pares:
            s += p
            self.acum.append(s)
        self.total = s

    def __call__(self, r):
        return self.valores[min(self._bisect(self.acum, r.random() * self.total), len(self.valores) - 1)]


# ---------------------------------------------------------------------------------------------
# Municipios
# ---------------------------------------------------------------------------------------------

def cargar_municipios(ruta):
    municipios = []
    with open(ruta, encoding="utf-8") as f:
        for fila in csv.DictReader(f, delimiter=";"):
            fila["centros_poblados"] = [c for c in fila["centros_poblados"].split("|") if c]
            municipios.append(fila)
    if not municipios:
        raise SystemExit(f"No hay municipios en {ruta}")
    resto = max(len(municipios) - len(PESOS_CIUDAD), 1)
    pares = [(m, PESOS_CIUDAD.get(m["codigo_dane"], PESO_RESTO / resto)) for m in municipios]
    return Ponderado(pares)


def nombre_ciudad(r, m):
    """Como llega la ciudad en el archivo del cliente: nombre, sin tildes, abreviado, codigo DANE o vacio."""
    nombre = m["municipio"]
    corto = nombre.split(",")[0].replace("SANTIAGO DE ", "").replace(" DE INDIAS", "")
    opcion = r.random()
    if opcion < 0.40:
        return sin_tildes(corto)
    if opcion < 0.58:
        return nombre
    if opcion < 0.68:
        return corto.title()
    if opcion < 0.78:
        return m["codigo_dane"]
    if opcion < 0.83:
        return str(int(m["codigo_dane"]))  # sin cero a la izquierda: 5001
    if opcion < 0.88:
        return {"11001": "BOGOTA D.C.", "05001": "MEDELLIN ANT", "76001": "CALI VALLE"}.get(m["codigo_dane"], sin_tildes(corto) + " ")
    if opcion < 0.93:
        return ""
    return sin_tildes(corto).lower()


def nombre_departamento(r, m):
    opcion = r.random()
    if opcion < 0.55:
        return sin_tildes(m["departamento"].split(",")[0])
    if opcion < 0.75:
        return m["departamento"]
    if opcion < 0.85:
        return m["codigo_departamento"]
    if opcion < 0.95:
        return ""
    return sin_tildes(m["departamento"]).title()


# ---------------------------------------------------------------------------------------------
# Direcciones
# ---------------------------------------------------------------------------------------------

class Direcciones:
    def __init__(self, r):
        self.r = r
        self.tipo_via = Ponderado([(k, v[1]) for k, v in TIPOS_VIA.items()])
        self.sep_num = Ponderado(SEPARADORES_NUMERO)
        self.sep_placa = Ponderado(SEPARADORES_PLACA)
        self.cardinal = Ponderado(CARDINALES)
        self.complemento = Ponderado([((a, b), p) for a, b, p in COMPLEMENTOS])

    def via(self):
        r = self.r
        canonico = self.tipo_via(r)
        return r.choice(TIPOS_VIA[canonico][0])

    def numero_via(self, letra=0.0, bis=0.0, cardinal=0.0):
        r = self.r
        n = str(int(r.paretovariate(1.1) * 8) % 200 + 1) if r.random() < 0.85 else str(r.randint(1, 250))
        if r.random() < letra:
            n += r.choice(["", " "]) + r.choice(LETRAS)
        if r.random() < bis:
            n += " " + r.choice(["BIS", "BIS", "Bis", "BIS"]) + (" " + r.choice(LETRAS) if r.random() < 0.4 else "")
        if r.random() < cardinal:
            n += " " + self.cardinal(r)
        return n

    def placa(self):
        return str(self.r.randint(1, 99) if self.r.random() < 0.8 else self.r.randint(100, 180))

    def nucleo(self, letra=0.12, bis=0.03, cardinal=0.06):
        r = self.r
        via = self.via()
        principal = self.numero_via(letra, bis, cardinal)
        cruce = self.numero_via(letra, bis * 0.5, cardinal * 0.3)
        return f"{via} {principal}{self.sep_num(r)}{cruce}{self.sep_placa(r)}{self.placa()}"

    def un_complemento(self):
        r = self.r
        variantes, valor = self.complemento(r)
        return f"{r.choice(variantes)} {valor(r)}"

    def lugar(self):
        return self.r.choice(PALABRAS_LUGAR)

    def conjunto(self):
        r = self.r
        return f"{r.choice(PREFIJOS_CONJUNTO)} {self.lugar()}"

    def barrio(self):
        r = self.r
        return f"{r.choice(PREFIJOS_BARRIO)} {self.lugar()}"

    # --- categorias ---

    def urbana_estandar(self, m):
        return self.nucleo()

    def urbana_complemento(self, m):
        r = self.r
        partes = [self.nucleo()]
        for _ in range(r.choice([1, 1, 1, 2, 2, 3])):
            partes.append(self.un_complemento())
        if r.random() < 0.3:
            partes.append(self.conjunto())
        if r.random() < 0.25:
            partes.append(self.barrio())
        if r.random() < 0.15:
            r.shuffle(partes[1:])
        return " ".join(partes)

    def urbana_letra_bis_cardinal(self, m):
        return self.nucleo(letra=0.7, bis=0.45, cardinal=0.5)

    def urbana_formato_libre(self, m):
        r = self.r
        base = self.nucleo(letra=0.3)
        opcion = r.random()
        if opcion < 0.25:
            return base.replace(" ", "")                      # CL45#23-10
        if opcion < 0.45:
            return base.lower()
        if opcion < 0.60:
            return base.title()
        if opcion < 0.75:
            return "  ".join(base.split(" ")) + "  "          # dobles espacios
        if opcion < 0.88:
            return base.replace("-", " ").replace("#", " ")   # CALLE 45 23 10
        return base.replace(" ", ".")                         # CL.45.23.10

    def avenida_nombre(self, m):
        r = self.r
        return f"{r.choice(AVENIDAS_CON_NOMBRE)}{self.sep_num(r)}{self.numero_via()}{self.sep_placa(r)}{self.placa()}"

    def manzana_lote(self, m):
        r = self.r
        mz = r.choice(["MZ", "MANZANA", "MZA", "Mz"])
        casa = r.choice(["CASA", "CS", "LOTE", "LT", "LO"])
        texto = f"{mz} {r.choice(LETRAS) if r.random() < 0.4 else r.randint(1, 80)} {casa} {r.randint(1, 40)}"
        if r.random() < 0.8:
            texto += f" {self.barrio()}"
        if r.random() < 0.2:
            texto += f" ETAPA {r.randint(1, 5)}"
        return texto

    def rural(self, m):
        r = self.r
        centros = m["centros_poblados"] or [self.lugar()]
        cp = r.choice(centros)
        cp = sin_tildes(cp) if r.random() < 0.6 else cp
        finca = r.choice(NOMBRES_FINCA)
        opcion = r.random()
        if opcion < 0.30:
            return f"{r.choice(['VEREDA', 'VDA', 'VRDA', 'VER'])} {cp} {r.choice(['FINCA', 'FCA', 'FINCA', 'PARCELA', 'LOTE'])} {finca}"
        if opcion < 0.50:
            otro = sin_tildes(m["municipio"].split(",")[0])
            return f"{r.choice(['KM', 'KILOMETRO', 'K'])} {r.randint(1, 45)} {r.choice(['VIA', 'VIA A', 'CARRETERA'])} {otro} {r.choice(['', cp])}".strip()
        if opcion < 0.65:
            return f"{r.choice(['CORREGIMIENTO', 'CORREG', 'CGTO'])} {cp}"
        if opcion < 0.80:
            return f"{r.choice(['FINCA', 'HACIENDA', 'PARCELA'])} {finca} {r.choice(['VEREDA', 'VDA'])} {cp}"
        if opcion < 0.90:
            return f"{r.choice(['SECTOR', 'CASERIO', 'INSPECCION'])} {cp} {r.choice(['CASA', 'CS'])} {r.randint(1, 60)}"
        return f"{cp}"

    def solo_barrio(self, m):
        r = self.r
        return self.barrio() if r.random() < 0.7 else self.conjunto() + " " + self.un_complemento()

    def con_referencia(self, m):
        return f"{self.nucleo()} {self.r.choice(REFERENCIAS)}"

    def con_ciudad_en_texto(self, m):
        r = self.r
        ciudad = sin_tildes(m["municipio"].split(",")[0])
        sep = r.choice([" ", " ", ", ", " - ", " / "])
        texto = f"{self.nucleo()}{sep}{ciudad}"
        if r.random() < 0.3:
            texto += f"{sep}{sin_tildes(m['departamento'].split(',')[0])}"
        return texto

    def incompleta(self, m):
        r = self.r
        via = self.via()
        opcion = r.random()
        if opcion < 0.35:
            return f"{via} {self.numero_via()}"
        if opcion < 0.75:
            return f"{via} {self.numero_via()}{self.sep_num(r)}{self.numero_via()}"
        if opcion < 0.90:
            return f"{self.numero_via()}{self.sep_num(r)}{self.numero_via()}-{self.placa()}"  # sin tipo de via
        return f"{via}{self.sep_num(r)}{self.numero_via()}-{self.placa()}"                      # sin numero de via

    def errores_digitacion(self, m):
        r = self.r
        base = self.nucleo(letra=0.2)
        reemplazos = [("CALLE", "CALEL"), ("CALLE", "CAALLE"), ("CARRERA", "CARERRA"), ("CARRERA", "CARRRERA"),
                      ("CARRERA", "CARERA"), ("DIAGONAL", "DIAGNAL"), ("TRANSVERSAL", "TRANVERSAL"),
                      ("#", "##"), ("-", "--"), (" ", "")]
        for viejo, nuevo in r.sample(reemplazos, 2):
            if viejo in base:
                base = base.replace(viejo, nuevo, 1)
                break
        else:
            i = r.randrange(1, max(len(base) - 1, 2))
            base = base[:i] + base[i + 1:i + 2] + base[i:i + 1] + base[i + 2:]  # transposicion
        if r.random() < 0.3:
            base = base.replace("O", "0", 1)  # letra O por cero
        return base

    def sin_dato(self, m):
        return self.r.choice(SIN_DATO)

    def vacia(self, m):
        return ""

    def caracteres_especiales(self, m):
        r = self.r
        base = self.urbana_complemento(m)
        opcion = r.random()
        if opcion < 0.30:
            return base.replace(" N° ", " NÂ° ").replace(" # ", " NÂº ") + " Ã‘"  # mojibake latin1/utf8
        if opcion < 0.55:
            return f'"{base}"'
        if opcion < 0.75:
            return f"*{base}*"
        if opcion < 0.90:
            return base + " ¿?"
        return base.replace(" ", " | ", 1)

    def muy_larga(self, m):
        r = self.r
        partes = [self.nucleo()]
        while len(" ".join(partes)) < 320:
            partes.append(r.choice([self.un_complemento(), self.conjunto(), self.barrio(), r.choice(REFERENCIAS)]))
        return " ".join(partes)


# ---------------------------------------------------------------------------------------------
# Personas y contacto
# ---------------------------------------------------------------------------------------------

def nombre_persona(r):
    n = r.choice(NOMBRES) + (" " + r.choice(NOMBRES) if r.random() < 0.5 else "")
    return f"{r.choice(APELLIDOS)} {r.choice(APELLIDOS)} {n}"


def telefono_fijo(r):
    return f"60{r.randint(1, 8)}{r.randint(5550000, 5559999)}" if r.random() < 0.6 else ""


def celular(r):
    return f"3{r.choice(['00', '01', '10', '12', '15', '20', '50'])}555{r.randint(0, 9999):04d}" if r.random() < 0.8 else ""


def correo(r, i):
    return f"usuario{i}@example.com" if r.random() < 0.6 else ""


def linea_val(tipo, numero, nombre, fecha, ciudad, depto):
    linea = (tipo + numero + nombre[:45].ljust(45) + fecha + sin_tildes(ciudad)[:15].ljust(15)
             + sin_tildes(depto)[:15].ljust(15) + "00M09066+")
    assert len(linea) == 104, linea
    return linea


# ---------------------------------------------------------------------------------------------
# Principal
# ---------------------------------------------------------------------------------------------

def main(argv):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--filas", type=int, default=3_000_000, help="Lineas de .BASEENTRADA (direcciones). Default 3.000.000")
    p.add_argument("--direcciones-por-documento", type=float, default=1.0,
                   help="Promedio de direcciones por documento (>=1). Con 1.0 hay un documento por linea")
    p.add_argument("--fuera-del-val", type=float, default=0.5,
                   help="Porcentaje de lineas cuyo documento NO esta en el .val (en_val=0, no van al EMR)")
    p.add_argument("--nemotecnico", default="datval", help="client_id; sin digitos antes de val y con fila en mnemotecnicos.csv (datval = EXPERIAN)")
    p.add_argument("--solicitud", default="9993001")
    p.add_argument("--facturacion", default="1001000007")
    p.add_argument("--fecha", default="2612", help="YYMM")
    p.add_argument("--semilla", type=int, default=20261213)
    p.add_argument("--salida", default="salida")
    p.add_argument("--municipios", default=os.path.join(AQUI, "municipios.csv"))
    p.add_argument("--etiquetas", action="store_true", help="Escribe etiquetas.csv (categoria de cada linea)")
    p.add_argument("--sin-inc", action="store_true", help="No generar lineas que el SP manda a _inc")
    p.add_argument("--documentos", help="Archivo tipo_id;numero_id (uno por linea) con documentos que SI existen en "
                   "mat_info_basica. Sin el, los documentos son 99xxxxxxxxx y las hojas del Excel salen vacias. "
                   "Las direcciones se reparten entre estos documentos hasta completar --filas")
    a = p.parse_args(argv)

    if a.direcciones_por_documento < 1:
        raise SystemExit("--direcciones-por-documento debe ser >= 1")
    if any(ch.isdigit() for ch in a.nemotecnico) or not a.nemotecnico.endswith("val"):
        raise SystemExit("--nemotecnico debe terminar en 'val' y no llevar digitos (regla del Builder)")

    r = random.Random(a.semilla)
    docs_reales = None
    if a.documentos:
        docs_reales = []
        with open(a.documentos, encoding="utf-8-sig") as f:
            for fila in f:
                partes = fila.strip().replace(",", ";").replace("|", ";").split(";")
                if len(partes) < 2 or not partes[0].strip().isdigit() or not partes[1].strip().isdigit():
                    continue  # encabezado o linea invalida
                tipo, num = partes[0].strip()[-1], partes[1].strip().lstrip("0") or "0"
                if len(num) > 11:
                    continue
                docs_reales.append((tipo, num.zfill(11)))
        if not docs_reales:
            raise SystemExit(f"No hay documentos validos en {a.documentos}")
        print(f"{len(docs_reales):,} documentos reales; {a.filas / len(docs_reales):.2f} direcciones por documento",
              file=sys.stderr)
    paquete = f"{a.nemotecnico}{a.solicitud}-{a.facturacion}-{a.fecha}"
    os.makedirs(a.salida, exist_ok=True)
    municipio = cargar_municipios(a.municipios)
    gen = Direcciones(r)
    categorias = list(CATEGORIAS) + ([] if a.sin_inc else list(CATEGORIAS_INC))
    categoria = Ponderado(categorias)

    ruta_be = os.path.join(a.salida, paquete + ".BASEENTRADA")
    ruta_val = os.path.join(a.salida, paquete + ".val")
    conteo = Counter()
    docs_val = 0
    docs_fuera = 0
    lineas_emr = 0
    t0 = time.time()

    f_et = open(os.path.join(a.salida, "etiquetas.csv"), "w", encoding="utf-8", newline="\n") if a.etiquetas else None
    if f_et:
        f_et.write("id_linea;tipo_id;numero_id;categoria;codigo_dane\n")

    with open(ruta_be, "w", encoding="utf-8", newline="\n") as f_be, \
            open(ruta_val, "w", encoding="utf-8", newline="\n") as f_val:
        # El filtro ^[0-9];[0-9] del SP descarta el encabezado.
        f_be.write("tipo_id;numero_id;direccion;ciudad_direccion;departamento_direccion;telefono;"
                   "departamento_telefono;ciudad_telefono;celular;email\n")
        linea = 0
        consecutivo = 0
        while linea < a.filas:
            consecutivo += 1
            if docs_reales is not None:
                if consecutivo > len(docs_reales):
                    break
                tipo_persona, numero = docs_reales[consecutivo - 1]
            else:
                tipo_persona, numero = "1", f"99{consecutivo:09d}"  # 11 digitos, fuera del rango de cedulas reales
            fuera = r.random() * 100 < a.fuera_del_val
            m_persona = municipio(r)
            if not fuera:
                fecha_nac = f"{r.randint(1940, 2005)}{r.randint(1, 12):02d}{r.randint(1, 28):02d}"
                f_val.write(linea_val(tipo_persona, numero, nombre_persona(r), fecha_nac,
                                      m_persona["municipio"].split(",")[0], m_persona["departamento"].split(",")[0]) + "\n")
                docs_val += 1
            else:
                docs_fuera += 1
            # Numero de direcciones de este documento (geometrica con media direcciones_por_documento).
            if docs_reales is not None:
                # Reparto parejo: las primeras (filas % documentos) personas llevan una direccion mas.
                n_dir = a.filas // len(docs_reales) + (1 if consecutivo <= a.filas % len(docs_reales) else 0)
            else:
                n_dir = 1
                extra = 1 - 1 / a.direcciones_por_documento
                while r.random() < extra:
                    n_dir += 1
            for _ in range(n_dir):
                if linea >= a.filas:
                    break
                linea += 1
                m = m_persona if r.random() < 0.85 else municipio(r)
                cat = categoria(r)
                tipo_doc, num_doc = tipo_persona, numero
                if cat == "inc_columnas":
                    direccion = gen.urbana_complemento(m).replace(" ", ";", 1)
                elif cat == "inc_documento":
                    direccion = gen.urbana_estandar(m)
                    tipo_doc, num_doc = r.choice([("1", "99ABC" + numero[5:]), ("X", numero), ("1", "")])
                    if tipo_doc == "X" or num_doc == "":
                        # el filtro ^[0-9];[0-9] los descartaria antes de _inc: se fuerza un no numerico detectable
                        tipo_doc, num_doc = "1", "9" + "A" * 3 + numero[4:]
                else:
                    direccion = getattr(gen, cat)(m)
                direccion = direccion.replace("\t", " ").replace("\n", " ").replace("\r", " ")
                if cat not in ("inc_columnas",):
                    direccion = direccion.replace(";", ",")
                ciudad = nombre_ciudad(r, m)
                depto = nombre_departamento(r, m)
                tel = telefono_fijo(r)
                cel = celular(r)
                mail = correo(r, linea)
                dep_tel = depto if tel else ""
                ciu_tel = ciudad if tel else ""
                f_be.write(f"{tipo_doc};{num_doc};{direccion};{ciudad};{depto};{tel};{dep_tel};{ciu_tel};{cel};{mail}\n")
                conteo[cat] += 1
                if not fuera and not cat.startswith("inc_") and direccion.strip() != "":
                    lineas_emr += 1
                if f_et:
                    f_et.write(f"{linea};{tipo_doc};{num_doc};{cat};{m['codigo_dane']}\n")
            if linea % 500_000 < n_dir and linea >= 500_000:
                print(f"  {linea:,} lineas ({time.time() - t0:.0f}s)", file=sys.stderr)

    if f_et:
        f_et.close()
    open(os.path.join(a.salida, paquete + ".inc"), "w").close()
    with open(os.path.join(a.salida, paquete + ".PAR"), "w", newline="\n") as f:
        f.write("DB_DEBUG=1\n")

    inc = conteo["inc_columnas"] + conteo["inc_documento"]
    resumen = {
        "paquete": paquete,
        "semilla": a.semilla,
        "lineas_baseentrada": a.filas,
        "documentos_en_val": docs_val,
        "documentos_fuera_del_val": docs_fuera,
        "esperado_sp_validacion_cargar_baseentrada": {
            "lineas": a.filas,
            "validas": a.filas - inc,
            "inconsistentes": inc,
            "direcciones_al_emr_aprox": lineas_emr,
            "nota": ("direcciones_al_emr: una fila por linea y persona de mat_info_basica"
                     if docs_reales is not None else
                     "persona_id llega NULL: los documentos 99xxxxxxxxx no existen en mat_info_basica y las "
                     "hojas Con/Sin datos salen vacias (su poblacion es mat_info_basica cruzada con el .val)"),
        },
        "categorias": dict(sorted(conteo.items(), key=lambda kv: -kv[1])),
        "bytes": {os.path.basename(x): os.path.getsize(x) for x in (ruta_be, ruta_val)},
        "segundos": round(time.time() - t0, 1),
    }
    with open(os.path.join(a.salida, "resumen.json"), "w", encoding="utf-8") as f:
        json.dump(resumen, f, ensure_ascii=False, indent=2)
    print(json.dumps(resumen, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main(sys.argv[1:])
