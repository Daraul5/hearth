# Hearth: instrucciones para trabajar en este repositorio

Hearth (`hearth.koplugin`) es una pantalla de inicio para KOReader, pensada para un Kindle Basic 2024 (1072×1448, 300 ppi). Las reglas completas están en `docs/REGLAS.md` y la arquitectura, en `docs/ARQUITECTURA.md`.

## Antes de escribir código

- **El código de KOReader manda (A8).** Toda API se comprueba en `koreader/`, el submódulo fijado a la versión del Kindle, con `rg`. Lo ya comprobado está en `docs/KOREADER.md`; amplíalo cuando compruebes algo nuevo.
- **Independencia (A7).** Nada de SimpleUI, Bookshelf ni Kindle Cozy: ni `require`, ni ajustes, ni recursos, ni código copiado. `spec/independence_spec.lua` lo vigila.
- **Diseño:** el estilo B (Rincón) de las demos. Colores, medidas y fuentes salen solo de `hearth/theme/` (C1-C3).

## Reglas que más se olvidan

- `require` propios siempre como `"hearth/…"` (A1), en el orden de A5.
- Medidas con `Tokens.px(n)`, donde `n` son píxeles de las demos (C2). Nunca píxeles a mano.
- Nadie llama a `UIManager:setDirty` ni pasa tipos de refresco salvo `hearth/core/refresh.lua` (C5).
- Solo Lua 5.1/LuaJIT: nada de `//`, operadores de bits, `utf8` ni `<const>` (B6).
- Todo texto visible con `_()` y su traducción en `hearth/locale/es.lua` (F1, F2). `T` es `require("ffi/util").template`; los tokens de diseño se llaman `Tokens`.
- En el explorador de archivos, `self.ui.document` es `nil` (E4).
- Nunca se escriben datos dentro de `hearth.koplugin/` (E5).

## Comandos

```bash
make check    # formato + sintaxis LuaJIT + luacheck + busted: obligatorio antes de dar algo por hecho
make fmt      # formatea con StyLua
make smoke    # prueba sin ventana: lee dos libros de prueba, abre Hearth, desliza, toca un punto,
              # reinicia y comprueba la vista, toca «Historial» y «Continuar leyendo», dibuja una
              # galería con cada widget en varios tamaños, recorre el modo edición (vista nueva,
              # widget 3×4, renombrar y borrar) y la biblioteca con 16 libros (páginas, filtro,
              # orden, lista, hoja y ficha de un libro con sinopsis y reseña, búsqueda, abrir), las
              # estadísticas (compara con el plugin Estadísticas, hoja de metas, nota, adorno,
              # subrayado del día), los editores de M7 (accesos rápidos, «Acceso» con una acción
              # de un plugin, adorno, meta rápida) y tus plugins (tres de prueba en
              # tools/smoke-plugins/: un acceso y un widget «Plugin» que los abren, y la
              # estantería que abre «Favoritos») y el menú de arriba y los fondos de M8 (luz,
              # modo oscuro, un fondo de serie y uno copiado con su imagen de noche, girar, el
              # menú dentro de un libro, «Menú de KOReader» y «Salir del libro») y el inicio de M9
              # (Hearth al arrancar y tras un libro sin parpadeo, no sobre las carpetas ni apagado,
              # la casita del explorador y el historial de «Iniciar con» a la vista); capturas en
              # .koreader-smoke/shots/
make run      # KOReader de escritorio a 1072×1448 con un perfil de prueba limpio (.koreader-home/)
make deploy   # copia al Kindle por MTP con kindle-mtp, solo lo que git no ignora
make wallpapers  # convierte tools/wallpapers/*.svg en los PNG de assets/wallpapers/ (ImageMagick)
```

## Commits

Conventional Commits, en inglés y en imperativo, en ramas `feat/…` o `fix/…` (G1). **Nunca** lleva líneas `Co-Authored-By` ni otras de atribución. Solo se hace commit cuando el usuario lo pide, después de probar. Cada commit se sube enseguida a GitHub: la rama y, por avance rápido, `main`.

## Al terminar una tarea

Termina con el informe honesto de G3: sintaxis, luacheck, busted, escritorio, Kindle y las APIs verificadas con `archivo:línea`. Nunca digas que algo funciona en el Kindle sin haberlo probado allí.
