#!/usr/bin/env python3
"""Genera los 18 SP de explotacion Reconocer a partir de contrato_columnas.json.

El contrato lo extrae extraer_contrato.py de los 6 Excel de producto, asi que el
orden y el numero de columnas de cada salida no se transcriben a mano: se
derivan del fichero que define el entregable.

Lo unico escrito a mano aqui es la traduccion ALIAS.COLUMNA -> expresion SQL y
la forma del procedimiento. Uso:

    python3 gen_sps_explotacion.py contrato_columnas.json ../deploy/redshift
"""
import json
import os
import re
import sys
import unicodedata

VARIANTES = ("con_datos", "sin_datos", "inconsistencias")

# Prefijo numerico de los ficheros, tal como los nombra Nombres-SPs.txt
ORDEN_PRODUCTO = {
    "esencial": 1, "ampliado": 2, "avanzado": 3,
    "conocimiento_cliente": 4, "digital": 5, "entorno": 6,
}
ORDEN_VARIANTE = {"con_datos": 1, "sin_datos": 2, "inconsistencias": 3}

# Sufijo de la carpeta S3 que lee el Glue, por variante
SUFIJO = {"con_datos": "CONDATOS", "sin_datos": "SINDATOS",
          "inconsistencias": "INCONSIS"}

# Estado de exp_solicitud_resuelta que alimenta cada variante.
# Los tres son disjuntos y su union es el .val completo.
ESTADO = {"con_datos": "CON_UBICACION", "sin_datos": "SIN_UBICACION",
          "inconsistencias": "INCONSISTENTE"}

# Grupo del Excel -> clase de mat_info_ubicacion
CLASE_POR_GRUPO = {
    "TELEFONOS": "TEL",
    "DIRECCIONES": "DIR",
    "Contactabilidad direccion": "DIR",
    "Contactabilidad telefono": "TEL",
    "Contactabilidad celular": "CEL",
    "Contactabilidad correo": "EMAIL",
}

# ALIAS.COLUMNA -> columna de la tabla de staging stg_..._ubi
COL_UBI = {
    "UBICA.DATO": "dato",
    "UBICA.CIUDAD": "ciudad",
    "UBICA.DEPARTAMENTO": "departamento",
    "UBICA.CODIGO_DANE": "codigo_dane",
    "UBICA.TIPO": "tipo",
    "UBICA.ZONA": "zona",
    "UBICA.ESTRATO": "estrato",
    "UBICA.BARRIO": "barrio",
    "UBICA.LOCALIDAD": "localidad",
    "UBICA.INDICATIVO": "indicativo",
    "UBIAG.UBICACION_ULTREPORTE": "ubicacion_ultreporte",
    "UBIAG.UBICACION_REPORTDESDE": "ubicacion_reportdesde",
    "UBIAG.UBICACION_NUMENTIDADES": "ubicacion_numentidades",
    "UBIAG.UBICACION_NUMREPORTES": "ubicacion_numreportes",
    "UBIAG.FUENTE": "fuente",
    "CONTA.MEJOR_DIA_GESTION": "mejor_dia_gestion",
    "CONTA.MEJOR_HORA_GESTION": "mejor_hora_gestion",
    "CONTA.MEJOR_RESULTADO_3MESES": "mejor_resultado_3meses",
    "CONTA.MEJOR_RESULTADO_6MESES": "mejor_resultado_6meses",
    "CONTA.SECTOR": "sector",
}

# ALIAS.COLUMNA -> expresion escalar. d = solicitud, b = mat_info_basica.
# Tipo y numero de documento salen de la SOLICITUD, no de las MAT: asi la fila
# existe aunque BASIC no resuelva, y las tres hojas particionan el .val.
COL_IDENT = {
    "UBICA.TIPO_IDENTIFICACION": "d.tipo_id",
    "BASIC.TIPO_IDENTIFICACION": "d.tipo_id",
    "UBICA.NUMERO_IDENTIFICACION": "d.numero_id",
    "BASIC.NUMERO_IDENTIFICACION": "d.numero_id",
    "BASIC.PRIMER_APELLIDO": "b.primer_apellido",
    "BASIC.SEGUNDO_APELLIDO": "b.segundo_apellido",
    "BASIC.PRIMER_NOMBRE": "b.primer_nombre",
    "BASIC.SEGUNDO_NOMBRE": "b.segundo_nombre",
    "BASIC.NOMBRE_COMPLETO": "b.nombre_completo",
    "BASIC.FECHA_EXPEDICION": "b.fecha_expedicion",
    "BASIC.LUGAR_EXPEDICION": "b.lugar_expedicion",
    "BASIC.DEPARTAMENTO_EXPEDICION": "b.departamento_expedicion",
    "BASIC.GENERO": "b.genero",
    "BASIC.RANGO_EDAD": "b.rango_edad",
    "BASIC.CIIU": "b.ciiu",
    "BASIC.ACTIVIDAD_ECONOMICA": "b.actividad_economica",
}

