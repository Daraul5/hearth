# Arquitectura de Hearth

Hearth es la pantalla de inicio de KOReader: vistas que se pasan con el dedo, cada una con widgets colocados en una cuadrícula. El diseño elegido es el **estilo B · Rincón** de las demos: https://claude.ai/artifact/QCnTdCSC56q9YkkgvyaXAH

Al Kindle **solo se copia** la carpeta `hearth.koplugin/`.

## Carpetas

```
hearth/
├── hearth.koplugin/
│   ├── _meta.lua                # nombre visible y descripción (sin `name`: ver docs/KOREADER.md)
│   ├── main.lua                 # registro en KOReader: menú, acciones, menú de arriba del lector, ciclo de vida
│   ├── hearth/                  # todos los módulos propios (regla A1)
│   │   ├── core/    i18n · refresh · store · schema · registry · grid · layout_edit · library_query · wallpapers · light_steps · start_home · compat
│   │   ├── data/    books · stats · device · highlights · reading_now · library · wallpaper_files
│   │   ├── ui/      home_screen · view_header · view_page · page_dots · toaster
│   │   │            edit_mode · edit_bar · edit_overlay · widget_picker · view_menu · sheet_parts
│   │   │            library_screen · library_bar · library_shelf · library_sheets · library_covers
│   │   │            quick_menu · quick_menu_parts · reader_card · home_wallpaper · wallpaper_image · wallpaper_sheet · components/
│   │   ├── theme/   tokens (colores, medidas, radios) · fonts (estilos de texto)
│   │   ├── widgets/ un archivo por tipo de widget
│   │   └── locale/  es.lua (traducciones)
│   └── assets/      icons/ · ornaments/ · fonts/ · wallpapers/
├── koreader/        # submódulo: código de KOReader fijado a la versión del Kindle (no se copia)
├── spec/            # tests de busted (no se copian al Kindle)
├── tools/           # run.sh · deploy.sh · release.sh · stage-plugin.sh · make-wallpaper.sh · smoke.sh y sus fases
├── docs/            # REGLAS.md · ARQUITECTURA.md · KOREADER.md · HOJA-DE-RUTA.md
└── capturas/        # una captura por tarea terminada (regla G2)
```

Hoy (hito M8) existen:
- `main.lua` y `_meta.lua`;
- `core/`: `i18n`, `refresh`, `store`, `schema`, `registry`, `grid`, `layout_edit`, `library_query`, `reading_days`, `widget_settings`, `shortcut_list`, `ornament_config`, `book_facts`, `wallpapers`, `light_steps`, `start_home` y `compat`;
- `data/`: `books`, `device`, `context`, `library`, `stats`, `highlights`, `book_details`, `reading_now` y `wallpaper_files`;
- `ui/`: `home_screen`, `view_header`, `view_page`, `page_dots`, `toaster`, `widget_actions`, `prompts`, el modo edición (`edit_mode`, `edit_bar`, `edit_overlay`, `widget_picker`, `view_menu`, `sheet_parts`), la biblioteca (`library_screen`, `library_bar`, `library_shelf`, `library_sheets`, `library_covers`), la ficha del libro (`book_screen`, `book_cards`), las hojas de ajustes de los widgets (`sheet_dialog`, `widget_editors`, `goal_sheet`, `action_editor`, `action_picker`, `plugin_picker`, `shortcuts_editor`, `ornament_editor`), `plugin_menu`, el menú de arriba (`quick_menu`, `quick_menu_parts`, `reader_card`), los fondos (`home_wallpaper`, `wallpaper_image`, `wallpaper_sheet`) y `components/` (`card`, `placeholder`, `text`, `tap_area`, `icon`, `progress_bar`, `pill_button`, `cover`, `outline`, `sheet`, `toast`, `flow`, `bar`, `fit`, `chip`, `top_card`, `menu_handle`);
- `theme/` (con `icon_set`, los 72 iconos que se pueden poner a un botón, en páginas de 24), `widgets/names.lua` y los quince widgets del catálogo;
- `assets/`: `fonts/` (Caveat, con su licencia OFL) e `icons/` (los iconos de las demos, en SVG, también los del modo edición y los de la biblioteca, con el gato dormido de la biblioteca vacía, que es también una de las figuras del adorno; las otras cuatro son `ornament-*.svg`, y los 72 iconos que se pueden poner a un botón) y `wallpapers/` (los once fondos de serie en PNG, de 1072×1448 y 16 grises; sus dibujos en SVG están en `tools/wallpapers/` y `make wallpapers` los convierte con `tools/make-wallpaper.sh`).

