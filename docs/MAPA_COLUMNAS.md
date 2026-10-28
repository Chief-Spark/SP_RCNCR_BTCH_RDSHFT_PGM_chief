# Mapa de columnas de la Explotacion Reconocer

Generado por `tools/verificar_contrato.py`. **No editar a mano.**

Relaciona cada columna del Excel de producto con el nombre que lleva en
la cabecera del CSV que emite el `UNLOAD`. El orden de esta tabla es el
orden de las columnas del CSV.

La cabecera va en snake_case y no con la prosa de la fila 2 del Excel
porque esa prosa repite nombres -- en Esencial, `Fecha repordato desde`
aparece diez veces -- y Redshift no admite dos columnas homonimas.

## PP500001 / esencial / hoja "Con datos ubicacion"

118 columnas. Fuente: `Reconocer_Esencial.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `BASIC.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `BASIC.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |
| 13 | M | DATOS DE IDENTIFICACION | CIIU | `ciiu` | `BASIC.CIIU` |
| 14 | N | DATOS DE IDENTIFICACION | Actividad economica | `actividad_economica` | `BASIC.ACTIVIDAD_ECONOMICA` |
| 15 | O | TELEFONOS | Ciudad Telefono 1 | `ciudad_telefono_1` | `UBICA.CIUDAD` |
| 16 | P | TELEFONOS | Departamento Telefono 1 | `departamento_telefono_1` | `UBICA.DEPARTAMENTO` |
| 17 | Q | TELEFONOS | Codigo DANE ciudad Telefono 1 | `codigo_dane_ciudad_telefono_1` | `UBICA.CODIGO_DANE` |
| 18 | R | TELEFONOS | Codigo DANE departamento Telefono 1 | `codigo_dane_departamento_telefono_1` | `UBICA.CODIGO_DANE` |
| 19 | S | TELEFONOS | Numero Telefono 1 | `numero_telefono_1` | `UBICA.DATO` |
| 20 | T | TELEFONOS | Tipo Telefono 1 | `tipo_telefono_1` | `UBICA.TIPO` |
| 21 | U | TELEFONOS | Fecha ultima actualizacion Telefono 1 | `fecha_ultima_actualizacion_telefono_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 22 | V | TELEFONOS | Numero de entidades reporta Telefono 1 | `numero_de_entidades_reporta_telefono_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 23 | W | TELEFONOS | Ciudad Telefono 2 | `ciudad_telefono_2` | `UBICA.CIUDAD` |
| 24 | X | TELEFONOS | Departamento Telefono 2 | `departamento_telefono_2` | `UBICA.DEPARTAMENTO` |
| 25 | Y | TELEFONOS | Codigo DANE ciudad Telefono 2 | `codigo_dane_ciudad_telefono_2` | `UBICA.CODIGO_DANE` |
| 26 | Z | TELEFONOS | Codigo DANE departamento Telefono 2 | `codigo_dane_departamento_telefono_2` | `UBICA.CODIGO_DANE` |
| 27 | AA | TELEFONOS | Numero Telefono 2 | `numero_telefono_2` | `UBICA.DATO` |
| 28 | AB | TELEFONOS | Tipo Telefono 2 | `tipo_telefono_2` | `UBICA.TIPO` |
| 29 | AC | TELEFONOS | Fecha ultima actualizacion Telefono 2 | `fecha_ultima_actualizacion_telefono_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 30 | AD | TELEFONOS | Numero de entidades reporta Telefono 2 | `numero_de_entidades_reporta_telefono_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 31 | AE | TELEFONOS | Ciudad Telefono 3 | `ciudad_telefono_3` | `UBICA.CIUDAD` |
| 32 | AF | TELEFONOS | Departamento Telefono 3 | `departamento_telefono_3` | `UBICA.DEPARTAMENTO` |
| 33 | AG | TELEFONOS | Codigo DANE ciudad Telefono 3 | `codigo_dane_ciudad_telefono_3` | `UBICA.CODIGO_DANE` |
| 34 | AH | TELEFONOS | Codigo DANE departamento Telefono 3 | `codigo_dane_departamento_telefono_3` | `UBICA.CODIGO_DANE` |
| 35 | AI | TELEFONOS | Numero Telefono 3 | `numero_telefono_3` | `UBICA.DATO` |
| 36 | AJ | TELEFONOS | Tipo Telefono 3 | `tipo_telefono_3` | `UBICA.TIPO` |
| 37 | AK | TELEFONOS | Fecha ultima actualizacion Telefono 3 | `fecha_ultima_actualizacion_telefono_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 38 | AL | TELEFONOS | Numero de entidades reporta Telefono 3 | `numero_de_entidades_reporta_telefono_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 39 | AM | DIRECCIONES | Ciudad Direccion 1 | `ciudad_direccion_1` | `UBICA.CIUDAD` |
| 40 | AN | DIRECCIONES | Departamento Direccion 1 | `departamento_direccion_1` | `UBICA.DEPARTAMENTO` |
| 41 | AO | DIRECCIONES | Codigo DANE ciudad Direccion 1 | `codigo_dane_ciudad_direccion_1` | `UBICA.CODIGO_DANE` |
| 42 | AP | DIRECCIONES | Codigo DANE departamento Direccion 1 | `codigo_dane_departamento_direccion_1` | `UBICA.CODIGO_DANE` |
| 43 | AQ | DIRECCIONES | Direccion 1 | `direccion_1` | `UBICA.DATO` |
| 44 | AR | DIRECCIONES | Tipo Direccion 1 | `tipo_direccion_1` | `UBICA.TIPO` |
| 45 | AS | DIRECCIONES | Zona 1 | `zona_1` | `UBICA.ZONA` |
| 46 | AT | DIRECCIONES | Estrato Direccion 1 | `estrato_direccion_1` | `UBICA.ESTRATO` |
| 47 | AU | DIRECCIONES | Fecha ultima actualizacion Direccion 1 | `fecha_ultima_actualizacion_direccion_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 48 | AV | DIRECCIONES | Numero de entidades reporta Direccion 1 | `numero_de_entidades_reporta_direccion_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 49 | AW | DIRECCIONES | Ciudad Direccion 2 | `ciudad_direccion_2` | `UBICA.CIUDAD` |
| 50 | AX | DIRECCIONES | Departamento Direccion 2 | `departamento_direccion_2` | `UBICA.DEPARTAMENTO` |
| 51 | AY | DIRECCIONES | Codigo DANE ciudad Direccion 2 | `codigo_dane_ciudad_direccion_2` | `UBICA.CODIGO_DANE` |
| 52 | AZ | DIRECCIONES | Codigo DANE departamento Direccion 2 | `codigo_dane_departamento_direccion_2` | `UBICA.CODIGO_DANE` |
| 53 | BA | DIRECCIONES | Direccion 2 | `direccion_2` | `UBICA.DATO` |
| 54 | BB | DIRECCIONES | Tipo Direccion 2 | `tipo_direccion_2` | `UBICA.TIPO` |
| 55 | BC | DIRECCIONES | Zona 2 | `zona_2` | `UBICA.ZONA` |
| 56 | BD | DIRECCIONES | Estrato Direccion 2 | `estrato_direccion_2` | `UBICA.ESTRATO` |
| 57 | BE | DIRECCIONES | Fecha ultima actualizacion Direccion 2 | `fecha_ultima_actualizacion_direccion_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 58 | BF | DIRECCIONES | Numero de entidades reporta Direccion 2 | `numero_de_entidades_reporta_direccion_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 59 | BG | DIRECCIONES | Ciudad Direccion 3 | `ciudad_direccion_3` | `UBICA.CIUDAD` |
| 60 | BH | DIRECCIONES | Departamento Direccion 3 | `departamento_direccion_3` | `UBICA.DEPARTAMENTO` |
| 61 | BI | DIRECCIONES | Codigo DANE ciudad Direccion 3 | `codigo_dane_ciudad_direccion_3` | `UBICA.CODIGO_DANE` |
| 62 | BJ | DIRECCIONES | Codigo DANE departamento Direccion 3 | `codigo_dane_departamento_direccion_3` | `UBICA.CODIGO_DANE` |
| 63 | BK | DIRECCIONES | Direccion 3 | `direccion_3` | `UBICA.DATO` |
| 64 | BL | DIRECCIONES | Tipo Direccion 3 | `tipo_direccion_3` | `UBICA.TIPO` |
| 65 | BM | DIRECCIONES | Zona 3 | `zona_3` | `UBICA.ZONA` |
| 66 | BN | DIRECCIONES | Estrato Direccion 3 | `estrato_direccion_3` | `UBICA.ESTRATO` |
| 67 | BO | DIRECCIONES | Fecha ultima actualizacion Direccion 3 | `fecha_ultima_actualizacion_direccion_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 68 | BP | DIRECCIONES | Numero de entidades reporta Direccion 3 | `numero_de_entidades_reporta_direccion_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 69 | BQ | DATOS ADICIONALES | Correo 1 | `correo_1` | `UBICA.DATO` |
| 70 | BR | DATOS ADICIONALES | Fecha repordato desde | `correo_1_fecha_repordato_desde` | `UBIAG.UBICACION_REPORTDESDE` |
| 71 | BS | DATOS ADICIONALES | Fecha ultimo reporte | `correo_1_fecha_ultimo_reporte` | `UBIAG.UBICACION_ULTREPORTE` |
| 72 | BT | DATOS ADICIONALES | nro de suscriptores | `correo_1_nro_de_suscriptores` | `UBIAG.UBICACION_NUMENTIDADES` |
| 73 | BU | DATOS ADICIONALES | Cantidad de veces reportado | `correo_1_cantidad_de_veces_reportado` | `UBIAG.UBICACION_NUMREPORTES` |
| 74 | BV | DATOS ADICIONALES | Correo 2 | `correo_2` | `UBICA.DATO` |
| 75 | BW | DATOS ADICIONALES | Fecha repordato desde | `correo_2_fecha_repordato_desde` | `UBIAG.UBICACION_REPORTDESDE` |
| 76 | BX | DATOS ADICIONALES | Fecha ultimo reporte | `correo_2_fecha_ultimo_reporte` | `UBIAG.UBICACION_ULTREPORTE` |
| 77 | BY | DATOS ADICIONALES | nro de suscriptores | `correo_2_nro_de_suscriptores` | `UBIAG.UBICACION_NUMENTIDADES` |
| 78 | BZ | DATOS ADICIONALES | Cantidad de veces reportado | `correo_2_cantidad_de_veces_reportado` | `UBIAG.UBICACION_NUMREPORTES` |
| 79 | CA | DATOS ADICIONALES | Correo 3 | `correo_3` | `UBICA.DATO` |
| 80 | CB | DATOS ADICIONALES | Fecha repordato desde | `correo_3_fecha_repordato_desde` | `UBIAG.UBICACION_REPORTDESDE` |
| 81 | CC | DATOS ADICIONALES | Fecha ultimo reporte | `correo_3_fecha_ultimo_reporte` | `UBIAG.UBICACION_ULTREPORTE` |
| 82 | CD | DATOS ADICIONALES | nro de suscriptores | `correo_3_nro_de_suscriptores` | `UBIAG.UBICACION_NUMENTIDADES` |
| 83 | CE | DATOS ADICIONALES | Cantidad de veces reportado | `correo_3_cantidad_de_veces_reportado` | `UBIAG.UBICACION_NUMREPORTES` |
| 84 | CF | DATOS ADICIONALES | Correo 4 | `correo_4` | `UBICA.DATO` |
| 85 | CG | DATOS ADICIONALES | Fecha repordato desde | `correo_4_fecha_repordato_desde` | `UBIAG.UBICACION_REPORTDESDE` |
| 86 | CH | DATOS ADICIONALES | Fecha ultimo reporte | `correo_4_fecha_ultimo_reporte` | `UBIAG.UBICACION_ULTREPORTE` |
| 87 | CI | DATOS ADICIONALES | nro de suscriptores | `correo_4_nro_de_suscriptores` | `UBIAG.UBICACION_NUMENTIDADES` |
| 88 | CJ | DATOS ADICIONALES | Cantidad de veces reportado | `correo_4_cantidad_de_veces_reportado` | `UBIAG.UBICACION_NUMREPORTES` |
| 89 | CK | DATOS ADICIONALES | Correo 5 | `correo_5` | `UBICA.DATO` |
| 90 | CL | DATOS ADICIONALES | Fecha repordato desde | `correo_5_fecha_repordato_desde` | `UBIAG.UBICACION_REPORTDESDE` |
| 91 | CM | DATOS ADICIONALES | Fecha ultimo reporte | `correo_5_fecha_ultimo_reporte` | `UBIAG.UBICACION_ULTREPORTE` |
| 92 | CN | DATOS ADICIONALES | nro de suscriptores | `correo_5_nro_de_suscriptores` | `UBIAG.UBICACION_NUMENTIDADES` |
| 93 | CO | DATOS ADICIONALES | Cantidad de veces reportado | `correo_5_cantidad_de_veces_reportado` | `UBIAG.UBICACION_NUMREPORTES` |
| 94 | CP | DATOS ADICIONALES | Celular 1 | `celular_1` | `UBICA.DATO` |
| 95 | CQ | DATOS ADICIONALES | Fecha repordato desde | `celular_1_fecha_repordato_desde` | `UBIAG.UBICACION_REPORTDESDE` |
| 96 | CR | DATOS ADICIONALES | Fecha ultimo reporte | `celular_1_fecha_ultimo_reporte` | `UBIAG.UBICACION_ULTREPORTE` |
| 97 | CS | DATOS ADICIONALES | nro de suscriptores | `celular_1_nro_de_suscriptores` | `UBIAG.UBICACION_NUMENTIDADES` |
| 98 | CT | DATOS ADICIONALES | Cantidad de veces reportado | `celular_1_cantidad_de_veces_reportado` | `UBIAG.UBICACION_NUMREPORTES` |
| 99 | CU | DATOS ADICIONALES | Celular 2 | `celular_2` | `UBICA.DATO` |
| 100 | CV | DATOS ADICIONALES | Fecha repordato desde | `celular_2_fecha_repordato_desde` | `UBIAG.UBICACION_REPORTDESDE` |
| 101 | CW | DATOS ADICIONALES | Fecha ultimo reporte | `celular_2_fecha_ultimo_reporte` | `UBIAG.UBICACION_ULTREPORTE` |
| 102 | CX | DATOS ADICIONALES | nro de suscriptores | `celular_2_nro_de_suscriptores` | `UBIAG.UBICACION_NUMENTIDADES` |
| 103 | CY | DATOS ADICIONALES | Cantidad de veces reportado | `celular_2_cantidad_de_veces_reportado` | `UBIAG.UBICACION_NUMREPORTES` |
| 104 | CZ | DATOS ADICIONALES | Celular 3 | `celular_3` | `UBICA.DATO` |
| 105 | DA | DATOS ADICIONALES | Fecha repordato desde | `celular_3_fecha_repordato_desde` | `UBIAG.UBICACION_REPORTDESDE` |
| 106 | DB | DATOS ADICIONALES | Fecha ultimo reporte | `celular_3_fecha_ultimo_reporte` | `UBIAG.UBICACION_ULTREPORTE` |
| 107 | DC | DATOS ADICIONALES | nro de suscriptores | `celular_3_nro_de_suscriptores` | `UBIAG.UBICACION_NUMENTIDADES` |
| 108 | DD | DATOS ADICIONALES | Cantidad de veces reportado | `celular_3_cantidad_de_veces_reportado` | `UBIAG.UBICACION_NUMREPORTES` |
| 109 | DE | DATOS ADICIONALES | Celular 4 | `celular_4` | `UBICA.DATO` |
| 110 | DF | DATOS ADICIONALES | Fecha repordato desde | `celular_4_fecha_repordato_desde` | `UBIAG.UBICACION_REPORTDESDE` |
| 111 | DG | DATOS ADICIONALES | Fecha ultimo reporte | `celular_4_fecha_ultimo_reporte` | `UBIAG.UBICACION_ULTREPORTE` |
| 112 | DH | DATOS ADICIONALES | nro de suscriptores | `celular_4_nro_de_suscriptores` | `UBIAG.UBICACION_NUMENTIDADES` |
| 113 | DI | DATOS ADICIONALES | Cantidad de veces reportado | `celular_4_cantidad_de_veces_reportado` | `UBIAG.UBICACION_NUMREPORTES` |
| 114 | DJ | DATOS ADICIONALES | Celular 5 | `celular_5` | `UBICA.DATO` |
| 115 | DK | DATOS ADICIONALES | Fecha repordato desde | `celular_5_fecha_repordato_desde` | `UBIAG.UBICACION_REPORTDESDE` |
| 116 | DL | DATOS ADICIONALES | Fecha ultimo reporte | `celular_5_fecha_ultimo_reporte` | `UBIAG.UBICACION_ULTREPORTE` |
| 117 | DM | DATOS ADICIONALES | nro de suscriptores | `celular_5_nro_de_suscriptores` | `UBIAG.UBICACION_NUMENTIDADES` |
| 118 | DN | DATOS ADICIONALES | Cantidad de veces reportado | `celular_5_cantidad_de_veces_reportado` | `UBIAG.UBICACION_NUMREPORTES` |

## PP500001 / esencial / hoja "Sin datos de ubicacion"

14 columnas. Fuente: `Reconocer_Esencial.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |
| 13 | M | DATOS DE IDENTIFICACION | CIIU | `ciiu` | `BASIC.CIIU` |
| 14 | N | DATOS DE IDENTIFICACION | Actividad economica | `actividad_economica` | `BASIC.ACTIVIDAD_ECONOMICA` |

