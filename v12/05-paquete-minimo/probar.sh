#!/bin/bash
# Instala el paquete ejemplo-minimo en una base V12 de LABORATORIO y lo prueba.
#
# Uso:
#   DKROOT=/opt/devkron2 QN=v12lab@ejemplos ./probar.sh              # compara con prueba.out
#   DKROOT=… QN=… ./probar.sh --regenerar                             # reescribe prueba.out (revíselo con git diff)
#
# DKROOT: carpeta de Devkron 2 con V12 desplegado (crudl/, webshell, ventas, mxcfdi…) y el connections.xml de QN.
# QN:     conexión (nombre@grupo) a una base V12 de pruebas con ventas y mxcfdi. Nunca una base con datos reales.
#
# Pasos: copia paquete/ejemplo-minimo a DKROOT (como lo dejaría deployv12) y su pack.manifest a
# _deployed/<md5 de la fuente>/ (de ahí toma installv12 la versión), corre installv12 con esa fuente (from=),
# despliega un sitio V12 en web/<host> con _config/<host>.json, prepara datos ficticios, corre prueba.dkl,
# borra el sitio y el _config (el paquete queda instalado), normaliza y compara con prueba.out.

set -u
DKROOT=${DKROOT:?Indique DKROOT (carpeta de Devkron con V12)}
QN=${QN:?Indique QN (conexión nombre@grupo de la base V12 de pruebas)}
HOST=v12ejm.localhost
PKG=ejemplo-minimo
FUENTE="local-ejemplos/"
RAIZ="$(cd "$(dirname "$0")" && pwd)"
REGENERAR=0; [ "${1:-}" == "--regenerar" ] && REGENERAR=1
export DEVKRON_CULTURE=invariant TZ=UTC
cd "$DKROOT" || exit 1

for p in ventas mxcfdi _templates/sites/v12-content-site _templates/sites/v12; do
    [ -d "$p" ] || { echo "Falta $DKROOT/$p"; exit 1; }
done

normalizar() {
    grep -v -E '^(Iniciado|ID de ejecución|Terminado|[0-9]{2}:[0-9]{2}:[0-9]{2}\.)' | sed '/^$/d' |
    sed -E -e 's/"(sys_guid|sys_timestamp|sys_dtcreated|sys_dtexported|sys_lastuser|sys_user)":"[^"]*"/"\1":"…"/g' \
           -e 's/"(sys_pk|fk_tarea|iventa)":[0-9]+/"\1":N/g' \
           -e 's/venta ([A-Z]*)[0-9]+/venta \1000000/g' \
           -e 's#/(tarea|venta)/[0-9]+/#/\1/N/#g' \
           -e 's/doc=[0-9]+/doc=N/g'
}

PWD_PRUEBA="$(head -c 18 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')x1"

# «Despliegue» local del paquete y su manifiesto (deployv12 hace lo mismo desde un zip).
rm -rf "$PKG"
cp -r "$RAIZ/paquete/$PKG" .
DEP="_deployed/$(printf '%s' "$FUENTE" | md5sum | cut -d' ' -f1)"
mkdir -p "$DEP"
cp "$RAIZ/paquete/pack.manifest" "$DEP/$PKG.manifest"
salida="$(./dkl installv12 "db=$QN" "packs=$PKG" "from=$FUENTE" -hide-log 2>&1)"
grep -q "Modelo instalado con éxito" <<<"$salida" || { echo "installv12 falló"; echo "$salida" | tail -15; exit 1; }

rm -rf "web/$HOST"
mkdir -p web _config
cp -r _templates/sites/v12-content-site "web/$HOST"
cp _templates/sites/v12/_protected/routes.map "web/$HOST/_protected/routes.map"
printf '{"qname":"%s"}\n' "$QN" > "_config/$HOST.json"

./dkl "$RAIZ/preparar.dkl" "qn=$QN" "pwd=$PWD_PRUEBA" -hide-log 2>&1 | grep -v -E '^$|^- ' || true
real="$( (./dkl "$RAIZ/prueba.dkl" "qn=$QN" "pwd=$PWD_PRUEBA" -hide-log 2>&1;
          echo "== sys_packs"; ./dkl "$RAIZ/version.dkl" "qn=$QN" -hide-log 2>&1) | normalizar)"

rm -rf "web/$HOST" "_config/$HOST.json"

if [ $REGENERAR -eq 1 ]; then printf '%s\n' "$real" > "$RAIZ/prueba.out"; echo "prueba.out regenerado"; exit 0; fi
if [ "$real" == "$(cat "$RAIZ/prueba.out" 2>/dev/null)" ]; then echo "05-paquete-minimo: bien"; exit 0; fi
diff <(printf '%s\n' "$real") "$RAIZ/prueba.out" | head -30
echo "05-paquete-minimo: MAL"; exit 1
