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

Hoy (hito M2) existen:
- `main.lua` y `_meta.lua`;
- `core/`: `i18n`, `refresh`, `store`, `schema`, `registry` y `grid`;
- `ui/`: `home_screen`, `view_page`, `page_dots` y `components/` (`card`, `placeholder`);
- `theme/` y `widgets/names.lua`.

El resto llega con cada hito del plan. Hasta que cada widget tenga su archivo (hitos M3 y M5), la vista lo dibuja como una tarjeta con su nombre y su tamaño.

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

- **`core/registry.lua`**, la lista fija de la regla D1: tipo, categoría (`books`, `stats`, `system` o `inspiration`) y tamaños mínimo, máximo y por defecto. Es pura, para que la cuadrícula y los ajustes se comprueben con busted sin cargar ninguna interfaz (regla A3). El campo `module` apunta al archivo del widget cuando exista.
- **`widgets/names.lua`**: el nombre visible, traducido. Así una lista de widgets no tiene que cargarlos todos.
- **`widgets/<tipo>.lua`** (desde el hito M3) devuelve:

```lua
return { needs = { "device" }, refresh = "minute",           -- never|minute|on_show
         defaults = { format_24h = true },
         build = function(ctx, rect, config) end,             -- pura: devuelve el widget de KOReader
         on_tap = nil, on_hold = nil, settings_menu = nil }   -- opcionales
```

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
- **Datos**: los módulos de `data/` cargan una vez por apertura lo que piden los widgets en `needs`, y se lo pasan a `build` dentro de `ctx`. Las portadas salen solo de la caché de CoverBrowser; si falta, se dibuja una portada tipográfica.
- **Pantalla de inicio** (hito M7): se muestra al arrancar y al cerrar un libro, según `start_as_home`.
