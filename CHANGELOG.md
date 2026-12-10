# Cambios

## Sin publicar

### Añadido
- Widgets de Estadísticas y de Inspiración (hito M6), como en las demos:
  - **Lectura de hoy**: los minutos leídos hoy y la meta diaria (30 min de serie) con su barra y una ✓ al cumplirla; tocarlo abre el progreso de lectura de KOReader;
  - **Racha**: los días seguidos con lectura; grande, con el calendario de las últimas cuatro semanas y hoy marcado; en fila, con una vela y la mejor racha; pequeño, solo el número. Un día sin leer todavía no rompe la racha hasta que acaba. Tocarlo abre el calendario de lectura de KOReader;
  - **Esta semana**: una barra por día desde el lunes y el total de la semana; tocarla abre el progreso de lectura;
  - **Meta del año**: los libros marcados como terminados este año, también desde la biblioteca o el explorador sin abrirlos, contra la meta (30 de serie), con un lomo por libro; tocarla pide la meta;
  - **Subrayado del día**: uno de tus subrayados de los libros recientes, distinto cada día, con su libro; tocarlo abre el libro en ese subrayado;
  - **Nota rápida**: unas líneas a mano que se escriben con el teclado de KOReader;
  - **Gatito con frase**: el gato dormido y una frase que cambia con cada toque.
- Los minutos, las páginas y los días salen de la base de datos del plugin Estadísticas de KOReader, leída sin modificarla y con sus mismas consultas, así que los números coinciden con los suyos.
- Al cerrar la biblioteca, la pantalla de inicio vuelve a leer los libros: un estado o un favorito cambiado allí se ve enseguida en sus widgets.
- «Ajustes» en el modo edición, junto a «Listo», para los widgets con una meta: abre el selector de números de KOReader (también en la demo).
- Rachas, semanas y metas puras y con tests (`spec/reading_days_spec.lua`).
- `make smoke` ahora también escribe días de lectura de ejemplo y un subrayado, comprueba que los números de Hearth son los del plugin Estadísticas, abre sus vistas desde los widgets, cambia la meta del año desde el modo edición, escribe una nota, cambia la frase del gatito y abre el subrayado del día en su página; la galería tiene cinco vistas más con los widgets nuevos en varios tamaños.
- Biblioteca de Hearth (hito M5), como en su demo:
  - todos los libros que KOReader sabe abrir en su carpeta de inicio y sus subcarpetas, en páginas a pantalla completa que se pasan deslizando o con las flechas, con «Página X de N · N libros»;
  - en portadas (4 × 3, con barra y %, «Por leer» o «Terminado», un icono de pausa para los libros en pausa y una estrella en los favoritos) o en lista (6 por página, con título, autor y «62 % · pág. 241 de 389»); un botón cambia de una a otra;
  - filtros Todos, Leyendo, Por leer, Terminados y Favoritos; orden por recientes, título, autor (por apellido) o progreso, en una hoja que explica cada uno; Hearth recuerda el modo, el filtro y el orden;
  - búsqueda por título o autor con el teclado de KOReader, sin importar acentos ni mayúsculas;
  - tocar un libro lo abre donde se dejó; mantenerlo pulsado abre su hoja: estado (Leyendo, En pausa, Terminado), añadir o quitar de favoritos, «Información del libro» de KOReader y abrir;
  - cuando no hay nada que mostrar, una tarjeta con el gato dormido dice por qué y ofrece una salida («Abrir carpetas», «Borrar la búsqueda» o «Ver todos»);
  - con CoverBrowser activado, las portadas y los títulos que falten se leen en segundo plano para la página en pantalla, como hace su vista de mosaico;
  - se abre con el botón de la biblioteca de la cabecera, el acceso rápido «Biblioteca», la acción «Biblioteca de Hearth» (para asignarla a un gesto) y su entrada en Herramientas; el botón de carpetas lleva al explorador de archivos de KOReader.
- Filtros, orden, búsqueda y páginas de la biblioteca puros y con tests (`spec/library_query_spec.lua`).
- `make smoke` ahora también prueba la biblioteca con 16 libros: pasar de página, filtrar, ordenar por título, ver la lista, poner un libro en pausa y en favoritos desde su hoja, abrir su información, buscar sin resultados y por un autor escrito sin acentos, y abrir el libro encontrado.

### Cambiado
- El botón de la biblioteca de la cabecera y el acceso rápido «Biblioteca» abren ahora la biblioteca de Hearth en lugar del explorador de archivos, y llevan un libro abierto en lugar de la carpeta. La carpeta queda solo dentro de la biblioteca, para el explorador de archivos de KOReader (pedido tras probarlo en el Kindle).
- Modo edición y gestión de vistas (hito M4), como en las demos:
  - se entra manteniendo pulsado (si es sobre un widget, queda elegido) o con el lápiz de la cabecera; «Listo» sale, guarda y limpia la pantalla con un refresco completo;
  - casillas libres punteadas, un contorno en cada widget y, en el elegido, un contorno grueso con su tamaño («3×4»);
  - con un widget elegido: Mover (las casillas posibles se marcan con «+», o con «Intercambiar» si hay otro del mismo tamaño), Ancho −/+, Alto −/+ dentro de los límites de su tipo, Otra vista y Quitar;
  - «Añadir widget»: todos los tipos por categoría con su rango de tamaños; va al primer hueco libre con su tamaño de serie, o al mínimo, o a una vista nueva si no cabe;
  - «Vista»: renombrarla (con el teclado de KOReader), crear una nueva, moverla a la izquierda o a la derecha, cambiar su cuadrícula (de 2 a 6 columnas y de 3 a 8 filas, sin dejar widgets fuera) y borrarla con un segundo toque;
  - cada paso se explica con un aviso breve abajo, que se va solo;
  - la barra de edición va un poco más arriba que el título de la vista, para no chocar con el contorno ni con la etiqueta de tamaño de un widget elegido en la primera fila (ajuste tras probarlo en el Kindle);
  - la cabecera tiene ahora el lápiz y, a su lado, el botón de la biblioteca, que se queda para que siempre haya una salida aunque se quiten los accesos rápidos.
