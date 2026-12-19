# 01. Sitio con base propia: agenda con usuarios del sitio

Un sitio independiente (fuera del webshell de V12) con **su propia base de datos**: una agenda de
contactos y citas. Enseña:

- **Plomería declarativa**: el modelo de datos es un DDM (`modelo.ddm`) y la agenda es CRUD-L
  (`routes.json` + `model.dk` con `@table_name`/`@read_query`/`@list_query`), sin SQL de escritura.
- **Sesión con usuarios propios** (`tuser`/`sys_session` de `induxsoft.sys_tables.ddm`): registro,
  entrar (`dbr.login`), salir (`dbr.logout`) y un proveedor de identidades (IdP) que convierte el token
  (cookie `__induxsoft_token` o `Authorization: Bearer`) en la **conexión de la sesión**.
- **La conexión es configuración**: `_config/<host>.json`, nunca en el código.
- **Sin sesión no hay agenda**: 401, en lugar de que CRUD-L caiga en silencio en su conexión constante.

## Archivos

| Archivo | Qué es |
|---|---|
| `modelo.ddm` | Tablas de la agenda: `ag_contacto`, `ag_cita` |
| `sitio/_protected/routes.map` | Rutas: `/cuenta/entrar`, `/cuenta/salir`, `/cuenta/registro`, `/agenda/{recurso}/{id?}` |
| `sitio/_protected/auth.dk` | El de la plantilla `blank`, con una sola línea cambiada: usa `idp/agenda_idp.dk` |
| `sitio/_protected/idp/agenda_idp.dk` | IdP: `dbidp.dk` de la plantilla, con la conexión tomada de `_config/<host>.json` |
| `sitio/agenda/entry-point.dkl` | Punto de entrada CRUD-L de la agenda: exige sesión y usa su conexión |
| `sitio/agenda/routes.json` | `contactos` → entidad `contacto`, `citas` → entidad `cita` |
| `sitio/agenda/contacto/model.dk`, `cita/model.dk` | Modelos: solo tabla, consultas y campos excluidos |
| `sitio/cuenta/entry-point.dkl` + `registro/model.dk` | Registro como entidad CRUD-L (solo alta), con el usuario de servicio |
| `sitio/cuenta/entrar.dkl`, `salir.dkl` | `dbr.login` / `dbr.logout` (las únicas llamadas directas a `dbr` del sitio) |
| `crear-usuario.dkl` | Crea el usuario de servicio al desplegar (no va en `web/`) |
| `prueba.dkl`, `prueba.out`, `probar.sh`, `preparar.dkl` | Prueba en consola |

## Despliegue (verificado en el laboratorio con Devkron 2)

Desde la carpeta de Devkron (`DKROOT`), con una conexión `agenda@sitios` a una base vacía:

```bash
./dkl createsite blank agenda.ejemplo.test                      # sitio desde la plantilla blank
cp -r <este ejemplo>/sitio/. web/agenda.ejemplo.test/            # lo que agrega el ejemplo
./dkl install-model db=agenda@sitios model=induxsoft.sys_tables.ddm   # tuser, sys_session…
./dkl install-model db=agenda@sitios model=<este ejemplo>/modelo.ddm  # ag_contacto, ag_cita
./dkl <este ejemplo>/crear-usuario.dkl qn=agenda@sitios usuario=registro pwd=<contraseña larga>
```

y `_config/agenda.ejemplo.test.json` (en `DKROOT`, fuera del repositorio):

```json
{"qname":"agenda@sitios","registro_user":"registro","registro_pwd":"<la misma contraseña>"}
```

`registro` es el único usuario con el que el sitio entra sin sesión, y solo para dar de alta usuarios.

## API

| Petición | Sesión | Respuesta |
|---|---|---|
| `POST /cuenta/registro` `{"usuario","nombre","pwd"}` | no | `{"usuario","nombre"}`; 409 si ya existe |
| `POST /cuenta/entrar` `{"usuario","pwd"}` | no | `{"ids":"<token>"}` + cookie `__induxsoft_token`; 401 si no |
| `GET/POST /agenda/contactos/`, `GET/PUT/DELETE /agenda/contactos/<id>` | sí | CRUD-L REST |
| `GET/POST /agenda/citas/` (`?desde=AAAA-MM-DD`), `/agenda/citas/<id>` | sí | CRUD-L REST |
| `POST /cuenta/salir` | sí | `{"ok":true}`; después el token ya no sirve |

## Cómo probar

```bash
DKROOT=/opt/devkron2 QN=prueba@ejemplos ./probar.sh      # QN: base VACÍA de pruebas
```

Instala los dos DDM, vacía las tablas de usuarios, sesiones y agenda, crea el usuario de servicio
con una contraseña aleatoria, deja y luego borra `_config/<host>.json` y el enlace a `connections.xml`,
corre `prueba.dkl` (con `../_comun/cliente.dkh`, que simula las peticiones y ejecuta el IdP antes de
cada una, como `auth.dk`) y compara con `prueba.out`.

## Reglas que enseña

- **La entidad la decide el sitio, no el cliente.** CRUD-L fija `@auto_crud=@true` al incluirse
  (asignarlo antes en el punto de entrada no sirve) y toma `_entities_type` de la consulta: sin quitarlo,
  `GET /agenda/otra/?_entities_type=tuser` **listaba `tuser` con sus huellas de contraseña** (comprobado).
  Por eso el punto de entrada de la agenda quita `_entities_type` antes de `routes.json` y el de cuenta
  lo fija en `registro`.
- **Operaciones apagadas**: `ref @update = @null` en el modelo (CRUD-L responde 404). `point @update to @null`
  no sirve: busca una función llamada `@null`.
- **`module "desc"` sin `:`**: lo que sigue a `:` es espacio de nombres y las funciones del modelo dejan de
  encontrarse.
- **Una sesión por usuario**: un `dbr.login` correcto cierra la sesión anterior del mismo usuario (visto en
  el ejemplo 02); un intento fallido no.
- `dbr.login` acepta las dos huellas de `tuser`: `pwd` (MD5 de UTF-16, con `dbr.setHashUnicode(@true)`) y
  `pwdmd5`. Son MD5 sin sal: es el esquema de Devkron/V12; no lo use para otra cosa.
