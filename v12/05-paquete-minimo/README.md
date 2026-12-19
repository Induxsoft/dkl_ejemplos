# 05 · Paquete V12 mínimo hecho con plomería

Un paquete del webshell (`ejemplo-minimo`, prefijo `ejm_`/`EJM`) con lo mínimo que exige el instalador de V12 y
una entidad maestro-detalle declarativa, más un manejador de eventos sobre un DET oficial (ventas).

## Archivos

```
paquete/
  pack.manifest                          id, installable, version (V.x.y), schema_ver, requires
  ejemplo-minimo/
    _install/install.dkl                 declaraciones + #include "v12.install.lib.dk" al final
    _install/ddm/ejemplo-minimo.ddm      el nombre del .ddm = nombre de la carpeta del paquete
    _install/initial_data/sitem.csv      privilegios (EJM10 listar, EJM11 crear, EJM12 editar)
    _install/app_info/*.csv              categoría, aplicación, acceso directo, DET (DETEJMT), acciones, eventos
    entry-point.dkl + routes.json        /!/ejemplo-minimo/tarea/… → entidad tarea (CRUD-L con la sesión)
    tarea/model.dk                       declarativo: @table_name, @list_query, @read_query, exclusiones, @childs (pasos)
    tarea/controller.dk                  lo único imperativo: privilegios (grant/pre) y eventos pre/pos/ext
    tarea/list.dk                        vista mínima para el webshell (Accept: text/html)
    _events/ventas/evhandler.dkl         ext_VD13 sobre DET01C (venta procesada)
preparar.dkl, prueba.dkl, version.dkl, prueba.out, probar.sh, cliente.dkh   (prueba; cliente.dkh igual al de 03)
```

## Lo que exige el instalador (verificado con `installv12` sobre una base V12 de laboratorio)

- `installv12 "db=…" "packs=ejemplo-minimo"` busca `ejemplo-minimo/_install/install.dkl` en la carpeta de
  Devkron (si el id no está en el catálogo de la fuente, lo toma como carpeta) y lo ejecuta.
- `v12.install.lib.dk` toma el nombre del paquete de la carpeta y el modelo de `_install/ddm/<carpeta>.ddm`;
  después lee `app_info/` por nombre exacto (todos opcionales) e `initial_data/sitem.csv`; con
  `@permissions_to_import = []` asigna **todos** los privilegios de `sitem.csv` al grupo de administradores.
- `sys_event_handlers.csv` se registra con `dbr.events.register` (secuencia después de los que ya había: el de
  mxcfdi corre antes que el nuestro).
- **La versión** (`sys_packs.schema_ver`) sale del manifiesto **desplegado**:
  `_deployed/<md5 de la fuente>/<paquete>.manifest`. Sin él, `sys_packs` queda con `schema_ver` vacío (visto en
  la primera instalación). `probar.sh` copia `pack.manifest` ahí con una fuente local (`from=local-ejemplos/`),
  que es lo que haría `deployv12` desde un zip.
- `pack.manifest`: en cada cambio sube `version`; `schema_ver` sube si y solo si cambia algo de `_install/`.

## Cómo probar

```text
DKROOT=/opt/devkron2 QN=v12lab@ejemplos ./probar.sh        # base V12 de LABORATORIO con ventas y mxcfdi
```

Copia el paquete a `DKROOT`, lo instala, despliega un sitio V12 de prueba (`web/v12ejm.localhost` con las rutas
`/!/{_pack}/…` de la plantilla `v12`), prepara un usuario con `EJM10`, `EJM11`, `VD10`, `VD11` y `VD13` (sin
`EJM12`), cliente, producto y emisor ficticios, corre `prueba.dkl` y borra el sitio. El paquete queda instalado.
La prueba: alta con detalle, lectura, lista, modificación negada (598 sin `EJM12`), una remisión y una factura
creadas y procesadas por el CRUD-L de ventas, y la lista final con las dos tareas que creó el manejador.

## Reglas clave

1. **Declarativo primero:** la entidad es `model.dk` con variables; CRUD-L hace alta, lectura, lista y
   modificación con detalle (`@childs`: en el alta los pasos van sin `sys_pk`; en la modificación con
   `sys_pk` y `sys_recver`).
2. **CRUD-L no revisa privilegios.** Sin `dbr.apps.action.grant/pre` la entidad queda abierta a cualquier usuario
   con sesión. `controller.dk` envuelve `entity.list/read/create/update` con el privilegio (= id de la acción) y
   el orden de V12: `pre` → `begin` → trabajo → `pos` → `commit` → `ext`.
3. **Manejador `ext_` sobre un DET oficial:** corre después del commit de ventas, en la conexión de la sesión;
   solo escribe en sus tablas (`ejm_tarea`), atrapa sus errores (`codeblock` + `exception`) y **no pisa un
   `Location` ya puesto**: en la remisión lleva al usuario a su tarea; en la factura deja el de mxcfdi (timbrar).
4. Nunca modificar tablas ni archivos de otros paquetes; todo con prefijo propio (tablas `ejm_`, privilegios y
   categoría `EJM`, DET `DETEJMT`).
5. **`module "texto"` sin `:` en medio**: lo que sigue a `:` es el espacio de nombres
   (`module "Controlador de tarea: …"` deja las funciones como `… .tarea.list` y CRUD-L no las encuentra).

## No verificado

- La vista `tarea/list.dk` dentro del webshell (la prueba usa JSON); no hay `form.dk` (el formulario del
  webshell sería el genérico de CRUD-L).
- Actualizar el paquete con `updatev12` (cambio de `schema_ver`).