## PP500001 / esencial / hoja "Inconsistencias"

9 columnas. Fuente: `Reconocer_Esencial.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A |  | TIPO_ID | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B |  | NUMERO_ID | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C |  | NOMBRE_COMPLETO | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 4 | D |  | NOMBRE_ENTIDAD | `nombre_entidad` | `"Por definir"` |
| 5 | E |  | FECHA_EXPEDICION | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 6 | F |  | CIUDAD_EXPEDICION | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 7 | G |  | DEPARTAMENTO_EXPEDICION | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 8 | H |  | ESTADO | `estado` | `"Por definir"` |
| 9 | I |  | CAUSAL | `causal` | `"Por definir"` |

## PP500002 / ampliado / hoja "Con datos ubicacion"

198 columnas. Fuente: `Reconocer_Ampliado.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |
| 13 | M | DATOS DE IDENTIFICACION | CIIU | `ciiu` | `BASIC.CIIU` |
| 14 | N | DATOS DE IDENTIFICACION | Actividad economica | `actividad_economica` | `BASIC.ACTIVIDAD_ECONOMICA` |
| 15 | O | TELEFONOS | Ciudad Telefono 1 | `ciudad_telefono_1` | `UBICA.CIUDAD` |
| 16 | P | TELEFONOS | Departamento Telefono 1 | `departamento_telefono_1` | `UBICA.DEPARTAMENTO` |
| 17 | Q | TELEFONOS | Codigo DANE ciudad Telefono 1 | `codigo_dane_ciudad_telefono_1` | `UBICA.CODIGO_DANE` |
| 18 | R | TELEFONOS | Codigo DANE departamento Telefono 1 | `codigo_dane_departamento_telefono_1` | `UBICA.CODIGO_DANE` |
| 19 | S | TELEFONOS | Numero Telefono 1 | `numero_telefono_1` | `UBICA.DATO` |
| 20 | T | TELEFONOS | Tipo Telefono 1 | `tipo_telefono_1` | `UBICA.TIPO` |
| 21 | U | TELEFONOS | Fecha ultima actualizacion Telefono 1 | `fecha_ultima_actualizacion_telefono_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 22 | V | TELEFONOS | Numero de entidades reporta Telefono 1 | `numero_de_entidades_reporta_telefono_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 23 | W | TELEFONOS | Ciudad Telefono 2 | `ciudad_telefono_2` | `UBICA.CIUDAD` |
| 24 | X | TELEFONOS | Departamento Telefono 2 | `departamento_telefono_2` | `UBICA.DEPARTAMENTO` |
| 25 | Y | TELEFONOS | Codigo DANE ciudad Telefono 2 | `codigo_dane_ciudad_telefono_2` | `UBICA.CODIGO_DANE` |
| 26 | Z | TELEFONOS | Codigo DANE departamento Telefono 2 | `codigo_dane_departamento_telefono_2` | `UBICA.CODIGO_DANE` |
| 27 | AA | TELEFONOS | Numero Telefono 2 | `numero_telefono_2` | `UBICA.DATO` |
| 28 | AB | TELEFONOS | Tipo Telefono 2 | `tipo_telefono_2` | `UBICA.TIPO` |
| 29 | AC | TELEFONOS | Fecha ultima actualizacion Telefono 2 | `fecha_ultima_actualizacion_telefono_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 30 | AD | TELEFONOS | Numero de entidades reporta Telefono 2 | `numero_de_entidades_reporta_telefono_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 31 | AE | TELEFONOS | Ciudad Telefono 3 | `ciudad_telefono_3` | `UBICA.CIUDAD` |
| 32 | AF | TELEFONOS | Departamento Telefono 3 | `departamento_telefono_3` | `UBICA.DEPARTAMENTO` |
| 33 | AG | TELEFONOS | Codigo DANE ciudad Telefono 3 | `codigo_dane_ciudad_telefono_3` | `UBICA.CODIGO_DANE` |
| 34 | AH | TELEFONOS | Codigo DANE departamento Telefono 3 | `codigo_dane_departamento_telefono_3` | `UBICA.CODIGO_DANE` |
| 35 | AI | TELEFONOS | Numero Telefono 3 | `numero_telefono_3` | `UBICA.DATO` |
| 36 | AJ | TELEFONOS | Tipo Telefono 3 | `tipo_telefono_3` | `UBICA.TIPO` |
| 37 | AK | TELEFONOS | Fecha ultima actualizacion Telefono 3 | `fecha_ultima_actualizacion_telefono_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 38 | AL | TELEFONOS | Numero de entidades reporta Telefono 3 | `numero_de_entidades_reporta_telefono_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 39 | AM | TELEFONOS | Ciudad Telefono 4 | `ciudad_telefono_4` | `UBICA.CIUDAD` |
| 40 | AN | TELEFONOS | Departamento Telefono 4 | `departamento_telefono_4` | `UBICA.DEPARTAMENTO` |
| 41 | AO | TELEFONOS | Codigo DANE ciudad Telefono 4 | `codigo_dane_ciudad_telefono_4` | `UBICA.CODIGO_DANE` |
| 42 | AP | TELEFONOS | Codigo DANE departamento Telefono 4 | `codigo_dane_departamento_telefono_4` | `UBICA.CODIGO_DANE` |
| 43 | AQ | TELEFONOS | Numero Telefono 4 | `numero_telefono_4` | `UBICA.DATO` |
| 44 | AR | TELEFONOS | Tipo Telefono 4 | `tipo_telefono_4` | `UBICA.TIPO` |
| 45 | AS | TELEFONOS | Fecha ultima actualizacion Telefono 4 | `fecha_ultima_actualizacion_telefono_4` | `UBIAG.UBICACION_ULTREPORTE` |
| 46 | AT | TELEFONOS | Numero de entidades reporta Telefono 4 | `numero_de_entidades_reporta_telefono_4` | `UBIAG.UBICACION_NUMENTIDADES` |
| 47 | AU | TELEFONOS | Ciudad Telefono 5 | `ciudad_telefono_5` | `UBICA.CIUDAD` |
| 48 | AV | TELEFONOS | Departamento Telefono 5 | `departamento_telefono_5` | `UBICA.DEPARTAMENTO` |
| 49 | AW | TELEFONOS | Codigo DANE ciudad Telefono 5 | `codigo_dane_ciudad_telefono_5` | `UBICA.CODIGO_DANE` |
| 50 | AX | TELEFONOS | Codigo DANE departamento Telefono 5 | `codigo_dane_departamento_telefono_5` | `UBICA.CODIGO_DANE` |
| 51 | AY | TELEFONOS | Numero Telefono 5 | `numero_telefono_5` | `UBICA.DATO` |
| 52 | AZ | TELEFONOS | Tipo Telefono 5 | `tipo_telefono_5` | `UBICA.TIPO` |
| 53 | BA | TELEFONOS | Fecha ultima actualizacion Telefono 5 | `fecha_ultima_actualizacion_telefono_5` | `UBIAG.UBICACION_ULTREPORTE` |
| 54 | BB | TELEFONOS | Numero de entidades reporta Telefono 5 | `numero_de_entidades_reporta_telefono_5` | `UBIAG.UBICACION_NUMENTIDADES` |
| 55 | BC | TELEFONOS | Ciudad Telefono 6 | `ciudad_telefono_6` | `UBICA.CIUDAD` |
| 56 | BD | TELEFONOS | Departamento Telefono 6 | `departamento_telefono_6` | `UBICA.DEPARTAMENTO` |
| 57 | BE | TELEFONOS | Codigo DANE ciudad Telefono 6 | `codigo_dane_ciudad_telefono_6` | `UBICA.CODIGO_DANE` |
| 58 | BF | TELEFONOS | Codigo DANE departamento Telefono 6 | `codigo_dane_departamento_telefono_6` | `UBICA.CODIGO_DANE` |
| 59 | BG | TELEFONOS | Numero Telefono 6 | `numero_telefono_6` | `UBICA.DATO` |
| 60 | BH | TELEFONOS | Tipo Telefono 6 | `tipo_telefono_6` | `UBICA.TIPO` |
| 61 | BI | TELEFONOS | Fecha ultima actualizacion Telefono 6 | `fecha_ultima_actualizacion_telefono_6` | `UBIAG.UBICACION_ULTREPORTE` |
| 62 | BJ | TELEFONOS | Numero de entidades reporta Telefono 6 | `numero_de_entidades_reporta_telefono_6` | `UBIAG.UBICACION_NUMENTIDADES` |
| 63 | BK | TELEFONOS | Ciudad Telefono 7 | `ciudad_telefono_7` | `UBICA.CIUDAD` |
| 64 | BL | TELEFONOS | Departamento Telefono 7 | `departamento_telefono_7` | `UBICA.DEPARTAMENTO` |
| 65 | BM | TELEFONOS | Codigo DANE ciudad Telefono 7 | `codigo_dane_ciudad_telefono_7` | `UBICA.CODIGO_DANE` |
| 66 | BN | TELEFONOS | Codigo DANE departamento Telefono 7 | `codigo_dane_departamento_telefono_7` | `UBICA.CODIGO_DANE` |
| 67 | BO | TELEFONOS | Numero Telefono 7 | `numero_telefono_7` | `UBICA.DATO` |
| 68 | BP | TELEFONOS | Tipo Telefono 7 | `tipo_telefono_7` | `UBICA.TIPO` |
| 69 | BQ | TELEFONOS | Fecha ultima actualizacion Telefono 7 | `fecha_ultima_actualizacion_telefono_7` | `UBIAG.UBICACION_ULTREPORTE` |
| 70 | BR | TELEFONOS | Numero de entidades reporta Telefono 7 | `numero_de_entidades_reporta_telefono_7` | `UBIAG.UBICACION_NUMENTIDADES` |
| 71 | BS | TELEFONOS | Ciudad Telefono 8 | `ciudad_telefono_8` | `UBICA.CIUDAD` |
| 72 | BT | TELEFONOS | Departamento Telefono 8 | `departamento_telefono_8` | `UBICA.DEPARTAMENTO` |
| 73 | BU | TELEFONOS | Codigo DANE ciudad Telefono 8 | `codigo_dane_ciudad_telefono_8` | `UBICA.CODIGO_DANE` |
| 74 | BV | TELEFONOS | Codigo DANE departamento Telefono 8 | `codigo_dane_departamento_telefono_8` | `UBICA.CODIGO_DANE` |
| 75 | BW | TELEFONOS | Numero Telefono 8 | `numero_telefono_8` | `UBICA.DATO` |
| 76 | BX | TELEFONOS | Tipo Telefono 8 | `tipo_telefono_8` | `UBICA.TIPO` |
| 77 | BY | TELEFONOS | Fecha ultima actualizacion Telefono 8 | `fecha_ultima_actualizacion_telefono_8` | `UBIAG.UBICACION_ULTREPORTE` |
| 78 | BZ | TELEFONOS | Numero de entidades reporta Telefono 8 | `numero_de_entidades_reporta_telefono_8` | `UBIAG.UBICACION_NUMENTIDADES` |
| 79 | CA | TELEFONOS | Ciudad Telefono 9 | `ciudad_telefono_9` | `UBICA.CIUDAD` |
| 80 | CB | TELEFONOS | Departamento Telefono 9 | `departamento_telefono_9` | `UBICA.DEPARTAMENTO` |
| 81 | CC | TELEFONOS | Codigo DANE ciudad Telefono 9 | `codigo_dane_ciudad_telefono_9` | `UBICA.CODIGO_DANE` |
| 82 | CD | TELEFONOS | Codigo DANE departamento Telefono 9 | `codigo_dane_departamento_telefono_9` | `UBICA.CODIGO_DANE` |
| 83 | CE | TELEFONOS | Numero Telefono 9 | `numero_telefono_9` | `UBICA.DATO` |
| 84 | CF | TELEFONOS | Tipo Telefono 9 | `tipo_telefono_9` | `UBICA.TIPO` |
| 85 | CG | TELEFONOS | Fecha ultima actualizacion Telefono 9 | `fecha_ultima_actualizacion_telefono_9` | `UBIAG.UBICACION_ULTREPORTE` |
| 86 | CH | TELEFONOS | Numero de entidades reporta Telefono 9 | `numero_de_entidades_reporta_telefono_9` | `UBIAG.UBICACION_NUMENTIDADES` |
| 87 | CI | TELEFONOS | Ciudad Telefono10 | `ciudad_telefono10` | `UBICA.CIUDAD` |
| 88 | CJ | TELEFONOS | Departamento Telefono10 | `departamento_telefono10` | `UBICA.DEPARTAMENTO` |
| 89 | CK | TELEFONOS | Codigo DANE ciudad Telefono10 | `codigo_dane_ciudad_telefono10` | `UBICA.CODIGO_DANE` |
| 90 | CL | TELEFONOS | Codigo DANE departamento Telefono10 | `codigo_dane_departamento_telefono10` | `UBICA.CODIGO_DANE` |
| 91 | CM | TELEFONOS | Numero Telefono10 | `numero_telefono10` | `UBICA.DATO` |
| 92 | CN | TELEFONOS | Tipo Telefono10 | `tipo_telefono10` | `UBICA.TIPO` |
| 93 | CO | TELEFONOS | Fecha ultima actualizacion Telefono10 | `fecha_ultima_actualizacion_telefono10` | `UBIAG.UBICACION_ULTREPORTE` |
| 94 | CP | TELEFONOS | Numero de entidades reporta Telefono10 | `numero_de_entidades_reporta_telefono10` | `UBIAG.UBICACION_NUMENTIDADES` |
| 95 | CQ | DIRECCIONES | Ciudad Direccion 1 | `ciudad_direccion_1` | `UBICA.CIUDAD` |
| 96 | CR | DIRECCIONES | Departamento Direccion 1 | `departamento_direccion_1` | `UBICA.DEPARTAMENTO` |
| 97 | CS | DIRECCIONES | Codigo DANE ciudad Direccion 1 | `codigo_dane_ciudad_direccion_1` | `UBICA.CODIGO_DANE` |
| 98 | CT | DIRECCIONES | Codigo DANE departamento Direccion 1 | `codigo_dane_departamento_direccion_1` | `UBICA.CODIGO_DANE` |
| 99 | CU | DIRECCIONES | Direccion 1 | `direccion_1` | `UBICA.DATO` |
| 100 | CV | DIRECCIONES | Tipo Direccion 1 | `tipo_direccion_1` | `UBICA.TIPO` |
| 101 | CW | DIRECCIONES | Zona 1 | `zona_1` | `UBICA.ZONA` |
| 102 | CX | DIRECCIONES | Estrato Direccion 1 | `estrato_direccion_1` | `UBICA.ESTRATO` |
| 103 | CY | DIRECCIONES | Fecha ultima actualizacion Direccion 1 | `fecha_ultima_actualizacion_direccion_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 104 | CZ | DIRECCIONES | Numero de entidades reporta Direccion 1 | `numero_de_entidades_reporta_direccion_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 105 | DA | DIRECCIONES | Ciudad Direccion 2 | `ciudad_direccion_2` | `UBICA.CIUDAD` |
| 106 | DB | DIRECCIONES | Departamento Direccion 2 | `departamento_direccion_2` | `UBICA.DEPARTAMENTO` |
| 107 | DC | DIRECCIONES | Codigo DANE ciudad Direccion 2 | `codigo_dane_ciudad_direccion_2` | `UBICA.CODIGO_DANE` |
| 108 | DD | DIRECCIONES | Codigo DANE departamento Direccion 2 | `codigo_dane_departamento_direccion_2` | `UBICA.CODIGO_DANE` |
| 109 | DE | DIRECCIONES | Direccion 2 | `direccion_2` | `UBICA.DATO` |
| 110 | DF | DIRECCIONES | Tipo Direccion 2 | `tipo_direccion_2` | `UBICA.TIPO` |
| 111 | DG | DIRECCIONES | Zona 2 | `zona_2` | `UBICA.ZONA` |
| 112 | DH | DIRECCIONES | Estrato Direccion 2 | `estrato_direccion_2` | `UBICA.ESTRATO` |
| 113 | DI | DIRECCIONES | Fecha ultima actualizacion Direccion 2 | `fecha_ultima_actualizacion_direccion_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 114 | DJ | DIRECCIONES | Numero de entidades reporta Direccion 2 | `numero_de_entidades_reporta_direccion_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 115 | DK | DIRECCIONES | Ciudad Direccion 3 | `ciudad_direccion_3` | `UBICA.CIUDAD` |
| 116 | DL | DIRECCIONES | Departamento Direccion 3 | `departamento_direccion_3` | `UBICA.DEPARTAMENTO` |
| 117 | DM | DIRECCIONES | Codigo DANE ciudad Direccion 3 | `codigo_dane_ciudad_direccion_3` | `UBICA.CODIGO_DANE` |
| 118 | DN | DIRECCIONES | Codigo DANE departamento Direccion 3 | `codigo_dane_departamento_direccion_3` | `UBICA.CODIGO_DANE` |
| 119 | DO | DIRECCIONES | Direccion 3 | `direccion_3` | `UBICA.DATO` |
| 120 | DP | DIRECCIONES | Tipo Direccion 3 | `tipo_direccion_3` | `UBICA.TIPO` |
| 121 | DQ | DIRECCIONES | Zona 3 | `zona_3` | `UBICA.ZONA` |
| 122 | DR | DIRECCIONES | Estrato Direccion 3 | `estrato_direccion_3` | `UBICA.ESTRATO` |
| 123 | DS | DIRECCIONES | Fecha ultima actualizacion Direccion 3 | `fecha_ultima_actualizacion_direccion_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 124 | DT | DIRECCIONES | Numero de entidades reporta Direccion 3 | `numero_de_entidades_reporta_direccion_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 125 | DU | DIRECCIONES | Ciudad Direccion 4 | `ciudad_direccion_4` | `UBICA.CIUDAD` |
| 126 | DV | DIRECCIONES | Departamento Direccion 4 | `departamento_direccion_4` | `UBICA.DEPARTAMENTO` |
| 127 | DW | DIRECCIONES | Codigo DANE ciudad Direccion 4 | `codigo_dane_ciudad_direccion_4` | `UBICA.CODIGO_DANE` |
| 128 | DX | DIRECCIONES | Codigo DANE departamento Direccion 4 | `codigo_dane_departamento_direccion_4` | `UBICA.CODIGO_DANE` |
| 129 | DY | DIRECCIONES | Direccion 4 | `direccion_4` | `UBICA.DATO` |
| 130 | DZ | DIRECCIONES | Tipo Direccion 4 | `tipo_direccion_4` | `UBICA.TIPO` |
| 131 | EA | DIRECCIONES | Zona 4 | `zona_4` | `UBICA.ZONA` |
| 132 | EB | DIRECCIONES | Estrato Direccion 4 | `estrato_direccion_4` | `UBICA.ESTRATO` |
| 133 | EC | DIRECCIONES | Fecha ultima actualizacion Direccion 4 | `fecha_ultima_actualizacion_direccion_4` | `UBIAG.UBICACION_ULTREPORTE` |
| 134 | ED | DIRECCIONES | Numero de entidades reporta Direccion 4 | `numero_de_entidades_reporta_direccion_4` | `UBIAG.UBICACION_NUMENTIDADES` |
| 135 | EE | DIRECCIONES | Ciudad Direccion 5 | `ciudad_direccion_5` | `UBICA.CIUDAD` |
| 136 | EF | DIRECCIONES | Departamento Direccion 5 | `departamento_direccion_5` | `UBICA.DEPARTAMENTO` |
| 137 | EG | DIRECCIONES | Codigo DANE ciudad Direccion 5 | `codigo_dane_ciudad_direccion_5` | `UBICA.CODIGO_DANE` |
| 138 | EH | DIRECCIONES | Codigo DANE departamento Direccion 5 | `codigo_dane_departamento_direccion_5` | `UBICA.CODIGO_DANE` |
| 139 | EI | DIRECCIONES | Direccion 5 | `direccion_5` | `UBICA.DATO` |
| 140 | EJ | DIRECCIONES | Tipo Direccion 5 | `tipo_direccion_5` | `UBICA.TIPO` |
| 141 | EK | DIRECCIONES | Zona 5 | `zona_5` | `UBICA.ZONA` |
| 142 | EL | DIRECCIONES | Estrato Direccion 5 | `estrato_direccion_5` | `UBICA.ESTRATO` |
| 143 | EM | DIRECCIONES | Fecha ultima actualizacion Direccion 5 | `fecha_ultima_actualizacion_direccion_5` | `UBIAG.UBICACION_ULTREPORTE` |
| 144 | EN | DIRECCIONES | Numero de entidades reporta Direccion 5 | `numero_de_entidades_reporta_direccion_5` | `UBIAG.UBICACION_NUMENTIDADES` |
| 145 | EO | DIRECCIONES | Ciudad Direccion 6 | `ciudad_direccion_6` | `UBICA.CIUDAD` |
| 146 | EP | DIRECCIONES | Departamento Direccion 6 | `departamento_direccion_6` | `UBICA.DEPARTAMENTO` |
| 147 | EQ | DIRECCIONES | Codigo DANE ciudad Direccion 6 | `codigo_dane_ciudad_direccion_6` | `UBICA.CODIGO_DANE` |
| 148 | ER | DIRECCIONES | Codigo DANE departamento Direccion 6 | `codigo_dane_departamento_direccion_6` | `UBICA.CODIGO_DANE` |
| 149 | ES | DIRECCIONES | Direccion 6 | `direccion_6` | `UBICA.DATO` |
| 150 | ET | DIRECCIONES | Tipo Direccion 6 | `tipo_direccion_6` | `UBICA.TIPO` |
| 151 | EU | DIRECCIONES | Zona 6 | `zona_6` | `UBICA.ZONA` |
| 152 | EV | DIRECCIONES | Estrato Direccion 6 | `estrato_direccion_6` | `UBICA.ESTRATO` |
| 153 | EW | DIRECCIONES | Fecha ultima actualizacion Direccion 6 | `fecha_ultima_actualizacion_direccion_6` | `UBIAG.UBICACION_ULTREPORTE` |
| 154 | EX | DIRECCIONES | Numero de entidades reporta Direccion 6 | `numero_de_entidades_reporta_direccion_6` | `UBIAG.UBICACION_NUMENTIDADES` |
| 155 | EY | DIRECCIONES | Ciudad Direccion 7 | `ciudad_direccion_7` | `UBICA.CIUDAD` |
| 156 | EZ | DIRECCIONES | Departamento Direccion 7 | `departamento_direccion_7` | `UBICA.DEPARTAMENTO` |
| 157 | FA | DIRECCIONES | Codigo DANE ciudad Direccion 7 | `codigo_dane_ciudad_direccion_7` | `UBICA.CODIGO_DANE` |
| 158 | FB | DIRECCIONES | Codigo DANE departamento Direccion 7 | `codigo_dane_departamento_direccion_7` | `UBICA.CODIGO_DANE` |
| 159 | FC | DIRECCIONES | Direccion 7 | `direccion_7` | `UBICA.DATO` |
| 160 | FD | DIRECCIONES | Tipo Direccion 7 | `tipo_direccion_7` | `UBICA.TIPO` |
| 161 | FE | DIRECCIONES | Zona 7 | `zona_7` | `UBICA.ZONA` |
| 162 | FF | DIRECCIONES | Estrato Direccion 7 | `estrato_direccion_7` | `UBICA.ESTRATO` |
| 163 | FG | DIRECCIONES | Fecha ultima actualizacion Direccion 7 | `fecha_ultima_actualizacion_direccion_7` | `UBIAG.UBICACION_ULTREPORTE` |
| 164 | FH | DIRECCIONES | Numero de entidades reporta Direccion 7 | `numero_de_entidades_reporta_direccion_7` | `UBIAG.UBICACION_NUMENTIDADES` |
| 165 | FI | DIRECCIONES | Ciudad Direccion 8 | `ciudad_direccion_8` | `UBICA.CIUDAD` |
| 166 | FJ | DIRECCIONES | Departamento Direccion 8 | `departamento_direccion_8` | `UBICA.DEPARTAMENTO` |
| 167 | FK | DIRECCIONES | Codigo DANE ciudad Direccion 8 | `codigo_dane_ciudad_direccion_8` | `UBICA.CODIGO_DANE` |
| 168 | FL | DIRECCIONES | Codigo DANE departamento Direccion 8 | `codigo_dane_departamento_direccion_8` | `UBICA.CODIGO_DANE` |
| 169 | FM | DIRECCIONES | Direccion 8 | `direccion_8` | `UBICA.DATO` |
| 170 | FN | DIRECCIONES | Tipo Direccion 8 | `tipo_direccion_8` | `UBICA.TIPO` |
| 171 | FO | DIRECCIONES | Zona 8 | `zona_8` | `UBICA.ZONA` |
| 172 | FP | DIRECCIONES | Estrato Direccion 8 | `estrato_direccion_8` | `UBICA.ESTRATO` |
| 173 | FQ | DIRECCIONES | Fecha ultima actualizacion Direccion 8 | `fecha_ultima_actualizacion_direccion_8` | `UBIAG.UBICACION_ULTREPORTE` |
| 174 | FR | DIRECCIONES | Numero de entidades reporta Direccion 8 | `numero_de_entidades_reporta_direccion_8` | `UBIAG.UBICACION_NUMENTIDADES` |
| 175 | FS | DIRECCIONES | Ciudad Direccion 9 | `ciudad_direccion_9` | `UBICA.CIUDAD` |
| 176 | FT | DIRECCIONES | Departamento Direccion 9 | `departamento_direccion_9` | `UBICA.DEPARTAMENTO` |
| 177 | FU | DIRECCIONES | Codigo DANE ciudad Direccion 9 | `codigo_dane_ciudad_direccion_9` | `UBICA.CODIGO_DANE` |
| 178 | FV | DIRECCIONES | Codigo DANE departamento Direccion 9 | `codigo_dane_departamento_direccion_9` | `UBICA.CODIGO_DANE` |
| 179 | FW | DIRECCIONES | Direccion 9 | `direccion_9` | `UBICA.DATO` |
| 180 | FX | DIRECCIONES | Tipo Direccion 9 | `tipo_direccion_9` | `UBICA.TIPO` |
| 181 | FY | DIRECCIONES | Zona 9 | `zona_9` | `UBICA.ZONA` |
| 182 | FZ | DIRECCIONES | Estrato Direccion 9 | `estrato_direccion_9` | `UBICA.ESTRATO` |
| 183 | GA | DIRECCIONES | Fecha ultima actualizacion Direccion 9 | `fecha_ultima_actualizacion_direccion_9` | `UBIAG.UBICACION_ULTREPORTE` |
| 184 | GB | DIRECCIONES | Numero de entidades reporta Direccion 9 | `numero_de_entidades_reporta_direccion_9` | `UBIAG.UBICACION_NUMENTIDADES` |
| 185 | GC | DIRECCIONES | Ciudad Direccion10 | `ciudad_direccion10` | `UBICA.CIUDAD` |
| 186 | GD | DIRECCIONES | Departamento Direccion10 | `departamento_direccion10` | `UBICA.DEPARTAMENTO` |
| 187 | GE | DIRECCIONES | Codigo DANE ciudad Direccion10 | `codigo_dane_ciudad_direccion10` | `UBICA.CODIGO_DANE` |
| 188 | GF | DIRECCIONES | Codigo DANE departamento Direccion10 | `codigo_dane_departamento_direccion10` | `UBICA.CODIGO_DANE` |
| 189 | GG | DIRECCIONES | Direccion 10 | `direccion_10` | `UBICA.DATO` |
| 190 | GH | DIRECCIONES | Tipo Direccion10 | `tipo_direccion10` | `UBICA.TIPO` |
| 191 | GI | DIRECCIONES | Zona 10 | `zona_10` | `UBICA.ZONA` |
| 192 | GJ | DIRECCIONES | Estrato Direccion10 | `estrato_direccion10` | `UBICA.ESTRATO` |
| 193 | GK | DIRECCIONES | Fecha ultima actualizacion Direccion10 | `fecha_ultima_actualizacion_direccion10` | `UBIAG.UBICACION_ULTREPORTE` |
| 194 | GL | DIRECCIONES | Numero de entidades reporta Direccion10 | `numero_de_entidades_reporta_direccion10` | `UBIAG.UBICACION_NUMENTIDADES` |
| 195 | GM | DATOS ADICIONALES | Correo 1 | `correo_1` | `UBICA.DATO` |
| 196 | GN | DATOS ADICIONALES | Numero 1 | `correo_1_numero` | `UBIAG.UBICACION_NUMENTIDADES` |
| 197 | GO | DATOS ADICIONALES | Correo 2 | `correo_2` | `UBICA.DATO` |
| 198 | GP | DATOS ADICIONALES | Numero 2 | `correo_2_numero` | `UBIAG.UBICACION_NUMENTIDADES` |