El resto llega con cada hito del plan. Un tipo de widget sin archivo, como uno de una versión más nueva de Hearth, se dibuja como una tarjeta con su nombre y su tamaño.

## Formato de los ajustes

`settings/hearth.lua`, guardado con `LuaSettings` desde `core/store.lua` (regla E1):

```lua
{ schema_version = 1, full_refresh_every = 6, current_view = 1,
  views = { { id = "v1", name = "Leyendo", cols = 4, rows = 6,
              widgets = { { id = "w2", type = "current_book", x = 1, y = 2, w = 4, h = 3, config = {} } } } },
  library = { mode = "grid", filter = "all", sort = "recent" },
  wallpaper = "ramitas.png", reader_menu = false, start_as_home = false }
```

- `library` guarda cómo se dejó la biblioteca: `mode` (`grid` o `list`), `filter` (`all`, `reading`, `new`, `complete`, `favorites`) y `sort` (`recent`, `title`, `author`, `progress`). Si falta o un valor no es válido, se usa el de serie; no hizo falta migración.

- `core/schema.lua` crea los valores de serie (las tres vistas de las demos), aplica las migraciones y repara un archivo dañado: quita lo que no se puede mostrar, como un widget fuera de su cuadrícula o encima de otro, y lo anota en el registro.
- Los widgets de un tipo desconocido se conservan, por si los escribió una versión más nueva de Hearth.
- Un archivo con `schema_version` mayor que la de este Hearth se muestra, pero nunca se sobrescribe.
- Los cambios se guardan con el evento `FlushSettings` de KOReader: al cerrar Hearth, antes de suspender y al salir.
- `config` de cada widget (regla D5): `goal` en «Lectura de hoy» (minutos al día, 30 de serie) y en «Meta del año» (libros, 30 de serie), con sus límites en `core/widget_settings.lua`; `text` en «Nota rápida»; `figure`, `phrases` y `phrase` (el número de la frase en pantalla) en «Adorno con frase»; `items` (hasta 6 botones con `name`, `icon` y `action`, o `kind = "plugin"` y `plugin`) en «Accesos rápidos», que sin él muestra los cinco de serie; `name`, `icon` y `action` en «Acceso»; y `name`, `icon`, `kind = "plugin"` y `plugin` en «Plugin». `action` es una tabla de acciones de Dispatcher, la misma que guardan los gestos de KOReader; `plugin` es el nombre de la carpeta del plugin sin `.koplugin`. Un valor que falta o no vale se lee como el de serie.
- `wallpaper` es el fondo general: el nombre de un archivo de `assets/wallpapers/` o de `settings/hearth/wallpapers/`, o nada. Cada vista puede tener el suyo en `wallpaper`: un archivo, `"none"` para ninguno, o nada para usar el general. Un archivo que ya no está se dibuja sin fondo. `reader_menu = false` deja en el lector el menú de arriba de KOReader; sin el campo, se usa el de Hearth. `start_as_home = false` (hito M9) hace que Hearth ya no se abra solo; sin el campo, se abre. Son opcionales: no hizo falta migración.

## Contrato de un widget

Un tipo de widget se describe en tres sitios:

- **`core/registry.lua`**, la lista fija de la regla D1: tipo, categoría (`books`, `stats`, `system` o `inspiration`) y tamaños mínimo, máximo y por defecto. Es pura, para que la cuadrícula y los ajustes se comprueben con busted sin cargar ninguna interfaz (regla A3). Además:
  - `module` es la ruta del archivo del widget, si ya existe;
  - `every_minute` marca los widgets que cambian solos (reloj, batería), que se redibujan cada minuto.
- **`widgets/names.lua`**: el nombre visible, traducido. Así una lista de widgets no tiene que cargarlos todos.
- **`widgets/<tipo>.lua`** devuelve una tabla con `build`:

```lua
-- w y h: el espacio dentro de la tarjeta, en píxeles de pantalla. config: los ajustes del widget.
function Widget.build(ctx, w, h, config) end   -- devuelve un widget de KOReader que quepa en w × h
```

`ui/view_page.lua` es el anfitrión:
- llama a `build` dentro de `pcall`; si falla, dibuja la tarjeta «Este widget no se pudo dibujar» y lo anota en el registro (regla B5);
- pone lo que devuelve sobre su tarjeta, a la izquierda y centrado en vertical. Un widget que quiera otra alineación devuelve algo de `w × h` exactos;
- para comparar con las medidas de las demos, el widget pasa `w` y `h` a píxeles de diseño con `Tokens.toDesign`.

