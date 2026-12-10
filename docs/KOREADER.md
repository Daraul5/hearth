# Hechos comprobados en el código de KOReader

Lo que se ha comprobado en `koreader/` y de lo que depende Hearth. El submódulo está fijado a **v2026.07.1**, la versión del Kindle y también la de KOReader de escritorio; es el mismo commit que v2026.07.2.

Si el Kindle se actualiza, se cambia la etiqueta y se vuelve a comprobar lo de esta página:
`git -C koreader fetch --depth 1 origin tag vAAAA.MM && git -C koreader checkout vAAAA.MM`

## Carga del plugin

- **El nombre del plugin es el de la carpeta**, sin `.koplugin` (`frontend/pluginloader.lua:210,249`). Un `name` en `_meta.lua` se ignora y deja un aviso en el registro (`pluginloader.lua:256-259`). Por eso `_meta.lua` no lleva `name` y la carpeta se llama siempre `hearth.koplugin`.
- Mientras se carga `main.lua`, la carpeta del plugin va **delante** en `package.path` (`pluginloader.lua:242`). Después, todas las carpetas de plugins se añaden **al final** (`pluginloader.lua:283-286`). Por eso los `require` tardíos funcionan, y también por eso los módulos propios van bajo `hearth/` (regla A1).
- `is_doc_only = false` hace que el plugin se cree también en el explorador de archivos (`frontend/apps/filemanager/filemanager.lua:418-428`). Allí `self.ui` es el `FileManager`, y el plugin queda registrado como uno de sus módulos.
- **Dónde se buscan los plugins:**
  - siempre en `plugins/`, dentro de la carpeta de KOReader;
  - además, en `<carpeta de datos>/plugins/` cuando la carpeta de datos no es `.` (`pluginloader.lua:177-199`);
  - en el Kindle la carpeta de datos es `.`, así que solo se usa `koreader/plugins/`;
  - la variable `KO_HOME` cambia la carpeta de datos (`datastorage.lua:19`), y `make run` la usa para tener un perfil de prueba limpio.

## Interfaz

- **Ventana de escritorio:**
  - `EMULATE_READER_W` y `EMULATE_READER_H` fijan su tamaño (`base/ffi/SDL3.lua:118-119`);
  - `EMULATE_BW_SCREEN` la pinta en grises (`base/ffi/framebuffer_SDL3.lua:21`).
- **Escalado:** `Screen:scaleBySize(px)` multiplica por `min(ancho, alto) / 600`, salvo que el usuario haya forzado los DPI (`base/ffi/framebuffer.lua:414-424`). Las demos se dibujaron a 1072 px de ancho, así que `Tokens.px(n)` pasa `n × 600 / 1072` a `scaleBySize`.
- **Fuentes:** `Font:getFace(nombre, tamaño)` escala el tamaño por su cuenta (`frontend/ui/font.lua:276`). Si el archivo no está en `./fonts/`, lo busca en todas las carpetas de fuentes (`font.lua:306-322`). Noto Serif viene con KOReader, porque es la fuente por defecto del lector (`frontend/document/credocument.lua:32`).
- **Fuentes propias:** `getFace` solo abre `FontList.fontdir .. "/" .. nombre` (`fontdir = "./fonts"`, `frontend/fontlist.lua:11`) o busca en sus carpetas de fuentes. Para Caveat, `Compat.assetFontName` (en `core/compat.lua`) arma un nombre que sube desde `realpath(fontdir)` hasta la raíz con `../` y baja a la ruta absoluta de `assets/fonts/`. Comprobado en el escritorio. La negrita de los estilos Caveat es sintética (`bold = true` de `TextWidget`, `frontend/ui/widget/textwidget.lua:30`).
- **Nombres de días y meses:** el catálogo español de KOReader los trae con mayúscula («Martes», «Diciembre»), así que Hearth tiene los suyos. La hora sale de `datetime.secondsToHour(segundos, doce_horas)` (`frontend/datetime.lua:239`), que respeta el ajuste de 12 o 24 horas.
- **Grises del e-ink:** las 16 constantes van de `COLOR_WHITE` a `COLOR_BLACK` (`base/ffi/blitbuffer.lua:2709-2725`).
- **Vistas de pantalla completa:**
  - el patrón es el de `plugins/statistics.koplugin/calendarview.lua:1121-1150`: `covers_fullscreen = true` y `ges_events.Swipe` con `range = self.dimen`;
  - la dirección del gesto se pasa por `BD.flipDirectionIfMirroredUILayout()` (`calendarview.lua:1545`);
  - al cerrar se usa `UIManager:close(self)` con refresco `"full"`.
