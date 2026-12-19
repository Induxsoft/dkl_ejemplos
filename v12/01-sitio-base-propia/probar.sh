#!/bin/bash
# Prueba el sitio con base propia contra una base MySQL VACÍA de laboratorio.
#
# Uso:
#   DKROOT=/opt/devkron2 QN=prueba@ejemplos ./probar.sh              # compara con prueba.out
#   DKROOT=… QN=… ./probar.sh --regenerar                             # reescribe prueba.out (revíselo con git diff)
#
# DKROOT: carpeta de Devkron 2 con dkl-web (crudl/, cookies.dkl, webauth.dkl) y dkl-ddm
#         (install-model.dkl, induxsoft.*.ddm), y el connections.xml donde está QN.
# QN:     conexión (nombre@grupo) a una base de pruebas: se le instalan los modelos y se VACÍAN
#         sus tablas de usuarios, sesiones y agenda en cada corrida. Nunca una base con datos reales.
#
# Hace los mismos pasos que el despliegue (README): install-model de induxsoft.sys_tables.ddm y de
# modelo.ddm, usuario de servicio "registro" con crear-usuario.dkl y _config/<host>.json. Las
# contraseñas se generan en cada corrida. Al final borra _config/ y el enlace a connections.xml.

set -u
DKROOT=${DKROOT:?Indique DKROOT (carpeta de Devkron)}
QN=${QN:?Indique QN (conexión nombre@grupo de la base de pruebas)}
DKL="$DKROOT/dkl"
DIR="$(cd "$(dirname "$0")" && pwd)"
REGENERAR=0; [ "${1:-}" == "--regenerar" ] && REGENERAR=1
export DEVKRON_CULTURE=invariant TZ=UTC
host="$(grep -m1 '^// host:' "$DIR/prueba.dkl" | sed 's#^// host:##' | tr -d ' ')"

normalizar() {
    grep -v -E '^(Iniciado|ID de ejecución|Terminado|[0-9]{2}:[0-9]{2}:[0-9]{2}\.)' | sed '/^$/d' |
    sed -E -e 's/"(sys_guid|sys_timestamp|sys_dtcreated|sys_dtexported|sys_lastuser|sys_user|ids)":"[^"]*"/"\1":"…"/g'
}
aleatoria() { head -c 18 /dev/urandom | base64 | tr -dc 'A-Za-z0-9'; }
dkl_aqui() { (cd "$DIR" && "$DKL" "$@" -hide-log 2>&1); }

PWD_REGISTRO="$(aleatoria)"
PWD_USUARIO="$(aleatoria)"

for m in induxsoft.sys_tables.ddm "$DIR/modelo.ddm"; do
    salida="$(cd "$DKROOT" && "$DKL" install-model "db=$QN" "model=$m" -hide-log 2>&1)"
    grep -q "Modelo instalado con éxito\|sin cambios\|No hay cambios" <<<"$salida" || { echo "install-model $m falló"; echo "$salida" | tail -5; }
done
ln -sf "$DKROOT/connections.xml" "$DIR/connections.xml"
dkl_aqui preparar.dkl "qn=$QN" "tablas=ag_cita,ag_contacto,sys_session,tuser" | grep -v '^$'
dkl_aqui crear-usuario.dkl "qn=$QN" usuario=registro "pwd=$PWD_REGISTRO" | grep -v '^$' | grep -v 'listo$'
mkdir -p "$DIR/_config"
printf '{"qname":"%s","registro_user":"registro","registro_pwd":"%s"}\n' "$QN" "$PWD_REGISTRO" > "$DIR/_config/$host.json"

real="$(dkl_aqui prueba.dkl "pwd=$PWD_USUARIO" | normalizar)"
rm -rf "$DIR/_config" "$DIR/connections.xml"

if [ $REGENERAR -eq 1 ]; then printf '%s\n' "$real" > "$DIR/prueba.out"; echo "prueba.out regenerado"; exit 0; fi
if [ "$real" == "$(cat "$DIR/prueba.out" 2>/dev/null)" ]; then echo "01-sitio-base-propia: bien"; exit 0; fi
echo "01-sitio-base-propia: MAL"; diff <(printf '%s\n' "$real") "$DIR/prueba.out" | head -40; exit 1
