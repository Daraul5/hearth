# Hoja de ruta: dejar Hearth listo para mantenerse solo

Escrita el 2026-12-10, con los hitos M0–M8 cerrados. Este plan sirve para que el proyecto se pueda mantener sin depender de nadie en particular: lo puede seguir su autor, o la persona que algún día tome el proyecto.

## Por qué hace falta

Hay dos riesgos de fondo, y ninguno está en el código de hoy:

1. **KOReader cambia por debajo.** Hearth usa partes internas de KOReader que no son una API estable:
   - los métodos del menú del lector;
   - la caché de portadas de CoverBrowser;
   - la estructura de `statistics.sqlite3`;
   - el selector de acciones.

   Una versión nueva de KOReader puede romper algo sin avisar. La lista completa, con archivo y línea, está en `docs/KOREADER.md`.
2. **Parte del flujo de trabajo depende de una herramienta de IA.**
   - Las demos de diseño viven en un artifact privado de claude.ai, que nadie más puede editar.
   - `CLAUDE.md` está escrito para un asistente.
   - La regla C9 («primero la demo») supone que la demo sigue existiendo.

El plan busca tres cosas:
- **alarmas** que avisen solas cuando algo se rompa;
- **instrucciones** que cualquier persona pueda seguir;
- **menos código** que mantener.

Tamaños: **chico** = una sesión corta · **mediano** = una o dos sesiones · **grande** = varias.

## Fase 1: Cerrar lo pendiente

- [x] **Minutos de hoy dentro del libro** (revisado el 2026-12-11: no hacía falta).
  - Se creía que «Hoy llevas N min» no contaba la sesión en curso: el plugin Estadísticas solo escribe en su base cada 50 vueltas de página, al cerrar el libro y al guardar los ajustes (`koreader/plugins/statistics.koplugin/main.lua:28,2625-2633,2672-2674,2689-2690`).
  - Pero Hearth ya le pide guardar antes de leer la base (`Compat.saveReadingStats` en `hearth/core/compat.lua:139`, llamado desde `hearth/data/reading_now.lua:37`), como hace el propio plugin antes de sus vistas (`main.lua:2953`).
  - Solo queda fuera la página en curso, que el plugin también deja fuera (`main.lua:919-921`), así que los números coinciden con los suyos.
- [x] **Hito M9, lo esencial** (mediano; hecho el 2026-12-11 y probado en el Kindle).
  - Hearth sale al arrancar KOReader y al cerrar un libro, con un interruptor para apagarlo (*Herramientas → Hearth → Hearth como pantalla de inicio*).
  - Respeta la opción «Iniciar con» de KOReader (`start_with`: `koreader/reader.lua:255-263`, `koreader/frontend/apps/filemanager/filemanagermenu.lua:999-1009`) sin leerla: se abre en el evento `Show` del explorador, y lo que KOReader abre después, como el historial, queda encima. Con «último libro», KOReader abre el libro y Hearth aparece solo al cerrarlo. Cómo funciona: «Arranque» en `docs/KOREADER.md`.
  - La casita del explorador regresa a Hearth.
- [x] **Medir en el Kindle** (chico; medido el 2026-12-11). Cuánto tardan en abrir el inicio y la biblioteca; la regla E3 pide menos de 1 s.
  - Desde que se empieza a armar hasta que queda pintado («Hearth: home screen painted in» y «Hearth: library painted in» en el registro de depuración): el inicio, 790 ms al arrancar KOReader (en frío) y 255-342 ms al salir de un libro; la biblioteca, 317-428 ms, y lee sus 16 libros en 7-59 ms.
  - La biblioteca recorre toda la carpeta de inicio cada vez que se abre. Con cientos de libros, quizá haya que guardar la lista entre aperturas: se vuelve a medir si alguien lo nota lento.