## PP500002 / ampliado / hoja "Sin datos de ubicacion"

14 columnas. Fuente: `Reconocer_Ampliado.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |
| 13 | M | DATOS DE IDENTIFICACION | CIIU | `ciiu` | `BASIC.CIIU` |
| 14 | N | DATOS DE IDENTIFICACION | Actividad economica | `actividad_economica` | `BASIC.ACTIVIDAD_ECONOMICA` |

## PP500002 / ampliado / hoja "Inconsistencias"

11 columnas. Fuente: `Reconocer_Ampliado.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A |  | ID_SOLICITUD | `id_solicitud` | `"Por definir"` |
| 2 | B |  | ID_PLANTILLA | `id_plantilla` | `"Por definir"` |
| 3 | C |  | TIPO_ID | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 4 | D |  | NUMERO_ID | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 5 | E |  | NOMBRE_COMPLETO | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 6 | F |  | NOMBRE_ENTIDAD | `nombre_entidad` | `??` |
| 7 | G |  | FECHA_EXPEDICION | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 8 | H |  | CIUDAD_EXPEDICION | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 9 | I |  | DEPARTAMENTO_EXPEDICION | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 10 | J |  | ESTADO | `estado` | `"Por definir"` |
| 11 | K |  | CAUSAL | `causal` | `"Por definir"` |

