# Sitios y paquetes sobre V12 con plomería declarativa

Ejemplos de cómo construir **fuera** del webshell de V12 (sitios independientes, con base propia o sobre una base
V12) y **dentro** (un paquete mínimo), moviendo los datos con DDM + CRUD-L y con los modelos de los paquetes. Se
apoyan en los ejemplos básicos de [`../plomeria`](../plomeria/README.md).

| Carpeta | Enseña |
|---|---|
| [01-sitio-base-propia](01-sitio-base-propia/README.md) | `createsite blank`, DDM de una agenda, CRUD-L, IdP con usuarios propios (registro, entrar, salir) |
| [02-sitio-sobre-v12](02-sitio-sobre-v12/README.md) | `v12-content-site` + `connectv12`, IdP `db_idp_v12.dk`, entrar, registro de usuario externo por el modelo de `userext`, vinculación `usrclient`, recuperar contraseña, salir |
| [03-pedidos-por-modelo](03-pedidos-por-modelo/README.md) | Leer las ventas de *su* cliente de forma declarativa y crear/procesar un pedido por el modelo de `ventas`; el `Location` de mxcfdi |
| [04-caja-y-sise](04-caja-y-sise/README.md) | Operar sin usuario V12 propio: integración SISE y patrón cajero/caja con token de operación |
| [05-paquete-minimo](05-paquete-minimo/README.md) | Paquete V12 mínimo dentro del webshell, solo plomería, con un disparador `ext_` sobre un documento de ventas |

## Reglas que muestran

1. **La conexión es configuración** (`_config/<host>.json`, la escribe `connectv12`), nunca va en el código.
2. **El sitio trabaja con la conexión de la sesión** que deja el IdP (`session/idp/database`); sin sesión responde
   401 en lugar de caer en la conexión constante de CRUD-L.
3. **Escribir en V12 solo por los modelos de los paquetes** (`Venta.create`, el CRUD-L de `userext`…). Nunca
   `INSERT` a tablas de V12: se saltaría modelos, eventos, privilegios y bitácora. Lo propio del sitio o del paquete
   va en tablas con su prefijo.
4. **Lo que deja un evento** (el `Location` de mxcfdi tras procesar una venta) se maneja a propósito en una respuesta
   JSON; un disparador propio no pisa un `Location` ya puesto.
5. **Solo se atienden entidades con `model.dk`** (guarda en cada punto de entrada; ver `../plomeria/README.md`).
6. Las llamadas directas a `dbr` son la excepción (inicio de sesión en el IdP, preparación de pruebas, lecturas
   puntuales) y llevan un comentario que las justifica.

## Cómo probar

Requisitos: Devkron 2 con V12 instalado en su carpeta (webshell, dbext, catbas, prodserv, inventario, efectivo,
cxc, ventas, mxcfdi; `userext` para 02), los marcos `dkl-web` y `dkl-ddm`, y dos conexiones en su
`connections.xml`: una base vacía de pruebas y una base V12 **de laboratorio**.

```
DKROOT=/ruta/devkron QN_SITIO=prueba_sitio@ejemplos QN_V12=prueba_v12@ejemplos ./probar.sh
DKROOT=… QN=prueba_v12@ejemplos 03-pedidos-por-modelo/probar.sh             # uno, con su conexión
```

Cada `probar.sh` despliega lo necesario (`createsite`, `connectv12`, `install-model`, `installv12` del paquete de
ejemplo), crea usuarios de prueba con contraseñas aleatorias de esa corrida, ejecuta `prueba.dkl` con el cliente
de consola `_comun/cliente.dkh` (simula las peticiones HTTP: rutas, IdP, cookies, `Authorization`), compara con
`prueba.out` y al final borra el sitio y la configuración que dejó. Las pruebas **crean datos** en la base V12: úsela
solo de laboratorio.

Probado con Devkron 2.0.5.1 y los paquetes oficiales vigentes en diciembre de 2026, en consola (no bajo FastCGI).
