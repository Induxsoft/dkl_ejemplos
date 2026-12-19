# 04 · Operar sin usuario V12: SISE y patrón cajero/caja

## Parte 1 · Integración SISE (con prueba)

SISE es el punto de entrada `sise/entry-point.dkl` de la raíz de V12 para que un sistema externo llame un
programa **sin sesión de V12**, con el token de una integración registrada en `sys_rest_integration`
(paquete `dbext`).

Cómo funciona (leído en `sise/entry-point.dkl` y `sise/lib.dk`, y verificado con la prueba):

1. Ruta del sitio V12: `/!/sise/<id>/` → `$sise/entry-point.dkl` con `_program = <id>`.
2. `GetDb()`: usa la conexión de la sesión si la hay; si no, abre `dbr.open(<qname del sitio>)`, es decir, la
   **conexión de servicio** de `connections.xml` (no un usuario de V12: sin privilegios de V12 ni `sys_user`).
3. Busca la integración por `id`; exige `token` no vacío y lo compara **completo** con el encabezado
   `Authorization` (sin `Bearer `). En GET, si no hay encabezado, acepta `?authorization=<token>` (queda en
   bitácoras de nginx: evítelo).
4. Ejecuta `source` (ruta relativa a la carpeta de Devkron) con `runscript(source, "http_context", …)`.

| Archivo | Qué es |
|---|---|
| `sitio/_protected/sise/existencia.dkl` | El programa de la integración: consulta un producto por código y responde JSON |
| `prueba.dkl` | Alta de la integración **por el CRUD-L de dbext** (`/!/dbext/integration/`, privilegio `XB161`) con un usuario de V12, y llamadas sin sesión: token bueno, sin token, token equivocado, con `Bearer`, en la URL |
| `preparar.dkl` | Solo prueba: usuario y grupo con `XB160`/`XB161`, producto ficticio, usuario «caja» y dos cajas (activa y revocada); borra la integración y las ventas de caja anteriores |
| `probar.sh`, `prueba.out` | Como en 03; el arnés es `../_comun/cliente.dkh` (`@auth_crudo` manda un `Authorization` sin `Bearer`) |

Despliegue: copie `sitio/_protected/sise/` a `web/<host>/_protected/sise/` y dé de alta la integración en el
webshell («Integración, puntos finales», `/!/dbext/integration/`) con un token aleatorio largo; `source` =
`web/<host>/_protected/sise/existencia.dkl`.

Probar: `DKROOT=/opt/devkron2 QN=v12lab@ejemplos ./probar.sh` (base V12 de laboratorio con `dbext`).

Hallazgos de SISE (verificados):

- Un token equivocado o con `Bearer ` da **excepción → HTTP 500** («El token de autorización indicado no es
  válido»), no 401/403.
- `disabled` no se revisa: la consulta de `sise/entry-point.dkl` no trae esa columna (`parse.bool(@@(integration,"disabled"))` siempre es falso).
- El programa de la integración corre con la conexión de servicio: si escribe en V12, debe hacerlo por los
  modelos de los paquetes y registrar quién fue (como `mxcfdi/sise/retail.facturar.dkl`, que deja en
  `sys_action_log` el usuario `sise:<id>`).
- **Cuidado al mandar JSON con un campo `token` o `ids` a un sitio V12:** `auth.token()` (`webauth.dkl`) busca
  el token de sesión en `?ids`/`?token`, la cookie `__induxsoft_token`, el formulario, los campos `ids`/`token`
  del cuerpo JSON y al final `Authorization: Bearer`. El alta de la integración lleva `"token"` en el cuerpo:
  con Bearer, el IdP tomó ese valor como sesión y la petición quedó sin sesión. La prueba manda la sesión en la
  cookie.

## Parte 2 · Patrón cajero/caja (con prueba)

La caja (kiosco, punto de venta) **no tiene usuario de V12 propio**. Manda `Authorization: Bearer <token de
operación>` y el sitio opera con la sesión V12 de un **usuario de servicio «caja»** con privilegios acotados.

| Archivo | Qué es |
|---|---|
| `modelo.ddm` | Tabla propia del sitio `ejc_caja` (código, descripción, `token_hash` = sha256 del token, `activo`), instalada con `install-model` |
| `sitio/_protected/routes.map` | `/caja/{_entities_type}/{_entity_id?}` → `caja/entry-point.dkl` (se suma a las rutas de la plantilla `v12`) |
| `sitio/caja/entry-point.dkl` | Valida el token contra `ejc_caja`, abre la sesión del usuario «caja» con `dbr.login`, la deja en `session/user` y `session/idp` y corre CRUD-L; al final `dbr.logout` |
| `sitio/caja/venta/model.dk` | `POST /caja/venta/` → `Venta.create` (ticket, documento 6); `@read` = `Venta.read`; lo demás, no admitido |
| `sitio/caja/_lib/caja.dk` | Arma la venta como en 03: cliente, precio, serie y almacén los pone el servidor; la caja va en `notas` |

Configuración (`_config/<host>.json`, junto al `qname` que escribe `connectv12`): `caja_usuario`, `caja_pwd`
(clave del usuario «caja»; nunca en el código ni en el repo) y opcionales `cliente`, `almacen`, `cconsumo`.
El usuario «caja» va en un grupo con **solo** `VD10` y `VD11`. Las cajas y sus tokens los da de alta el sitio
(en la prueba, `preparar.dkl`): se guarda solo el sha256 del token; revocar = `activo = 0`.

La prueba: token válido → 200 y la venta queda con `sys_user = ej.caja` y `VD11` en `sys_action_log` a nombre
de `ej.caja`; sin token, token malo y token de una caja revocada → 401; una operación que el sitio no publica
(DELETE) → 404. Los tokens y las dos claves son aleatorios en cada corrida (`probar.sh`).

Riesgos y reglas:

1. El token es un secreto al portador: solo por TLS, uno por caja, con revocación (y vencimiento si se
   agrega); se guarda solo su hash.
2. Todo queda a nombre del usuario «caja», no de la persona que cobra: si importa quién fue, guárdelo en una
   tabla propia (o en `notas`, como aquí la caja).
3. La clave del usuario «caja» vive en el servidor (`_config`, 640); con ella se tienen sus privilegios: que
   sean los mínimos (aquí `VD10`, `VD11`; procesar o cancelar exigirían `VD13`/`VD14`).
4. Cada petición abre y cierra una sesión de V12 (`sys_session`): para mucho tráfico convendría reutilizarla
   (token de caja ↔ sesión) con su propio vencimiento.
5. La caja no elige cliente, precio, serie ni usuario: lo decide el servidor. Se escribe solo por el modelo de
   ventas (nunca `INSERT`, el antipatrón del POS).
6. Limite intentos con tokens inválidos (no implementado en el ejemplo).