# Columnas de la hoja Inconsistencias que el Excel deja sin origen pero que si
# tienen valor disponible (parametros de la firma, catalogo de causales).
COL_INCONSISTENCIA = {
    "ID_SOLICITUD":  "d.solicitud",
    "ID_PLANTILLA":  "d.producto",
    "NOMBRE_ENTIDAD": "COALESCE(b.razon_social, d.nombre_solicitud)",
    "ESTADO":        "cz.estado",
    "CAUSAL":        "cz.descripcion",
}

# Origen MOVIL -> columna de la tabla stg_..._mov
COL_MOVIL = {"MOVIL.FECHA": "fecha", "MOVIL.DESCRIPCION": "descripcion"}

# Origen PTOIN -> columna de la tabla stg_..._pto
COL_PTOIN = {
    "PTOIN.DISTANCIA": "distancia",
    "PTOIN.NOMBRE": "nombre",
    "PTOIN.DESCRIPCION_TIPO_PUNTO_INTERES": "descripcion_tipo_punto_interes",
}

SIN_ORIGEN = ("", '"POR DEFINIR"', "??", "POR DEFINIR")


def slug(texto):
    """Identificador ASCII en snake_case. deploy/ no admite acentos."""
    texto = unicodedata.normalize("NFKD", texto).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "_", texto.lower()).strip("_")


def ultimo_entero(texto):
    halladas = re.findall(r"(\d+)", texto)
    return int(halladas[-1]) if halladas else None


def canal_de_etiqueta(nombre):
    """Canal de una ranura de DATOS ADICIONALES, por su etiqueta.

    'Correo N' -> correo/EMAIL. 'Celular N' y 'Numero N' -> celular/CEL:
    en Avanzado la columna del celular se rotula 'Numero'.
    """
    bajo = nombre.lower()
    if bajo.startswith("correo"):
        return "correo", "EMAIL"
    if bajo.startswith("celular") or bajo.startswith("numero"):
        return "celular", "CEL"
    raise SystemExit(f"DATOS ADICIONALES: etiqueta no reconocida: {nombre!r}")


