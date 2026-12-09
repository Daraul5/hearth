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

Hoy (hito M1) solo existen `main.lua`, `_meta.lua`, `core/i18n`, `core/refresh`, `theme/` y una `ui/home_screen` provisional. El resto llega con cada hito del plan.

## Formato de los ajustes

`settings/hearth.lua`, guardado con `LuaSettings` desde `core/store.lua` (regla E1):

```lua
{ schema_version = 1, start_as_home = true, full_refresh_every = 6, current_view = 1,
  wallpaper = "ramitas.png",   -- nombre de archivo, o nil = sin fondo
  reader_menu = true,          -- false = deja el menú de arriba original de KOReader
  views = { { id = "v_8f3a", name = "Leyendo", cols = 4, rows = 6, wallpaper = nil, -- nil = el general
              widgets = { { id = "w_19c2", type = "current_book", x = 1, y = 2, w = 4, h = 3, config = {} } } } } }
```

## Contrato de un widget

Cada archivo de `hearth/widgets/` devuelve:

```lua
return { type = "clock_date", name = _("Clock"), category = "system", -- books|stats|system|inspiration
         min_size = { w = 1, h = 1 }, max_size = { w = 4, h = 2 }, default_size = { w = 4, h = 1 },
         needs = { "device" }, refresh = "minute",                     -- never|minute|on_show
         defaults = { format_24h = true },
         build = function(ctx, rect, config) end,                       -- pura: devuelve el widget de KOReader
         on_tap = nil, on_hold = nil, settings_menu = nil }             -- opcionales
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
