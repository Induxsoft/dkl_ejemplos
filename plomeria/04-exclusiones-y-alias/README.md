# 04 · Listas de campos, alias, campos de control y `sys_recver`

Qué campos de la carga útil llegan a la tabla en el alta y en la modificación.

## Qué enseña

- `@create_fields` como **lista blanca** del alta: `costo` y `sys_pk` enviados por el cliente se
  ignoran.
- `@create_alias_fields`: pares `nombre_en_la_carga:columna` separados por comas. El cliente manda
  `codigo` y se guarda en `clave`.
- `@update_exclude_fields` como **lista negra** de la modificación: `clave` y `costo` no cambian
  aunque se manden.
- Campos de control `---`: `---precio_con_iva` no es una columna; el marco lo saca de la carga útil y
  lo pone en los parámetros (`@@(params, "$---precio_con_iva")`), y el modelo lo usa para convertir
  el precio antes de guardar.
- `sys_recver` (bloqueo optimista): con uno viejo, la modificación falla.

## Archivos

| Archivo | Qué es |
|---|---|
| `modelo.ddm` | `ex_producto` |
| `sitio/tienda/producto/model.dk` | listas de campos, alias y el campo de control |
| `prueba.dkl` / `prueba.out` | peticiones simuladas y su salida esperada |

## Cómo probar

```
DKROOT=/opt/devkron2 QN=prueba@ejemplos ../probar.sh 04-exclusiones-y-alias
```

## Reglas clave

- **Un campo de la lista blanca que no viene en la carga útil se copia como `null`.** En el alta casi
  no importa, pero una lista blanca en la modificación (`@update_fields = "nombre,precio,…"`)
  borraría los campos que el cliente no mandó. En la modificación use `"*"` con
  `@update_exclude_fields`.
- Por lo mismo, no ponga en `@create_fields` el nombre de destino de un alias (`clave`): se copiaría
  después como `null` y taparía el valor del alias.
- Un campo que no es columna y no empieza con `---` llega a la base y la operación falla
  (`Unknown column`, 500).
- **`sys_recver` ausente cuenta como 0**: la modificación solo pasa si el registro sigue en su
  primera versión. Mándelo siempre, con el valor que leyó.
- Los errores de base de datos (concurrencia, columnas, restricciones) salen como 500.