- Reglas del modo edición puras y con tests (`spec/layout_edit_spec.lua`), y búsqueda de la casilla bajo un toque (`spec/grid_spec.lua`).
- `make smoke` ahora también prueba el modo edición en dos fases: mantener pulsado, mover sin sitio, crear una vista, añadir «Leyendo ahora», dejarlo en 3×4 y moverlo; y, tras reiniciar, que la vista sigue ahí, renombrarla y borrarla.
- Widgets de Sistema y de Libros (hito M3):
  - **Reloj y fecha**: grande, con el día y la fecha a la derecha, o compacto con la fecha corta («mié, 9 dic»); respeta el ajuste de 12 o 24 horas de KOReader y se pone al día cada minuto;
  - **Batería y Wi-Fi**: batería, Wi-Fi y luz según el espacio; lo que el aparato no tenga no se muestra;
  - **Accesos rápidos**: Biblioteca, Historial, Buscar, Luz y Ajustes, con los iconos de las demos; cada uno lanza la acción de KOReader correspondiente encima de Hearth;
  - **Leyendo ahora**: portada, título, autor, % y página, barra de progreso y «Continuar leyendo», que abre el libro donde se dejó;
  - **Recientes**: portadas de los últimos libros leídos (o una línea con sus títulos si no caben); tocar una abre ese libro;
  - **Estantería**: un lomo por cada libro de favoritos; tocarla abre la colección.
- Portadas: las de la caché de CoverBrowser o, si no hay, una portada tipográfica como la de las demos.
- Letra Caveat (licencia SIL OFL) para títulos, etiquetas y la hora; si faltara, se usa Noto Serif.
- Un widget que falla se dibuja como «Este widget no se pudo dibujar» y deja el detalle en el registro, sin tumbar la pantalla.
- `make smoke` ahora también: crea dos libros de prueba y los lee, comprueba el estado sin libros, toca «Historial» y «Continuar leyendo», y dibuja una galería con cada widget nuevo en su tamaño mínimo, en el máximo y en tamaños intermedios.
- Vistas que se pasan con el dedo (hito M2):
  - tres vistas de serie, las de las demos: «Leyendo», «Mi progreso» y «Calma»;
  - deslizar a la izquierda o a la derecha cambia de vista al instante, sin animación; también se puede tocar un punto de abajo;
  - cabecera con el nombre de la vista, «1 / 3» y un botón redondo que vuelve a la biblioteca (provisional hasta los hitos M3 y M4);
  - cada widget se ve como una tarjeta con su nombre y su tamaño, hasta que se programe en los hitos M3 y M6;
  - un refresco completo de la pantalla cada 6 cambios de vista, para limpiar los fantasmas del e-ink.
- Ajustes propios en `settings/hearth.lua`: recuerda la última vista al reiniciar. Se reparan solos si el archivo está dañado, y los de una versión más nueva de Hearth no se sobrescriben.
- Cuadrícula y catálogo de widgets con sus tamaños, con tests (`spec/grid_spec.lua`, `spec/schema_spec.lua`, `spec/store_spec.lua`).
- `make smoke` ahora desliza por las tres vistas, toca un punto, cierra Hearth y vuelve a arrancar KOReader para comprobar que recuerda la vista.
- Esqueleto del plugin (hito M1):
  - entrada «Hearth» en el menú Herramientas;
  - acción «Abrir Hearth» para asignarla a un gesto;
  - pantalla a pantalla completa con el estilo B (en el M1, una bienvenida; desde el M2, las vistas).
- Traducciones propias (inglés y español), tokens de diseño y estilos de texto.
- Herramientas: `make check` (StyLua, sintaxis LuaJIT, luacheck, busted), `make smoke`, `make run`, `make deploy` y `make release`.
- `make smoke`: prueba automática en KOReader de escritorio, sin ventana, que abre Hearth con la acción, comprueba que queda arriba, lo cierra y guarda capturas.
- Arreglo, solo para desarrollo, para KOReader de escritorio en CachyOS, que se confundía con un Kobo por `/usr/bin/hwdetect`.
- Tests:
  - todo texto tiene traducción;
  - todo `require` existe en la versión de KOReader fijada;
  - no se nombra ningún otro plugin de inicio.

### Comprobado en el Kindle
- Hito M1: la pantalla de bienvenida se ve igual que en el escritorio (2026-12-09).
- Hito M2: se desliza entre las tres vistas, los puntos funcionan y recuerda la vista tras reiniciar KOReader (2026-12-09).
- Hito M3: los widgets de Sistema y de Libros funcionan, y «Continuar leyendo» abre el libro donde se dejó (2026-12-09).
- Hito M4: el modo edición funciona: se crea una vista, se coloca un widget 3×4 y se conserva al reiniciar; la barra de edición se subió para no chocar con el widget elegido de la primera fila (2026-12-09).
