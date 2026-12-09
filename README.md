# Hearth

Una pantalla de inicio acogedora para [KOReader](https://github.com/koreader/koreader): vistas que se pasan con el dedo, widgets en una cuadrícula para tus libros y tus estadísticas, y fondos de pantalla. Está pensada para el Kindle Basic 2024 y se adapta a otras pantallas.

> Estado: **hito M1**, el esqueleto. Abre una pantalla de bienvenida desde *Herramientas → Hearth*.

## Instalar en el Kindle

1. Copia la carpeta `hearth.koplugin` a `koreader/plugins/`. Con el Kindle conectado por USB: `make deploy`.
2. Reinicia KOReader.
3. Ábrelo desde *Herramientas → Hearth* o asigna la acción «Abrir Hearth» a un gesto.

## Desarrollar

Necesitas `luajit`, `luacheck`, `busted`, `stylua`, `lua-language-server` y, para probar en el escritorio, `koreader-bin` (AUR).

```bash
git submodule update --init --depth 1 koreader   # código de KOReader para comprobar las APIs
make check                                       # todo lo automático
make smoke                                       # prueba en KOReader de escritorio, sin ventana
make run                                         # KOReader de escritorio con Hearth
```

Lee `docs/REGLAS.md` antes de tocar el código.

## Licencia

AGPL-3.0, la misma que KOReader.
