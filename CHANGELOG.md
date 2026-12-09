# Cambios

## Sin publicar

### Añadido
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
