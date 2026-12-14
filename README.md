# Hearth

Una pantalla de inicio acogedora para [KOReader](https://github.com/koreader/koreader): vistas que se pasan con el dedo, widgets en una cuadrícula para tus libros y tus estadísticas, y fondos de pantalla. Está pensada para el Kindle Basic 2024 y se adapta a otras pantallas.

> Estado: **versión 1.0**. Funciona en el Kindle; desde aquí solo se corrigen errores.

## Qué hace

- **Vistas que se pasan con el dedo**, con puntos abajo y cambio instantáneo, sin animaciones que dejen fantasmas en la tinta electrónica.
- **Widgets en una cuadrícula** (4×6 de serie, de 2 a 6 columnas y de 3 a 8 filas), cada uno del tamaño que quieras:
  - libros: leyendo ahora con «Continuar leyendo», recientes y la estantería de favoritos, que abre la biblioteca en «Favoritos»;
  - estadísticas, con los números del plugin Estadísticas de KOReader: lectura de hoy con su meta, racha con calendario, esta semana y meta del año; las metas se cambian en una hoja con − / + y metas rápidas;
  - sistema: reloj y fecha, batería y Wi-Fi; **accesos rápidos** editables (hasta 6 botones, cada uno con su nombre y su icono); **«Acceso»**, un botón para cualquier acción de KOReader, la misma lista de los gestos; y **«Plugin»**, un botón que abre uno de los plugins que instalaste tú (un juego, un reproductor de música…);
  - inspiración: el subrayado del día, una nota rápida y un adorno con frase (gato, taza, vela, planta o libros, y tus propias frases).
- **Modo edición en pantalla**: mantén pulsado para añadir, mover, cambiar de tamaño o quitar widgets, y para crear, renombrar, ordenar o borrar vistas.
- **Biblioteca** con todos los libros de tu carpeta de inicio: portadas o lista, filtros (leyendo, por leer, terminados, favoritos), orden, búsqueda sin acentos y una hoja con el estado de cada libro.
- **Ficha del libro**: portada, avance, estado, tu tiempo de lectura, la sinopsis sin abrir el libro y tu reseña con estrellas y unas palabras, guardada donde la guarda KOReader.
- **Menú de arriba**, con la pestaña de arriba o deslizando hacia abajo: brillo, modo oscuro, Wi-Fi, girar y «Menú de KOReader», que abre el de siempre. Dentro de un libro sale en lugar del de KOReader, con la portada, el capítulo, el % y lo que queda, y «Salir del libro»; ahí se puede apagar.
- **Fondos de pantalla**: once de serie y los tuyos, que basta con copiar a `koreader/settings/hearth/wallpapers/` (y `nombre-noche.png` para el modo oscuro). Uno general y, si quieres, otro por vista.
- **Es tu pantalla de inicio**: se abre sola al arrancar KOReader y al cerrar un libro, y la casita del explorador de archivos regresa a ella. Respeta «Iniciar con» de KOReader y se puede apagar.
- En español y en inglés, y funciona sola: no necesita ningún otro plugin de pantalla de inicio ni de estantería.

## Instalar

1. Descarga `hearth.koplugin-<versión>.zip` de la última versión, en [Releases](../../releases).
2. Descomprímelo dentro de la carpeta `koreader/plugins/` del lector, de modo que quede `koreader/plugins/hearth.koplugin/`. Un Kindle reciente solo se ve por USB si está fuera de KOReader.
3. Reinicia KOReader: Hearth se abre solo. Si tienes otro plugin de pantalla de inicio, desactívalo en *Gestión de plugins* para que no se encimen.

Si KOReader inicia con el historial, los favoritos o los atajos de carpetas («Iniciar con»), esa ventana se abre encima de Hearth; para ver Hearth directo, elige «Explorador de archivos». Hearth también se abre desde *Herramientas → Hearth → Abrir Hearth*, y las acciones «Abrir Hearth» y «Biblioteca de Hearth» se pueden poner en un gesto.

## Desarrollar

Necesitas `luajit`, `luacheck`, `busted`, `stylua`, `lua-language-server` y, para probar en el escritorio, `koreader-bin` (AUR).

```bash
git submodule update --init --depth 1 koreader   # código de KOReader para comprobar las APIs
make check                                       # todo lo automático
make smoke                                       # prueba en KOReader de escritorio, sin ventana
make run                                         # KOReader de escritorio con Hearth
make deploy                                      # copia al Kindle por USB (MTP), fuera de KOReader
```

Para publicar una versión: cambia la línea `version = "…"` de `hearth.koplugin/_meta.lua`, escribe su parte «## X.Y.Z (fecha)» en `CHANGELOG.md` y haz commit; `make release` deja en `dist/` el zip y las notas, que se publican con `gh release create vX.Y.Z dist/hearth.koplugin-X.Y.Z.zip --title "Hearth X.Y.Z" --notes-file dist/notas-X.Y.Z.md`.

Lee `docs/REGLAS.md` antes de tocar el código. Lo que falta y cómo dejar el proyecto listo para que lo mantenga cualquier persona está en `docs/HOJA-DE-RUTA.md`.

## Licencia

AGPL-3.0, la misma que KOReader.