- **`Button`:** si se le pasa `background`, pinta el borde de ese mismo color y el borde desaparece (`frontend/ui/widget/button.lua:221-224`). Sin `background`, el fondo es blanco y el borde negro. Por eso la pastilla de las demos es un componente propio con `FrameContainer` (`ui/components/pill_button.lua`).
- **Escritorio en CachyOS:** el sistema trae `/usr/bin/hwdetect`, y KOReader cree que está en un Kobo (`frontend/device.lua:15`) y se cuelga al arrancar. `tools/dev-patch-no-kobo-probe.lua`, un parche temprano que solo va en los perfiles de prueba, oculta esa ruta. Los parches «1-» se aplican antes de detectar el dispositivo (`reader.lua:27,157`).
- **Prueba sin ventana:** con `SDL_VIDEO_DRIVER=offscreen`, KOReader funciona sin ventana y respeta exactamente `EMULATE_READER_W/H`. Un gestor de ventanas en mosaico cambiaría el tamaño de la ventana. `Device.screen:shot(ruta)` guarda una captura PNG (`base/ffi/framebuffer.lua:566`).
- **Acciones y avisos:** una acción de Dispatcher llega solo a la ventana de arriba del todo (`frontend/ui/uimanager.lua:884`). Si hay un aviso abierto, el aviso se la queda. Con Hearth arriba, sus accesos rápidos llaman a `Dispatcher:execute { [id] = true }` (`frontend/dispatcher.lua:1486`) y, mientras tanto, Hearth pasa al explorador o al lector los eventos que no usa. Los diálogos que abren (historial, luz, menú) salen encima de Hearth, y al cerrarlos se vuelve a él (comprobado con el historial en `make smoke`).
- **Refrescos:** `UIManager:show(widget, tipo)` y `UIManager:close(widget, tipo)` solo encolan un refresco si se les pasa `tipo` (`frontend/ui/uimanager.lua:146,207`).
- **Teclas:** `key_events` y `ges_events` se crean por instancia en `InputContainer:_init` (`frontend/ui/widget/container/inputcontainer.lua:53-64`). El grupo de la tecla Atrás es `Device.input.group.Back` (`frontend/device/input.lua:119`).

- **Contenedores y tamaños:**
  - `FrameContainer` se mide por su contenido e ignora `width` y `height` al medirse (`frontend/ui/widget/container/framecontainer.lua:54-66`); solo los usa para pintar el fondo. Para una tarjeta de tamaño fijo, el contenido debe tener ese tamaño (Hearth mete un `CenterContainer` con el tamaño interior).
  - El fondo de un `FrameContainer` con `radius` y `bordersize` usa `radius + bordersize` (`framecontainer.lua:124`); `paintBorder` y `paintRoundedRect` limitan el radio a la mitad del lado, así que `radius = lado / 2` da un círculo (`base/ffi/blitbuffer.lua:2105,2175`).
  - `OverlapGroup` mide a sus hijos en `init` (`frontend/ui/widget/overlapgroup.lua:42-56`): los hijos van en el constructor. Coloca a cada hijo con `overlap_offset = { x, y }`. Con la interfaz espejada **reescribe `overlap_offset` en cada pintado** (`overlapgroup.lua:70`), por eso Hearth usa `allow_mirroring = false`.
  - `HorizontalGroup` invierte el orden de sus hijos con la interfaz espejada (`frontend/ui/widget/horizontalgroup.lua:20`).
  - `InputContainer` con `dimen` fijo conserva su tamaño y solo actualiza `x` e `y` al pintarse (`frontend/ui/widget/container/inputcontainer.lua:66-82`). Un `GestureRange` acepta una función como `range`, que se evalúa al tocar (`frontend/ui/gesturerange.lua:32`).
  - `IconButton` amplía su zona táctil con `padding` (`frontend/ui/widget/iconbutton.lua:62-74`). El icono del explorador es `appbar.filebrowser` (`resources/icons/mdlight/`).
