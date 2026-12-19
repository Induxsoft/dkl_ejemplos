# 06 · Lista con filtros, orden y límite

La lista de tareas acepta filtros opcionales por la URL (`estado`, `texto`, `prioridad_min`), un
orden (`orden`) y un máximo de filas (`max`), sin interpolar nunca un valor del cliente.

## Qué enseña

- El modelo genérico no compone cláusulas: un `@list` propio (`listar_tareas`) arma
  `@list_query` y luego llama a `entity.list`.
- La consulta base tiene huecos textuales (`#<@condiciones>`, `#<@orden>`, `#<@max_filas>`) que se
  llenan solo con **texto fijo del modelo**; `ftext()` los evalúa.
- Los valores del cliente viajan como **parámetros enlazados** (`@estado`, `@texto`,
  `@prioridad_min`): el marco enlaza los parámetros de la URL por su nombre.
- Un filtro se agrega solo si su parámetro viene; así la consulta nunca usa un parámetro ausente.
- El orden se elige de una **lista blanca** (`@ordenes`): lo que no está en ella responde 400.
- El límite es un número calculado y acotado en el modelo.

## Archivos

| Archivo | Qué es |
|---|---|
| `modelo.ddm` | `lf_tarea` |
| `sitio/agenda/tarea/model.dk` | composición de la consulta |
| `prueba.dkl` / `prueba.out` | peticiones simuladas y su salida esperada |

## Cómo probar

```
DKROOT=/opt/devkron2 QN=prueba@ejemplos ../probar.sh 06-lista-con-filtros
```

## Reglas clave

- En SQL, `#<…>` es sustitución textual y `@nombre` es parámetro enlazado. **Un valor del cliente
  nunca va en un `#<…>`**: ni filtros, ni nombres de columna, ni el orden.
- Un número que se pone como texto (el `limit`) se convierte con `parse.num` y se acota antes.
- No use como nombres de parámetro los reservados del marco (`_limit`, `_fields`, `_order`,
  `_start`, `_method`).
- Un objeto en una global va con `ref`: `ref @ordenes = from.json(…)` (sin `ref`, `field.exist`
  falla con «El tipo del objeto no es válido»).
