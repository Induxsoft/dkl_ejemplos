# 02. Sitio sobre una base V12: portal de clientes con usuarios externos (userext)

Un sitio independiente sobre una base V12 (plantilla `v12-content-site` + `connectv12`). Enseña:

- **Sesión V12** con el IdP de la plantilla (`_protected/idp/db_idp_v12.dk`, sin cambios): entrar con un
  usuario interno o externo (`dbr.login`), salir (`dbr.logout`).
- **Registro de un usuario externo por el modelo de `userext`** (`tuserpro`: crea `tuser` con `external=1`
  y `tuserpro`, cifra la contraseña y verifica el privilegio XU11), sin un solo INSERT del sitio.
- **Vinculación usuario↔cliente** por el modelo `usrclient` de `userext` (tabla `usrcli`, privilegio XU21).
- **Recuperar contraseña** con un enlace de un solo uso (30 minutos) y cambio por el modelo `tuserpro` (XU12).
- **Lectura con la conexión de la sesión** (CRUD-L de solo lectura: `/portal/yo/`, `/portal/clientes/`).
- **La conexión es configuración** (`_config/<host>.json`, lo escribe `connectv12`).

## Cómo opera sin sesión (registro, recuperar)

No hay INSERT a tablas de V12 ni conexión "de servicio" con `dbr.open`. Los servicios sin sesión abren
la **sesión V12 de un usuario de servicio** (`registro.web`, en un grupo que solo tiene XU11 y XU12) y
ejecutan, dentro de la misma petición, el **CRUD-L del paquete** (`userext/entry-point.dkl`) o el CRUD-L
privado del sitio (`cuenta/privado/`). Lo hace `cuenta/puente.dk`: `puente.sesion_servicio` (`dbr.login`),
`puente.crudl(programa, entidad, id, método, cuerpo)` y `puente.cerrar` (`dbr.logout`). Así los
privilegios, eventos y bitácora del paquete aplican igual que en el webshell.

## Archivos

| Archivo | Qué es |
|---|---|
| `modelo.ddm` | Tabla propia del sitio, con prefijo: `pt_recupera` (huella del token, usuario, usado) |
| `sitio/_protected/routes.map` | Las 3 reglas de la plantilla + las del sitio |
| `sitio/cuenta/puente.dk` | Sesión de servicio y puente a CRUD-L |
| `sitio/cuenta/entrar.dkl`, `salir.dkl` | `dbr.login` (con correo: busca el `userid` con la sesión de servicio) / `dbr.logout` |
| `sitio/cuenta/registro.dkl` | Alta de usuario externo por `userext/tuserpro` |
| `sitio/cuenta/recuperar.dkl`, `restablecer.dkl` | Enlace de un solo uso; cambio por `userext/tuserpro` |
| `sitio/cuenta/privado/` | CRUD-L privado (`.dk`, sin ruta): modelos `recupera` y `restablece` |
| `sitio/cuenta/userext.dkl` | `/userext/{tuserpro,usrclient}/…` = CRUD-L del paquete, **solo personal interno** |
| `sitio/portal/` | CRUD-L de lectura: `yo`, `clientes` (consultas declarativas por la sesión) |
| `prueba.dkl`, `prueba.out`, `probar.sh`, `preparar.dkl`, `cliente.dkh` | Prueba en consola |

## Despliegue (verificado en el laboratorio con Devkron 2)

Desde `DKROOT`, con los paquetes V12 desplegados (incluido `userext/`) y la conexión `empresa@v12`:

```bash
./dkl installv12 "db=empresa@v12" "packs=userext"                # si la base aún no tiene userext
./dkl createsite v12-content-site portal.ejemplo.test
cp -r <este ejemplo>/sitio/. web/portal.ejemplo.test/
./dkl connectv12 host=portal.ejemplo.test db=empresa@v12          # escribe _config/portal.ejemplo.test.json
./dkl install-model db=empresa@v12 model=<este ejemplo>/modelo.ddm  # pt_recupera
```

En el webshell: un grupo "Registro web" con los privilegios **XU11 y XU12** y un usuario de servicio en
ese grupo. Agregue sus datos a `_config/portal.ejemplo.test.json`:

```json
{"qname":"empresa@v12","registro_user":"registro.web","registro_pwd":"<contraseña>","buzon":""}
```

`buzon` es solo para laboratorio: una carpeta donde `recupera` deja el correo como `<correo>.txt`. En
producción sustituya `recupera_enviar` (en `cuenta/privado/recupera/model.dk`) por el envío SMTP; con
`buzon` vacío responde 501.

## API

| Petición | Sesión | Respuesta |
|---|---|---|
| `POST /cuenta/registro` `{"nombre","correo","telefono","pwd"}` | no | `{"nombre","correo"}`; error del modelo si se repite |
| `POST /cuenta/entrar` `{"usuario":"<userid o correo>","pwd"}` | no | `{"ids"}` + cookie `__induxsoft_token` |
| `GET /portal/yo/`, `GET /portal/clientes/` | sí | datos del usuario y sus clientes (`usrcli`, host o `*`) |
| `GET/POST /userext/tuserpro/…`, `/userext/usrclient/_new?parent=<cliente>` | interna | CRUD-L de userext (privilegios XU1x/XU21); externos: 403 |
| `POST /cuenta/recuperar` `{"correo"}` | no | siempre la misma respuesta (no revela si existe) |
| `POST /cuenta/restablecer` `{"token","pwd"}` | no | `{"ok"}`; el token sirve una vez |
| `POST /cuenta/salir` | sí | `{"ok"}`; el token deja de servir |

## Cómo probar

```bash
DKROOT=/opt/devkron2 QN=v12prueba@ejemplos ./probar.sh   # QN: COPIA de laboratorio de una base V12 con userext
```

Hace el despliegue de arriba en `DKROOT` (se niega si `web/portal.localhost` o su `_config` ya existen),
crea con `preparar.dkl` el grupo `REGWEB`, `registro.web`, `staff.web` (Administradores) y "Cliente Ejemplo"
con contraseñas aleatorias, corre `prueba.dkl` desde `DKROOT` y al final borra el sitio, la configuración y
el buzón. `cliente.dkh` es una copia de `../_comun/cliente.dkh` que además envía `HTTP_HOST` y
`REQUEST_METHOD` en mayúsculas: en consola los registros distinguen mayúsculas y `db_idp_v12.dk` lee
`HTTP_HOST`.

## Reglas y hallazgos (comprobados con la prueba)

- **La lista y la lectura de `tuserpro` de userext no piden privilegio**: con la sesión de un usuario
  externo, `GET /userext/tuserpro/` devolvía todos los usuarios externos (correo y teléfono). Por eso
  `cuenta/userext.dkl` rechaza a los externos (403). Es un defecto del paquete `userext`.
- **CRUD-L fija `@auto_crud=@true`**: `/portal/<tabla>/` listaría cualquier tabla con la sesión del usuario;
  el punto de entrada solo admite `yo` y `clientes`.
- **Con un puente, `request/post` debe ser nulo**: si es un registro (aunque esté vacío), CRUD-L lo toma
  como carga en vez de `post_string`.
- **Una sesión por usuario**: un `dbr.login` correcto cierra la sesión anterior del mismo usuario; un intento
  fallido no. Cambiar la contraseña **no** cierra las sesiones abiertas.
- Los usuarios externos entran con `dbr.login` como cualquier usuario V12; `userid` es un GUID que userext
  genera, por eso `entrar` acepta el correo.
- `module "desc"` sin `:` (lo que sigue es espacio de nombres: las funciones del modelo no se encuentran).