def clasificar(columnas, variante):
    """Devuelve (salida, pivote, ptoin, usa_movil).

    salida : lista de (identificador, expresion SQL) en el orden del Excel
    pivote : lista de (identificador, clase, rn, columna_staging)
    ptoin  : dict alias_join -> (grupo, rn_grupo, ranura_direccion)
    """
    salida, pivote, ptoin = [], [], {}
    usa_movil = False
    usados = set()

    # Estado del recorrido de DATOS ADICIONALES: la columna con origen
    # UBICA.DATO abre ranura nueva y fija canal y rn para las siguientes.
    adic_canal = adic_clase = None
    adic_rn = None

    for columna in columnas:
        grupo, nombre = columna["grupo"], columna["nombre"]
        # El Excel no es consistente en el case de los origenes
        # (PTOIN.Descripcion_Tipo_Punto_Interes): se normaliza.
        origen = columna["origen"].upper()

        if grupo == "DATOS ADICIONALES":
            if origen == "UBICA.DATO":
                adic_canal, adic_clase = canal_de_etiqueta(nombre)
                adic_rn = ultimo_entero(nombre)
                ident = f"{adic_canal}_{adic_rn}"
            else:
                if adic_canal is None:
                    raise SystemExit(f"DATOS ADICIONALES sin ranura abierta: {nombre!r}")
                base = slug(re.sub(r"\s*\d+\s*$", "", nombre))
                ident = f"{adic_canal}_{adic_rn}_{base}"
            columna_stg = COL_UBI.get(origen)
            if columna_stg is None:
                raise SystemExit(f"DATOS ADICIONALES: origen desconocido {origen!r}")
            ident = unico(ident, usados)
            pivote.append((ident, adic_clase, adic_rn, columna_stg))
            salida.append((ident, f"p.{ident}"))
            continue

        ident = unico(slug(nombre), usados)

        if grupo in ("Analisis de cercania", "Entorno socioeconomico"):
            # 'Distancia sucursal 1_Direccion2' -> grupo SUC, rn 1, direccion 2
            ranura = ultimo_entero(nombre.split("_")[-1])
            rn_grupo = ultimo_entero(nombre.split("_")[0])
            bajo = nombre.lower()
            if "sucursal" in bajo:
                grupo_pto = "SUC"
            elif "competidor" in bajo:
                grupo_pto = "COM"
            else:
                grupo_pto = "TOD"
            alias = f"pt_{grupo_pto.lower()}_{rn_grupo}_d{ranura}"
            ptoin[alias] = (grupo_pto, rn_grupo, ranura)
            columna_stg = COL_PTOIN.get(origen)
            if columna_stg is None:
                raise SystemExit(f"PTOIN: origen desconocido {origen!r}")
            # La clave de union es el cod_dw_ubic de la ranura de direccion,
            # que hay que pivotar antes.
            llave = f"cod_dw_ubic_direccion_{ranura}"
            if llave not in usados:
                usados.add(llave)
                pivote.append((llave, "DIR", ranura, "cod_dw_ubic"))
            salida.append((ident, f"{alias}.{columna_stg}"))
            continue

        if origen in COL_MOVIL:
            usa_movil = True
            salida.append((ident, f"mv.{COL_MOVIL[origen]}"))
            continue

        if origen in COL_IDENT:
            salida.append((ident, COL_IDENT[origen]))
            continue

        if grupo in CLASE_POR_GRUPO and origen in COL_UBI:
            clase = CLASE_POR_GRUPO[grupo]
            rn = ultimo_entero(nombre)
            if rn is None:
                raise SystemExit(f"{grupo}: columna sin indice de ranura: {nombre!r}")
            pivote.append((ident, clase, rn, COL_UBI[origen]))
            salida.append((ident, f"p.{ident}"))
            continue

        if variante == "inconsistencias" and nombre in COL_INCONSISTENCIA:
            salida.append((ident, COL_INCONSISTENCIA[nombre]))
            continue

        if origen in SIN_ORIGEN:
            # Sarlaft y el resto de 'Por definir': la columna existe para que el
            # ancho del CSV cuadre con el Excel, pero no hay dato que poner.
            salida.append((ident, "CAST(NULL AS VARCHAR(100)) /* PENDIENTE DE DEFINICION FUNCIONAL */"))
            continue

        raise SystemExit(f"origen sin tratamiento: grupo={grupo!r} nombre={nombre!r} origen={origen!r}")

    return salida, pivote, ptoin, usa_movil


def unico(ident, usados):
    if ident not in usados:
        usados.add(ident)
        return ident
    for sufijo in range(2, 100):
        candidato = f"{ident}_{sufijo}"
        if candidato not in usados:
            usados.add(candidato)
            return candidato
    raise SystemExit(f"no se pudo desambiguar {ident!r}")


# --------------------------------------------------------------------------
# Emision del SQL
# --------------------------------------------------------------------------

FIRMA = """    in_solicitud         VARCHAR,   -- 1. execution_id
    in_nit_suscriptor    VARCHAR,   -- 2. nit del suscriptor
    in_path_archivo      VARCHAR,   -- 3. folder_path del .val
    in_nemotecnico       VARCHAR,   -- 4. client_id
    in_id_facturacion    VARCHAR,   -- 5. billing_id (LOTE)
    in_fecha_ejecucion   VARCHAR    -- 6. year_month (FECHA)"""

FIRMA_DROP = "VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR"

TITULO_HOJA = {
    "con_datos": 'Con datos ubicacion',
    "sin_datos": 'Sin datos de ubicacion',
    "inconsistencias": 'Inconsistencias',
}