- **Gestos:** llegan como evento `Gesture` a la ventana de arriba (`frontend/ui/uimanager.lua:53`) y bajan por los hijos antes que al propio widget (`frontend/ui/widget/container/widgetcontainer.lua:100-107`). `InputContainer:onGesture` los convierte en el evento de su `ges_events` (`inputcontainer.lua:259-278`). Un deslizamiento trae `direction` (`"west"`, `"east"`…).
- **Medir tiempos:** `time.now()`, `time.since(t)` y `time.to_ms()` de `ui/time` (`frontend/ui/time.lua:149,164,300`).
- **Grupos que se miden una vez:** `VerticalGroup` y `HorizontalGroup` guardan su tamaño y sus posiciones la primera vez que se llama a `getSize()` (`frontend/ui/widget/verticalgroup.lua:15`). Un hijo añadido después no tiene posición y el pintado falla con `attempt to index a nil value` (`verticalgroup.lua:51`). Regla práctica: medir las piezas sueltas y crear el grupo ya completo.
- **Otros detalles de widgets:**
  - `TextWidget` deja un margen vertical por defecto (`padding = Size.padding.small`, `textwidget.lua:34`); Hearth lo pone a 0 y separa los textos con `VerticalSpan`.
  - `TextBoxWidget` corta con «…» lo que no cabe en `height` con `height_adjust` y `height_overflow_show_ellipsis` (`frontend/ui/widget/textboxwidget.lua:53-54`).
  - `ImageWidget` libera la imagen que recibe salvo con `image_disposable = false` (`frontend/ui/widget/imagewidget.lua:62,130`); al escalar crea una copia propia, que sí libera.
  - `LeftContainer` alinea a la izquierda y centra en vertical (`frontend/ui/widget/container/leftcontainer.lua`).
  - `ProgressWidget` pinta el relleno como un rectángulo dentro del borde redondeado (`frontend/ui/widget/progresswidget.lua`, `paintTo`).
  - `IconWidget` con `file` dibuja cualquier SVG como un `ImageWidget` (`frontend/ui/widget/iconwidget.lua`).
- **Cerrar no libera:** `UIManager:close` solo envía `FlushSettings` y `CloseWidget` al widget (`frontend/ui/uimanager.lua:223-225`); liberar lo que tenga dentro le toca al propio widget, en `onCloseWidget`.
- **Temporizadores y sueño:** `UIManager:scheduleIn(segundos, función)` y `unschedule(función)` (`uimanager.lua:335,440`). Al dormir y al despertar, KOReader difunde `Suspend` y `Resume` a todas las ventanas (`frontend/device/generic/device.lua:1096,1119`). `UIManager:setDirty(widget, "ui", región)` refresca solo una parte de la pantalla (`uimanager.lua:581`).

## Ajustes

- **Archivo propio:** `LuaSettings:open(ruta)` lee el archivo y, si está dañado, su copia `.old` (`frontend/luasettings.lua:21-48`). `readSetting`, `saveSetting` y `flush` están en `luasettings.lua:89,102,270`. Los plugins oficiales leen la tabla entera en `.data` (por ejemplo `plugins/wallabag.koplugin/main.lua:84`).
- **Carpeta:** `DataStorage:getSettingsDir()` (`datastorage.lua:60`).
- **Cuándo se guarda:** KOReader envía `FlushSettings`:
  - a todo widget que se cierra, justo antes de `CloseWidget` (`frontend/ui/uimanager.lua:223`);
  - a todos antes de suspender (`frontend/device/generic/device.lua:1095`) y con `UIManager:flushSettings()` (`uimanager.lua:1683`).
- Los plugins son hijos del explorador (`frontend/apps/filemanager/filemanager.lua:379-384`), así que reciben los eventos que le llegan a él, como `FlushSettings` al cerrarse.

## Libros y dispositivo

