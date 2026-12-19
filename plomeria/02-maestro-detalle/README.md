# 02 · Maestro-detalle con `@childs`

Un pedido con sus partidas, guardado en una sola operación y en una transacción, sin SQL a mano
fuera de la consulta que lee el detalle.

## Qué enseña

- `entity.child(tabla, campo_del_maestro, consulta)` y `@childs<"partidas*">`: el nombre del miembro
  es el nombre del arreglo en el JSON de entrada y de salida.
- `fields` del hijo distinto en el alta (sin `sys_pk` ni `sys_recver`: toda fila es nueva) y en la
  modificación (con ellos: dicen qué fila se actualiza).
- Semántica de guardado del detalle:
  - fila con `sys_pk` → se actualiza (con bloqueo optimista por su propio `sys_recver`);
  - fila sin `sys_pk` → se inserta;
  - fila existente que no viene en el arreglo → **se borra**;
  - si el miembro `partidas` no viene, el detalle **no se toca** (un arreglo vacío lo borra todo).
- La lectura devuelve el maestro con su arreglo `partidas`.
- Baja del maestro con su detalle sin SQL: se vacía el detalle con `dbr.updateDetails` (la misma
  función que usa el marco) y se llama a `entity.delete`, en una transacción propia.

## Archivos

| Archivo | Qué es |
|---|---|
| `modelo.ddm` | `pd_pedido` y `pd_partida` (con llave foránea al pedido) |
| `sitio/_protected/routes.map` | `/tienda/{_entities_type}/{_entity_id?}` |
| `sitio/tienda/entry-point.dkl` | punto de entrada CRUD-L (igual al de 01) |
| `sitio/tienda/pedido/model.dk` | el detalle, la validación de partidas y la baja |
| `prueba.dkl` / `prueba.out` | peticiones simuladas y su salida esperada |

## Cómo probar

```
DKROOT=/opt/devkron2 QN=prueba@ejemplos ../probar.sh 02-maestro-detalle
```

## Reglas clave

- **El `sys_pk` de una fila del detalle no se valida contra el maestro.** El marco actualiza la fila
  por su `sys_pk` y le pone la llave del maestro actual: si el cliente manda el `sys_pk` de una
  partida de *otro* pedido, la mueve a este. Por eso `model.dk` revisa, antes de modificar, que cada
  `sys_pk` recibido sea de una partida de este pedido (si no, 422).
- **El `sys_recver` del maestro no protege el detalle.** Si la modificación solo trae partidas (y el
  `sys_recver` del maestro), el maestro no se actualiza: su `sys_recver` ni se compara ni sube (en la
  prueba sigue en 1 tras cambiar las partidas). Cada partida se protege con su propio `sys_recver`.
- La baja del maestro no borra el detalle: hágalo usted (como aquí) o con integridad en cascada.
