# Cambios

## Sin publicar

### Añadido
- Esqueleto del plugin (hito M1):
  - entrada «Hearth» en el menú Herramientas;
  - acción «Abrir Hearth» para asignarla a un gesto;
  - pantalla de bienvenida a pantalla completa con el estilo B.
- Traducciones propias (inglés y español), tokens de diseño y estilos de texto.
- Herramientas: `make check` (StyLua, sintaxis LuaJIT, luacheck, busted), `make smoke`, `make run`, `make deploy` y `make release`.
- `make smoke`: prueba automática en KOReader de escritorio, sin ventana, que abre Hearth con la acción, comprueba que queda arriba, lo cierra y guarda capturas.
- Arreglo, solo para desarrollo, para KOReader de escritorio en CachyOS, que se confundía con un Kobo por `/usr/bin/hwdetect`.
- Tests:
  - todo texto tiene traducción;
  - todo `require` existe en la versión de KOReader fijada;
  - no se nombra ningún otro plugin de inicio.