**`ctx`** (`data/context.lua`) se crea al abrir Hearth y se libera al cerrarlo. Carga cada dato la primera vez que un widget lo pide:
- `ctx:device()`: hora, batería, Wi-Fi y luz; se renueva cada minuto;
- `ctx:currentBook()`: el libro abierto o el último leído (o `false`), con título, autores, progreso y portada;
- `ctx:recentBooks()`: hasta cuatro libros del historial, sin el actual;
- `ctx:favoriteBooks()`: la colección de favoritos;
- `ctx:readingStats()`: minutos y páginas de hoy, segundos de cada uno de los últimos 28 días, racha actual y mejor racha, la semana y el calendario, del plugin Estadísticas (o `false` si no hay base de datos);
- `ctx:finishedThisYear()`: los libros de la carpeta de inicio y del historial marcados como terminados este año (`data/library.lua`);
- `ctx:dailyHighlight()`: el subrayado del día (o `false`);
- `ctx.actions` (`ui/widget_actions.lua`): `openBook(archivo)`, `openHighlight(subrayado)`, `runAction(id)` (una acción de Dispatcher), `openLibrary()` (la biblioteca de Hearth), `askSetting(tipo, config)` y `askText(título, texto, al_guardar)` (los diálogos de KOReader, en `ui/prompts.lua`) y `configChanged()`, que guarda el `config` que un widget cambió y lo vuelve a dibujar.

Las portadas pertenecen al `ctx`: los widgets las muestran sin liberarlas.

## Catálogo v1

Tamaños en casillas, de mínimo a máximo y, entre paréntesis, el tamaño por defecto. Son los mismos que en las demos.

| Libros | Estadísticas | Sistema | Inspiración |
|---|---|---|---|
| `current_book` 2×2→4×6 (4×3) | `reading_today` 1×1→2×2 (2×1) | `clock_date` 1×1→4×2 (4×1) | `daily_highlight` 2×2→4×4 (4×3) |
| `recent_books` 2×1→4×3 (4×2) | `streak` 1×1→4×2 (2×1) | `battery_wifi` 1×1→4×1 (2×1) | `quick_note` 2×1→4×3 (2×2) |
| `collection_shelf` 2×2→4×4 (4×2) | `weekly_chart` 2×2→4×3 (4×2) | `shortcuts` 1×1→4×2 (4×1) | `ornament` 1×1→4×4 (2×2) |
| | `yearly_goal` 2×1→4×2 (2×2) | | |

## Cómo funciona

- **Deslizar**: `home_screen` escucha los `Swipe` de toda la pantalla. Hacia el oeste pasa a la vista siguiente y hacia el este a la anterior; con la interfaz espejada se invierte con `BD`. Tocar un punto lleva a esa vista. No hay animación.
- **Refresco del e-ink**: solo `core/refresh.lua` lo decide (regla C5):
  - `"ui"` al mostrar algo, al cambiar de vista y en cada paso del modo edición;
  - `"full"` al cerrar una pantalla completa, cada N cambios de vista y al salir del modo edición.
- **Modo edición** (hito M4):
  - se entra con una pulsación larga en cualquier parte (si es sobre un widget, queda elegido) o con el lápiz de la cabecera; «Listo» sale, guarda y hace un refresco `"full"`;
  - la barra de edición (`ui/edit_bar.lua`) sustituye a la cabecera y tiene tres estados: sin elegir («Añadir widget», «Vista»), con un widget elegido (Mover, Ancho −/+, Alto −/+, Otra vista, Quitar, y «Ajustes» junto a «Listo» si el widget tiene un ajuste, como las metas) y moviendo (cómo elegir la casilla, y «Cancelar»);
  - la cuadrícula (`ui/edit_overlay.lua`) muestra las casillas libres punteadas, un contorno punteado en cada widget y uno grueso con la etiqueta «3×4» en el elegido; al mover, marca con «+» las casillas donde cabe y con flechas e «Intercambiar» las de un widget del mismo tamaño;
  - las reglas son puras y tienen pruebas (`core/layout_edit.lua`): tamaños mínimo y máximo de cada tipo, choques, intercambio, añadir en el primer hueco (o al tamaño mínimo, o en una vista nueva), mandar a la vista siguiente, y crear, mover, cambiar la cuadrícula (de 2 a 6 columnas y de 3 a 8 filas, sin dejar widgets fuera), renombrar y borrar vistas;
  - las hojas de abajo «Añadir widget» (`ui/widget_picker.lua`) y «Vista» (`ui/view_menu.lua`) se cierran con la X o tocando encima; el nombre se escribe con el `InputDialog` de KOReader; borrar una vista pide un segundo toque;
  - cada paso se explica con un aviso (`ui/toaster.lua`) que se va solo a los 2,6 s, refrescando solo su rectángulo;
  - mientras dura, `home_screen` mira cada gesto antes que sus widgets (`HomeScreen:interceptGesture`): los toques sobre la cuadrícula eligen y colocan en lugar de abrir libros, y una hoja abierta recibe sus gestos antes que la cuadrícula que tapa;
  - el botón de la biblioteca sigue en la cabecera junto al lápiz, aunque las demos no lo tengan, para que siempre haya una salida aunque se quiten todos los accesos rápidos.