## PP500003 / avanzado / hoja "Con datos ubicacion"

163 columnas. Fuente: `Reconocer_Avanzado.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |
| 13 | M | DATOS DE IDENTIFICACION | CIIU | `ciiu` | `BASIC.CIIU` |
| 14 | N | DATOS DE IDENTIFICACION | Actividad economica | `actividad_economica` | `BASIC.ACTIVIDAD_ECONOMICA` |
| 15 | O | DIRECCIONES | Direccion 1 | `direccion_1` | `UBICA.DATO` |
| 16 | P | DIRECCIONES | Estrato Direccion 1 | `estrato_direccion_1` | `UBICA.ESTRATO` |
| 17 | Q | DIRECCIONES | Tipo Direccion 1 | `tipo_direccion_1` | `UBICA.TIPO` |
| 18 | R | DIRECCIONES | Zona 1 | `zona_1` | `UBICA.ZONA` |
| 19 | S | DIRECCIONES | Localidad Direccion 1 | `localidad_direccion_1` | `UBICA.LOCALIDAD` |
| 20 | T | DIRECCIONES | Barrio Direccion 1 | `barrio_direccion_1` | `UBICA.BARRIO` |
| 21 | U | DIRECCIONES | Departamento Direccion 1 | `departamento_direccion_1` | `UBICA.DEPARTAMENTO` |
| 22 | V | DIRECCIONES | Ciudad Direccion 1 | `ciudad_direccion_1` | `UBICA.CIUDAD` |
| 23 | W | DIRECCIONES | Codigo DANE ciudad Direccion 1 | `codigo_dane_ciudad_direccion_1` | `UBICA.CODIGO_DANE` |
| 24 | X | DIRECCIONES | Codigo DANE departamento Direccion 1 | `codigo_dane_departamento_direccion_1` | `UBICA.CODIGO_DANE` |
| 25 | Y | DIRECCIONES | Fecha ultima actualizacion Direccion 1 | `fecha_ultima_actualizacion_direccion_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 26 | Z | DIRECCIONES | Numero de entidades reporta Direccion 1 | `numero_de_entidades_reporta_direccion_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 27 | AA | DIRECCIONES | Fuente Direccion 1 | `fuente_direccion_1` | `UBIAG.FUENTE` |
| 28 | AB | DIRECCIONES | Direccion 2 | `direccion_2` | `UBICA.DATO` |
| 29 | AC | DIRECCIONES | Estrato Direccion 2 | `estrato_direccion_2` | `UBICA.ESTRATO` |
| 30 | AD | DIRECCIONES | Tipo Direccion 2 | `tipo_direccion_2` | `UBICA.TIPO` |
| 31 | AE | DIRECCIONES | Zona 2 | `zona_2` | `UBICA.ZONA` |
| 32 | AF | DIRECCIONES | Localidad Direccion 2 | `localidad_direccion_2` | `UBICA.LOCALIDAD` |
| 33 | AG | DIRECCIONES | Barrio Direccion 2 | `barrio_direccion_2` | `UBICA.BARRIO` |
| 34 | AH | DIRECCIONES | Departamento Direccion 2 | `departamento_direccion_2` | `UBICA.DEPARTAMENTO` |
| 35 | AI | DIRECCIONES | Ciudad Direccion 2 | `ciudad_direccion_2` | `UBICA.CIUDAD` |
| 36 | AJ | DIRECCIONES | Codigo DANE ciudad Direccion 2 | `codigo_dane_ciudad_direccion_2` | `UBICA.CODIGO_DANE` |
| 37 | AK | DIRECCIONES | Codigo DANE departamento Direccion 2 | `codigo_dane_departamento_direccion_2` | `UBICA.CODIGO_DANE` |
| 38 | AL | DIRECCIONES | Fecha ultima actualizacion Direccion 2 | `fecha_ultima_actualizacion_direccion_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 39 | AM | DIRECCIONES | Numero de entidades reporta Direccion 2 | `numero_de_entidades_reporta_direccion_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 40 | AN | DIRECCIONES | Fuente Direccion 2 | `fuente_direccion_2` | `UBIAG.FUENTE` |
| 41 | AO | DIRECCIONES | Direccion 3 | `direccion_3` | `UBICA.DATO` |
| 42 | AP | DIRECCIONES | Estrato Direccion 3 | `estrato_direccion_3` | `UBICA.ESTRATO` |
| 43 | AQ | DIRECCIONES | Tipo Direccion 3 | `tipo_direccion_3` | `UBICA.TIPO` |
| 44 | AR | DIRECCIONES | Zona 3 | `zona_3` | `UBICA.ZONA` |
| 45 | AS | DIRECCIONES | Localidad Direccion 3 | `localidad_direccion_3` | `UBICA.LOCALIDAD` |
| 46 | AT | DIRECCIONES | Barrio Direccion 3 | `barrio_direccion_3` | `UBICA.BARRIO` |
| 47 | AU | DIRECCIONES | Departamento Direccion 3 | `departamento_direccion_3` | `UBICA.DEPARTAMENTO` |
| 48 | AV | DIRECCIONES | Ciudad Direccion 3 | `ciudad_direccion_3` | `UBICA.CIUDAD` |
| 49 | AW | DIRECCIONES | Codigo DANE ciudad Direccion 3 | `codigo_dane_ciudad_direccion_3` | `UBICA.CODIGO_DANE` |
| 50 | AX | DIRECCIONES | Codigo DANE departamento Direccion 3 | `codigo_dane_departamento_direccion_3` | `UBICA.CODIGO_DANE` |
| 51 | AY | DIRECCIONES | Fecha ultima actualizacion Direccion 3 | `fecha_ultima_actualizacion_direccion_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 52 | AZ | DIRECCIONES | Numero de entidades reporta Direccion 3 | `numero_de_entidades_reporta_direccion_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 53 | BA | DIRECCIONES | Fuente Direccion 3 | `fuente_direccion_3` | `UBIAG.FUENTE` |
| 54 | BB | Contactabilidad direccion | Mejor hora para la gestion 1 | `mejor_hora_para_la_gestion_1` | `CONTA.MEJOR_HORA_GESTION` |
| 55 | BC | Contactabilidad direccion | Mejor resultado ultimos 3 meses 1 | `mejor_resultado_ultimos_3_meses_1` | `CONTA.MEJOR_RESULTADO_3MESES` |
| 56 | BD | Contactabilidad direccion | Mejor resultado ultimos 6 meses 1 | `mejor_resultado_ultimos_6_meses_1` | `CONTA.MEJOR_RESULTADO_6MESES` |
| 57 | BE | Contactabilidad direccion | Fuente gestion DF 1 | `fuente_gestion_df_1` | `CONTA.SECTOR` |
| 58 | BF | Contactabilidad direccion | Mejor hora para la gestion 2 | `mejor_hora_para_la_gestion_2` | `CONTA.MEJOR_HORA_GESTION` |
| 59 | BG | Contactabilidad direccion | Mejor resultado ultimos 3 meses 2 | `mejor_resultado_ultimos_3_meses_2` | `CONTA.MEJOR_RESULTADO_3MESES` |
| 60 | BH | Contactabilidad direccion | Mejor resultado ultimos 6 meses 2 | `mejor_resultado_ultimos_6_meses_2` | `CONTA.MEJOR_RESULTADO_6MESES` |
| 61 | BI | Contactabilidad direccion | Fuente gestion DF 2 | `fuente_gestion_df_2` | `CONTA.SECTOR` |
| 62 | BJ | Contactabilidad direccion | Mejor hora para la gestion 3 | `mejor_hora_para_la_gestion_3` | `CONTA.MEJOR_HORA_GESTION` |
| 63 | BK | Contactabilidad direccion | Mejor resultado ultimos 3 meses 3 | `mejor_resultado_ultimos_3_meses_3` | `CONTA.MEJOR_RESULTADO_3MESES` |
| 64 | BL | Contactabilidad direccion | Mejor resultado ultimos 6 meses 3 | `mejor_resultado_ultimos_6_meses_3` | `CONTA.MEJOR_RESULTADO_6MESES` |
| 65 | BM | Contactabilidad direccion | Fuente gestion DF 3 | `fuente_gestion_df_3` | `CONTA.SECTOR` |
| 66 | BN | Analisis de cercania | Distancia sucursal 1_Direccion1 | `distancia_sucursal_1_direccion1` | `PTOIN.DISTANCIA` |
| 67 | BO | Analisis de cercania | Distancia competidor 1_Direccion1 | `distancia_competidor_1_direccion1` | `PTOIN.DISTANCIA` |
| 68 | BP | Analisis de cercania | Distancia sucursal 1_Direccion2 | `distancia_sucursal_1_direccion2` | `PTOIN.DISTANCIA` |
| 69 | BQ | Analisis de cercania | Distancia competidor 1_Direccion2 | `distancia_competidor_1_direccion2` | `PTOIN.DISTANCIA` |
| 70 | BR | Analisis de cercania | Distancia sucursal 1_Direccion3 | `distancia_sucursal_1_direccion3` | `PTOIN.DISTANCIA` |
| 71 | BS | Analisis de cercania | Distancia competidor 1_Direccion3 | `distancia_competidor_1_direccion3` | `PTOIN.DISTANCIA` |
| 72 | BT | Entorno socioeconomico | Punto interes 1_Direccion1 | `punto_interes_1_direccion1` | `PTOIN.NOMBRE` |
| 73 | BU | Entorno socioeconomico | Tipo punto interes 1_Direccion1 | `tipo_punto_interes_1_direccion1` | `PTOIN.Descripcion_Tipo_Punto_Interes` |
| 74 | BV | Entorno socioeconomico | Distancia punto interes 1_Direccion1 | `distancia_punto_interes_1_direccion1` | `PTOIN.DISTANCIA` |
| 75 | BW | Entorno socioeconomico | Punto interes 1_Direccion2 | `punto_interes_1_direccion2` | `PTOIN.NOMBRE` |
| 76 | BX | Entorno socioeconomico | Tipo punto interes 1_Direccion2 | `tipo_punto_interes_1_direccion2` | `PTOIN.Descripcion_Tipo_Punto_Interes` |
| 77 | BY | Entorno socioeconomico | Distancia punto interes 1_Direccion2 | `distancia_punto_interes_1_direccion2` | `PTOIN.DISTANCIA` |
| 78 | BZ | Entorno socioeconomico | Punto interes 1_Direccion3 | `punto_interes_1_direccion3` | `PTOIN.NOMBRE` |
| 79 | CA | Entorno socioeconomico | Tipo punto interes 1_Direccion3 | `tipo_punto_interes_1_direccion3` | `PTOIN.Descripcion_Tipo_Punto_Interes` |
| 80 | CB | Entorno socioeconomico | Distancia punto interes 1_Direccion3 | `distancia_punto_interes_1_direccion3` | `PTOIN.DISTANCIA` |
| 81 | CC | Indicadores de movilidad | Fecha 1 | `fecha_1` | `MOVIL.FECHA` |
| 82 | CD | Indicadores de movilidad | Descripcion 1 | `descripcion_1` | `MOVIL.DESCRIPCION` |
| 83 | CE | TELEFONOS | Indicativo telefono Telefono 1 | `indicativo_telefono_telefono_1` | `UBICA.INDICATIVO` |
| 84 | CF | TELEFONOS | Numero Telefono 1 | `numero_telefono_1` | `UBICA.DATO` |
| 85 | CG | TELEFONOS | Tipo Telefono 1 | `tipo_telefono_1` | `UBICA.TIPO` |
| 86 | CH | TELEFONOS | Ciudad Telefono 1 | `ciudad_telefono_1` | `UBICA.CIUDAD` |
| 87 | CI | TELEFONOS | Departamento Telefono 1 | `departamento_telefono_1` | `UBICA.DEPARTAMENTO` |
| 88 | CJ | TELEFONOS | Codigo DANE ciudad Telefono 1 | `codigo_dane_ciudad_telefono_1` | `UBICA.CODIGO_DANE` |
| 89 | CK | TELEFONOS | Codigo DANE departamento Telefono 1 | `codigo_dane_departamento_telefono_1` | `UBICA.CODIGO_DANE` |
| 90 | CL | TELEFONOS | Fecha ultima actualizacion Telefono 1 | `fecha_ultima_actualizacion_telefono_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 91 | CM | TELEFONOS | Numero de entidades reporta Telefono 1 | `numero_de_entidades_reporta_telefono_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 92 | CN | TELEFONOS | Fuente Telefono 1 | `fuente_telefono_1` | `UBIAG.FUENTE` |
| 93 | CO | TELEFONOS | Indicativo telefono Telefono 2 | `indicativo_telefono_telefono_2` | `UBICA.INDICATIVO` |
| 94 | CP | TELEFONOS | Numero Telefono 2 | `numero_telefono_2` | `UBICA.DATO` |
| 95 | CQ | TELEFONOS | Tipo Telefono 2 | `tipo_telefono_2` | `UBICA.TIPO` |
| 96 | CR | TELEFONOS | Ciudad Telefono 2 | `ciudad_telefono_2` | `UBICA.CIUDAD` |
| 97 | CS | TELEFONOS | Departamento Telefono 2 | `departamento_telefono_2` | `UBICA.DEPARTAMENTO` |
| 98 | CT | TELEFONOS | Codigo DANE ciudad Telefono 2 | `codigo_dane_ciudad_telefono_2` | `UBICA.CODIGO_DANE` |
| 99 | CU | TELEFONOS | Codigo DANE departamento Telefono 2 | `codigo_dane_departamento_telefono_2` | `UBICA.CODIGO_DANE` |
| 100 | CV | TELEFONOS | Fecha ultima actualizacion Telefono 2 | `fecha_ultima_actualizacion_telefono_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 101 | CW | TELEFONOS | Numero de entidades reporta Telefono 2 | `numero_de_entidades_reporta_telefono_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 102 | CX | TELEFONOS | Fuente Telefono 2 | `fuente_telefono_2` | `UBIAG.FUENTE` |
| 103 | CY | TELEFONOS | Indicativo telefono Telefono 3 | `indicativo_telefono_telefono_3` | `UBICA.INDICATIVO` |
| 104 | CZ | TELEFONOS | Numero Telefono 3 | `numero_telefono_3` | `UBICA.DATO` |
| 105 | DA | TELEFONOS | Tipo Telefono 3 | `tipo_telefono_3` | `UBICA.TIPO` |
| 106 | DB | TELEFONOS | Ciudad Telefono 3 | `ciudad_telefono_3` | `UBICA.CIUDAD` |
| 107 | DC | TELEFONOS | Departamento Telefono 3 | `departamento_telefono_3` | `UBICA.DEPARTAMENTO` |
| 108 | DD | TELEFONOS | Codigo DANE ciudad Telefono 3 | `codigo_dane_ciudad_telefono_3` | `UBICA.CODIGO_DANE` |
| 109 | DE | TELEFONOS | Codigo DANE departamento Telefono 3 | `codigo_dane_departamento_telefono_3` | `UBICA.CODIGO_DANE` |
| 110 | DF | TELEFONOS | Fecha ultima actualizacion Telefono 3 | `fecha_ultima_actualizacion_telefono_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 111 | DG | TELEFONOS | Numero de entidades reporta Telefono 3 | `numero_de_entidades_reporta_telefono_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 112 | DH | TELEFONOS | Fuente Telefono 3 | `fuente_telefono_3` | `UBIAG.FUENTE` |
| 113 | DI | Contactabilidad telefono | Mejor dia para la gestion telefono 1 | `mejor_dia_para_la_gestion_telefono_1` | `CONTA.MEJOR_DIA_GESTION` |
| 114 | DJ | Contactabilidad telefono | Mejor hora para la gestion telefono 1 | `mejor_hora_para_la_gestion_telefono_1` | `CONTA.MEJOR_HORA_GESTION` |
| 115 | DK | Contactabilidad telefono | Mejor resultado ultimos 3 meses telefono 1 | `mejor_resultado_ultimos_3_meses_telefono_1` | `CONTA.MEJOR_RESULTADO_3MESES` |
| 116 | DL | Contactabilidad telefono | Mejor resultado ultimos 6 meses telefono 1 | `mejor_resultado_ultimos_6_meses_telefono_1` | `CONTA.MEJOR_RESULTADO_6MESES` |
| 117 | DM | Contactabilidad telefono | Fuente gestion DF telefono 1 | `fuente_gestion_df_telefono_1` | `CONTA.SECTOR` |
| 118 | DN | Contactabilidad telefono | Mejor dia para la gestion telefono 2 | `mejor_dia_para_la_gestion_telefono_2` | `CONTA.MEJOR_DIA_GESTION` |
| 119 | DO | Contactabilidad telefono | Mejor hora para la gestion telefono 2 | `mejor_hora_para_la_gestion_telefono_2` | `CONTA.MEJOR_HORA_GESTION` |
| 120 | DP | Contactabilidad telefono | Mejor resultado ultimos 3 meses telefono 2 | `mejor_resultado_ultimos_3_meses_telefono_2` | `CONTA.MEJOR_RESULTADO_3MESES` |
| 121 | DQ | Contactabilidad telefono | Mejor resultado ultimos 6 meses telefono 2 | `mejor_resultado_ultimos_6_meses_telefono_2` | `CONTA.MEJOR_RESULTADO_6MESES` |
| 122 | DR | Contactabilidad telefono | Fuente gestion DF telefono 2 | `fuente_gestion_df_telefono_2` | `CONTA.SECTOR` |
| 123 | DS | Contactabilidad telefono | Mejor dia para la gestion telefono 3 | `mejor_dia_para_la_gestion_telefono_3` | `CONTA.MEJOR_DIA_GESTION` |
| 124 | DT | Contactabilidad telefono | Mejor hora para la gestion telefono 3 | `mejor_hora_para_la_gestion_telefono_3` | `CONTA.MEJOR_HORA_GESTION` |
| 125 | DU | Contactabilidad telefono | Mejor resultado ultimos 3 meses telefono 3 | `mejor_resultado_ultimos_3_meses_telefono_3` | `CONTA.MEJOR_RESULTADO_3MESES` |
| 126 | DV | Contactabilidad telefono | Mejor resultado ultimos 6 meses telefono 3 | `mejor_resultado_ultimos_6_meses_telefono_3` | `CONTA.MEJOR_RESULTADO_6MESES` |
| 127 | DW | Contactabilidad telefono | Fuente gestion DF telefono 3 | `fuente_gestion_df_telefono_3` | `CONTA.SECTOR` |
| 128 | DX | DATOS ADICIONALES | Numero 1 | `celular_1` | `UBICA.DATO` |
| 129 | DY | DATOS ADICIONALES | Fecha ultima actualizacion 1 | `celular_1_fecha_ultima_actualizacion` | `UBIAG.UBICACION_ULTREPORTE` |
| 130 | DZ | DATOS ADICIONALES | Numero de entidades reporta 1 | `celular_1_numero_de_entidades_reporta` | `UBIAG.UBICACION_NUMENTIDADES` |
| 131 | EA | DATOS ADICIONALES | Fuente 1 | `celular_1_fuente` | `UBIAG.FUENTE` |
| 132 | EB | DATOS ADICIONALES | Correo 1 | `correo_1` | `UBICA.DATO` |
| 133 | EC | DATOS ADICIONALES | Fecha ultima actualizacion 1 | `correo_1_fecha_ultima_actualizacion` | `UBIAG.UBICACION_ULTREPORTE` |
| 134 | ED | DATOS ADICIONALES | Numero de entidades reporta 1 | `correo_1_numero_de_entidades_reporta` | `UBIAG.UBICACION_NUMENTIDADES` |
| 135 | EE | DATOS ADICIONALES | Fuente 1 | `correo_1_fuente` | `UBIAG.FUENTE` |
| 136 | EF | DATOS ADICIONALES | Numero 2 | `celular_2` | `UBICA.DATO` |
| 137 | EG | DATOS ADICIONALES | Fecha ultima actualizacion 2 | `celular_2_fecha_ultima_actualizacion` | `UBIAG.UBICACION_ULTREPORTE` |
| 138 | EH | DATOS ADICIONALES | Numero de entidades reporta 2 | `celular_2_numero_de_entidades_reporta` | `UBIAG.UBICACION_NUMENTIDADES` |
| 139 | EI | DATOS ADICIONALES | Fuente 2 | `celular_2_fuente` | `UBIAG.FUENTE` |
| 140 | EJ | DATOS ADICIONALES | Correo 2 | `correo_2` | `UBICA.DATO` |
| 141 | EK | DATOS ADICIONALES | Fecha ultima actualizacion 2 | `correo_2_fecha_ultima_actualizacion` | `UBIAG.UBICACION_ULTREPORTE` |
| 142 | EL | DATOS ADICIONALES | Numero de entidades reporta 2 | `correo_2_numero_de_entidades_reporta` | `UBIAG.UBICACION_NUMENTIDADES` |
| 143 | EM | DATOS ADICIONALES | Fuente 2 | `correo_2_fuente` | `UBIAG.FUENTE` |
| 144 | EN | Contactabilidad celular | Mejor dia para la gestion celular 1 | `mejor_dia_para_la_gestion_celular_1` | `CONTA.MEJOR_DIA_GESTION` |
| 145 | EO | Contactabilidad celular | Mejor hora para la gestion celular 1 | `mejor_hora_para_la_gestion_celular_1` | `CONTA.MEJOR_HORA_GESTION` |
| 146 | EP | Contactabilidad celular | Mejor resultado ultimos 3 meses celular 1 | `mejor_resultado_ultimos_3_meses_celular_1` | `CONTA.MEJOR_RESULTADO_3MESES` |
| 147 | EQ | Contactabilidad celular | Mejor resultado ultimos 6 meses celular 1 | `mejor_resultado_ultimos_6_meses_celular_1` | `CONTA.MEJOR_RESULTADO_6MESES` |
| 148 | ER | Contactabilidad celular | Fuente gestion DF telefono celular 1 | `fuente_gestion_df_telefono_celular_1` | `CONTA.SECTOR` |
| 149 | ES | Contactabilidad celular | Mejor dia para la gestion celular 2 | `mejor_dia_para_la_gestion_celular_2` | `CONTA.MEJOR_DIA_GESTION` |
| 150 | ET | Contactabilidad celular | Mejor hora para la gestion celular 2 | `mejor_hora_para_la_gestion_celular_2` | `CONTA.MEJOR_HORA_GESTION` |
| 151 | EU | Contactabilidad celular | Mejor resultado ultimos 3 meses celular 2 | `mejor_resultado_ultimos_3_meses_celular_2` | `CONTA.MEJOR_RESULTADO_3MESES` |
| 152 | EV | Contactabilidad celular | Mejor resultado ultimos 6 meses celular 2 | `mejor_resultado_ultimos_6_meses_celular_2` | `CONTA.MEJOR_RESULTADO_6MESES` |
| 153 | EW | Contactabilidad celular | Fuente gestion DF telefono celular 2 | `fuente_gestion_df_telefono_celular_2` | `CONTA.SECTOR` |
| 154 | EX | Contactabilidad correo | Mejor dia para la gestion correo 1 | `mejor_dia_para_la_gestion_correo_1` | `CONTA.MEJOR_DIA_GESTION` |
| 155 | EY | Contactabilidad correo | Mejor hora para la gestion correo 1 | `mejor_hora_para_la_gestion_correo_1` | `CONTA.MEJOR_HORA_GESTION` |
| 156 | EZ | Contactabilidad correo | Mejor resultado ultimos 3 meses correo 1 | `mejor_resultado_ultimos_3_meses_correo_1` | `CONTA.MEJOR_RESULTADO_3MESES` |
| 157 | FA | Contactabilidad correo | Mejor resultado ultimos 6 meses correo 1 | `mejor_resultado_ultimos_6_meses_correo_1` | `CONTA.MEJOR_RESULTADO_6MESES` |
| 158 | FB | Contactabilidad correo | Fuente gestion DF telefono correo 1 | `fuente_gestion_df_telefono_correo_1` | `CONTA.SECTOR` |
| 159 | FC | Contactabilidad correo | Mejor dia para la gestion correo 2 | `mejor_dia_para_la_gestion_correo_2` | `CONTA.MEJOR_DIA_GESTION` |
| 160 | FD | Contactabilidad correo | Mejor hora para la gestion correo 2 | `mejor_hora_para_la_gestion_correo_2` | `CONTA.MEJOR_HORA_GESTION` |
| 161 | FE | Contactabilidad correo | Mejor resultado ultimos 3 meses correo 2 | `mejor_resultado_ultimos_3_meses_correo_2` | `CONTA.MEJOR_RESULTADO_3MESES` |
| 162 | FF | Contactabilidad correo | Mejor resultado ultimos 6 meses correo 2 | `mejor_resultado_ultimos_6_meses_correo_2` | `CONTA.MEJOR_RESULTADO_6MESES` |
| 163 | FG | Contactabilidad correo | Fuente gestion DF telefono correo 2 | `fuente_gestion_df_telefono_correo_2` | `CONTA.SECTOR` |

## PP500003 / avanzado / hoja "Sin datos de ubicacion"

14 columnas. Fuente: `Reconocer_Avanzado.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |
| 13 | M | DATOS DE IDENTIFICACION | CIIU | `ciiu` | `BASIC.CIIU` |
| 14 | N | DATOS DE IDENTIFICACION | Actividad economica | `actividad_economica` | `BASIC.ACTIVIDAD_ECONOMICA` |