- **Historial:** `ReadHistory.hist` (`frontend/readhistory.lua:16`), del más reciente al más antiguo. Cada entrada lleva `file`; `dim` marca un archivo que ya no existe.
- **Favoritos:** `ReadCollection.coll[nombre][archivo]`, con `order`; la colección de serie es `ReadCollection.default_collection_name`, `"favorites"` (`frontend/readcollection.lua:17`). `addItem` y `write` en `readcollection.lua:149,73`.
- **Datos de un libro sin abrirlo:**
  - `ui.bookinfo:getDocProps(archivo, nil, true)` (`frontend/apps/filemanager/filemanagerbookinfo.lua:320`) da `display_title` (el título, o el nombre del archivo, `filemanagerbookinfo.lua:315`) y `authors`;
  - `BookList.getBookInfo(archivo)` (`frontend/ui/widget/booklist.lua:331`) da `percent_finished`, `pages` y `status`.
- **Portadas:** `BookInfoManager:getBookInfo(archivo, true)` del plugin oficial CoverBrowser (`plugins/coverbrowser.koplugin/bookinfomanager.lua:325`) devuelve `cover_bb` nuevo en cada llamada, que libera quien lo pide. La carpeta del plugin entra en `package.path` cuando se cargan los plugins (`frontend/pluginloader.lua:283-286`), así que Hearth lo busca la primera vez que lo necesita (`Compat.coverCache`). Si no está, la portada es tipográfica.
- **Abrir un libro:** `filemanagerutil.openFile(ui, archivo)` (`frontend/apps/filemanager/filemanagerutil.lua:442`) sirve en el explorador y en el lector; si el libro ya está abierto, no hace nada. Abre donde se dejó (comprobado en `make smoke`: página 4 de 25).
- **Dispositivo:** `Device:hasBattery()`, `hasWifiToggle()` y `hasFrontlight()` (`frontend/device/generic/device.lua:89,101,109`); `getPowerDevice()` (`device.lua:389`) da `getCapacity()`, `isCharging()` y `frontlightIntensity()` (`frontend/device/generic/powerd.lua:252,270,126`); `NetworkMgr:isWifiOn()` (`frontend/ui/network/manager.lua:182`). En el escritorio no hay Wi-Fi ni luz, así que solo se ve la batería.

## Modo edición

- **Orden de los eventos:** un contenedor pasa cada evento a sus hijos en orden, del primero al último, y para en el primero que lo consume (`frontend/ui/widget/container/widgetcontainer.lua:80-89`); después prueba sus propios manejadores (`widgetcontainer.lua:100-107`). En un `OverlapGroup` el último hijo se pinta encima, pero el primero recibe antes los toques: por eso `home_screen` pasa los gestos de una hoja abierta directamente a la hoja.
- **Gestos:** llegan como `Event:new("Gesture", ges)`, con `handler = "onGesture"` y `args = { ges }` (`frontend/ui/event.lua:32-33`); `ges.ges` es `"tap"`, `"hold"`, `"swipe"`…, y `ges.pos` la posición. `InputContainer:onGesture` prueba primero sus zonas y luego sus `ges_events` (`frontend/ui/widget/container/inputcontainer.lua:259-278`). Como `HomeScreen:handleEvent` es lo primero que recibe el gesto, puede quedárselo antes que cualquier widget.
- **Solo el widget de arriba** recibe un evento enviado con `UIManager:sendEvent`, salvo los marcados como siempre activos (`frontend/ui/uimanager.lua:884`). Con el teclado virtual abierto, el de arriba es el teclado: la prueba de humo pulsa los botones del `InputDialog` llamando a su `callback` (`frontend/ui/widget/button.lua:450`).
- **Pedir un texto:** `InputDialog:new{ title, input, buttons }`, después `UIManager:show(dialog)` y `dialog:onShowKeyboard()` (`frontend/ui/widget/inputdialog.lua:638`), como en `frontend/apps/filemanager/filemanagercollection.lua:1371-1401`. `getInputText()` y `setInputText()` en `inputdialog.lua:581,594`. Al cerrarse refresca él solo su zona (`inputdialog.lua:631-636`).
- **Dibujar a mano:** `bb:paintRect(x, y, w, h, color)` (`base/ffi/blitbuffer.lua:1704`), `bb:paintBorder(x, y, w, h, grosor, color, radio)` (`blitbuffer.lua:2096`; siempre los cuatro lados) y `bb:paintRoundedRect(x, y, w, h, color, radio)` (`blitbuffer.lua:2169`). KOReader no tiene líneas discontinuas: `ui/components/outline.lua` las pinta con rectángulos pequeños, esquinas incluidas, y `ui/components/sheet.lua` pinta la hoja con solo el borde de arriba.
- **`FrameContainer`** no pinta fondo si `background` es `nil`, que es su valor de serie (`frontend/ui/widget/container/framecontainer.lua:27-28,104`).
- **`OverlapGroup`** acepta `overlap_offset` negativos: el contorno de un widget de la primera columna sale un poco por la izquierda de la cuadrícula (`frontend/ui/widget/overlapgroup.lua:58,82`).
- **Iconos sobre un botón relleno:** `ImageWidget` con `invert = true` invierte su rectángulo al pintarse (`frontend/ui/widget/imagewidget.lua:567`), así el icono negro sale claro sobre la tinta.