- **Menú de arriba** (hito M8, `ui/quick_menu.lua`, con sus filas en `ui/quick_menu_parts.lua`), siempre **poco cargado**:
  - en el inicio se abre con la pestaña de arriba al centro (`components/menu_handle.lua`) o deslizando hacia abajo desde el borde de arriba; lleva la hora y la fecha (si cabe entera), la batería, «Menú de KOReader» (el del explorador, que se abre sobre Hearth, para no quedarse encerrado en Hearth), la X, el brillo (− / +, 12 segmentos que se tocan y el valor; `core/light_steps.lua`), «Modo oscuro», «Wi-Fi» (solo si el aparato lo deja apagar) y «Girar»;
  - en el lector (`main.lua`), un toque arriba o deslizar hacia abajo lo abre en lugar del de KOReader: `Compat.takeOverReaderMenu` cambia los dos métodos del menú del lector a los que llaman sus zonas, así que las zonas y su orden siguen siendo los de KOReader. Añade la tarjeta del libro (`ui/reader_card.lua`, con datos de `data/reading_now.lua`): portada, título, autor, capítulo, barra con el %, «Salir del libro» en esa misma fila, las páginas que quedan del capítulo (o del libro) con su tiempo y la lectura de hoy con la racha. Arriba, «Menú de KOReader» abre el de siempre;
  - «Salir del libro» manda `Home` al lector y, en el siguiente tic, abre Hearth sobre el explorador;
  - se apaga en el menú de Hearth («Menú de arriba de Hearth en los libros»): `reader_menu = false`, y el lector vuelve a su menú;
  - cada botón envía un evento de KOReader (`SetFlIntensity`, `ToggleNightMode`, `ToggleWifi`, `SwapRotation`, `ShowMenu`, `Home`; regla C20); se cierra con la X, deslizando hacia arriba, tocando debajo o con Atrás.
- **Pantalla de inicio** (hito M9): Hearth se abre solo sobre cada explorador nuevo, es decir, al arrancar KOReader y cada vez que un libro vuelve al explorador (con `Home`, con el botón del explorador del menú de KOReader o al terminar el libro):
  - `main.lua` lo decide en su `init` sin documento (`core/start_home.lua`, puro, con tests) y la abre en el evento `Show` del explorador, antes de que se pinte: el explorador no se ve ni un momento;
  - así respeta «Iniciar con» de KOReader: el historial, los favoritos o los atajos de carpetas se abren encima de Hearth; con «último libro», Hearth sale al cerrarlo;
  - el botón de carpetas de la biblioteca, desde un libro, deja el explorador de KOReader a la vista, y la casita de su barra de título regresa a Hearth (`Compat.setBrowserHomeButton`; al mantenerla sigue el menú de carpetas de KOReader);
  - se apaga en el menú de Hearth («Hearth como pantalla de inicio»): `start_as_home = false`, y la casita vuelve a ir a la carpeta de inicio. «Salir del libro» del menú de arriba abre Hearth aunque esté apagado (`StartHome.always`).