## PP500003 / avanzado / hoja "Inconsistencias"

11 columnas. Fuente: `Reconocer_Avanzado.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A |  | ID_SOLICITUD | `id_solicitud` | `"Por definir"` |
| 2 | B |  | ID_PLANTILLA | `id_plantilla` | `"Por definir"` |
| 3 | C |  | TIPO_ID | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 4 | D |  | NUMERO_ID | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 5 | E |  | NOMBRE_COMPLETO | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 6 | F |  | NOMBRE_ENTIDAD | `nombre_entidad` | `??` |
| 7 | G |  | FECHA_EXPEDICION | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 8 | H |  | CIUDAD_EXPEDICION | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 9 | I |  | DEPARTAMENTO_EXPEDICION | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 10 | J |  | ESTADO | `estado` | `"Por definir"` |
| 11 | K |  | CAUSAL | `causal` | `"Por definir"` |

## PP500004 / conocimiento_cliente / hoja "Con datos ubicacion"

79 columnas. Fuente: `Reconocer_Conocimiento del cliente.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |
| 13 | M | DATOS DE IDENTIFICACION | CIIU | `ciiu` | `BASIC.CIIU` |
| 14 | N | DATOS DE IDENTIFICACION | Actividad economica | `actividad_economica` | `BASIC.ACTIVIDAD_ECONOMICA` |
| 15 | O | Sarlaft Ingresos | Valor ingreso minimo estimado - Quanto 1 | `valor_ingreso_minimo_estimado_quanto_1` | `"Por definir"` |
| 16 | P | Sarlaft Ingresos | Valor ingreso medio estimado - Quanto 1 | `valor_ingreso_medio_estimado_quanto_1` | `"Por definir"` |
| 17 | Q | Sarlaft Ingresos | Valor ingreso maximo estimado - Quanto 1 | `valor_ingreso_maximo_estimado_quanto_1` | `"Por definir"` |
| 18 | R | Sarlaft Ingresos | Categoria de ingresos 1 | `categoria_de_ingresos_1` | `"Por definir"` |
| 19 | S | Sarlaft Ingresos | Exclusiones 1 | `exclusiones_1` | `"Por definir"` |
| 20 | T | Sarlaft egresos | Sumatoria egresos financieros mensuales 1 | `sumatoria_egresos_financieros_mensuales_1` | `"Por definir"` |
| 21 | U | Sarlaft egresos | Categoria de egresos 1 | `categoria_de_egresos_1` | `"Por definir"` |
| 22 | V | TELEFONOS | Ciudad Telefono 1 | `ciudad_telefono_1` | `UBICA.CIUDAD` |
| 23 | W | TELEFONOS | Departamento Telefono 1 | `departamento_telefono_1` | `UBICA.DEPARTAMENTO` |
| 24 | X | TELEFONOS | Codigo DANE ciudad Telefono 1 | `codigo_dane_ciudad_telefono_1` | `UBICA.CODIGO_DANE` |
| 25 | Y | TELEFONOS | Codigo DANE departamento Telefono 1 | `codigo_dane_departamento_telefono_1` | `UBICA.CODIGO_DANE` |
| 26 | Z | TELEFONOS | Numero Telefono 1 | `numero_telefono_1` | `UBICA.DATO` |
| 27 | AA | TELEFONOS | Tipo Telefono 1 | `tipo_telefono_1` | `UBICA.TIPO` |
| 28 | AB | TELEFONOS | Fecha ultima actualizacion Telefono 1 | `fecha_ultima_actualizacion_telefono_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 29 | AC | TELEFONOS | Numero de entidades reporta Telefono 1 | `numero_de_entidades_reporta_telefono_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 30 | AD | TELEFONOS | Ciudad Telefono 2 | `ciudad_telefono_2` | `UBICA.CIUDAD` |
| 31 | AE | TELEFONOS | Departamento Telefono 2 | `departamento_telefono_2` | `UBICA.DEPARTAMENTO` |
| 32 | AF | TELEFONOS | Codigo DANE ciudad Telefono 2 | `codigo_dane_ciudad_telefono_2` | `UBICA.CODIGO_DANE` |
| 33 | AG | TELEFONOS | Codigo DANE departamento Telefono 2 | `codigo_dane_departamento_telefono_2` | `UBICA.CODIGO_DANE` |
| 34 | AH | TELEFONOS | Numero Telefono 2 | `numero_telefono_2` | `UBICA.DATO` |
| 35 | AI | TELEFONOS | Tipo Telefono 2 | `tipo_telefono_2` | `UBICA.TIPO` |
| 36 | AJ | TELEFONOS | Fecha ultima actualizacion Telefono 2 | `fecha_ultima_actualizacion_telefono_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 37 | AK | TELEFONOS | Numero de entidades reporta Telefono 2 | `numero_de_entidades_reporta_telefono_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 38 | AL | TELEFONOS | Ciudad Telefono 3 | `ciudad_telefono_3` | `UBICA.CIUDAD` |
| 39 | AM | TELEFONOS | Departamento Telefono 3 | `departamento_telefono_3` | `UBICA.DEPARTAMENTO` |
| 40 | AN | TELEFONOS | Codigo DANE ciudad Telefono 3 | `codigo_dane_ciudad_telefono_3` | `UBICA.CODIGO_DANE` |
| 41 | AO | TELEFONOS | Codigo DANE departamento Telefono 3 | `codigo_dane_departamento_telefono_3` | `UBICA.CODIGO_DANE` |
| 42 | AP | TELEFONOS | Numero Telefono 3 | `numero_telefono_3` | `UBICA.DATO` |
| 43 | AQ | TELEFONOS | Tipo Telefono 3 | `tipo_telefono_3` | `UBICA.TIPO` |
| 44 | AR | TELEFONOS | Fecha ultima actualizacion Telefono 3 | `fecha_ultima_actualizacion_telefono_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 45 | AS | TELEFONOS | Numero de entidades reporta Telefono 3 | `numero_de_entidades_reporta_telefono_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 46 | AT | DIRECCIONES | Ciudad Direccion 1 | `ciudad_direccion_1` | `UBICA.CIUDAD` |
| 47 | AU | DIRECCIONES | Departamento Direccion 1 | `departamento_direccion_1` | `UBICA.DEPARTAMENTO` |
| 48 | AV | DIRECCIONES | Codigo DANE ciudad Direccion 1 | `codigo_dane_ciudad_direccion_1` | `UBICA.CODIGO_DANE` |
| 49 | AW | DIRECCIONES | Codigo DANE departamento Direccion 1 | `codigo_dane_departamento_direccion_1` | `UBICA.CODIGO_DANE` |
| 50 | AX | DIRECCIONES | Direccion 1 | `direccion_1` | `UBICA.DATO` |
| 51 | AY | DIRECCIONES | Tipo Direccion 1 | `tipo_direccion_1` | `UBICA.TIPO` |
| 52 | AZ | DIRECCIONES | Zona 1 | `zona_1` | `UBICA.ZONA` |
| 53 | BA | DIRECCIONES | Estrato Direccion 1 | `estrato_direccion_1` | `UBICA.ESTRATO` |
| 54 | BB | DIRECCIONES | Fecha ultima actualizacion Direccion 1 | `fecha_ultima_actualizacion_direccion_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 55 | BC | DIRECCIONES | Numero de entidades reporta Direccion 1 | `numero_de_entidades_reporta_direccion_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 56 | BD | DIRECCIONES | Ciudad Direccion 2 | `ciudad_direccion_2` | `UBICA.CIUDAD` |
| 57 | BE | DIRECCIONES | Departamento Direccion 2 | `departamento_direccion_2` | `UBICA.DEPARTAMENTO` |
| 58 | BF | DIRECCIONES | Codigo DANE ciudad Direccion 2 | `codigo_dane_ciudad_direccion_2` | `UBICA.CODIGO_DANE` |
| 59 | BG | DIRECCIONES | Codigo DANE departamento Direccion 2 | `codigo_dane_departamento_direccion_2` | `UBICA.CODIGO_DANE` |
| 60 | BH | DIRECCIONES | Direccion 2 | `direccion_2` | `UBICA.DATO` |
| 61 | BI | DIRECCIONES | Tipo Direccion 2 | `tipo_direccion_2` | `UBICA.TIPO` |
| 62 | BJ | DIRECCIONES | Zona 2 | `zona_2` | `UBICA.ZONA` |
| 63 | BK | DIRECCIONES | Estrato Direccion 2 | `estrato_direccion_2` | `UBICA.ESTRATO` |
| 64 | BL | DIRECCIONES | Fecha ultima actualizacion Direccion 2 | `fecha_ultima_actualizacion_direccion_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 65 | BM | DIRECCIONES | Numero de entidades reporta Direccion 2 | `numero_de_entidades_reporta_direccion_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 66 | BN | DIRECCIONES | Ciudad Direccion 3 | `ciudad_direccion_3` | `UBICA.CIUDAD` |
| 67 | BO | DIRECCIONES | Departamento Direccion 3 | `departamento_direccion_3` | `UBICA.DEPARTAMENTO` |
| 68 | BP | DIRECCIONES | Codigo DANE ciudad Direccion 3 | `codigo_dane_ciudad_direccion_3` | `UBICA.CODIGO_DANE` |
| 69 | BQ | DIRECCIONES | Codigo DANE departamento Direccion 3 | `codigo_dane_departamento_direccion_3` | `UBICA.CODIGO_DANE` |
| 70 | BR | DIRECCIONES | Direccion 3 | `direccion_3` | `UBICA.DATO` |
| 71 | BS | DIRECCIONES | Tipo Direccion 3 | `tipo_direccion_3` | `UBICA.TIPO` |
| 72 | BT | DIRECCIONES | Zona 3 | `zona_3` | `UBICA.ZONA` |
| 73 | BU | DIRECCIONES | Estrato Direccion 3 | `estrato_direccion_3` | `UBICA.ESTRATO` |
| 74 | BV | DIRECCIONES | Fecha ultima actualizacion Direccion 3 | `fecha_ultima_actualizacion_direccion_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 75 | BW | DIRECCIONES | Numero de entidades reporta Direccion 3 | `numero_de_entidades_reporta_direccion_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 76 | BX | DATOS ADICIONALES | Correo 1 | `correo_1` | `UBICA.DATO` |
| 77 | BY | DATOS ADICIONALES | Numero 1 | `correo_1_numero` | `UBIAG.UBICACION_NUMENTIDADES` |
| 78 | BZ | DATOS ADICIONALES | Correo 2 | `correo_2` | `UBICA.DATO` |
| 79 | CA | DATOS ADICIONALES | Numero 2 | `correo_2_numero` | `UBIAG.UBICACION_NUMENTIDADES` |

