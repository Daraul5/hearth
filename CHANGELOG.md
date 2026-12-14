# Cambios

## Sin publicar

### Cambiado
- El número de versión se escribe como texto en la línea `version = "…"` de `_meta.lua`, como lo busca el catálogo de la tienda de plugins Storefront; así Hearth sale ahí con su versión. Hearth ya aparece en Storefront: tiene el tema `koreader-plugin` en GitHub, y quien lo instale desde ahí recibe el aviso de cada versión nueva.

## 1.0.1 (2026-12-13)

Arreglo del botón «Menú de KOReader» del menú de arriba. Para actualizar, reemplaza la carpeta `hearth.koplugin` de `koreader/plugins/` por la de `hearth.koplugin-1.0.1.zip` y reinicia KOReader; tus vistas y ajustes se conservan.

### Corregido
- **«Menú de KOReader» ya no deja toques sueltos.** KOReader arma su menú la primera vez que lo abre; con muchos plugins y recién despertado el Kindle, tardó 3 s sin que nada cambiara en pantalla. Los toques que se hacían mientras tanto caían después en las pestañas de su menú, y la de carpetas cerraba el libro.
  - Ahora el menú de Hearth se quita en cuanto lo tocas.
  - Los toques que haces mientras KOReader arma el suyo, y hasta un momento después de que aparece, se descartan, como hace KOReader tras una búsqueda lenta en el diccionario.
  - Ya abierto su menú, un toque en la pestaña de carpetas sigue cerrando el libro, como en KOReader.

## 1.0.0 (2026-12-11)

Primera versión de Hearth, una pantalla de inicio acogedora para KOReader, pensada para el Kindle Basic 2024. Para instalarla, descomprime `hearth.koplugin-1.0.0.zip` dentro de la carpeta `koreader/plugins/` del lector y reinicia KOReader: Hearth se abre solo. Probada en KOReader v2026.07.1.

### Añadido
- **Hearth es la pantalla de inicio** (hito M9): se abre solo al arrancar KOReader y cada vez que un libro vuelve al explorador, sea con «Salir del libro», con el botón del explorador del menú de KOReader, con el gesto o al terminar el libro.
  - Se abre a la vez que el explorador, así que este no se ve ni un momento.
  - Respeta «Iniciar con» de KOReader: si arranca con el historial, los favoritos o los atajos de carpetas, esa ventana se abre encima; con «último libro», Hearth sale al cerrarlo.
  - El botón de carpetas de la biblioteca, desde un libro, deja el explorador de KOReader a la vista, y la casita de arriba a la izquierda regresa a Hearth. Al mantenerla pulsada sigue saliendo el menú de carpetas de KOReader.
  - Se apaga en *Herramientas → Hearth → Hearth como pantalla de inicio*; entonces la casita vuelve a ir a la carpeta de inicio y «Salir del libro» sigue abriendo Hearth.
- Número de versión: `VERSION` en `_meta.lua`, el único lugar donde se escribe; se ve en *Gestión de plugins → Hearth* de KOReader. `make release` arma `dist/hearth.koplugin-<versión>.zip` y `dist/notas-<versión>.md`, con la parte de este archivo de esa versión, y se niega si esa parte falta; `spec/version_spec.lua` también lo vigila.
- Con el registro de depuración de KOReader, «Hearth: home screen painted in N ms» y «Hearth: library painted in N ms» dicen cuánto tardan en abrir el inicio y la biblioteca hasta quedar pintados (regla E3); `make smoke` muestra el más lento de cada uno.
- Menú de arriba y fondos de pantalla (hito M8), como en las demos:
  - **menú de arriba en el inicio**: se abre con la pestaña de arriba al centro o deslizando hacia abajo desde el borde de arriba. La hora y la fecha (si cabe entera), la batería, **«Menú de KOReader»**, que abre el menú del explorador sobre Hearth, y la X; el brillo con − / +, 12 segmentos que se tocan y el valor; «Modo oscuro», «Wi-Fi» y «Girar». Se cierra con la X, deslizando hacia arriba o tocando debajo;
  - **menú de arriba en los libros**: un toque arriba, o deslizar hacia abajo, abre el de Hearth en lugar del de KOReader, con la tarjeta del libro: portada, título, autor, capítulo, la barra con el % y **«Salir del libro»** en la misma fila (vuelve a Hearth), «pág. X de Y · quedan N páginas del capítulo (≈ tiempo)» y «Hoy llevas N min · racha de N días». Su botón **«Menú de KOReader»** abre el de siempre. Se apaga en *Herramientas → Hearth → Menú de arriba de Hearth en los libros*, y entonces el libro abre el de KOReader como antes;
  - **fondos de pantalla**: en el modo edición, «Vista» → «Fondo de pantalla» abre el selector con «General», «Ninguno» y los once de serie en miniatura, 8 por página con flechas. Cada vista puede tener el suyo o usar el general, y «Usar en todas las vistas» lo pone en todas;
  - **tus fondos**: copia una imagen PNG o JPG a `koreader/settings/hearth/wallpapers/` y aparece sola en el selector, sin reiniciar. Si además copias `nombre-noche.png`, se usa en modo oscuro. Los archivos de más de 4 MB se saltan (`tools/make-wallpaper.sh` deja uno ligero);
  - con un fondo, el título de la vista, sus botones y los puntos van en pastillas, para que se lean sobre cualquier imagen; en el modo edición, una banda lisa arriba y las casillas libres con el color del fondo;
  - al girar la pantalla, el inicio se vuelve a dibujar con el tamaño nuevo;
  - la entrada «Hearth» del menú de Herramientas es ahora un submenú: «Abrir Hearth», «Biblioteca de Hearth» y el interruptor del menú de arriba;
  - dos iconos nuevos: el del menú de KOReader y el de salir.