## Biblioteca

- **Carpeta de inicio:** `filemanagerutil.getHomeFolder()` (`frontend/apps/filemanager/filemanagerutil.lua:25`): el ajuste `home_dir` o, si no hay, la del aparato.
- **La carpeta de inicio de serie es enorme:** en el Kindle es `/mnt/us` (`frontend/device/kindle/device.lua:403`), con toda la carpeta `koreader/` dentro, y en el escritorio es `$XDG_DOCUMENTS_DIR` o todo `$HOME` (`frontend/device/sdl/device.lua:70`). Por eso `make smoke` fija `home_dir`.
- **Buscar libros:** `util.findFiles` (`frontend/util.lua:788`) entra en todas las subcarpetas sin poder saltarse ninguna (ocultas, `.sdr`, la de KOReader). Hearth recorre las carpetas por niveles con las reglas del buscador de archivos de KOReader (`frontend/apps/filemanager/filemanagerfilesearcher.lua:172-232`): sin nombres ocultos salvo con `FileChooser.show_hidden`, sin las carpetas y archivos excluidos de `FileChooser:show_dir` y `show_file` (`frontend/ui/widget/filechooser.lua:28-105`), sin `/dev`, `/proc`, `/sys` ni `/mnt/base-us`, y solo archivos que KOReader sabe abrir (`DocumentRegistry:hasProvider`, `frontend/document/documentregistry.lua:63`). Además salta la carpeta de KOReader (`DataStorage:getDataDir()`, `datastorage.lua:16`) y toda carpeta ya recorrida por un enlace.
- **Carpetas sin permiso:** `lfs.dir` lanza un error; el explorador y el buscador lo leen con `pcall` (`filechooser.lua:114-116`, `filemanagerfilesearcher.lua:200-201`). Hearth lo hace solo en `Compat.folderEntries`.
- **Estado:** `BookList.getBookInfo(archivo)` (`frontend/ui/widget/booklist.lua:331`) da `been_opened`, `status`, `percent_finished` y `pages`; un libro abierto sin estado guardado cuenta como `"reading"`, y uno nunca abierto es `"new"` (`booklist.lua:360`). Los estados son `new`, `reading`, `abandoned` («En pausa») y `complete` («Terminado»).
- **Cambiar el estado:** `filemanagerutil.genStatusButtonsRow(ajustes_o_archivo, callback)` (`filemanagerutil.lua:118`) devuelve los botones de leyendo, en pausa y terminado; su `callback` guarda el resumen y pone al día la caché de `BookList`. El explorador le pasa los ajustes del libro si ya se abrió (`frontend/apps/filemanager/filemanager.lua:258-263`), porque con solo la ruta el resumen se escribe de cero y se pierden la nota y la valoración; Hearth hace lo mismo con `BookList.hasBookBeenOpened` y `BookList.getDocSettings` (`booklist.lua:342,352`).
- **Favoritos:** `ReadCollection:isFileInCollection(archivo, nombre)` (`frontend/readcollection.lua:108`); `addItem` no guarda (`readcollection.lua:149`), así que después va `write({ [nombre] = true })` (`readcollection.lua:73`); `removeItem` sí guarda (`readcollection.lua:188`).
- **Información del libro:** `ui.bookinfo:show(archivo)` (`frontend/apps/filemanager/filemanagerbookinfo.lua:71`); el explorador registra el módulo `bookinfo` (`filemanager.lua:406`) y el lector también (`frontend/apps/reader/readerui.lua:446`). `getDocProps(archivo, nil, true)` (`filemanagerbookinfo.lua:320`) pregunta primero a CoverBrowser y luego al `.sdr`, sin abrir el documento.
- **Portadas que faltan:** `BookInfoManager:getBookInfo(archivo, false)` devuelve `nil` si CoverBrowser nunca vio el libro (`plugins/coverbrowser.koplugin/bookinfomanager.lua:325`). `extractInBackground(archivos)` (`bookinfomanager.lua:689`) recibe `{ filepath, cover_specs = { max_cover_w, max_cover_h } }`, lo lee en un subproceso y termina el trabajo anterior si había uno (`bookinfomanager.lua:695`); `isExtractingInBackground()` (`bookinfomanager.lua:685`) dice si sigue. Su vista de mosaico lo lanza en el siguiente tic y mira cada poco si terminó (`plugins/coverbrowser.koplugin/covermenu.lua:108-160`).