- **Fondos de pantalla** (hito M8):
  - los de serie están en `assets/wallpapers/` y los tuyos en `settings/hearth/wallpapers/` (PNG o JPG); un archivo tuyo con el nombre de uno de serie lo sustituye. `core/wallpapers.lua` (puro, con tests) arma la lista, empareja `nombre-noche.png` (o `-night`) con su fondo de día, salta los ocultos y los de más de 4 MB, y calcula el tamaño para cubrir la pantalla; `data/wallpaper_files.lua` lee las carpetas;
  - basta con copiar el archivo: la lista se vuelve a leer cada vez que se abre el selector;
  - el selector es una hoja del modo edición (`ui/wallpaper_sheet.lua`), que se abre desde «Fondo de pantalla» en la hoja «Vista»: «General» (el de todas), «Ninguno» y los fondos en miniatura, 8 por página con flechas, «Usar en todas las vistas» y dónde copiar los tuyos;
  - `ui/wallpaper_image.lua` decodifica cada imagen una vez, a su tamaño, y la guarda mientras Hearth está abierto (`ui/home_wallpaper.lua`); en modo oscuro usa la de noche si la hay, sin invertirla;
  - el texto nunca va directamente sobre la imagen (regla C19): los widgets van en sus tarjetas, y el título de la vista, sus botones y los puntos, en pastillas (`components/chip.lua`); en el modo edición hay una banda lisa arriba y las casillas libres se rellenan con el fondo.
- **Girar**: al cambiar el tamaño de la pantalla (`SetDimensions`), la pantalla de inicio se vuelve a dibujar con el tamaño nuevo y sus fondos se vuelven a leer.
- **Datos**: los módulos de `data/` cargan una vez por apertura lo que piden los widgets a través de `ctx`. Nunca se abre un documento. Las portadas salen solo de la caché de CoverBrowser; si falta, se dibuja una portada tipográfica.
- **Reloj**: mientras Hearth está en pantalla, cada cambio de minuto renueva `ctx:device()` y redibuja; si la vista tiene reloj o batería, se refresca solo esa parte de la pantalla. Se detiene al dormir (`Suspend`) y al cerrar, y se pone al día al despertar (`Resume`).
- **Biblioteca** (hito M5, como en su demo):
  - `data/library.lua` busca al abrirla todo lo que KOReader sabe abrir en su carpeta de inicio y sus subcarpetas, con las reglas del buscador de archivos de KOReader (sin ocultas, sin `.sdr`, sin la carpeta de KOReader), sin abrir ningún documento: título y autor de `getDocProps` (CoverBrowser o el `.sdr`), estado y progreso de `BookList`, favoritos de `ReadCollection` y el orden del historial. Los títulos se guardan en memoria por archivo y fecha mientras KOReader sigue abierto;
  - `core/library_query.lua` (puro, con tests) filtra (Todos, Leyendo, Por leer, Terminados, Favoritos), ordena (recientes, título, autor por apellido, progreso), busca por título o autor sin importar acentos ni mayúsculas y reparte en páginas;
  - `ui/library_screen.lua` es la pantalla: cabecera (`library_bar`: buscar, portadas o lista, carpetas de KOReader, inicio), fila de filtros con el botón de orden (o el campo de búsqueda), estante (`library_shelf`: 4 × 3 portadas con su línea de estado y la estrella de favoritos, o 6 filas en lista; o la tarjeta del gato cuando no queda nada que mostrar) y pie con las flechas y «Página X de N · N libros»;
  - las páginas se pasan deslizando o con las flechas, con el mismo refresco que las vistas: `"ui"`, y `"full"` cada N cambios;
  - tocar un libro cierra Hearth y lo abre donde se dejó; mantenerlo pulsado abre su hoja (`library_sheets`): estado con los botones de KOReader (`filemanagerutil.genStatusButtonsRow`), favoritos con `ReadCollection`, «Ficha del libro» y abrir. Nada se reimplementa (regla C8);
  - `library_covers` lee solo las portadas de la página en pantalla y las libera al cambiar de página; a CoverBrowser le pide en segundo plano las de los libros que nunca vio, como su vista de mosaico, y al terminar se vuelven a leer títulos y portadas;
  - se abre con el botón de la biblioteca de la cabecera, el acceso rápido «Biblioteca», la acción `hearth_library` y su entrada del menú; el botón de carpetas lleva al explorador de archivos de KOReader y el de inicio vuelve a la pantalla de inicio de Hearth.
