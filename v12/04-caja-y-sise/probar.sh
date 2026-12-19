#!/bin/bash
# Prueba la integración SISE de ejemplo contra una base V12 de LABORATORIO (con dbext).
#
# Uso:
#   DKROOT=/opt/devkron2 QN=v12lab@ejemplos ./probar.sh              # compara con prueba.out
#   DKROOT=… QN=… ./probar.sh --regenerar                             # reescribe prueba.out (revíselo con git diff)
#
# Instala la tabla propia ejc_caja (modelo.ddm) con install-model. Despliega un sitio V12 en web/<host> (plantilla v12-content-site con las rutas /!/… de la plantilla v12) y
# copia sitio/ encima, deja _config/<host>.json, prepara un usuario con XB160/XB161 y un producto ficticios,
# corre prueba.dkl desde DKROOT, borra el sitio y el _config, normaliza el token y compara con prueba.out.

set -u
DKROOT=${DKROOT:?Indique DKROOT (carpeta de Devkron con V12)}
QN=${QN:?Indique QN (conexión nombre@grupo de la base V12 de pruebas)}
HOST=v12caja.localhost
RAIZ="$(cd "$(dirname "$0")" && pwd)"
REGENERAR=0; [ "${1:-}" == "--regenerar" ] && REGENERAR=1
export DEVKRON_CULTURE=invariant TZ=UTC
cd "$DKROOT" || exit 1
for p in sise dbext _templates/sites/v12-content-site _templates/sites/v12; do
    [ -d "$p" ] || { echo "Falta $DKROOT/$p"; exit 1; }
done

normalizar() {
    grep -v -E '^(Iniciado|ID de ejecución|Terminado|[0-9]{2}:[0-9]{2}:[0-9]{2}\.)' | sed '/^$/d' |
    sed -E -e 's/[0-9a-f]{64}/TOKEN/g' \
           -e 's/"id":[0-9]+/"id":N/g' -e 's/"referencia":"([A-Z]*)[0-9]+"/"referencia":"\1000000"/g'
}
aleatorio() { head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9'; }

PWD_PRUEBA="$(aleatorio)x1"
PWD_CAJA="$(aleatorio)x2"          # clave del usuario V12 «caja»: solo en _config/<host>.json, nunca en el código
TOKEN1="$(aleatorio)"              # token de operación de CAJA-01 (activa)
TOKEN2="$(aleatorio)"              # token de CAJA-02 (revocada)

# Tabla propia del sitio (ejc_caja) en la base V12.
salida="$(./dkl install-model "db=$QN" "model=$RAIZ/modelo.ddm" -hide-log 2>&1)"
grep -q "Modelo instalado con éxito\|sin cambios\|No hay cambios" <<<"$salida" || { echo "install-model falló"; echo "$salida" | tail -5; exit 1; }
rm -rf "web/$HOST"
mkdir -p web _config
cp -r _templates/sites/v12-content-site "web/$HOST"
cp _templates/sites/v12/_protected/routes.map "web/$HOST/_protected/routes.map"
cp -r "$RAIZ/sitio/." "web/$HOST/"
# routes.map = rutas de la plantilla v12 (/!/… para SISE) + las del sitio (/caja/…).
cat _templates/sites/v12/_protected/routes.map "$RAIZ/sitio/_protected/routes.map" > "web/$HOST/_protected/routes.map"
printf '{"qname":"%s","caja_usuario":"ej.caja","caja_pwd":"%s","cliente":1,"almacen":1,"cconsumo":1}\n' "$QN" "$PWD_CAJA" > "_config/$HOST.json"

./dkl "$RAIZ/preparar.dkl" "qn=$QN" "pwd=$PWD_PRUEBA" "pwd_caja=$PWD_CAJA" "token1=$TOKEN1" "token2=$TOKEN2" -hide-log 2>&1 | grep -v -E '^$|^- ' || true
real="$(./dkl "$RAIZ/prueba.dkl" "qn=$QN" "pwd=$PWD_PRUEBA" "token1=$TOKEN1" "token2=$TOKEN2" -hide-log 2>&1 | normalizar)"
rm -rf "web/$HOST" "_config/$HOST.json"

if [ $REGENERAR -eq 1 ]; then printf '%s\n' "$real" > "$RAIZ/prueba.out"; echo "prueba.out regenerado"; exit 0; fi
if [ "$real" == "$(cat "$RAIZ/prueba.out" 2>/dev/null)" ]; then echo "04-caja-y-sise: bien"; exit 0; fi
diff <(printf '%s\n' "$real") "$RAIZ/prueba.out" | head -30
echo "04-caja-y-sise: MAL"; exit 1