## Estadísticas e Inspiración

- **Base de datos de Estadísticas:** el plugin la guarda en `DataStorage:getSettingsDir() .. "/statistics.sqlite3"` (`plugins/statistics.koplugin/main.lua:27`) y la crea al iniciarse (`main.lua:289,454`). Hearth la abre con `SQ3.open(ruta, "ro")` (`base/thirdparty/lua-ljsqlite3/init.lua:325-331`; en el árbol de fuentes vive en `base/thirdparty/`). `conn:exec(sql)` devuelve las columnas como listas, o `nil` sin filas, y solo el resultado de la última sentencia (`init.lua:381-392`); `conn:rowexec(sql)` devuelve una sola fila (`init.lua:394`).
- **Tablas:** `book` y `page_stat_data(id_book, page, start_time, duration, total_pages)` con un índice sobre `start_time` (`main.lua:405-420`). La vista `page_stat` reparte cada fila entre las páginas actuales del libro (`main.lua:422-452`). Los segundos por página ya vienen recortados: el plugin no guarda páginas de menos de 5 s y corta en 120 s (`main.lua:29-30`).
- **Las mismas cuentas que el plugin:** hoy es la consulta de `getTodayBookStats` (`main.lua:1452-1480`), desde el inicio del día; cada día, la de `getReadingProgressStats` (`main.lua:2144-2186`), que agrupa por libro, página y día local (`strftime(..., 'localtime')`). Hearth usa esas dos consultas tal cual, por eso sus números coinciden con los del plugin; `make smoke` lo comprueba.
- **Lo leído en el libro abierto** se guarda en la base con `insertDB` (`main.lua:912`) al cerrar el libro, al dormir y cada pocos minutos (`main.lua:2672-2697`), y antes de mostrar sus propias vistas (`main.lua:2953`). Hearth hace lo mismo antes de leer, en `Compat.saveReadingStats`; sin libro abierto no hace nada (`main.lua:913-915`).
- **Vistas del plugin:** las acciones `reading_progress` (evento `ShowReaderProgress`) y `stats_calendar_view` (`ShowCalendarView`) son generales (`main.lua:100-105`) y funcionan sin libro abierto (`main.lua:2745,2952`). El plugin no es solo de documentos, así que el explorador lo tiene como `ui.statistics` (`frontend/apps/filemanager/filemanager.lua:418-428`).
- **Selector de números:** `SpinWidget` (`frontend/ui/widget/spinwidget.lua:21-50`): `value`, `value_min`, `value_max`, `value_step`, `value_hold_step`, `default_value`, `unit`, `ok_text` y `callback(spin)` con `spin.value` (`spinwidget.lua:224-229`). El botón de aceptar se activa solo si el valor cambia.
- **Texto de varias líneas:** `InputDialog` con `allow_newline`, `add_scroll_buttons` y `use_available_height`, como KOReader edita la nota de un subrayado (`frontend/apps/reader/modules/readerbookmark.lua:1394-1401`).
- **Subrayados:** se guardan en los ajustes del libro como `annotations` (`frontend/apps/reader/modules/readerannotation.lua:249-253`). Cada uno tiene `text` (lo subrayado), `note`, `chapter`, `page` y `pos0` (xPointer, o número de página y posición en un PDF) y `drawer`, que los marcadores no tienen (`readerannotation.lua:66-82`). `BookList.getBookInfo(archivo).has_annotations` dice si un libro tiene alguno sin abrir sus ajustes otra vez (`frontend/ui/widget/booklist.lua:302-307`); el lector lo pone al día con cada cambio (`frontend/apps/reader/readerui.lua:981-983`). `util.cleanupSelectedText` limpia los espacios (`frontend/util.lua:60`).
- **Ir a un subrayado:** como la lista de marcadores: `ui.link:addCurrentLocationToStack()` y luego `ui.bookmark:gotoBookmark(page, pos0)` (`readerbookmark.lua:781-782,505`). Para un libro que se abre, Hearth espera al evento `ReaderReady` (`readerui.lua:517`) y salta en el siguiente tic, cuando el lector ya volvió a donde se dejó.
- **Libros terminados:** `summary.modified` lleva la fecha (`%Y-%m-%d`) de cada cambio del resumen, también del estado (`frontend/apps/filemanager/filemanagerutil.lua:106-111`, `apps/reader/modules/readerstatus.lua:215`). Todo cambio de estado de KOReader pone esa fecha: el lector, los botones del explorador (`filemanagerutil.lua:134-136,161-163`, que guardan con `saveSummary`) y el diálogo de estado (`frontend/ui/widget/bookstatuswidget.lua:198-199`). Por eso Hearth cuenta los libros de la carpeta de inicio y del historial con estado `complete` y fecha de este año, también los que se marcaron sin abrirlos; el historial solo guarda `time`, la última vez que se abrió cada libro (`frontend/readhistory.lua:25-35`), y un libro marcado desde la biblioteca ni siquiera está en él.
- **Números en la línea del texto:** `TextWidget` mide su alto y su línea base con las medidas de la fuente (`frontend/ui/widget/textwidget.lua:113-114`), y Caveat deja mucho aire arriba y abajo. `forced_height` y `forced_baseline` sustituyen esas medidas (`textwidget.lua:40-44,298,362`): `Text.line { tight = true }` da a un número una caja de un em, como `line-height: 1` en las demos, y `Text.onBaseline` pone varios textos sobre la misma línea base, como `align-items: baseline`. Un `OverlapGroup` toma su tamaño al crearse (`frontend/ui/widget/overlapgroup.lua:42-55`), así que la fila se mide antes de llenarla.

