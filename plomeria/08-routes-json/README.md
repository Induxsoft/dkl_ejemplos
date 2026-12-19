# 08 · Enmascarar la entidad: `routes.json` y `crudl.routes.*`

Las URL dicen módulo y proceso (`/inventario/movimientos/entrada/…`), no el nombre de la entidad.
El punto de entrada traduce la ruta a la entidad CRUD-L.

## Qué enseña

- `routes.map` captura **parámetros con nombre** (`{modulo}`, `{proceso}`, `{_entity_id?}`); el
  patrón de CRUD-L (`/modulo/proceso`) nombra esos parámetros, no posiciones de la URL.
- `routes.json` en `<@path_root>/<@base_path>/`, cargado con `crudl.loadRoutesJSON()`: cada ruta
  (`movimientos/entrada`) apunta a una entidad (`entrada`).
- Lo mismo en código: `crudl.routes.pattern("/modulo/proceso")` y
  `crudl.routes.entity("movimientos/entrada", "entrada")` (segundo punto de entrada, bajo `/almacen/`).
- Dos entidades (`entrada`, `salida`) sobre una misma tabla, con un modelo común incluido en tiempo
  de ejecución (`include path.concat(@crud_path, "_comun/movimiento.dk")`) que fija el tipo y lo usa
  en sus consultas como parámetro enlazado (`@_tipo`). Una salida no se puede leer como entrada.
- Movimientos inmutables: `ref @update = @null` y `ref @delete = @null` (404).

## Archivos

| Archivo | Qué es |
|---|---|
| `modelo.ddm` | `iv_movimiento` |
| `sitio/_protected/routes.map` | `/inventario/…` y `/almacen/…` |
| `sitio/inventario/routes.json` | rutas → entidades |
| `sitio/inventario/entry-point.dkl` | punto de entrada con `routes.json` |
| `sitio/inventario/entry-point-codigo.dkl` | punto de entrada con `crudl.routes.*` |
| `sitio/inventario/_comun/movimiento.dk` | modelo común |
| `sitio/inventario/entrada/model.dk`, `salida/model.dk` | fijan el tipo e incluyen el común |
| `prueba.dkl` / `prueba.out` | peticiones simuladas y su salida esperada |

## Cómo probar

```
DKROOT=/opt/devkron2 QN=prueba@ejemplos ../probar.sh 08-routes-json
```

## Reglas clave

- **Un solo patrón por punto de entrada**: si se declaran dos, las partes de ambos se concatenan en
  una sola ruta y ninguna coincide.
- Cuando la ruta no coincide, el marco no pone `_entities_type`, pero **el cliente sí puede
  mandarlo en la URL** (`?_entities_type=tuser`). Por eso el punto de entrada (aquí y en todos los
  ejemplos) solo atiende entidades con `model.dk` propio: el marco, si no, atiende como entidad
  cualquier tabla de la conexión, y `@auto_crud = @false` no lo evita porque `controller.dkl` lo
  vuelve a poner en `@true`.
- Un archivo que se incluye con `include` empieza con `#include "dkli.dkh"` y `#!`.
