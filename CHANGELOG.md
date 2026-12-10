# Cambios

## Sin publicar

### Añadido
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
  - cada widget se ve como una tarjeta con su nombre y su tamaño, hasta que se programe en los hitos M3 y M5;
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
