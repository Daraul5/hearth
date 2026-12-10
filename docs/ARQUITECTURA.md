# Arquitectura de Hearth

Hearth es la pantalla de inicio de KOReader: vistas que se pasan con el dedo, cada una con widgets colocados en una cuadrícula. El diseño elegido es el **estilo B · Rincón** de las demos: https://claude.ai/artifact/QCnTdCSC56q9YkkgvyaXAH

Al Kindle **solo se copia** la carpeta `hearth.koplugin/`.

## Carpetas

```
hearth/
├── hearth.koplugin/
│   ├── _meta.lua                # nombre visible y descripción (sin `name`: ver docs/KOREADER.md)
│   ├── main.lua                 # registro en KOReader: menú, acción "hearth_show", ciclo de vida
│   ├── hearth/                  # todos los módulos propios (regla A1)
│   │   ├── core/    i18n · refresh · store · schema · registry · grid · wallpapers · compat
│   │   ├── data/    books · stats · device · highlights · reading
│   │   ├── ui/      home_screen · view_page · page_dots · edit_mode · widget_picker
│   │   │            view_menu · quick_menu · wallpaper_layer · components/
│   │   ├── theme/   tokens (colores, medidas, radios) · fonts (estilos de texto)
│   │   ├── widgets/ un archivo por tipo de widget
│   │   └── locale/  es.lua (traducciones)
│   └── assets/      icons/ · ornaments/ · fonts/ · wallpapers/
├── koreader/        # submódulo: código de KOReader fijado a la versión del Kindle (no se copia)
├── spec/            # tests de busted (no se copian al Kindle)
├── tools/           # run.sh · deploy.sh · release.sh · hacer-fondo.sh
├── docs/            # REGLAS.md · ARQUITECTURA.md · KOREADER.md
└── capturas/        # una captura por tarea terminada (regla G2)
```

Hoy (hito M3) existen:
- `main.lua` y `_meta.lua`;
- `core/`: `i18n`, `refresh`, `store`, `schema`, `registry`, `grid` y `compat`;
- `data/`: `books`, `device` y `context`;
- `ui/`: `home_screen`, `view_page`, `page_dots` y `components/` (`card`, `placeholder`, `text`, `tap_area`, `icon`, `progress_bar`, `pill_button`, `cover`);
- `theme/`, `widgets/names.lua` y seis widgets: `clock_date`, `battery_wifi`, `shortcuts`, `current_book`, `recent_books` y `collection_shelf`;
- `assets/`: `fonts/` (Caveat, con su licencia OFL) e `icons/` (los iconos de las demos, en SVG).

El resto llega con cada hito del plan. Los widgets que aún no tienen archivo (hito M5) se dibujan como una tarjeta con su nombre y su tamaño.

## Formato de los ajustes

`settings/hearth.lua`, guardado con `LuaSettings` desde `core/store.lua` (regla E1):

```lua
{ schema_version = 1, full_refresh_every = 6, current_view = 1,
  views = { { id = "v1", name = "Leyendo", cols = 4, rows = 6,
              widgets = { { id = "w2", type = "current_book", x = 1, y = 2, w = 4, h = 3, config = {} } } } } }
```

- `core/schema.lua` crea los valores de serie (las tres vistas de las demos), aplica las migraciones y repara un archivo dañado: quita lo que no se puede mostrar, como un widget fuera de su cuadrícula o encima de otro, y lo anota en el registro.
- Los widgets de un tipo desconocido se conservan, por si los escribió una versión más nueva de Hearth.
- Un archivo con `schema_version` mayor que la de este Hearth se muestra, pero nunca se sobrescribe.
- Los cambios se guardan con el evento `FlushSettings` de KOReader: al cerrar Hearth, antes de suspender y al salir.
- Campos que llegarán con sus hitos, sin migración porque son opcionales: `start_as_home` (M7), `wallpaper` y `reader_menu` (M6), y `wallpaper` por vista (M6).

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
- `ctx.actions`: `openBook(archivo)`, `runAction(id)` (una acción de Dispatcher) y `goToLibrary()`.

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
  - `"ui"` al mostrar algo o cambiar de vista;
  - `"full"` al cerrar una pantalla completa, cada N cambios de vista y al salir del modo edición.
- **Modo edición**:
  - se entra con una pulsación larga;
  - se toca un widget y aparecen Mover, Ancho ±, Alto ±, Otra vista y Quitar;
  - para mover, se toca la casilla de destino; si está ocupada por un widget del mismo tamaño, se intercambian;
  - «Añadir widget» lo coloca en el primer hueco libre, y si no cabe crea una vista nueva.
- **Menú de arriba** (`ui/quick_menu.lua`), siempre **poco cargado**:
  - en el inicio solo lleva brillo, modo oscuro, Wi-Fi y girar;
  - en el lector añade la tarjeta del libro: portada, título, autor, capítulo, barra con el %, «Salir del libro» en esa misma fila, páginas que quedan y lectura de hoy;
  - en el lector hay también un botón «Menú de KOReader»;
  - cada botón envía un evento o una acción de KOReader (regla C8).
- **Fondos de pantalla**:
  - los de serie están en `assets/wallpapers/` y los tuyos en `settings/hearth/wallpapers/`;
  - basta con copiar el archivo: la lista se vuelve a leer cada vez que se abre el selector;
  - `nombre-noche.png` se usa en modo nocturno;
  - el texto nunca va directamente sobre la imagen (regla C7).
- **Datos**: los módulos de `data/` cargan una vez por apertura lo que piden los widgets a través de `ctx`. Nunca se abre un documento. Las portadas salen solo de la caché de CoverBrowser; si falta, se dibuja una portada tipográfica.
- **Reloj**: mientras Hearth está en pantalla, cada cambio de minuto renueva `ctx:device()` y redibuja; si la vista tiene reloj o batería, se refresca solo esa parte de la pantalla. Se detiene al dormir (`Suspend`) y al cerrar, y se pone al día al despertar (`Resume`).
- **Pantalla de inicio** (hito M7): se muestra al arrancar y al cerrar un libro, según `start_as_home`.
