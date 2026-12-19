# 03 · `@read_query`, `@list_query` y baja lógica

Contactos con el nombre de su categoría (un catálogo), y baja lógica en lugar de borrar la fila.

## Qué enseña

- `@read_query` y `@list_query` propios con un `join` al catálogo: la lectura y la lista devuelven
  `categoria_nombre` sin código adicional. En el alta y la modificación el marco **relee con `@read`**,
  así que la respuesta también trae el nombre de la categoría.
- En las consultas, `#<@keyfield>` es sustitución textual (el marco ya filtró la llave) y
  `@_entity_id` es un parámetro enlazado.
- Las dos consultas filtran `sys_deleted`: la consulta de lectura predeterminada **no** lo hace.
- Baja lógica con `@custom_delete`: la fila queda, marcada; ni la lectura ni la lista la ven.
- Un campo calculado que manda el cliente (`categoria_nombre`) va en las listas de exclusión.
- Un catálogo (`categoria`) sin más código que la tabla.

## Archivos

| Archivo | Qué es |
|---|---|
| `modelo.ddm` | `rq_categoria` y `rq_contacto` (con llave foránea a la categoría) |
| `sitio/agenda/categoria/model.dk` | catálogo con el modelo genérico |
| `sitio/agenda/contacto/model.dk` | consultas con join, baja lógica y modificación protegida |
| `prueba.dkl` / `prueba.out` | peticiones simuladas y su salida esperada |

## Cómo probar

```
DKROOT=/opt/devkron2 QN=prueba@ejemplos ../probar.sh 03-read-query
```

## Reglas clave

- **`dbr.save` no escribe los campos de control `sys_*`**: guardar `{sys_pk, sys_deleted: 1}` no
  cambia nada (ni siquiera sube `sys_recver`). Por eso la baja lógica es un `UPDATE` con
  `dbr.execute`, la única línea de SQL de escritura del ejemplo, con el valor enlazado.
- **La modificación genérica no mira `sys_deleted`**: guardaría el cambio en un registro dado de baja
  y luego fallaría al releerlo (404, con el cambio ya hecho). El modelo lee primero con
  `@read_query` y responde 404 sin escribir.
- Si `@read` devuelve una estructura enriquecida, eso es lo que devuelven también el alta y la
  modificación.
