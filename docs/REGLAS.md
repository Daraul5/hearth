# Reglas de Hearth

Estas reglas mantienen todo el código coherente. **DEBE** significa obligatorio y **NUNCA**, prohibido.

`make check` hace cumplir las que una herramienta puede comprobar:
- StyLua y luacheck;
- sintaxis LuaJIT;
- `spec/requires_spec.lua`;
- `spec/i18n_spec.lua`;
- `spec/independence_spec.lua`.

Las reglas se citan por su código (A1, C5…). El código no cambia aunque se añadan reglas nuevas.

## A. Estructura

**A1.** Todo `require` propio empieza por `"hearth/…"`. KOReader añade la carpeta de cada plugin a un `package.path` común (`koreader/frontend/pluginloader.lua:283-286`), así que un `require("grid")` a secas podría cargar el archivo de otro plugin.

**A2.** Cada archivo es un módulo con una sola responsabilidad:
- a partir de 400 líneas hay aviso, y el **máximo son 600**;
- cada función tiene **como mucho 60 líneas**.

**A3.** Las dependencias solo van hacia abajo: `main → ui → widgets → ui/components → theme`. `core/grid`, `core/schema` y la lógica pura de `data/` **NUNCA** cargan módulos de UI, para que busted pueda probarlos sin KOReader.

**A4.** **NUNCA** se usan variables globales: `luacheck` falla si aparece una. `G_reader_settings` solo se toca en `core/store.lua`, y `.luacheckrc` solo la permite ahí.

**A5.** Orden de los `require`:
1. los de KOReader, en orden alfabético por el nombre de la variable;
2. los de `hearth/`, también en orden alfabético;
3. al final, si hacen falta: `local _ = require("hearth/core/i18n").gettext`, `local N_ = require("hearth/core/i18n").ngettext` y `local T = require("ffi/util").template`.

**A6.** Los parches sobre KOReader (*monkeypatch*) y las APIs no públicas **solo** van en `core/compat.lua`. Cada uno lleva un comentario con el motivo y la versión de KOReader.

**A7.** **Independencia**: Hearth es una alternativa a SimpleUI, Bookshelf y otros plugins de inicio, así que **NUNCA**:
- hace `require` de ellos;
- lee sus ajustes;
- carga sus recursos;
- comprueba si están instalados.

Solo depende de KOReader y de sus plugins oficiales (CoverBrowser y Statistics), y si uno de ellos falta, Hearth funciona igual con una alternativa.

**A8.** **El código de KOReader manda.** KOReader no tiene una API pública estable, así que:
- solo se usan módulos, métodos, campos, eventos y acciones que existan en `koreader/`, el submódulo fijado a la versión del Kindle;
- la primera vez que se usa algo poco obvio, se anota de dónde sale (`archivo:línea`) en un comentario o en el commit;
- si algo no está en el código, no se inventa: se busca una alternativa que sí exista;
- los hechos ya comprobados están en `docs/KOREADER.md`.

## B. Estilo de código

El estilo es el de KOReader.

**B1.** StyLua formatea el código: 4 espacios, comillas dobles, 100 columnas y `Widget:new { … }` sin paréntesis (StyLua siempre deja ese espacio). luacheck tiene que pasar **sin ningún aviso**.

**B2.** Nombres:
- archivos: `snake_case.lua`;
- módulos y clases: `PascalCase`;
- métodos: `camelCase` (`buildCard`), y los manejadores de eventos, `onXxx`;
- variables y campos: `snake_case`;
- constantes: `UPPER_SNAKE`;
- campos privados: empiezan por `_`.

**B3.** Cada archivo empieza con una cabecera `--[[-- … --]]` que dice para qué sirve. Las funciones públicas llevan anotaciones de LuaLS (`---@param`, `---@return`).

**B4.** **NUNCA** se usa `print`. Los mensajes van por `logger.dbg/info/warn/err` y empiezan por `"Hearth:"`.

**B5.** El motor llama a `build` de cada widget dentro de `pcall`. Si falla, dibuja una tarjeta de «widget roto» y registra un `logger.warn`. Fuera de ese caso, **NUNCA** se usa `pcall` para tapar errores.

**B6.** Solo se usa **Lua 5.1 / LuaJIT**, que es lo que usa KOReader. `make check` pasa cada archivo por `luajit -b`.

| Nunca (Lua 5.3/5.4) | En su lugar |
|---|---|
| `a // b` | `math.floor(a / b)` |
| `&`, `\|`, `~`, `<<`, `>>` | `local bit = require("bit")` |
| biblioteca `utf8` | funciones UTF-8 de `util` (`koreader/frontend/util.lua`) |
| `local x <const>`, `<close>` | `local` normal |
| `math.tointeger`, enteros y flotantes distintos | números de Lua 5.1 |

## C. Interfaz y e-ink

**C1.** Los colores salen **solo** de `theme/tokens.lua` y se nombran por su uso (`bg`, `ink`, `muted`, `card`, `line`). Solo se permiten los 16 grises exactos. **NUNCA** se escribe `Blitbuffer.COLOR_*` ni `gray()` fuera de los tokens.

**C2.** Las medidas salen **solo** de los tokens, convertidas con `Tokens.px()`, o de fracciones del rectángulo disponible. **NUNCA** se escriben píxeles a mano.

