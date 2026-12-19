# 09 · Evolución de un modelo con `install-model`

Qué enseña: cómo crece el modelo de datos de una aplicación que ya está instalada, sin escribir DDL a mano.

| Archivo | Qué es |
|---|---|
| `modelo-v1.ddm` | Primera versión: `im_articulo` |
| `modelo-v2.ddm` | Cambios **compatibles**: amplía `nombre` (60 → 120), agrega `existencia` (opcional) y la tabla `im_almacen` |
| `modelo-v3.ddm` | Cambio **incompatible**: columna `required` nueva en una tabla existente |
| `prueba.sh` | Instala v1, v2 y v3 en orden y muestra las columnas después de cada paso |
| `reiniciar.dkl`, `columnas.dkl` | Solo de la prueba: reinician la base de pruebas y leen `information_schema` |

Despliegue real (desde la carpeta de Devkron):

```
./dkl install-model db=principal@miapp model=/ruta/modelo-v2.ddm
```

Reglas que muestra la prueba (`prueba.out`):

- `install-model` compara contra el **último modelo registrado** en `sys_model_log`, no contra la base, y aplica solo
  lo compatible: tablas nuevas, columnas nuevas sin `required`, ampliar tamaños.
- Una sola incompatibilidad (aquí, `unidad required` en una tabla con datos posibles) **aborta todo** con el error 99
  antes de tocar la base: tampoco se aplica la columna compatible `ubicacion` que venía en la misma versión.
  Para una columna obligatoria: agréguela opcional, llénela, y solo después márquela (o valídela en el modelo).
- Al **ampliar** `nombre` de `string(60) required` a `string(120) required`, la columna quedó **sin `NOT NULL`**
  (`varchar(120)` en `prueba.out`): revise las restricciones después de ampliar.
- Quitar columnas o tablas del `.ddm` nunca borra nada.

Probar: `DKROOT=… QN=… ../probar.sh 09-install-model`. **`reiniciar.dkl` borra las tablas `im_*` y el registro de
modelos** (`sys_model_log`, `sys_model_ddl_log`, `sys_packs`) de la base `QN`: úsela solo con una base de pruebas.
