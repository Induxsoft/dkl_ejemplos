# Ejemplos de Devkron (DKL)

Ejemplos del lenguaje Devkron, o simplemente DKL [DevKron Language].

| Carpeta | Contenido |
|---|---|
| [devkron-2.0](devkron-2.0/README.md) | **Batería de ejemplos para Devkron 2.0 LTS**: 91 programas cortos y comentados, organizados por tema (básicos, control, funciones y bloques `go`, colecciones, registros y JSON, errores, plantillas, archivos, web, cliente HTTP, bases de datos, concurrencia, Devkron Edge, bibliotecas y rarezas). Cada ejecutable trae su salida esperada (`.out`) y `probar.sh` los compara con la distribución instalada. |
| [plomeria](plomeria/README.md) | **Plomería declarativa**: datos con DDM (`install-model`) y el marco CRUD-L de `dkl-web` sin SQL a mano — entidad simple, maestro-detalle (`@childs`), `@read_query`, exclusiones y alias, ganchos, lista con filtros, JSON y HTML, `routes.json`, evolución del modelo. Cada ejemplo trae su prueba en consola (`prueba.out`, `probar.sh`) contra una base de pruebas. |
| [v12](v12/README.md) | **Sitios y paquetes sobre V12**: sitio con base propia y usuarios propios, sitio sobre una base V12 (usuarios externos, vinculación con cliente, recuperar contraseña), pedidos por el modelo de `ventas`, SISE y caja, y un paquete V12 mínimo hecho solo con plomería. Probados contra un V12 de laboratorio con `probar.sh`. |
| [fundamentos_devkron](fundamentos_devkron/) | Ejemplos de fundamentos (anteriores a 2.0) |
| [holamundo_turbocargado](holamundo_turbocargado/) | Ejemplo «hola mundo» extendido (anterior a 2.0) |

Para probar la batería de 2.0:

```
cd devkron-2.0
DKL=/opt/Devkron-2.0-Linux-x64/dkl ./probar.sh
```

Para probar `plomeria/` y `v12/` hace falta una base MySQL de pruebas (ver el README de cada carpeta):

```
cd plomeria && DKROOT=/opt/devkron2 QN=prueba@ejemplos ./probar.sh
cd v12 && DKROOT=/ruta/devkron-v12 QN_SITIO=prueba_sitio@ejemplos QN_V12=prueba_v12@ejemplos ./probar.sh
```

Descargas de Devkron: [Induxsoft/Devkron-2-Releases](https://github.com/Induxsoft/Devkron-2-Releases).
Documentación: https://docs.induxsoft.net/es/devkron/
