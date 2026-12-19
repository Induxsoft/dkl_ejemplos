#!/bin/bash
# Evolución de un modelo con install-model: v1 → v2 (compatible) → v3 (incompatible, aborta).
# Lo corre ../probar.sh con DKROOT, QN y DKL; corre en esta carpeta (con connections.xml enlazado).
# ATENCIÓN: reiniciar.dkl borra tablas im_* y el registro de modelos de la base QN (solo pruebas).
set -u
"$DKL" reiniciar.dkl "qn=$QN" -hide-log
columnas() {   # muestra las columnas propias de im_* (sin las sys_*), con un programa de solo lectura
    "$DKL" columnas.dkl "qn=$QN" -hide-log
}
for v in 1 2 3; do
    echo "== install-model modelo-v$v.ddm"
    # install-model se corre desde la carpeta de Devkron (ahí están ddm.dkh e induxsoft.abstracts.ddm)
    (cd "$DKROOT" && "$DKL" install-model "db=$QN" "model=$OLDPWD/modelo-v$v.ddm" -hide-log 2>&1) |
        grep -E -i "im_|incompat|error|éxito|abort|no se" | grep -v "^--"
    columnas
done