- `make smoke` tiene una fase nueva, `menu`: abre el menú con la pestaña y deslizando, sube la luz, prende y apaga el modo oscuro, elige un fondo de serie y uno copiado a la carpeta de los tuyos (con su imagen de noche y un archivo oculto que no debe salir), lo pone en todas las vistas, gira la pantalla dos veces, abre el menú dentro de un libro, abre el de KOReader, sale del libro de vuelta a Hearth y comprueba que, apagado, el libro abre el de KOReader.
- Pruebas de los fondos (lista, parejas de noche, ocultos, tamaño, cuál muestra cada vista, cubrir la pantalla, páginas) y de los segmentos de la luz en el Kindle (0-24) y en el escritorio (0-100) (`spec/wallpapers_spec.lua`); del fondo y el menú en los ajustes (`spec/store_spec.lua`, `spec/schema_spec.lua`).

- Refinamiento (hito M7), como en su demo:
  - **Ficha del libro**: desde la hoja de un libro de la biblioteca, una pantalla con su portada, título, autor, serie, avance y estado (Leyendo, En pausa, Terminado); «Tu lectura» con el tiempo, los días y la última vez, del plugin Estadísticas; la **sinopsis** de los datos del libro, sin abrirlo, con «Leer toda» en una hoja que pasa páginas; la **reseña**, cinco estrellas y unas palabras escritas con el teclado de KOReader, guardadas donde las guarda KOReader; el formato, el tamaño y el idioma del archivo; «Todos los detalles» (la información de KOReader) y «Continuar leyendo» o «Empezar a leer». La estrella de arriba lo pone en favoritos;
  - **hoja de metas** con − / + y metas rápidas (15, 30, 45, 60 y 90 minutos al día; 12, 24, 30 y 52 libros al año), con lo que llevas hoy o este año; se abre desde «Ajustes» o tocando «Meta del año»;
  - widget **«Acceso»** (de 1×1 a 2×2): un botón para cualquier acción de KOReader o de un plugin instalado, elegida en el mismo menú que los gestos, con nombre propio (al elegir la acción se sugiere uno, como «Vista de calendario») y uno de 28 iconos de Hearth. Al añadirlo se abre su editor; si el nombre ocupa dos líneas, el icono se achica un poco para que quepa;
  - widget **«Plugin»** (de 1×1 a 2×2), aparte de «Acceso»: abre uno de tus plugins, elegido en «Tus plugins», que son los «Plugins de usuario» de KOReader (los que instalaste tú), con nombre e icono propios. Si tienes más de cinco, «Tus plugins» muestra flechas a los lados y un punto por página, como la biblioteca y las vistas, con «Página 1 de 2: toca las flechas o desliza para ver más». Si el plugin tiene una sola entrada en el menú de KOReader, se abre directo; si tiene varias opciones, se abre su menú, el mismo de KOReader. Un plugin sin menú sale en gris y no se puede elegir;
  - **«Accesos rápidos» editables**: hasta 6 botones que se ordenan, editan (qué abren, nombre e icono), quitan y añaden; cada botón abre una acción de KOReader o uno de tus plugins («Abre»);
  - **4 iconos nuevos** (plugin, juego, cuadrícula y música): 32 en total;
  - la **estantería «Favoritos»** abre la biblioteca de Hearth con el filtro «Favoritos», no la colección de KOReader; también hay una acción nueva, «Favoritos de Hearth», para los gestos y los accesos;
  - **«Adorno con frase»** (antes «Gatito con frase»): gato, taza, vela, planta o libros, y frases propias que se añaden con el teclado o se quitan; un toque pasa a la siguiente.