## PP500004 / conocimiento_cliente / hoja "Sin datos de ubicacion"

12 columnas. Fuente: `Reconocer_Conocimiento del cliente.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |

## PP500004 / conocimiento_cliente / hoja "Inconsistencias"

11 columnas. Fuente: `Reconocer_Conocimiento del cliente.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A |  | ID_SOLICITUD | `id_solicitud` | `"Por definir"` |
| 2 | B |  | ID_PLANTILLA | `id_plantilla` | `"Por definir"` |
| 3 | C |  | TIPO_ID | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 4 | D |  | NUMERO_ID | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 5 | E |  | NOMBRE_COMPLETO | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 6 | F |  | NOMBRE_ENTIDAD | `nombre_entidad` | `??` |
| 7 | G |  | FECHA_EXPEDICION | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 8 | H |  | CIUDAD_EXPEDICION | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 9 | I |  | DEPARTAMENTO_EXPEDICION | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 10 | J |  | ESTADO | `estado` | `"Por definir"` |
| 11 | K |  | CAUSAL | `causal` | `"Por definir"` |

## PP500005 / digital / hoja "Con datos ubicacion"

72 columnas. Fuente: `Reconocer_Digital.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |
| 13 | M | DATOS DE IDENTIFICACION | CIIU | `ciiu` | `BASIC.CIIU` |
| 14 | N | DATOS DE IDENTIFICACION | Actividad economica | `actividad_economica` | `BASIC.ACTIVIDAD_ECONOMICA` |
| 15 | O | TELEFONOS | Ciudad Telefono 1 | `ciudad_telefono_1` | `UBICA.CIUDAD` |
| 16 | P | TELEFONOS | Departamento Telefono 1 | `departamento_telefono_1` | `UBICA.DEPARTAMENTO` |
| 17 | Q | TELEFONOS | Codigo DANE ciudad Telefono 1 | `codigo_dane_ciudad_telefono_1` | `UBICA.CODIGO_DANE` |
| 18 | R | TELEFONOS | Codigo DANE departamento Telefono 1 | `codigo_dane_departamento_telefono_1` | `UBICA.CODIGO_DANE` |
| 19 | S | TELEFONOS | Numero Telefono 1 | `numero_telefono_1` | `UBICA.DATO` |
| 20 | T | TELEFONOS | Tipo Telefono 1 | `tipo_telefono_1` | `UBICA.TIPO` |
| 21 | U | TELEFONOS | Fecha ultima actualizacion Telefono 1 | `fecha_ultima_actualizacion_telefono_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 22 | V | TELEFONOS | Numero de entidades reporta Telefono 1 | `numero_de_entidades_reporta_telefono_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 23 | W | TELEFONOS | Ciudad Telefono 2 | `ciudad_telefono_2` | `UBICA.CIUDAD` |
| 24 | X | TELEFONOS | Departamento Telefono 2 | `departamento_telefono_2` | `UBICA.DEPARTAMENTO` |
| 25 | Y | TELEFONOS | Codigo DANE ciudad Telefono 2 | `codigo_dane_ciudad_telefono_2` | `UBICA.CODIGO_DANE` |
| 26 | Z | TELEFONOS | Codigo DANE departamento Telefono 2 | `codigo_dane_departamento_telefono_2` | `UBICA.CODIGO_DANE` |
| 27 | AA | TELEFONOS | Numero Telefono 2 | `numero_telefono_2` | `UBICA.DATO` |
| 28 | AB | TELEFONOS | Tipo Telefono 2 | `tipo_telefono_2` | `UBICA.TIPO` |
| 29 | AC | TELEFONOS | Fecha ultima actualizacion Telefono 2 | `fecha_ultima_actualizacion_telefono_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 30 | AD | TELEFONOS | Numero de entidades reporta Telefono 2 | `numero_de_entidades_reporta_telefono_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 31 | AE | TELEFONOS | Ciudad Telefono 3 | `ciudad_telefono_3` | `UBICA.CIUDAD` |
| 32 | AF | TELEFONOS | Departamento Telefono 3 | `departamento_telefono_3` | `UBICA.DEPARTAMENTO` |
| 33 | AG | TELEFONOS | Codigo DANE ciudad Telefono 3 | `codigo_dane_ciudad_telefono_3` | `UBICA.CODIGO_DANE` |
| 34 | AH | TELEFONOS | Codigo DANE departamento Telefono 3 | `codigo_dane_departamento_telefono_3` | `UBICA.CODIGO_DANE` |
| 35 | AI | TELEFONOS | Numero Telefono 3 | `numero_telefono_3` | `UBICA.DATO` |
| 36 | AJ | TELEFONOS | Tipo Telefono 3 | `tipo_telefono_3` | `UBICA.TIPO` |
| 37 | AK | TELEFONOS | Fecha ultima actualizacion Telefono 3 | `fecha_ultima_actualizacion_telefono_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 38 | AL | TELEFONOS | Numero de entidades reporta Telefono 3 | `numero_de_entidades_reporta_telefono_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 39 | AM | DIRECCIONES | Ciudad Direccion 1 | `ciudad_direccion_1` | `UBICA.CIUDAD` |
| 40 | AN | DIRECCIONES | Departamento Direccion 1 | `departamento_direccion_1` | `UBICA.DEPARTAMENTO` |
| 41 | AO | DIRECCIONES | Codigo DANE ciudad Direccion 1 | `codigo_dane_ciudad_direccion_1` | `UBICA.CODIGO_DANE` |
| 42 | AP | DIRECCIONES | Codigo DANE departamento Direccion 1 | `codigo_dane_departamento_direccion_1` | `UBICA.CODIGO_DANE` |
| 43 | AQ | DIRECCIONES | Direccion 1 | `direccion_1` | `UBICA.DATO` |
| 44 | AR | DIRECCIONES | Tipo Direccion 1 | `tipo_direccion_1` | `UBICA.TIPO` |
| 45 | AS | DIRECCIONES | Zona 1 | `zona_1` | `UBICA.ZONA` |
| 46 | AT | DIRECCIONES | Estrato Direccion 1 | `estrato_direccion_1` | `UBICA.ESTRATO` |
| 47 | AU | DIRECCIONES | Fecha ultima actualizacion Direccion 1 | `fecha_ultima_actualizacion_direccion_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 48 | AV | DIRECCIONES | Numero de entidades reporta Direccion 1 | `numero_de_entidades_reporta_direccion_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 49 | AW | DIRECCIONES | Ciudad Direccion 2 | `ciudad_direccion_2` | `UBICA.CIUDAD` |
| 50 | AX | DIRECCIONES | Departamento Direccion 2 | `departamento_direccion_2` | `UBICA.DEPARTAMENTO` |
| 51 | AY | DIRECCIONES | Codigo DANE ciudad Direccion 2 | `codigo_dane_ciudad_direccion_2` | `UBICA.CODIGO_DANE` |
| 52 | AZ | DIRECCIONES | Codigo DANE departamento Direccion 2 | `codigo_dane_departamento_direccion_2` | `UBICA.CODIGO_DANE` |
| 53 | BA | DIRECCIONES | Direccion 2 | `direccion_2` | `UBICA.DATO` |
| 54 | BB | DIRECCIONES | Tipo Direccion 2 | `tipo_direccion_2` | `UBICA.TIPO` |
| 55 | BC | DIRECCIONES | Zona 2 | `zona_2` | `UBICA.ZONA` |
| 56 | BD | DIRECCIONES | Estrato Direccion 2 | `estrato_direccion_2` | `UBICA.ESTRATO` |
| 57 | BE | DIRECCIONES | Fecha ultima actualizacion Direccion 2 | `fecha_ultima_actualizacion_direccion_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 58 | BF | DIRECCIONES | Numero de entidades reporta Direccion 2 | `numero_de_entidades_reporta_direccion_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 59 | BG | DIRECCIONES | Ciudad Direccion 3 | `ciudad_direccion_3` | `UBICA.CIUDAD` |
| 60 | BH | DIRECCIONES | Departamento Direccion 3 | `departamento_direccion_3` | `UBICA.DEPARTAMENTO` |
| 61 | BI | DIRECCIONES | Codigo DANE ciudad Direccion 3 | `codigo_dane_ciudad_direccion_3` | `UBICA.CODIGO_DANE` |
| 62 | BJ | DIRECCIONES | Codigo DANE departamento Direccion 3 | `codigo_dane_departamento_direccion_3` | `UBICA.CODIGO_DANE` |
| 63 | BK | DIRECCIONES | Direccion 3 | `direccion_3` | `UBICA.DATO` |
| 64 | BL | DIRECCIONES | Tipo Direccion 3 | `tipo_direccion_3` | `UBICA.TIPO` |
| 65 | BM | DIRECCIONES | Zona 3 | `zona_3` | `UBICA.ZONA` |
| 66 | BN | DIRECCIONES | Estrato Direccion 3 | `estrato_direccion_3` | `UBICA.ESTRATO` |
| 67 | BO | DIRECCIONES | Fecha ultima actualizacion Direccion 3 | `fecha_ultima_actualizacion_direccion_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 68 | BP | DIRECCIONES | Numero de entidades reporta Direccion 3 | `numero_de_entidades_reporta_direccion_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 69 | BQ | DATOS ADICIONALES | Correo 1 | `correo_1` | `UBICA.DATO` |
| 70 | BR | DATOS ADICIONALES | Numero 1 | `correo_1_numero` | `UBIAG.UBICACION_NUMENTIDADES` |
| 71 | BS | DATOS ADICIONALES | Correo 2 | `correo_2` | `UBICA.DATO` |
| 72 | BT | DATOS ADICIONALES | Numero 2 | `correo_2_numero` | `UBIAG.UBICACION_NUMENTIDADES` |

## PP500005 / digital / hoja "Sin datos de ubicacion"

14 columnas. Fuente: `Reconocer_Digital.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |
| 13 | M | DATOS DE IDENTIFICACION | CIIU | `ciiu` | `BASIC.CIIU` |
| 14 | N | DATOS DE IDENTIFICACION | Actividad economica | `actividad_economica` | `BASIC.ACTIVIDAD_ECONOMICA` |

