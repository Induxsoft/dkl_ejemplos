# 07 · La misma entidad en JSON y en HTML

El encabezado `Accept` decide la forma de la respuesta: sin `text/html` todo es JSON (éxito y
error); con `text/html` el marco usa las vistas y el patrón PRG (POST → redirección → GET).

## Qué enseña

- **JSON**: alta 200 con la entidad releída; errores como `{"message": …}` con su estado (404 no
  encontrado, 422 de la validación del modelo, 500 de la base); `PATCH` igual que `PUT`.
- **HTML** con vistas propias en la carpeta de la entidad:
  - `GET …/nota/` → `list.dk`; `GET …/nota/_new` y `GET …/nota/1` → `form.dk`; error → `error.dk`.
  - Alta desde un formulario (`x-www-form-urlencoded`) → redirección a la lista con la nueva
    seleccionada (`?_select=N`).
  - Fracaso → la misma `form.dk`, con el estado del error, lo que el usuario capturó en `output` y
    el mensaje en `error`.
  - `POST …/nota/2` desde HTML es una **modificación** (los formularios no envían `PUT`).
  - `?_redirect=disabled` → sin redirección: `form.dk` recibe la entidad guardada.
  - Campo de control `---from_url` → destino de la redirección elegido por el formulario.
- Las vistas leen todo de `@crud_context` (`output`, `error`, `parameters`…) y la de formulario
  lleva `sys_recver` oculto.

## Archivos

| Archivo | Qué es |
|---|---|
| `modelo.ddm` | `rh_nota` |
| `sitio/agenda/nota/model.dk` | validación (422) y destino de la redirección tras el alta |
| `sitio/agenda/nota/list.dk`, `form.dk`, `error.dk` | vistas mínimas |
| `prueba.dkl` / `prueba.out` | peticiones simuladas (JSON y HTML) y su salida esperada |

## Cómo probar

```
DKROOT=/opt/devkron2 QN=prueba@ejemplos ../probar.sh 07-respuesta-json-y-html
```

El arnés de prueba muestra 302 cuando la respuesta trae `Location` sin estado explícito, como
la entrega el servidor (el marco solo pone el encabezado).

## Reglas clave

- **La redirección predeterminada tras un alta sube un nivel de más**: de `POST /agenda/nota/`
  redirige a `/agenda/?_select=N`. La de la modificación sí es correcta. Fíjela con `@url_redir`.
- `@url_redir` es una plantilla que el marco evalúa con `ftext()` después de `@context.begin`: ahí
  **no** existe `@crud_context`; lea los datos con `@("$output/sys_pk")`. Si la plantilla falla,
  la redirección queda vacía sin aviso (200 sin `Location`).
- Prioridad del destino: `Location` ya puesto → `@url_redir` → `---from_url` → la predeterminada.
  Si fija `@url_redir` siempre, `---from_url` deja de servir: aquí solo se fija cuando el formulario
  no trae `---from_url`.
- Con `Accept: text/html` las tres vistas (`form`, `list`, `error`) deben existir (en la entidad,
  en la carpeta común o en el marco), aunque la operación no las use.