- `make smoke` tiene una fase nueva, `refine`, que edita los accesos rápidos, añade un «Acceso» con una acción del plugin Estadísticas y lo toca, cambia la figura y las frases del adorno y guarda una meta rápida; la de la biblioteca abre la ficha de un libro con sinopsis, la lee entera, le pone cuatro estrellas y una reseña y abre «Todos los detalles».
- **40 iconos más** para los botones: 72 en total, en tres páginas de 24 (libros y lectura; el Kindle y la red; plugins, juegos y cosas acogedoras), con flechas y un punto por página. El editor abre en la página del icono elegido.
- **Fondos de pantalla de serie**, listos para el hito M8: los cuatro de la demo (lunares, ramitas, rayas y noche) y siete nuevos (cuadros, hojas, gatitos, tazas, olas, papel y estantes), en `assets/wallpapers/`: 1072×1448, en los 16 grises del e-ink y de 8 a 20 KB cada uno. Sus dibujos están en `tools/wallpapers/` y `make wallpapers` los vuelve a convertir. Todavía no se pueden elegir.
- `tools/make-wallpaper.sh IMAGEN [SALIDA.png] [ANCHOxALTO] [--soft]` convierte una foto o un dibujo en un fondo para el Kindle: la recorta desde el centro al tamaño de la pantalla y la pasa a 16 grises (las fotos con difuminado, para que conserven sus tonos). `--soft` la aclara para que no compita con los widgets. Necesita ImageMagick y, para SVG, `rsvg-convert`.
- `make smoke` tiene otra fase, `plugins`, con tres plugins de usuario de prueba (`tools/smoke-plugins/`) y tres de relleno para que «Tus plugins» tenga dos páginas, que pasa con las flechas; al botón de música le pone los audífonos, de la tercera página de iconos: pone uno en un botón de «Accesos rápidos» y otro en un widget «Plugin», comprueba que el que no tiene menú no se puede elegir, abre los dos (uno directo y otro con su menú) y abre la biblioteca en «Favoritos» desde la estantería.
- Pruebas de los accesos, de los botones con un plugin, del adorno, de los datos de la ficha y de los iconos (`spec/m7_config_spec.lua`).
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

### Corregido
- Al salir de un libro, en el Kindle, la pantalla de inicio se volvía a armar y a pintar con un refresco completo, un parpadeo de más, cuando el explorador nuevo se reacomodaba sin que la pantalla girara. Ahora solo se reacomoda si cambia el tamaño o el giro.
- `make deploy` y `make release` ya no copian al Kindle ni al zip lo que git ignora, como las carpetas `.sdr` que KOReader deja junto a un archivo de la carpeta del plugin abierto como documento: los dos preparan antes una copia con `tools/stage-plugin.sh`.
- Un ajuste general que se quitaba (por ejemplo el fondo general al elegir «Ninguno») se quedaba en `settings/hearth.lua`: ahora se borra al guardar.
- En el Kindle, el icono de un botón relleno («Modo oscuro» y «Wi-Fi» encendidos, y antes «Salir del libro» o el icono elegido en el editor de un acceso) salía como un cuadro blanco con el dibujo negro. Ahora el icono se pinta del color del texto del botón, como KOReader pinta las letras, sin invertir su cuadro.

### Cambiado
- «Información del libro» en la hoja de un libro de la biblioteca es ahora «Ficha del libro»; la información de KOReader sigue a un toque, en «Todos los detalles».
- Las metas ya no usan el selector de números de KOReader, sino la hoja de metas de Hearth.
- Las fases del modo edición de `make smoke` pasan a `tools/smoke-edit.lua`, y todas las fases reciben los mismos ayudantes.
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
- Hito M9, lo esencial: Hearth sale al arrancar KOReader y al salir de un libro, sin que se vea el explorador antes, y la casita del explorador regresa a Hearth (2026-12-11). Medido hasta quedar pintado: el inicio, 790 ms al arrancar KOReader y 255-342 ms al salir de un libro; la biblioteca, 317-428 ms con 16 libros. Ya no hay un segundo dibujo al salir de un libro.
- Hito M8: el menú de arriba funciona en el inicio y dentro de un libro; tras la primera prueba se corrigió el icono de los botones rellenos y se añadió «Menú de KOReader» al menú del inicio (2026-12-10). Falta probar un fondo propio copiado al Kindle.