**C3.** Las fuentes salen **solo** de `theme/fonts.lua`: los widgets piden un estilo (`title`, `body`…), nunca un archivo de fuente. El tamaño mínimo de texto y de zona táctil está en los tokens.

**C4.** **NUNCA** se usan degradados, transparencias, sombras difusas ni animaciones.

**C5.** Los widgets **NUNCA** llaman a `UIManager:setDirty`, ni pasan un tipo de refresco a `show` o `close`: eso lo hace solo `core/refresh.lua`.

**C6.** Todo **DEBE** verse bien en modo nocturno. Por eso los colores se nombran por su función y nunca como «blanco» o «negro».

**C7.** Con fondo de pantalla, **NUNCA** hay texto directamente sobre la imagen: va sobre una tarjeta o una pastilla de color `card`. Se comprueba con un fondo claro y con uno oscuro.

**C8.** Los menús de Hearth **NUNCA** reimplementan funciones del lector:
- cada botón envía un evento o una acción de Dispatcher de KOReader;
- las zonas táctiles que se sustituyen se declaran solo en `core/compat.lua`;
- el menú de arriba es **poco cargado** y lleva solo lo acordado en el diseño.

**C9.** Un elemento visual nuevo se diseña primero en la demo. Los valores de la demo y los de `tokens.lua` **DEBEN** coincidir.

## D. Widgets

**D1.** Cada widget es un archivo en `widgets/`:
- cumple el contrato de widget (ver `docs/ARQUITECTURA.md`);
- está dado de alta en `core/registry.lua`, que es una lista fija con su tipo, su categoría y sus tamaños;
- tiene su nombre visible en `widgets/names.lua`;
- se carga la primera vez que se usa.

**D2.** `build` es una función pura: **NUNCA** lee archivos, consulta SQLite ni toca los ajustes. Sus datos le llegan en `ctx`.

**D3.** Un widget **DEBE** dibujarse bien en **todos** los tamaños de su rango, y `spec/widgets_spec.lua` lo comprueba uno por uno.

**D4.** El `type` de un widget no cambia nunca, porque está guardado en los ajustes del usuario. Si hay que renombrarlo, se hace con una migración.

**D5.** Los ajustes de cada widget viven solo en su `config`.

## E. Datos y rendimiento

**E1.** Hay un solo archivo de ajustes, `settings/hearth.lua`:
- lo gestiona `core/store.lua` y lleva `schema_version`;
- cada cambio de formato añade una migración numerada con su test;
- **NUNCA** se escribe en los ajustes de otros plugins.

**E2.** `statistics.sqlite3` se abre **solo para leer**, desde `data/stats.lua`, con caché y cerrando la conexión al terminar.

**E3.** Hearth **DEBE** aparecer en menos de **1 s** en el Kindle Basic, y abrirlo **NUNCA** abre documentos. El tiempo se mide con `time.now()` en los logs de depuración: «Hearth: home screen painted in N ms» y «Hearth: library painted in N ms», desde que se empieza a armar la pantalla hasta que termina de pintarse, sin contar el refresco del e-ink.

**E4.** El plugin se carga en el explorador de archivos y en el lector. En el explorador, `self.ui.document` y `self.ui.doc_settings` son `nil`: se comprueban **siempre** antes de usarlos.

**E5.** **NUNCA** se escriben datos dentro de la carpeta del plugin, porque se sobrescribe al actualizar. Todo va en `DataStorage:getSettingsDir()`.

## F. Traducciones

**F1.** Todo texto visible pasa por `_()`. Los valores se meten con `T(_("%1 min today"), n)` y **NUNCA** se concatenan trozos de frase. Los plurales van con `N_()`.

**F2.** Los textos originales están en inglés y sus traducciones, en `hearth/locale/<idioma>.lua`. `spec/i18n_spec.lua` falla si a `es.lua` le falta un texto o le sobra alguno.

## G. Flujo de trabajo

**G1.** Se trabaja en ramas `feat/…` o `fix/…`. Los commits siguen Conventional Commits, en inglés y en imperativo (`feat(grid): add collision check`). **NUNCA** llevan líneas `Co-Authored-By`.

**G2.** **Una tarea está terminada** cuando:
- `make check` pasa;
- `make smoke` pasa (KOReader de escritorio sin ventana, a 1072×1448), y además se ha probado a mano con `make run` si la tarea tiene interacción;
- hay una captura en `capturas/`;
- `CHANGELOG.md` está al día.

Un hito se cierra **solo** después de probarlo en el Kindle real.

**G3.** Cada entrega termina con un **informe honesto** de lo que se comprobó. **NUNCA** se dice que algo funciona en el Kindle si no se probó en el Kindle.

```
Sintaxis LuaJIT:        ✅ / ❌ / no ejecutado
luacheck:               ✅ / ❌ / no ejecutado
busted:                 ✅ / ❌ / no ejecutado
KOReader de escritorio: ✅ / ❌ / no probado
Kindle:                 ✅ / ❌ / no probado
APIs verificadas en:    archivo:línea, …
```

**G4.** **NUNCA** se usan dependencias externas ni binarios: solo Lua y los módulos que ya trae KOReader.

**G5.** La licencia es **AGPL-3.0**, la misma que KOReader. La referencia técnica es el código de KOReader. El código de SimpleUI, Bookshelf u otros plugins de inicio **NUNCA** se copia ni se adapta.