## PP500005 / digital / hoja "Inconsistencias"

11 columnas. Fuente: `Reconocer_Digital.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A |  | ID_SOLICITUD | `id_solicitud` | `"Por definir"` |
| 2 | B |  | ID_PLANTILLA | `id_plantilla` | `"Por definir"` |
| 3 | C |  | TIPO_ID | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 4 | D |  | NUMERO_ID | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 5 | E |  | NOMBRE_COMPLETO | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 6 | F |  | NOMBRE_ENTIDAD | `nombre_entidad` | `??` |
| 7 | G |  | FECHA_EXPEDICION | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 8 | H |  | CIUDAD_EXPEDICION | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 9 | I |  | DEPARTAMENTO_EXPEDICION | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 10 | J |  | ESTADO | `estado` | `"Por definir"` |
| 11 | K |  | CAUSAL | `causal` | `"Por definir"` |

## PP500006 / entorno / hoja "Con datos ubicacion"

93 columnas. Fuente: `Reconocer_Entorno.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |
| 13 | M | DATOS DE IDENTIFICACION | CIIU | `ciiu` | `BASIC.CIIU` |
| 14 | N | DATOS DE IDENTIFICACION | Actividad economica | `actividad_economica` | `BASIC.ACTIVIDAD_ECONOMICA` |
| 15 | O | TELEFONOS | Ciudad Telefono 1 | `ciudad_telefono_1` | `UBICA.CIUDAD` |
| 16 | P | TELEFONOS | Departamento Telefono 1 | `departamento_telefono_1` | `UBICA.DEPARTAMENTO` |
| 17 | Q | TELEFONOS | Codigo DANE ciudad Telefono 1 | `codigo_dane_ciudad_telefono_1` | `UBICA.CODIGO_DANE` |
| 18 | R | TELEFONOS | Codigo DANE departamento Telefono 1 | `codigo_dane_departamento_telefono_1` | `UBICA.CODIGO_DANE` |
| 19 | S | TELEFONOS | Numero Telefono 1 | `numero_telefono_1` | `UBICA.DATO` |
| 20 | T | TELEFONOS | Tipo Telefono 1 | `tipo_telefono_1` | `UBICA.TIPO` |
| 21 | U | TELEFONOS | Fecha ultima actualizacion Telefono 1 | `fecha_ultima_actualizacion_telefono_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 22 | V | TELEFONOS | Numero de entidades reporta Telefono 1 | `numero_de_entidades_reporta_telefono_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 23 | W | TELEFONOS | Ciudad Telefono 2 | `ciudad_telefono_2` | `UBICA.CIUDAD` |
| 24 | X | TELEFONOS | Departamento Telefono 2 | `departamento_telefono_2` | `UBICA.DEPARTAMENTO` |
| 25 | Y | TELEFONOS | Codigo DANE ciudad Telefono 2 | `codigo_dane_ciudad_telefono_2` | `UBICA.CODIGO_DANE` |
| 26 | Z | TELEFONOS | Codigo DANE departamento Telefono 2 | `codigo_dane_departamento_telefono_2` | `UBICA.CODIGO_DANE` |
| 27 | AA | TELEFONOS | Numero Telefono 2 | `numero_telefono_2` | `UBICA.DATO` |
| 28 | AB | TELEFONOS | Tipo Telefono 2 | `tipo_telefono_2` | `UBICA.TIPO` |
| 29 | AC | TELEFONOS | Fecha ultima actualizacion Telefono 2 | `fecha_ultima_actualizacion_telefono_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 30 | AD | TELEFONOS | Numero de entidades reporta Telefono 2 | `numero_de_entidades_reporta_telefono_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 31 | AE | TELEFONOS | Ciudad Telefono 3 | `ciudad_telefono_3` | `UBICA.CIUDAD` |
| 32 | AF | TELEFONOS | Departamento Telefono 3 | `departamento_telefono_3` | `UBICA.DEPARTAMENTO` |
| 33 | AG | TELEFONOS | Codigo DANE ciudad Telefono 3 | `codigo_dane_ciudad_telefono_3` | `UBICA.CODIGO_DANE` |
| 34 | AH | TELEFONOS | Codigo DANE departamento Telefono 3 | `codigo_dane_departamento_telefono_3` | `UBICA.CODIGO_DANE` |
| 35 | AI | TELEFONOS | Numero Telefono 3 | `numero_telefono_3` | `UBICA.DATO` |
| 36 | AJ | TELEFONOS | Tipo Telefono 3 | `tipo_telefono_3` | `UBICA.TIPO` |
| 37 | AK | TELEFONOS | Fecha ultima actualizacion Telefono 3 | `fecha_ultima_actualizacion_telefono_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 38 | AL | TELEFONOS | Numero de entidades reporta Telefono 3 | `numero_de_entidades_reporta_telefono_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 39 | AM | DIRECCIONES | Ciudad Direccion 1 | `ciudad_direccion_1` | `UBICA.CIUDAD` |
| 40 | AN | DIRECCIONES | Departamento Direccion 1 | `departamento_direccion_1` | `UBICA.DEPARTAMENTO` |
| 41 | AO | DIRECCIONES | Codigo DANE ciudad Direccion 1 | `codigo_dane_ciudad_direccion_1` | `UBICA.CODIGO_DANE` |
| 42 | AP | DIRECCIONES | Codigo DANE departamento Direccion 1 | `codigo_dane_departamento_direccion_1` | `UBICA.CODIGO_DANE` |
| 43 | AQ | DIRECCIONES | Direccion 1 | `direccion_1` | `UBICA.DATO` |
| 44 | AR | DIRECCIONES | Tipo Direccion 1 | `tipo_direccion_1` | `UBICA.TIPO` |
| 45 | AS | DIRECCIONES | Zona 1 | `zona_1` | `UBICA.ZONA` |
| 46 | AT | DIRECCIONES | Estrato Direccion 1 | `estrato_direccion_1` | `UBICA.ESTRATO` |
| 47 | AU | DIRECCIONES | Localidad Direccion 1 | `localidad_direccion_1` | `UBICA.LOCALIDAD` |
| 48 | AV | DIRECCIONES | Barrio Direccion 1 | `barrio_direccion_1` | `UBICA.BARRIO` |
| 49 | AW | DIRECCIONES | Fecha ultima actualizacion Direccion 1 | `fecha_ultima_actualizacion_direccion_1` | `UBIAG.UBICACION_ULTREPORTE` |
| 50 | AX | DIRECCIONES | Numero de entidades reporta Direccion 1 | `numero_de_entidades_reporta_direccion_1` | `UBIAG.UBICACION_NUMENTIDADES` |
| 51 | AY | DIRECCIONES | Ciudad Direccion 2 | `ciudad_direccion_2` | `UBICA.CIUDAD` |
| 52 | AZ | DIRECCIONES | Departamento Direccion 2 | `departamento_direccion_2` | `UBICA.DEPARTAMENTO` |
| 53 | BA | DIRECCIONES | Codigo DANE ciudad Direccion 2 | `codigo_dane_ciudad_direccion_2` | `UBICA.CODIGO_DANE` |
| 54 | BB | DIRECCIONES | Codigo DANE departamento Direccion 2 | `codigo_dane_departamento_direccion_2` | `UBICA.CODIGO_DANE` |
| 55 | BC | DIRECCIONES | Direccion 2 | `direccion_2` | `UBICA.DATO` |
| 56 | BD | DIRECCIONES | Tipo Direccion 2 | `tipo_direccion_2` | `UBICA.TIPO` |
| 57 | BE | DIRECCIONES | Zona 2 | `zona_2` | `UBICA.ZONA` |
| 58 | BF | DIRECCIONES | Estrato Direccion 2 | `estrato_direccion_2` | `UBICA.ESTRATO` |
| 59 | BG | DIRECCIONES | Localidad Direccion 2 | `localidad_direccion_2` | `UBICA.LOCALIDAD` |
| 60 | BH | DIRECCIONES | Barrio Direccion 2 | `barrio_direccion_2` | `UBICA.BARRIO` |
| 61 | BI | DIRECCIONES | Fecha ultima actualizacion Direccion 2 | `fecha_ultima_actualizacion_direccion_2` | `UBIAG.UBICACION_ULTREPORTE` |
| 62 | BJ | DIRECCIONES | Numero de entidades reporta Direccion 2 | `numero_de_entidades_reporta_direccion_2` | `UBIAG.UBICACION_NUMENTIDADES` |
| 63 | BK | DIRECCIONES | Ciudad Direccion 3 | `ciudad_direccion_3` | `UBICA.CIUDAD` |
| 64 | BL | DIRECCIONES | Departamento Direccion 3 | `departamento_direccion_3` | `UBICA.DEPARTAMENTO` |
| 65 | BM | DIRECCIONES | Codigo DANE ciudad Direccion 3 | `codigo_dane_ciudad_direccion_3` | `UBICA.CODIGO_DANE` |
| 66 | BN | DIRECCIONES | Codigo DANE departamento Direccion 3 | `codigo_dane_departamento_direccion_3` | `UBICA.CODIGO_DANE` |
| 67 | BO | DIRECCIONES | Direccion 3 | `direccion_3` | `UBICA.DATO` |
| 68 | BP | DIRECCIONES | Tipo Direccion 3 | `tipo_direccion_3` | `UBICA.TIPO` |
| 69 | BQ | DIRECCIONES | Zona 3 | `zona_3` | `UBICA.ZONA` |
| 70 | BR | DIRECCIONES | Estrato Direccion 3 | `estrato_direccion_3` | `UBICA.ESTRATO` |
| 71 | BS | DIRECCIONES | Localidad Direccion 3 | `localidad_direccion_3` | `UBICA.LOCALIDAD` |
| 72 | BT | DIRECCIONES | Barrio Direccion 3 | `barrio_direccion_3` | `UBICA.BARRIO` |
| 73 | BU | DIRECCIONES | Fecha ultima actualizacion Direccion 3 | `fecha_ultima_actualizacion_direccion_3` | `UBIAG.UBICACION_ULTREPORTE` |
| 74 | BV | DIRECCIONES | Numero de entidades reporta Direccion 3 | `numero_de_entidades_reporta_direccion_3` | `UBIAG.UBICACION_NUMENTIDADES` |
| 75 | BW | DATOS ADICIONALES | Correo 1 | `correo_1` | `UBICA.DATO` |
| 76 | BX | DATOS ADICIONALES | Numero 1 | `correo_1_numero` | `UBIAG.UBICACION_NUMENTIDADES` |
| 77 | BY | DATOS ADICIONALES | Correo 2 | `correo_2` | `UBICA.DATO` |
| 78 | BZ | DATOS ADICIONALES | Numero 2 | `correo_2_numero` | `UBIAG.UBICACION_NUMENTIDADES` |
| 79 | CA | Analisis de cercania | Distancia sucursal 1_Direccion1 | `distancia_sucursal_1_direccion1` | `PTOIN.DISTANCIA` |
| 80 | CB | Analisis de cercania | Distancia competidor 1_Direccion1 | `distancia_competidor_1_direccion1` | `PTOIN.DISTANCIA` |
| 81 | CC | Analisis de cercania | Distancia sucursal 1_Direccion2 | `distancia_sucursal_1_direccion2` | `PTOIN.DISTANCIA` |
| 82 | CD | Analisis de cercania | Distancia competidor 1_Direccion2 | `distancia_competidor_1_direccion2` | `PTOIN.DISTANCIA` |
| 83 | CE | Analisis de cercania | Distancia sucursal 1_Direccion3 | `distancia_sucursal_1_direccion3` | `PTOIN.DISTANCIA` |
| 84 | CF | Analisis de cercania | Distancia competidor 1_Direccion3 | `distancia_competidor_1_direccion3` | `PTOIN.DISTANCIA` |
| 85 | CG | Entorno socioeconomico | Punto interes 1_Direccion1 | `punto_interes_1_direccion1` | `PTOIN.NOMBRE` |
| 86 | CH | Entorno socioeconomico | Tipo punto interes 1_Direccion1 | `tipo_punto_interes_1_direccion1` | `PTOIN.Descripcion_Tipo_Punto_Interes` |
| 87 | CI | Entorno socioeconomico | Distancia punto interes 1_Direccion1 | `distancia_punto_interes_1_direccion1` | `PTOIN.DISTANCIA` |
| 88 | CJ | Entorno socioeconomico | Punto interes 1_Direccion2 | `punto_interes_1_direccion2` | `PTOIN.NOMBRE` |
| 89 | CK | Entorno socioeconomico | Tipo punto interes 1_Direccion2 | `tipo_punto_interes_1_direccion2` | `PTOIN.Descripcion_Tipo_Punto_Interes` |
| 90 | CL | Entorno socioeconomico | Distancia punto interes 1_Direccion2 | `distancia_punto_interes_1_direccion2` | `PTOIN.DISTANCIA` |
| 91 | CM | Entorno socioeconomico | Punto interes 1_Direccion3 | `punto_interes_1_direccion3` | `PTOIN.NOMBRE` |
| 92 | CN | Entorno socioeconomico | Tipo punto interes 1_Direccion3 | `tipo_punto_interes_1_direccion3` | `PTOIN.Descripcion_Tipo_Punto_Interes` |
| 93 | CO | Entorno socioeconomico | Distancia punto interes 1_Direccion3 | `distancia_punto_interes_1_direccion3` | `PTOIN.DISTANCIA` |