- [x] **Versión 1.0** (chico; publicada el 2026-12-11 con la etiqueta `v1.0.0` en GitHub Releases). El plan pedía una semana de uso real antes; se publicó antes por decisión del autor.
  - La versión se escribe solo en la línea `version = "…"` de `_meta.lua`, como texto: así la lee también el catálogo de la tienda de plugins Storefront. KOReader copia sus campos al plugin (`koreader/frontend/pluginloader.lua:254-257`) y su gestión de plugins muestra la descripción, que termina con «Versión 1.0.0» (`pluginloader.lua:104-114,467`); no muestra un campo `version` aparte.
  - `make release` arma el zip y las notas con la parte del `CHANGELOG.md` de esa versión, y se niega si esa parte falta (también `spec/version_spec.lua`). Los pasos para publicar están en el README, en «Desarrollar».
- [x] **Decisión: después de la 1.0, solo arreglos.** Las funciones nuevas son opcionales: cada una es más código que alguien tendrá que mantener.
  - 1.0.1 (2026-12-13): «Menú de KOReader» descarta los toques hechos mientras KOReader arma su menú, que en el Kindle tardó 3 s tras una suspensión larga (ver `docs/KOREADER.md`, «El menú de KOReader tarda la primera vez»).

## Fase 2: Alarmas que avisan solas

- [ ] **`make check` en GitHub Actions** en cada push y en cada pull request (chico).
  - Necesita `luajit`, `stylua`, y `luacheck` y `busted` con `luarocks --lua-version=5.1`.
- [ ] **La prueba de humo en GitHub Actions** (mediano).
  - Usa KOReader de escritorio (el AppImage de sus releases) sin ventana, como `tools/smoke.sh`.
  - Una pasada extra con pantalla de 8 bits, como la del Kindle: `EMULATE_BB_TYPE=BB8` (`koreader/base/ffi/framebuffer_SDL3.lua:69`). La prueba normal usa 32 bits de color, y por eso no vio el icono en cuadro blanco que sí salía en el Kindle.
  - `tools/dev-patch-no-kobo-probe.lua` solo hace falta en CachyOS.
- [ ] **Revisión semanal contra el KOReader más nuevo** (mediano). **Es la alarma más importante.**
  - Una tarea programada (`on: schedule`) baja la última versión de KOReader, corre las pruebas y abre un issue si algo falla.
  - Así el problema se ve antes de actualizar el Kindle.
- [ ] **Prueba de memoria** (chico).
  - Abrir y cerrar Hearth 50 veces dentro de la prueba de humo, midiendo la memoria del proceso (`/proc/self/statm`).
  - Las portadas y los fondos son memoria que el recolector de Lua no ve: si algo no se libera con `:free()`, se acumula.
- [ ] **Aviso de versión** (chico). Si KOReader es más nuevo que la última versión probada, Hearth lo anota en el registro y lo avisa una vez.
  - `Version:getNormalizedCurrentVersion()` está en `koreader/frontend/version.lua:48`.

## Fase 3: Que una persona lo entienda sin ayuda

- [ ] **Guía «Salió un KOReader nuevo»** (mediano). **Es el documento más valioso de este plan.**
  - Los pasos:
    1. mover el submódulo `koreader/` a la etiqueta nueva;
    2. correr `make check` y `make smoke`;
    3. si algo falla, buscarlo en `hearth/core/compat.lua` y en `docs/KOREADER.md`.
  - Lleva un script, `tools/koreader-diff.sh vVIEJA vNUEVA`, que muestre solo los cambios en los archivos de KOReader citados en `docs/KOREADER.md`.
- [ ] **Recetas** (mediano). Paso a paso para lo más común:
  - agregar un widget;
  - agregar un texto y su traducción;
  - agregar un icono;
  - agregar un fondo de serie;
  - cambiar un color o una medida.
- [ ] **`CONTRIBUTING.md`** (chico). Cómo preparar todo desde cero en cualquier Linux. Hoy el entorno supone:
  - CachyOS;
  - `koreader-bin` del AUR;
  - la herramienta `kindle-mtp` para copiar al Kindle.

  Hay que explicar también las otras vías: el servidor SSH de KOReader, o copiar como memoria USB en los modelos que se montan así.
