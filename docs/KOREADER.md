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
- **Fuentes propias:** cargar una fuente desde `hearth.koplugin/assets/` (por ejemplo Caveat) necesita una ruta que `getFace` encuentre. Hay que resolverlo en el hito M3, dentro de `core/compat.lua`.
- **Grises del e-ink:** las 16 constantes van de `COLOR_WHITE` a `COLOR_BLACK` (`base/ffi/blitbuffer.lua:2709-2725`).
- **Vistas de pantalla completa:**
  - el patrón es el de `plugins/statistics.koplugin/calendarview.lua:1121-1150`: `covers_fullscreen = true` y `ges_events.Swipe` con `range = self.dimen`;
  - la dirección del gesto se pasa por `BD.flipDirectionIfMirroredUILayout()` (`calendarview.lua:1545`);
  - al cerrar se usa `UIManager:close(self)` con refresco `"full"`.
- **`Button`:** si se le pasa `background`, pinta el borde de ese mismo color y el borde desaparece (`frontend/ui/widget/button.lua:221-224`). Sin `background`, el fondo es blanco y el borde negro. Para la pastilla exacta de las demos (borde `#222`) habrá que hacer un componente propio con `FrameContainer`.
- **Escritorio en CachyOS:** el sistema trae `/usr/bin/hwdetect`, y KOReader cree que está en un Kobo (`frontend/device.lua:15`) y se cuelga al arrancar. `tools/dev-patch-no-kobo-probe.lua`, un parche temprano que solo va en los perfiles de prueba, oculta esa ruta. Los parches «1-» se aplican antes de detectar el dispositivo (`reader.lua:27,157`).
- **Prueba sin ventana:** con `SDL_VIDEO_DRIVER=offscreen`, KOReader funciona sin ventana y respeta exactamente `EMULATE_READER_W/H`. Un gestor de ventanas en mosaico cambiaría el tamaño de la ventana. `Device.screen:shot(ruta)` guarda una captura PNG (`base/ffi/framebuffer.lua:566`).
- **Acciones y avisos:** una acción de Dispatcher llega solo a la ventana de arriba del todo (`frontend/ui/uimanager.lua:884`). Si hay un aviso abierto, el aviso se la queda.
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

## Ajustes

- **Archivo propio:** `LuaSettings:open(ruta)` lee el archivo y, si está dañado, su copia `.old` (`frontend/luasettings.lua:21-48`). `readSetting`, `saveSetting` y `flush` están en `luasettings.lua:89,102,270`. Los plugins oficiales leen la tabla entera en `.data` (por ejemplo `plugins/wallabag.koplugin/main.lua:84`).
- **Carpeta:** `DataStorage:getSettingsDir()` (`datastorage.lua:60`).
- **Cuándo se guarda:** KOReader envía `FlushSettings`:
  - a todo widget que se cierra, justo antes de `CloseWidget` (`frontend/ui/uimanager.lua:223`);
  - a todos antes de suspender (`frontend/device/generic/device.lua:1095`) y con `UIManager:flushSettings()` (`uimanager.lua:1683`).
- Los plugins son hijos del explorador (`frontend/apps/filemanager/filemanager.lua:379-384`), así que reciben los eventos que le llegan a él, como `FlushSettings` al cerrarse.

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

- `start_with` decide con qué arranca KOReader (`reader.lua:255`). Hearth se mostrará como pantalla de inicio en el hito M7; antes hay que estudiar ese punto.
