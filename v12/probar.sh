#!/bin/bash
# Prueba los ejemplos de v12/ (cada carpeta trae su probar.sh, que compara con su prueba.out).
#
# Uso:
#   DKROOT=/ruta/devkron-v12 QN_SITIO=prueba_sitio@ejemplos QN_V12=prueba_v12@ejemplos ./probar.sh
#   … ./probar.sh 03-pedidos-por-modelo        # uno
#
# DKROOT:   carpeta de Devkron 2 con V12 instalado (webshell, dbext, ventas, mxcfdi…, más dkl-web y
#           dkl-ddm); 02 necesita además el paquete userext en esa carpeta.
# QN_SITIO: conexión a una base MySQL VACÍA de pruebas (01, sitio con base propia).
# QN_V12:   conexión a una base V12 DE LABORATORIO (02 a 05): las pruebas crean usuarios, clientes,
#           ventas e instalan el paquete de ejemplo. Nunca una base con datos reales.
set -u
: "${DKROOT:?Indique DKROOT}" "${QN_SITIO:?Indique QN_SITIO}" "${QN_V12:?Indique QN_V12}"
RAIZ="$(cd "$(dirname "$0")" && pwd)"
FILTRO="${1:-}"
ok=0; mal=0; fallas=()
for dir in "$RAIZ"/[0-9][0-9]-*/; do
    n="$(basename "$dir")"
    [ -n "$FILTRO" ] && [ "$n" != "$FILTRO" ] && continue
    qn="$QN_V12"; [ "$n" == "01-sitio-base-propia" ] && qn="$QN_SITIO"
    if (cd "$dir" && DKROOT="$DKROOT" QN="$qn" ./probar.sh); then ok=$((ok+1)); else mal=$((mal+1)); fallas+=("$n"); fi
done
echo "v12: $ok bien, $mal mal"
for x in "${fallas[@]+"${fallas[@]}"}"; do echo "  FALLA: $x"; done
[ $mal -eq 0 ]