def cabecera(fichero, producto, variante, codigo, excel, n_columnas, procedimiento):
    return f"""-- ============================================================
-- {fichero}
-- Explotacion Reconocer / producto {producto.upper()}, hoja "{TITULO_HOJA[variante]}".
-- {n_columnas} columnas, en el orden y con el origen que define {excel}.
-- Entrada : bdm_datos.exp_solicitud_resuelta (estado {ESTADO[variante]}),
--           poblada por bdm_tempo.sp_exp_cargar_solicitud desde el .val.
-- Origen  : bdm_datos.mat_* (las 7 tablas dominio).
-- Salida  : UNLOAD CSV a mergeTemp/..._{codigo}.{SUFIJO[variante]}/
-- (repo pgm / sp_rcncr_btch_rdshft_pgm_chief)
--
-- Objeto en bdm_tempo. Idempotente (CREATE OR REPLACE).
-- Codificacion: UTF-8 sin BOM, ASCII sin acentos. Nunca GRANT ... TO PUBLIC.
-- GENERADO por tools/gen_sps_explotacion.py -- no editar a mano: regenerar.
-- ------------------------------------------------------------
-- NONATOMIC en toda la cadena de CALL; mezclar modos de transaccion rompe con
--   "P0001: created in one transaction mode cannot be invoked from another".
-- Rollback: DROP PROCEDURE {procedimiento}({FIRMA_DROP}) SIN IF EXISTS
--   (Redshift da "syntax error at or near EXISTS").
-- ============================================================

"""


def bloque_drops(clave, tablas, sangria="  "):
    return "".join(f"{sangria}DROP TABLE IF EXISTS bdm_tempo.stg_exp_{clave}_{t};\n"
                   for t in tablas)


def sql_doc(clave, codigo, variante):
    reparto = ("DISTSTYLE KEY DISTKEY(info_basica)" if variante == "con_datos"
               else "DISTSTYLE EVEN")
    return f"""  -- 1) Documentos de la solicitud en esta hoja. Los tres estados son
  --    disjuntos, asi que las tres salidas particionan el .val.
  CREATE TABLE bdm_tempo.stg_exp_{clave}_doc
  {reparto}
  AS
  SELECT r.solicitud,
         r.producto,
         r.tipo_id,
         r.numero_id,
         r.info_basica,
         r.nombre_solicitud,
         r.causal_codigo
  FROM bdm_datos.exp_solicitud_resuelta r
  WHERE r.solicitud = in_solicitud
    AND r.producto  = '{codigo}'
    AND r.estado    = '{ESTADO[variante]}';

"""


def sql_ubi(clave, columnas_stg):
    extra = "".join(f"         u.{c},\n" for c in columnas_stg["ubica"])
    agr = "".join(f"         ag.{c},\n" for c in columnas_stg["ubiag"])
    conta = "".join(f"         c.{c},\n" for c in columnas_stg["conta"])
    cuerpo = (extra + agr + conta).rstrip(",\n")
    # Solo los productos que proyectan columnas de contactabilidad pagan su union.
    union_conta = ("""
  LEFT JOIN bdm_datos.mat_info_contactabilidad c
    ON c.ubicacion_id = u.id""" if columnas_stg["conta"] else "")
    return f"""  -- 2) Ubicaciones de esos documentos, rankeadas dentro de cada canal.
  --    El orden es UBICA.ORDEN, que es el que escribe el Ordenamiento.
  --    NULLS LAST explicito: en Redshift el defecto de DESC es NULLS FIRST.
  CREATE TABLE bdm_tempo.stg_exp_{clave}_ubi
  DISTSTYLE KEY DISTKEY(info_basica)
  SORTKEY(info_basica, clase)
  AS
  SELECT u.info_basica,
         u.clase,
         ROW_NUMBER() OVER (PARTITION BY u.info_basica, u.clase
                            ORDER BY u.orden NULLS LAST, u.id) AS rn,
{cuerpo}
  FROM bdm_tempo.stg_exp_{clave}_doc d
  JOIN bdm_datos.mat_info_ubicacion u
    ON u.info_basica = d.info_basica
  LEFT JOIN bdm_datos.mat_ubicacion_agregada ag
    ON  ag.info_basica     = u.info_basica
    AND ag.ubicacion_dato  = u.dato
    AND ag.ubicacion_clase = u.clase{union_conta};

"""


def sql_piv(clave, pivote):
    lineas = []
    for ident, clase, rn, columna in pivote:
        lineas.append(f"         MAX(CASE WHEN u.clase = '{clase}' AND u.rn = {rn}"
                      f" THEN u.{columna} END) AS {ident}")
    cuerpo = ",\n".join(lineas)
    return f"""  -- 3) Pivote a una fila por documento.
  --    Obligado MAX(CASE ...): una subconsulta escalar correlacionada en la
  --    lista del SELECT la rechaza Redshift EN EJECUCION con
  --    "XX000: This type of correlated subquery pattern is not supported".
  CREATE TABLE bdm_tempo.stg_exp_{clave}_piv
  DISTSTYLE KEY DISTKEY(info_basica)
  AS
  SELECT u.info_basica,
{cuerpo}
  FROM bdm_tempo.stg_exp_{clave}_ubi u
  GROUP BY u.info_basica;

"""