## Menús, acciones y traducciones

- **Acciones:** `Dispatcher:registerAction(id, { category, event, title, general = true })` (`frontend/dispatcher.lua:660`). Las categorías están documentadas en `dispatcher.lua:11-27`.
- **Menú principal:** `self.ui.menu:registerToMainMenu(self)` existe en el explorador (`frontend/apps/filemanager/filemanagermenu.lua:1133`) y en el lector (`frontend/apps/reader/modules/readermenu.lua:529`).
  - `sorting_hint = "tools"` coloca la entrada en Herramientas (`frontend/ui/elements/filemanager_menu_order.lua:122`).
  - Una entrada sin `sorting_hint` sale con el prefijo «NEW» (`frontend/ui/menusorter.lua:161-180`).
- **Traducciones:**
  - el gettext de KOReader solo carga su propio catálogo `.mo` (`frontend/gettext.lua:177`);
  - el idioma actual está en `GetText.current_lang` (`gettext.lua:34,182`), y el español es `"es"` (`frontend/ui/language.lua:131`);
  - por eso Hearth tiene sus propios catálogos en Lua (`hearth/core/i18n.lua`).

## Arranque

- `start_with` decide con qué arranca KOReader (`reader.lua:255`). Hearth se mostrará como pantalla de inicio en el hito M8; antes hay que estudiar ese punto.
