#!/usr/bin/env bash
# Prueba de humo en KOReader de escritorio: abre Hearth con un perfil desechable
# (.koreader-smoke/), hace capturas en .koreader-smoke/shots/ y se cierra sola.
# Uso: tools/smoke.sh [idioma]   (por defecto "es"; "C" = inglés)
set -euo pipefail
cd "$(dirname "$0")/.."

lang="${1:-es}"
home="$PWD/.koreader-smoke"
rm -rf "$home"
mkdir -p "$home/plugins" "$home/patches" "$home/shots" "$home/books"
ln -s "$PWD/hearth.koplugin" "$home/plugins/hearth.koplugin"
cp tools/dev-patch-no-kobo-probe.lua "$home/patches/1-hearth-dev-no-kobo-probe.lua"
cp tools/smoke-patch.lua "$home/patches/2-hearth-smoke.lua"
# debug = true shows Hearth's logger.dbg lines (koreader/reader.lua:73).
printf 'return {\n    ["language"] = "%s",\n    ["debug"] = true,\n}\n' "$lang" > "$home/settings.reader.lua"

export KO_HOME="$home" HEARTH_SMOKE_SHOTS="$home/shots"
export EMULATE_READER_W=1072 EMULATE_READER_H=1448 EMULATE_BW_SCREEN=1
# No window on screen, and the exact Kindle size even under a tiling window manager.
export SDL_VIDEO_DRIVER="${SDL_VIDEO_DRIVER:-offscreen}"

# Passing a folder opens the file browser directly, skipping the quick start guide
# (koreader/reader.lua:250).
timeout 90 koreader "$home/books" > "$home/koreader.log" 2>&1 || true

if ! grep -q "Hearth smoke: done" "$home/koreader.log"; then
    echo "La prueba no terminó. Registro: $home/koreader.log" >&2
    grep -nE "Hearth|ERROR|Error when loading|traceback" "$home/koreader.log" >&2 || true
    exit 1
fi
if grep -nE "Error when loading.*hearth|hearth.koplugin.*(error|traceback)" "$home/koreader.log"; then
    exit 1
fi
expect() {
    if ! grep -q "$1" "$home/koreader.log"; then
        echo "Falló: no aparece «$1» en $home/koreader.log" >&2
        grep -n "Hearth smoke" "$home/koreader.log" >&2
        exit 1
    fi
}
expect "Hearth smoke: on top after the action: hearth_home"
expect "Hearth smoke: on top after closing: filemanager"
echo "Prueba de humo correcta. Capturas en $home/shots/"
