#!/bin/bash
# Prueba el sitio sobre V12 contra una COPIA de laboratorio de una base V12.
#
# Uso:
#   DKROOT=/opt/devkron2 QN=prueba_v12@ejemplos ./probar.sh              # compara con prueba.out
#   DKROOT=… QN=… ./probar.sh --regenerar                                  # reescribe prueba.out (revíselo)
#
# DKROOT: carpeta de Devkron 2 con dkl-web, la plantilla v12-content-site, los paquetes de V12
#         desplegados (incluido userext/) y el connections.xml donde está QN.
# QN:     conexión a una base V12 de PRUEBAS con userext instalado (./dkl installv12 "db=QN" "packs=userext").
#         La prueba crea y borra usuarios de prueba (*@ejemplo.test, registro.web, staff.web), el grupo
#         REGWEB y el cliente CLI-EJEMPLO. Nunca una base con datos reales.
#
# Hace el despliegue real (README): createsite v12-content-site, copia sitio/, connectv12,
# install-model de modelo.ddm; agrega a _config/<host>.json el usuario de servicio y el buzón.
# Las contraseñas se generan en cada corrida. Al final borra web/<host>, _config/<host>.json y el buzón.

set -u
DKROOT=${DKROOT:?Indique DKROOT (carpeta de Devkron)}
QN=${QN:?Indique QN (conexión nombre@grupo de la base V12 de pruebas)}
DIR="$(cd "$(dirname "$0")" && pwd)"
REGENERAR=0; [ "${1:-}" == "--regenerar" ] && REGENERAR=1
export DEVKRON_CULTURE=invariant TZ=UTC
host="$(grep -m1 '^// host:' "$DIR/prueba.dkl" | sed 's#^// host:##' | tr -d ' ')"
SITIO="$DKROOT/web/$host"; CFG="$DKROOT/_config/$host.json"; BUZON="$DKROOT/_config/$host.buzon"

[ -d "$DKROOT/userext" ] || { echo "Falta el paquete userext en $DKROOT"; exit 2; }
for x in "$SITIO" "$CFG"; do [ -e "$x" ] && { echo "Ya existe $x: no se toca un sitio que no creó esta prueba"; exit 2; }; done

normalizar() {
    grep -v -E '^(Iniciado|ID de ejecución|Terminado|[0-9]{2}:[0-9]{2}:[0-9]{2}\.)' | sed '/^$/d' |
    sed -E -e 's/"(sys_guid|sys_timestamp|sys_dtcreated|sys_dtexported|sys_lastuser|sys_user|ids)":"[^"]*"/"\1":"…"/g' \
           -e 's/"(sys_pk|u_sys_pk|pkuser|ref_user|usuario|cliente|grupo_pk|parent)":[0-9]+/"\1":N/g' \
           -e 's/"(userid|username)":"[0-9A-F]{32}"/"\1":"<userid>"/g' \
           -e 's/parent=[0-9]+/parent=N/g' -e 's/T[0-9]{2}:[0-9]{2}:[0-9]{2}Z/T…Z/g' -e 's/[0-9]{4}-[0-9]{2}-[0-9]{2}T…Z/AAAA-MM-DDT…Z/g'
}
aleatoria() { head -c 18 /dev/urandom | base64 | tr -dc 'A-Za-z0-9'; }
dk() { (cd "$DKROOT" && ./dkl "$@" -hide-log 2>&1); }
limpiar() { rm -rf "$SITIO" "$CFG" "$BUZON"; }
trap limpiar EXIT

P_REG="$(aleatoria)"; P_STAFF="$(aleatoria)"; P1="$(aleatoria)"; P2="$(aleatoria)"

# Despliegue, como en el README
dk createsite v12-content-site "$host" >/dev/null
cp -r "$DIR/sitio/." "$SITIO/"
dk connectv12 "host=$host" "db=$QN" | grep -v '^$' >/dev/null
salida="$(dk install-model "db=$QN" "model=$DIR/modelo.ddm")"
grep -q "Modelo instalado con éxito\|sin cambios\|No hay cambios" <<<"$salida" || { echo "install-model falló"; echo "$salida" | tail -5; }
python3 -I - "$CFG" "$P_REG" "$BUZON" <<'PY'
import json, sys
f, pwd, buzon = sys.argv[1:4]
c = json.load(open(f)); c.update({"registro_user": "registro.web", "registro_pwd": pwd, "buzon": buzon})
json.dump(c, open(f, "w"))
PY

# Datos de prueba: grupo REGWEB (XU11, XU12) con registro.web, staff.web en Administradores, cliente
cliente="$(dk "$DIR/preparar.dkl" "qn=$QN" "pwd_registro=$P_REG" "pwd_staff=$P_STAFF" | grep -m1 '^cliente=' | cut -d= -f2)"
[ -n "$cliente" ] || { echo "preparar.dkl falló"; dk "$DIR/preparar.dkl" "qn=$QN" "pwd_registro=$P_REG" "pwd_staff=$P_STAFF" | tail -5; exit 1; }

real="$(dk "$DIR/prueba.dkl" "pwd=$P1" "pwd2=$P2" "staff=$P_STAFF" "cliente=$cliente" "buzon=$BUZON" | normalizar)"

if [ $REGENERAR -eq 1 ]; then printf '%s\n' "$real" > "$DIR/prueba.out"; echo "prueba.out regenerado"; exit 0; fi
if [ "$real" == "$(cat "$DIR/prueba.out" 2>/dev/null)" ]; then echo "02-sitio-sobre-v12: bien"; exit 0; fi
echo "02-sitio-sobre-v12: MAL"; diff <(printf '%s\n' "$real") "$DIR/prueba.out" | head -40; exit 1