- [ ] **El diseño dentro del repositorio** (chico).
  - Crear `docs/design-tokens.md` con colores, medidas y fuentes, sacados de `hearth/theme/`.
  - Cambiar la regla C9 de `docs/REGLAS.md` a «si hay demo, debe coincidir», para que el trabajo no dependa de la demo privada.
- [ ] **README y `CONTRIBUTING.md` en inglés** (chico). El código ya está en inglés. La comunidad de KOReader habla inglés sobre todo, y de ahí saldría quien tome el proyecto.
- [ ] **Partir las funciones largas** (grande, sin prisa).
  - Estos archivos de M7 tienen funciones de más de 60 líneas (regla A2):
    - `action_editor.lua`
    - `book_screen.lua`
    - `ornament_editor.lua`
    - `plugin_picker.lua`
    - `shortcuts_editor.lua`
    - `widget_actions.lua`
    - `widgetTools` de `edit_bar.lua`
  - Conviene que `make check` mida el largo de las funciones, para que no vuelva a pasar.

## Fase 4: Pasar la estafeta (cuando su autor lo decida)

- [ ] **Plantillas de issue** en GitHub (chico): aparato, versión de KOReader, versión de Hearth y `crash.log`. Más la etiqueta «good first issue» para los arreglos fáciles.
- [ ] **Licencias** (chico).
  - Caveat ya trae la suya (`hearth.koplugin/assets/fonts/OFL-Caveat.txt`).
  - Confirmar y anotar la de los iconos, los adornos y los fondos.
- [ ] **Anunciarlo** en la comunidad de KOReader: el foro de KOReader en MobileRead, las discusiones del repositorio de KOReader en GitHub y r/koreader.
- [ ] **Entregarlo.**
  1. Dar a la persona permiso de escritura como colaboradora.
  2. Cuando haya confianza, transferirle el repositorio desde GitHub (*Settings → Transfer*).

  La licencia AGPL-3.0 deja además que cualquiera continúe el proyecto en su propia copia si se abandona.

## Riesgos conocidos sin plan todavía

- **Gestos de KOReader sobre Hearth** (sin comprobar).
  - Los gestos que uno configura en KOReader (esquinas, deslizamientos múltiples) viven en el explorador de archivos. Hearth es una ventana encima, así que probablemente no les llegan.
  - Una salida sería pasar al explorador los gestos que Hearth no usa.
- **Dos copias que comparten ajustes.**
  - El explorador y el lector crean cada uno su copia de Hearth, y las dos guardan `settings/hearth.lua`.
  - Hoy no chocan. Si algún día se escribe desde el libro (notas, reseñas), la última en guardar gana.
- **Otros aparatos.**
  - Hearth está hecho y probado para un Kindle Basic 2024 en vertical.
  - En horizontal, la cuadrícula queda con casillas muy anchas.
  - Kobo, PocketBook y las pantallas a color no se han probado.

## Para aprender a mantenerlo

1. **Lua 5.1:** *Programming in Lua*, primera edición, gratis en lua.org/pil. Bastan los primeros capítulos y el de tablas.
2. **Cómo es un plugin:** `koreader/plugins/hello.koplugin`, el más sencillo.
3. **Un widget de Hearth completo:** `hearth.koplugin/hearth/widgets/clock_date.lua`, siguiendo con `docs/ARQUITECTURA.md` qué lo llama y de dónde salen sus datos.
4. **Practicar con un cambio chico:** por ejemplo, una frase del adorno.
   1. Correr `make check` y `make smoke`.
   2. Mirar las capturas en `.koreader-smoke/shots/`.
   3. Pasarlo al Kindle con `make deploy`.

## Orden recomendado

1. `make check` en GitHub.
2. Guía «Salió un KOReader nuevo».
3. M9 y versión 1.0.
4. Recetas, `CONTRIBUTING.md` e inglés.
5. Lo demás.

Los pasos 1 y 2 son los que más protegen el proyecto: uno avisa cuando algo se rompe y el otro explica cómo arreglarlo.