- **Estadísticas e Inspiración** (hito M6, como en las demos):
  - `data/stats.lua` abre la base de datos del plugin Estadísticas solo para leer y la cierra enseguida, con las mismas consultas que el plugin, así que los números son los suyos; en el lector, antes le pide que guarde lo leído. `core/reading_days.lua` (puro, con tests) cuenta la racha (un día sin leer todavía no la rompe hasta que acaba), la mejor racha, la semana desde el lunes y los últimos 28 días;
  - «Lectura de hoy» (minutos y meta diaria con su barra), «Racha» (con el calendario de cuatro semanas, la vela y la mejor racha, o solo el número) y «Esta semana» (una barra por día; la de hoy en tinta, las pasadas en gris y las que vienen punteadas) abren al tocarlos las vistas del propio plugin: progreso de lectura o calendario;
  - «Meta del año» cuenta los libros de la carpeta de inicio y del historial marcados como terminados este año, también desde la biblioteca o el explorador sin abrirlos, con un lomo por libro de la meta; tocarla, o «Ajustes» en el modo edición, abre la hoja de la meta (hito M7). La meta diaria se cambia igual desde el modo edición;
  - «Subrayado del día» (`data/highlights.lua`) elige cada día uno de los subrayados de los 30 libros más recientes con alguno, sin abrirlos; tocarlo abre el libro en ese subrayado: `main.lua` espera a que el lector esté listo y salta como la lista de marcadores de KOReader;
  - «Nota rápida» guarda su texto en su `config` y se edita con el teclado de KOReader; «Adorno con frase» cambia de frase con cada toque.
- **Refinamiento** (hito M7, como en su demo):
  - **ficha del libro** (`ui/book_screen.lua`, con sus tarjetas en `ui/book_cards.lua`): una pantalla propia sobre la biblioteca, que se abre desde la hoja de un libro. Portada, título, autor, serie, avance y los botones de estado; «Tu lectura» (tiempo, días y última vez, de la base del plugin Estadísticas, solo para leer); la sinopsis de los datos del libro, sin abrirlo, con «Leer toda» en una hoja que pasa páginas; la reseña, cinco estrellas y unas palabras, que se guardan en `summary.rating` y `summary.note` como el diálogo de estado de KOReader, sin tocar la fecha del estado; y abajo el archivo, «Todos los detalles» (la información de KOReader) y el botón de abrir. `data/book_details.lua` lee y guarda; `core/book_facts.lua` (puro) da la última vez, las estrellas, el idioma y el formato. Solo se reseñan libros con ajustes propios (abiertos o con un estado);
  - **hojas de ajustes** (`ui/sheet_dialog.lua`): una ventana que no ocupa toda la pantalla, con su propio aviso, que se cierra tocando encima o con Atrás y pasa páginas deslizando. `ui/widget_editors.lua` decide cuál abre cada widget (`core/widget_settings.lua` lo dice: `goal`, `action`, `shortcuts` u `ornament`), desde «Ajustes» en el modo edición o desde un toque;
  - **metas** (`ui/goal_sheet.lua`): − / + y metas rápidas, con el avance de hoy o del año;
  - **«Acceso»** (`widgets/action.lua`) y **«Accesos rápidos»** (`ui/shortcuts_editor.lua`, `core/shortcut_list.lua`): cada botón tiene nombre, icono (`theme/icon_set.lua`) y acciones de Dispatcher, elegidas en `ui/action_editor.lua` con el menú de acciones de KOReader, el de los gestos (`ui/action_picker.lua`, `Compat.actionMenu`), donde también están las que registran los plugins. Un «Acceso» nuevo abre su editor al añadirlo;
  - **«Plugin»** (`widgets/plugin.lua`, dibujado como el «Acceso») y los botones de «Accesos rápidos» con `kind = "plugin"`: abren uno de los plugins de usuario. `ui/plugin_picker.lua` («Tus plugins», cinco por página, con las flechas y los puntos de `SheetParts.pager`) los lista con `Compat.userPlugins` (los «Plugins de usuario» de la gestión de plugins de KOReader, sin Hearth); `ui/plugin_menu.lua` pide al plugin sus entradas del menú principal (`Compat.pluginMenu`) y, si hay una sola sin opciones, la ejecuta como un toque en el menú de KOReader; si no, muestra sus opciones en ese mismo menú. Un plugin que no corre aquí (desactivado, o que solo funciona con un libro abierto) se avisa con un mensaje;
  - **Favoritos:** la estantería, y la acción `hearth_favorites`, abren la biblioteca con el filtro «Favoritos» (`main.lua` `showLibrary`), que se recuerda como cuando lo elige el lector;
  - **«Adorno con frase»** (`ui/ornament_editor.lua`, `core/ornament_config.lua`): una de cinco figuras y hasta seis frases propias.
