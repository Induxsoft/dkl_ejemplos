# 03 · Pedidos por el modelo de ventas (sitio sobre V12)

Un sitio fuera del webshell (plantilla `v12-content-site`) donde un usuario de V12 vinculado a un cliente:

- **lee** las ventas de *su* cliente con un `model.dk` **declarativo** (solo `@table_name`, `@list_query`,
  `@read_query` y `@childs`), con la conexión de su sesión;
- **crea** pedidos y compras **con el modelo del paquete `ventas`** (`Venta.create`), nunca con `INSERT`;
- **procesa** la compra con `Venta.process` (acción `VD13`) y maneja a propósito el `Location` que deja
  el manejador de eventos de `mxcfdi` en `ext_VD13`.

## Archivos

| Archivo | Qué es |
|---|---|
| `sitio/_protected/routes.map` | `/portal/{_entities_type}/{_entity_id?}` → `portal/entry-point.dkl` (más las rutas `/$/…` de la plantilla) |
| `sitio/portal/entry-point.dkl` | CRUD-L con la conexión de la sesión; exige sesión (401) y pone `_portal_uid`/`_portal_host` desde la sesión; incluye lo que necesita el modelo de ventas |
| `sitio/portal/mis-pedidos/model.dk` | Lectura declarativa: ventas del cliente ligado al usuario en `usrcli` (paquete `userext`), con partidas (`@childs`) |
| `sitio/portal/pedido/model.dk` | `POST /portal/pedido/` → pedido (documento 2) con `Venta.create` |
| `sitio/portal/compra/model.dk` | `POST /portal/compra/` → factura (documento 4); `PUT /portal/compra/<id>?_view=procesar` → `Venta.process` |
| `sitio/portal/_lib/portal.dk` | Lo que decide el sitio: cliente (de `usrcli`), precio (`Venta.obtenerPrecioProducto`), serie (`Venta.obtenerSeries`), almacén; validación y `Location` |
| `preparar.dkl` | Solo para la prueba: usuarios, grupo, clientes, producto y emisor **ficticios** en la base de laboratorio |
| `prueba.dkl`, `prueba.out`, `probar.sh` | Prueba en consola y salida esperada |
| `cliente.dkh` | Arnés de `../_comun/cliente.dkh` con tres cambios (ver «Arnés») |

## Despliegue en un servidor

```text
./dkl deployv12 "packs=userext"                         # si no está: usrcli vincula usuario ↔ cliente
./dkl installv12 "db=<conexión>@<grupo>" "packs=userext"
./dkl createsite v12-content-site "<host>"
./dkl connectv12 "db=<conexión>@<grupo>" "host=<host>"   # escribe _config/<host>.json; nunca fijo en código
# copie sitio/ sobre web/<host>/ (routes.map y la carpeta portal/)
```

En `_config/<host>.json` se pueden agregar `"almacen"` y `"cconsumo"` (por omisión 1). Los usuarios del portal
son usuarios de V12 (o de `userext`) en un grupo con **solo** `VD10`, `VD11` y `VD13`, y cada uno se liga a su
cliente en `usrcli` con el host del sitio (o `*`). La sesión llega por `?ids=`, la cookie `__induxsoft_token` o
`Authorization: Bearer <token>`, y la abre el IdP de la plantilla (`dbr.reconnect`).

## Cómo probar

```text
DKROOT=/opt/devkron2 QN=v12lab@ejemplos ./probar.sh        # base V12 de LABORATORIO, nunca una real
```

`probar.sh` instala `userext` si falta, copia la plantilla y `sitio/` en `web/pedidos.localhost`, deja
`_config/pedidos.localhost.json`, corre `preparar.dkl` (contraseña aleatoria) y `prueba.dkl` desde `DKROOT`,
borra el sitio y el `_config`, normaliza id y folios y compara con `prueba.out`. Corre dos veces seguidas igual:
`preparar.dkl` borra las ventas de los dos clientes de prueba antes de empezar.

## Reglas que enseña

1. **Escribir en V12 solo por el modelo del paquete.** `Venta.create`/`Venta.process` traen folios, cálculo de
   impuestos, privilegios (`VD11`, `VD13`), bitácora (`sys_action_log`) y los eventos de otros paquetes. Un
   `INSERT` a `venta`/`dventa` (como hacen `ecommerce` y el POS) se salta todo eso.
2. **Lo que el cliente no decide lo pone el servidor:** cliente, precio, serie y almacén. La prueba manda
   `icliente` y `precio` falsos y el pedido sale para su cliente con el precio de lista.
3. **Leer de forma declarativa** con la conexión de la sesión, filtrando por el usuario. Los parámetros que
   identifican al usuario los escribe el punto de entrada desde la sesión (sobrescriben lo que mande el cliente).
   El usuario 2 no ve ni procesa lo del usuario 1 (404).
4. **Validar como el paquete:** `Venta.process` no revisa si el documento ya está procesado; esa validación está
   en `Venta.validateAccess`, que el webshell corre al abrir el formulario. El sitio la llama antes de procesar.
5. **El `Location` de los eventos:** tras procesar una factura, ventas dispara `ext_VD13` sobre `DET01C` y el
   manejador de `mxcfdi` (`mxcfdi/_events/ventas/evhandler.dkl`, solo si hay un emisor predeterminado) escribe
   `response/headers/location` = `/!/mxcfdi/emision/ventas/factura/?doc=<id>` (pantalla de timbrado del
   webshell). En una respuesta JSON eso no le sirve al sitio: aquí se quita del encabezado y se devuelve como
   dato `siguiente`; con `?_location=conservar` se deja (la prueba muestra los dos casos).
6. Llamadas directas a `dbr` solo donde no hay modelo y con comentario: el cliente de `usrcli`, el producto por
   código y la comprobación de dueño.

## Arnés (`cliente.dkh`)

Copia de `../_comun/cliente.dkh` con tres cambios necesarios para sitios V12 (conviene llevarlos a `_comun`):
envía también `HTTP_HOST` (el IdP de V12 lo lee con mayúsculas), resuelve destinos `$paquete/…` con
sustitución de `{param}` como `_protected/routing.dk`, y ejecuta el programa con `runscript` para que cada
petición tenga sus propias globales (el contexto de acción `@@_action_context` de V12 no debe pasar de una
petición a otra). Además la variable de cookies de la petición se llama `@cookies_peticion`: `cookies.dkl`
(lo incluye el IdP) usa y reinicia `@cookies` para las cookies de la respuesta.
