#!/bin/bash
# Prueba los ejemplos de plomería contra una base MySQL de laboratorio.
#
# Uso:
#   DKROOT=/opt/devkron2 QN=prueba@ejemplos ./probar.sh            # todos
#   DKROOT=… QN=… ./probar.sh 03-maestro-detalle                    # uno
#   DKROOT=… QN=… ./probar.sh --regenerar                           # reescribe los .out (revíselos con git diff)
#
# DKROOT: carpeta de Devkron 2 con el marco dkl-web (crudl/), dkl-ddm (install-model.dkl, ddm.dkh,
#         induxsoft.*.ddm) y el connections.xml donde está QN.
# QN:     conexión (nombre@grupo) a una base VACÍA de pruebas: se le instalan los modelos y se vacían
#         sus tablas en cada corrida. Nunca una base con datos reales.
#
# Por cada ejemplo NN-*/: instala modelo.ddm, deja (y luego borra) _config/<host>.json y un enlace a
# connections.xml, ejecuta prueba.dkl y compara su salida con prueba.out.
# Si la carpeta trae prueba.sh en lugar de prueba.dkl, lo corre (con DKROOT, QN y DKL) y compara igual.
# Cabeceras que lee de prueba.dkl:  // host: <host>   // tablas: t1,t2 (se vacían antes)

set -u
DKROOT=${DKROOT:?Indique DKROOT (carpeta de Devkron)}
QN=${QN:?Indique QN (conexión nombre@grupo de la base de pruebas)}
DKL="$DKROOT/dkl"
RAIZ="$(cd "$(dirname "$0")" && pwd)"
REGENERAR=0; FILTRO=""
for a in "$@"; do case "$a" in --regenerar) REGENERAR=1 ;; *) FILTRO="$a" ;; esac; done
export DEVKRON_CULTURE=invariant TZ=UTC

# Quita la bitácora del intérprete y los valores que cambian en cada corrida.
normalizar() {
    grep -v -E '^(Iniciado|ID de ejecución|Terminado|[0-9]{2}:[0-9]{2}:[0-9]{2}\.)' | sed '/^$/d' |
    sed -E -e 's/"(sys_guid|sys_timestamp|sys_dtcreated|sys_dtexported|sys_lastuser|sys_user)":"[^"]*"/"\1":"…"/g' \
           -e 's/[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z/AAAA-MM-DDTHH:MM:SSZ/g'
}
dkl_en() { local dir="$1"; shift; (cd "$dir" && "$DKL" "$@" -hide-log 2>&1); }

PWD_SERVICIO="$(head -c 18 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')"
ok=0; mal=0; fallas=()

# Tablas de sistema (tuser, sys_session…) y el usuario de servicio con el que entra CRUD-L.
(cd "$DKROOT" && "$DKL" install-model "db=$QN" model=induxsoft.sys_tables.ddm -hide-log >/dev/null 2>&1)
ln -sf "$DKROOT/connections.xml" "$RAIZ/connections.xml"
dkl_en "$RAIZ" _comun/preparar.dkl "qn=$QN" "pwd=$PWD_SERVICIO" | grep -v '^$' || true

for dir in "$RAIZ"/[0-9][0-9]-*/; do
    dir="${dir%/}"; nombre="$(basename "$dir")"
    [ -n "$FILTRO" ] && [ "$nombre" != "$FILTRO" ] && continue
    if [ ! -f "$dir/prueba.dkl" ] && [ -x "$dir/prueba.sh" ]; then
        # Ejemplo que no es de CRUD-L (09-install-model): un guion propio con DKROOT, QN y DKL.
        ln -sf "$DKROOT/connections.xml" "$dir/connections.xml"
        real="$(cd "$dir" && DKROOT="$DKROOT" QN="$QN" DKL="$DKL" ./prueba.sh 2>&1 | normalizar)"
        rm -f "$dir/connections.xml"
        if [ $REGENERAR -eq 1 ]; then printf '%s\n' "$real" > "$dir/prueba.out"; ok=$((ok+1)); continue; fi
        if [ "$real" == "$(cat "$dir/prueba.out" 2>/dev/null)" ]; then ok=$((ok+1))
        else mal=$((mal+1)); fallas+=("$nombre"); diff <(printf '%s\n' "$real") "$dir/prueba.out" | head -20; fi
        continue
    fi
    [ -f "$dir/prueba.dkl" ] || continue
    host="$(grep -m1 '^// host:' "$dir/prueba.dkl" | sed 's#^// host:##' | tr -d ' ')"
    tablas="$(grep -m1 '^// tablas:' "$dir/prueba.dkl" | sed 's#^// tablas:##' | tr -d ' ')"
    if [ -f "$dir/modelo.ddm" ]; then
        salida="$(cd "$DKROOT" && "$DKL" install-model "db=$QN" "model=$dir/modelo.ddm" -hide-log 2>&1)"
        if ! grep -q "Modelo instalado con éxito\|sin cambios\|No hay cambios" <<<"$salida"; then
            echo "$nombre: install-model falló"; echo "$salida" | tail -5
        fi
    fi
    [ -n "$tablas" ] && dkl_en "$RAIZ" _comun/preparar.dkl "qn=$QN" "tablas=$tablas" | grep -v '^$'
    mkdir -p "$dir/_config"
    printf '{"qname":"%s","user":"servicio","pwd":"%s"}\n' "$QN" "$PWD_SERVICIO" > "$dir/_config/$host.json"
    ln -sf "$DKROOT/connections.xml" "$dir/connections.xml"
    real="$(dkl_en "$dir" prueba.dkl | normalizar)"
    rm -rf "$dir/_config" "$dir/connections.xml"
    if [ $REGENERAR -eq 1 ]; then printf '%s\n' "$real" > "$dir/prueba.out"; ok=$((ok+1)); continue; fi
    if [ "$real" == "$(cat "$dir/prueba.out" 2>/dev/null)" ]; then ok=$((ok+1))
    else mal=$((mal+1)); fallas+=("$nombre"); diff <(printf '%s\n' "$real") "$dir/prueba.out" | head -20; fi
done
rm -f "$RAIZ/connections.xml"

echo "Plomería: $ok bien, $mal mal"
for x in "${fallas[@]+"${fallas[@]}"}"; do echo "  FALLA: $x"; done
[ $mal -eq 0 ]
