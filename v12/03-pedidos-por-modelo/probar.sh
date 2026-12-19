#!/bin/bash
# Prueba el portal de pedidos contra una base V12 de LABORATORIO.
#
# Uso:
#   DKROOT=/opt/devkron2 QN=v12lab@ejemplos ./probar.sh              # compara con prueba.out
#   DKROOT=… QN=… ./probar.sh --regenerar                             # reescribe prueba.out (revíselo con git diff)
#
# DKROOT: carpeta de Devkron 2 con V12 desplegado (crudl/, webshell, ventas, mxcfdi, userext…) y el
#         connections.xml donde está QN. La plantilla de sitio v12-content-site debe estar en _templates/sites/.
# QN:     conexión (nombre@grupo) a una base V12 de pruebas con ventas, mxcfdi y userext. Se le crean usuarios,
#         un grupo, clientes y un producto ficticios (preparar.dkl) y se borran las ventas de esos clientes.
#         Nunca una base con datos reales.
#
# Pasos: instala userext (usrcli) si hace falta, despliega el sitio en web/<host> (plantilla + sitio/),
# deja _config/<host>.json, prepara la base, corre prueba.dkl desde DKROOT, borra el sitio y el _config,
# normaliza lo que cambia entre corridas (id, folios) y compara con prueba.out.

set -u
DKROOT=${DKROOT:?Indique DKROOT (carpeta de Devkron con V12)}
QN=${QN:?Indique QN (conexión nombre@grupo de la base V12 de pruebas)}
HOST=pedidos.localhost
RAIZ="$(cd "$(dirname "$0")" && pwd)"
REGENERAR=0; [ "${1:-}" == "--regenerar" ] && REGENERAR=1
export DEVKRON_CULTURE=invariant TZ=UTC
cd "$DKROOT" || exit 1

for p in ventas mxcfdi userext _templates/sites/v12-content-site; do
    [ -d "$p" ] || { echo "Falta $DKROOT/$p (./dkl deployv12 \"packs=…\")"; exit 1; }
done

normalizar() {
    grep -v -E '^(Iniciado|ID de ejecución|Terminado|[0-9]{2}:[0-9]{2}:[0-9]{2}\.)' | sed '/^$/d' |
    sed -E -e 's/"(id|sys_pk)":[0-9]+/"\1":N/g' \
           -e 's/"referencia":"([A-Z]*)[0-9]+"/"referencia":"\1000000"/g' \
           -e 's/doc=[0-9]+/doc=N/g' \
           -e 's#/(mis-pedidos|compra|pedido)/[0-9]+#/\1/N#g' \
           -e 's/(_entity_id\\":\\")[0-9]+/\1N/g'
}

PWD_PRUEBA="$(head -c 18 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')x1"

# usrcli (vinculación usuario-cliente) es del paquete userext.
./dkl installv12 "db=$QN" "packs=userext" -hide-log >/dev/null 2>&1

rm -rf "web/$HOST"
mkdir -p web _config
cp -r _templates/sites/v12-content-site "web/$HOST"
cp -r "$RAIZ/sitio/." "web/$HOST/"
printf '{"qname":"%s"}\n' "$QN" > "_config/$HOST.json"

./dkl "$RAIZ/preparar.dkl" "qn=$QN" "pwd=$PWD_PRUEBA" "host=$HOST" -hide-log 2>&1 | grep -v -E '^$|^- ' || true
real="$(./dkl "$RAIZ/prueba.dkl" "qn=$QN" "pwd=$PWD_PRUEBA" -hide-log 2>&1 | normalizar)"

rm -rf "web/$HOST" "_config/$HOST.json"

if [ $REGENERAR -eq 1 ]; then printf '%s\n' "$real" > "$RAIZ/prueba.out"; echo "prueba.out regenerado"; exit 0; fi
if [ "$real" == "$(cat "$RAIZ/prueba.out" 2>/dev/null)" ]; then echo "03-pedidos-por-modelo: bien"; exit 0; fi
diff <(printf '%s\n' "$real") "$RAIZ/prueba.out" | head -30
echo "03-pedidos-por-modelo: MAL"; exit 1