def sql_pto(clave):
    caso = ("CASE WHEN pi.tipo = v_pto_suc THEN 'SUC'\n"
            "              WHEN pi.tipo = v_pto_com THEN 'COM'\n"
            "              ELSE 'OTR' END")
    return f"""  -- 4) Puntos de interes de esas ubicaciones, rankeados por distancia.
  --    La union es por cod_dw_ubic, NO por la relacion persona-ubicacion.
  --    Los codigos de tipo sucursal/competidor salen de exp_config: el
  --    catalogo homologado todavia no se ha entregado.
  CREATE TABLE bdm_tempo.stg_exp_{clave}_pto
  DISTSTYLE KEY DISTKEY(ubicacion_id)
  AS
  SELECT pi.ubicacion_id,
         {caso} AS grupo_pto,
         ROW_NUMBER() OVER (
           PARTITION BY pi.ubicacion_id, {caso}
           ORDER BY pi.distancia NULLS LAST, pi.id) AS rn_grupo,
         ROW_NUMBER() OVER (
           PARTITION BY pi.ubicacion_id
           ORDER BY pi.distancia NULLS LAST, pi.id) AS rn_todo,
         pi.nombre,
         pi.distancia,
         pi.descripcion_tipo_punto_interes
  FROM bdm_datos.mat_info_punto_interes pi
  JOIN (SELECT DISTINCT cod_dw_ubic
          FROM bdm_tempo.stg_exp_{clave}_ubi
         WHERE cod_dw_ubic IS NOT NULL) s
    ON s.cod_dw_ubic = pi.ubicacion_id;

"""


def sql_mov(clave):
    return f"""  -- 5) Ultima novedad de movilidad de cada documento.
  CREATE TABLE bdm_tempo.stg_exp_{clave}_mov
  DISTSTYLE KEY DISTKEY(info_basica_id)
  AS
  SELECT t.info_basica_id, t.fecha, t.descripcion
  FROM (
    SELECT m.info_basica_id,
           m.fecha,
           m.descripcion,
           ROW_NUMBER() OVER (PARTITION BY m.info_basica_id
                              ORDER BY m.fecha DESC NULLS LAST, m.id DESC) AS rn
    FROM bdm_datos.mat_info_movilidad m
    JOIN bdm_tempo.stg_exp_{clave}_doc d
      ON d.info_basica = m.info_basica_id
  ) t
  WHERE t.rn = 1;

"""


def sql_out(clave, variante, salida, pivote, ptoin, usa_movil):
    columnas = ",\n".join(f"         {expr} AS {ident}" for ident, expr in salida)
    uniones = ["  FROM bdm_tempo.stg_exp_%s_doc d" % clave,
               "  LEFT JOIN bdm_datos.mat_info_basica b",
               "    ON b.id = d.info_basica"]
    if pivote:
        uniones += [f"  LEFT JOIN bdm_tempo.stg_exp_{clave}_piv p",
                    "    ON p.info_basica = d.info_basica"]
    if usa_movil:
        uniones += [f"  LEFT JOIN bdm_tempo.stg_exp_{clave}_mov mv",
                    "    ON mv.info_basica_id = d.info_basica"]
    if variante == "inconsistencias":
        uniones += ["  LEFT JOIN bdm_datos.exp_causal_inconsistencia cz",
                    "    ON cz.codigo = d.causal_codigo"]
    for alias in sorted(ptoin):
        grupo_pto, rn_grupo, ranura = ptoin[alias]
        uniones.append(f"  LEFT JOIN bdm_tempo.stg_exp_{clave}_pto {alias}")
        uniones.append(f"    ON  {alias}.ubicacion_id = p.cod_dw_ubic_direccion_{ranura}")
        if grupo_pto == "TOD":
            uniones.append(f"    AND {alias}.rn_todo      = {rn_grupo}")
        else:
            uniones.append(f"    AND {alias}.grupo_pto    = '{grupo_pto}'")
            uniones.append(f"    AND {alias}.rn_grupo     = {rn_grupo}")
    bloque = "\n".join(uniones)
    return f"""  -- 6) Salida final. Los nombres de columna de esta tabla son la fila de
  --    cabecera del CSV, en el mismo orden que el Excel.
  CREATE TABLE bdm_tempo.stg_exp_{clave}_out
  DISTSTYLE EVEN
  AS
  SELECT
{columnas}
{bloque};

"""


