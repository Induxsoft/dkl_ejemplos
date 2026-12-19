# 05 · Ganchos antes y después alrededor del modelo genérico

El marco CRUD-L no tiene eventos propios: un «gancho» es una función del modelo que hace algo antes
y después de llamar a `entity.create` / `entity.update`, y se publica con `point`.

## Qué enseña

- Gancho **antes** (`antes_de_guardar`): valida y normaliza la carga útil. `rise_error(422, …)`
  responde 422 con `{"message": …}` y no se guarda nada.
- Gancho **después** (`despues_de_guardar`): escribe una bitácora con `dbr.save`, **dentro de la misma
  transacción** que el gasto. Para eso se apaga la transacción del modelo genérico
  (`@use_transaction = @false`) y la abre y confirma la función del modelo; si algo falla (por
  ejemplo, un `sys_recver` viejo), se deshace todo y la bitácora tampoco se escribe.
- Operaciones prohibidas: `ref @delete = @null` (y en la bitácora también `@create` y `@update`):
  el marco responde 404 «Operación no admitida».

## Archivos

| Archivo | Qué es |
|---|---|
| `modelo.ddm` | `ga_gasto` y `ga_bitacora` |
| `sitio/caja/gasto/model.dk` | ganchos, transacción propia y baja prohibida |
| `sitio/caja/bitacora/model.dk` | entidad de solo lectura |
| `prueba.dkl` / `prueba.out` | peticiones simuladas y su salida esperada |

## Cómo probar

```
DKROOT=/opt/devkron2 QN=prueba@ejemplos ../probar.sh 05-ganchos
```

## Reglas clave

- **Para quitar una operación use `ref @delete = @null`.** `point @delete to @null` falla en
  Devkron 2.0.5 («No existe una función '@null' declarada»).
- Lance los errores de validación **fuera** del bloque `exception` que hace el `rollback`: cada vez
  que un error se vuelve a lanzar con `rise_error(last_error_code(), last_error())`, el mensaje
  acumula otro prefijo (`{500} {500} …`). Aquí la validación va en `crear_gasto` y la transacción
  en `guardar`.
- Un error con código ≥ 400 sale como estado HTTP; los demás, como 500.

## Y en V12

V12 no usa funciones del modelo como ganchos: cada operación es una **acción** con eventos que
cualquier paquete puede atender. `dbr.apps.action.pre(id)` verifica el privilegio y dispara
`pre_<acción>`; `dbr.apps.action.pos(salida)` dispara `pos_<acción>` y registra la acción;
`dbr.apps.action.ext(salida)` dispara `ext_<acción>`. El orden es
`pre` → `begin` → trabajo → `pos` → `commit` → `ext`: `pre_` y `pos_` corren **dentro** de la
transacción (pueden abortarla) y `ext_` **después** del `commit` (para lo que otros paquetes hacen
cuando la operación ya quedó firme).

Los atienden scripts registrados en la tabla `sys_event_handlers` por elemento (`sender_id`) con
`dbr.events.register(db, sender_id, script)`; `dbr.events.fire` ejecuta, en orden de `sequence`,
**todos** los scripts del elemento con `runscript` y les pasa `@event_context` (`event`,
`database`, `eventdata`): cada script mira `event` para decidir si le toca.

El ejemplo ejecutable de V12 está en [`../../v12/`](../../v12/).