## PP500006 / entorno / hoja "Sin datos de ubicacion"

14 columnas. Fuente: `Reconocer_Entorno.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A | DATOS DE IDENTIFICACION | Tipo id | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 2 | B | DATOS DE IDENTIFICACION | Numero id | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 3 | C | DATOS DE IDENTIFICACION | Primer apellido | `primer_apellido` | `BASIC.PRIMER_APELLIDO` |
| 4 | D | DATOS DE IDENTIFICACION | Segundo apellido | `segundo_apellido` | `BASIC.SEGUNDO_APELLIDO` |
| 5 | E | DATOS DE IDENTIFICACION | Primer nombre | `primer_nombre` | `BASIC.PRIMER_NOMBRE` |
| 6 | F | DATOS DE IDENTIFICACION | Segundo nombre | `segundo_nombre` | `BASIC.SEGUNDO_NOMBRE` |
| 7 | G | DATOS DE IDENTIFICACION | Nombre completo | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 8 | H | DATOS DE IDENTIFICACION | Fecha expedicion | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 9 | I | DATOS DE IDENTIFICACION | Ciudad expedicion | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 10 | J | DATOS DE IDENTIFICACION | Departamento expedicion | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 11 | K | DATOS DE IDENTIFICACION | Genero | `genero` | `BASIC.GENERO` |
| 12 | L | DATOS DE IDENTIFICACION | Rango edad | `rango_edad` | `BASIC.RANGO_EDAD` |
| 13 | M | DATOS DE IDENTIFICACION | CIIU | `ciiu` | `BASIC.CIIU` |
| 14 | N | DATOS DE IDENTIFICACION | Actividad economica | `actividad_economica` | `BASIC.ACTIVIDAD_ECONOMICA` |

## PP500006 / entorno / hoja "Inconsistencias"

11 columnas. Fuente: `Reconocer_Entorno.xlsx`.

| # | Celda | Grupo | Nombre en el Excel | Columna del CSV | Origen |
|---|---|---|---|---|---|
| 1 | A |  | ID_SOLICITUD | `id_solicitud` | `"Por definir"` |
| 2 | B |  | ID_PLANTILLA | `id_plantilla` | `"Por definir"` |
| 3 | C |  | TIPO_ID | `tipo_id` | `UBICA.TIPO_IDENTIFICACION` |
| 4 | D |  | NUMERO_ID | `numero_id` | `UBICA.NUMERO_IDENTIFICACION` |
| 5 | E |  | NOMBRE_COMPLETO | `nombre_completo` | `BASIC.NOMBRE_COMPLETO` |
| 6 | F |  | NOMBRE_ENTIDAD | `nombre_entidad` | `??` |
| 7 | G |  | FECHA_EXPEDICION | `fecha_expedicion` | `BASIC.FECHA_EXPEDICION` |
| 8 | H |  | CIUDAD_EXPEDICION | `ciudad_expedicion` | `BASIC.LUGAR_EXPEDICION` |
| 9 | I |  | DEPARTAMENTO_EXPEDICION | `departamento_expedicion` | `BASIC.DEPARTAMENTO_EXPEDICION` |
| 10 | J |  | ESTADO | `estado` | `"Por definir"` |
| 11 | K |  | CAUSAL | `causal` | `"Por definir"` |