# Columna de staging -> tabla de la que viene
DUENO = {
    "ubica": {"dato", "ciudad", "departamento", "codigo_dane", "tipo", "zona",
              "estrato", "barrio", "localidad", "indicativo", "cod_dw_ubic"},
    "ubiag": {"ubicacion_ultreporte", "ubicacion_reportdesde",
              "ubicacion_numentidades", "ubicacion_numreportes", "fuente"},
    "conta": {"mejor_dia_gestion", "mejor_hora_gestion", "mejor_resultado_3meses",
              "mejor_resultado_6meses", "sector"},
}

# Ficheros de infraestructura del paquete pgm, en orden de despliegue
INFRA = [
    ("00_fn_exp_resolver_param.sql",        "00_rollback_fn_exp_resolver_param.sql"),
    ("01_sp_exp_control_abrir_cerrar.sql",  "01_rollback_sp_exp_control_abrir_cerrar.sql"),
    ("02_sp_exp_unload.sql",                "02_rollback_sp_exp_unload.sql"),
    ("03_sp_exp_cargar_solicitud.sql",      "03_rollback_sp_exp_cargar_solicitud.sql"),
]

LECTURA_CONFIG = """  SELECT cfg.valor INTO {variable}
    FROM bdm_datos.exp_config cfg
   WHERE cfg.parametro = '{parametro}'
     AND cfg.ambiente IN (current_database(), 'TODOS')
   ORDER BY CASE WHEN cfg.ambiente = 'TODOS' THEN 1 ELSE 0 END
   LIMIT 1;
"""


def reparto_staging(pivote, ptoin):
    """Columnas de mat_* que necesita la tabla de staging de ubicaciones."""
    necesarias = {columna for _, _, _, columna in pivote}
    if ptoin:
        necesarias.add("cod_dw_ubic")
    reparto = {"ubica": [], "ubiag": [], "conta": []}
    for tabla, columnas in DUENO.items():
        reparto[tabla] = sorted(necesarias & columnas)
    sobrantes = necesarias - set().union(*DUENO.values())
    if sobrantes:
        raise SystemExit(f"columnas de staging sin dueno: {sorted(sobrantes)}")
    return reparto


