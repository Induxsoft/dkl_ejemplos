# Plomería: datos con DDM y CRUD-L declarativo

Ejemplos de cómo se arma la «plomería» de una aplicación Devkron: el modelo de datos en DDM
(`modelo.ddm`, instalado con `install-model`) y las entidades con el marco CRUD-L de `dkl-web`
(`model.dk`, vistas, rutas), **sin SQL a mano** salvo donde el marco lo pide (`@read_query`,
`@list_query`, la consulta de un detalle). Una llamada directa a `dbr.*` es la excepción y lleva un
comentario que la justifica.

| Carpeta | Enseña |
|---|---|
| [01-entidad-simple](01-entidad-simple/) | CRUD-L de una tabla con el modelo genérico |
| [02-maestro-detalle](02-maestro-detalle/README.md) | `@childs` / `entity.child`: pedido y partidas |
| [03-read-query](03-read-query/README.md) | `@read_query` y `@list_query` con join, baja lógica |
| [04-exclusiones-y-alias](04-exclusiones-y-alias/README.md) | listas de campos, alias, campos `---`, `sys_recver` |
| [05-ganchos](05-ganchos/README.md) | validación antes, bitácora después, operaciones prohibidas; eventos de V12 |
| [06-lista-con-filtros](06-lista-con-filtros/README.md) | filtros enlazados, `ftext()`, orden por lista blanca |
| [07-respuesta-json-y-html](07-respuesta-json-y-html/README.md) | JSON y HTML (vistas, PRG, `_redirect=disabled`) |
| [08-routes-json](08-routes-json/README.md) | `routes.json` y `crudl.routes.*` |
| [09-install-model](09-install-model/README.md) | Evolución del modelo con `install-model`: compatible, incompatible (aborta) y el `NOT NULL` que se pierde al ampliar |

## Requisitos

- Devkron 2 con los marcos `dkl-web` (carpeta `crudl/`) y `dkl-ddm` (`install-model.dkl`, `ddm.dkh`,
  `induxsoft.*.ddm`) en la carpeta de Devkron.
- Una conexión MySQL en el `connections.xml` de esa carpeta, a una **base vacía de pruebas**: la
  prueba le instala los modelos y vacía sus tablas en cada corrida.

## Cómo probar

```
DKROOT=/opt/devkron2 QN=prueba@ejemplos ./probar.sh                     # todos
DKROOT=/opt/devkron2 QN=prueba@ejemplos ./probar.sh 02-maestro-detalle  # uno
DKROOT=… QN=… ./probar.sh --regenerar                                    # reescribe los .out
```

`probar.sh` instala `modelo.ddm`, crea un usuario de servicio, deja la conexión del sitio en
`_config/<host>.json` (y la borra al terminar) y ejecuta `prueba.dkl`, que simula las peticiones
HTTP en consola con `_comun/cliente.dkh` (resuelve `routes.map`, arma `@http_context`; el cuerpo
puede ser JSON o un formulario `form:a=1&b=2`). La salida se compara con `prueba.out`.

El arnés ejecuta todas las peticiones de una prueba en el mismo proceso: las variables globales
(`@…`) que un modelo no vuelve a fijar pasan de una petición a la siguiente, cosa que en el
servidor no ocurre. Los modelos de estos ejemplos fijan las suyas en cada petición.

## Seguridad en el punto de entrada

Todos los puntos de entrada atienden **solo entidades con `model.dk` propio**. Sin esa guarda, el
marco atiende como entidad cualquier tabla de la conexión (por ejemplo `/agenda/tuser/`), y
`@auto_crud = @false` no lo impide porque `controller.dkl` lo vuelve a poner en `@true`.