def generar_sp(producto, variante, datos, columnas):
    codigo = datos["codigo"]
    clave = f"{producto}_{variante}"
    procedimiento = f"bdm_tempo.sp_{producto}_{variante}"
    fichero = (f"{ORDEN_PRODUCTO[producto]}_{ORDEN_VARIANTE[variante]}"
               f"_sp_{producto}_{variante}.sql")

    salida, pivote, ptoin, usa_movil = clasificar(columnas, variante)
    if len(salida) != len(columnas):
        raise SystemExit(f"{fichero}: {len(salida)} columnas emitidas de {len(columnas)}")

    tablas = ["doc"]
    if pivote:
        tablas += ["ubi", "piv"]
    if ptoin:
        tablas.append("pto")
    if usa_movil:
        tablas.append("mov")
    tablas.append("out")

    partes = [cabecera(fichero, producto, variante, codigo, datos["excel"],
                       len(columnas), procedimiento)]
    partes.append(f"CREATE OR REPLACE PROCEDURE {procedimiento}(\n{FIRMA}\n)\n"
                  "NONATOMIC\nLANGUAGE plpgsql\nAS $$\nDECLARE\n"
                  "    v_corrida_id BIGINT;\n"
                  "    v_filas      BIGINT := 0;\n"
                  "    v_lote       VARCHAR(50);\n"
                  "    v_fecha      VARCHAR(20);\n")
    if ptoin:
        partes.append("    v_pto_suc    VARCHAR(30);\n"
                      "    v_pto_com    VARCHAR(30);\n")
    partes.append("BEGIN\n"
                  "    v_lote  := bdm_datos.exp_resolver_param('LOTE',  in_id_facturacion);\n"
                  "    v_fecha := bdm_datos.exp_resolver_param('FECHA', in_fecha_ejecucion);\n\n"
                  f"    CALL bdm_datos.exp_control_abrir('{codigo}', '{SUFIJO[variante]}',\n"
                  "         in_solicitud, v_lote, v_fecha, v_corrida_id);\n\n"
                  "    BEGIN\n")

    cuerpo = []
    if ptoin:
        cuerpo.append("  -- Codigos de tipo de punto de interes, por ambiente.\n")
        cuerpo.append(LECTURA_CONFIG.format(variable="v_pto_suc",
                                            parametro="ptoin_tipo_sucursal"))
        cuerpo.append(LECTURA_CONFIG.format(variable="v_pto_com",
                                            parametro="ptoin_tipo_competidor"))
        cuerpo.append("\n")

    cuerpo.append(bloque_drops(clave, tablas))
    cuerpo.append("\n")
    cuerpo.append(sql_doc(clave, codigo, variante))
    if pivote:
        cuerpo.append(sql_ubi(clave, reparto_staging(pivote, ptoin)))
        cuerpo.append(sql_piv(clave, pivote))
    if ptoin:
        cuerpo.append(sql_pto(clave))
    if usa_movil:
        cuerpo.append(sql_mov(clave))
    cuerpo.append(sql_out(clave, variante, salida, pivote, ptoin, usa_movil))
    cuerpo.append(f"""  -- 7) UNLOAD a la carpeta que el Glue del Framework Batch lee.
  CALL bdm_datos.exp_unload(
       v_corrida_id,
       'SELECT * FROM bdm_tempo.stg_exp_{clave}_out',
       '{codigo}.{SUFIJO[variante]}',
       in_solicitud, in_nemotecnico, in_id_facturacion, in_fecha_ejecucion,
       v_filas);

""")
    cuerpo.append(bloque_drops(clave, tablas))
    cuerpo.append("\n      CALL bdm_datos.exp_control_cerrar(v_corrida_id, 'completado', v_filas);\n")

    # Reindentar el cuerpo dentro del BEGIN ... EXCEPTION
    texto = "".join(cuerpo)
    texto = "\n".join(("    " + l) if l.strip() else l
                      for l in texto.split("\n"))
    partes.append(texto)
    partes.append("""
    EXCEPTION WHEN OTHERS THEN
""" + bloque_drops(clave, tablas, sangria="      ") + """      CALL bdm_datos.exp_control_cerrar(v_corrida_id, 'fallido', 0);
      RAISE;
    END;
END;
$$;
""")

    reverso = f"""-- ============================================================
-- {fichero} (rollback)
-- Elimina {procedimiento}.
-- Redshift NO soporta DROP PROCEDURE IF EXISTS: la firma repite la del CREATE
-- caracter por caracter.
-- ============================================================

DROP PROCEDURE {procedimiento}({FIRMA_DROP});
"""
    return fichero, "".join(partes), reverso, len(columnas)


def main():
    contrato_json, destino = sys.argv[1], sys.argv[2]
    with open(contrato_json, encoding="utf-8") as origen:
        contrato = json.load(origen)

    os.makedirs(f"{destino}/SQL", exist_ok=True)
    os.makedirs(f"{destino}/RevSQL", exist_ok=True)

    generados = []
    for producto in sorted(ORDEN_PRODUCTO, key=ORDEN_PRODUCTO.get):
        datos = contrato[producto]
        for variante in VARIANTES:
            fichero, sql, reverso, n = generar_sp(
                producto, variante, datos, datos["hojas"][variante])
            with open(f"{destino}/SQL/{fichero}", "w", encoding="utf-8") as salida:
                salida.write(sql)
            with open(f"{destino}/RevSQL/{fichero}", "w", encoding="utf-8") as salida:
                salida.write(reverso)
            generados.append((fichero, n))
            print(f"  {fichero:48s} {n:3d} columnas")

    # deploy.par: infraestructura y despues los 18. rollback.par: el reverso exacto.
    despliegue = [f for f, _ in INFRA] + [f for f, _ in generados]
    reversos = [r for _, r in INFRA] + [f for f, _ in generados]
    with open(f"{destino}/deploy.par", "w", encoding="utf-8", newline="\n") as salida:
        salida.write("".join(f"{linea}\n" for linea in despliegue))
    with open(f"{destino}/rollback.par", "w", encoding="utf-8", newline="\n") as salida:
        salida.write("".join(f"{linea}\n" for linea in reversed(reversos)))
    print(f"\n{len(generados)} procedimientos, "
          f"{len(despliegue)} lineas en deploy.par")


if __name__ == "__main__":
    main()
