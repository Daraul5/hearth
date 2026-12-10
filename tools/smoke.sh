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
# Two small sample books (fictional titles), for the history, the current book and favorites.
python3 -I tools/sample-epub.py "$home/books/letters-from-the-lighthouse.epub" "Letters from the Lighthouse" "Tomás Herrera"
python3 -I tools/sample-epub.py "$home/books/the-garden-of-hours.epub" "The Garden of Hours" "Ana Lucía Ríos"
# debug = true shows Hearth's logger.dbg lines (koreader/reader.lua:73). home_dir is the folder
# of the library: on the desktop it would otherwise be the whole $HOME
# (koreader/frontend/device/sdl/device.lua:70).
printf 'return {\n    ["language"] = "%s",\n    ["debug"] = true,\n    ["home_dir"] = "%s",\n}\n' \
    "$lang" "$home/books" > "$home/settings.reader.lua"

export KO_HOME="$home" HEARTH_SMOKE_SHOTS="$home/shots" HEARTH_SMOKE_BOOKS="$home/books"
export HEARTH_SMOKE_TOOLS="$PWD/tools"
export EMULATE_READER_W=1072 EMULATE_READER_H=1448 EMULATE_BW_SCREEN=1
# No window on screen, and the exact Kindle size even under a tiling window manager.
export SDL_VIDEO_DRIVER="${SDL_VIDEO_DRIVER:-offscreen}"

# Runs KOReader once with the given phase of tools/smoke-patch.lua; its log goes to
# $home/koreader-<phase>.log. Passing a folder opens the file browser directly, skipping
# the quick start guide (koreader/reader.lua:250).
run_phase() {
    log="$home/koreader-$1.log"
    HEARTH_SMOKE_PHASE="$1" timeout 120 koreader "$home/books" > "$log" 2>&1 || true
    if ! grep -q "Hearth smoke: done" "$log"; then
        echo "La fase «$1» no terminó. Registro: $log" >&2
        grep -nE "Hearth|ERROR|Error when loading|traceback" "$log" >&2 || true
        exit 1
    fi
    if grep -nE "Error when loading.*hearth|hearth.koplugin.*(error|traceback)" "$log"; then
        exit 1
    fi
}
# Checks that the lines appear in the log, in this order.
expect_in_order() {
    if ! WANT="$(printf '%s\n' "$@")" awk '
        BEGIN { n = split(ENVIRON["WANT"], lines, "\n"); i = 1 }
        i <= n && index($0, lines[i]) { i++ }
        END { if (i <= n) { print "Falló: no aparece «" lines[i] "»"; exit 1 } }
    ' "$log" >&2; then
        echo "Registro: $log" >&2
        grep -n "Hearth smoke" "$log" >&2
        exit 1
    fi
}

run_phase first
expect_in_order \
    "Hearth smoke: on top while reading: reader" \
    "Hearth smoke: highlight added on page" \
    "Hearth smoke: on top after the action: hearth_home" \
    "Hearth smoke: view after opening: 1" \
    "Hearth smoke: view after swipe west: 2" \
    "Hearth smoke: view after swipe west: 3" \
    "Hearth smoke: view after swipe west at the end: 3" \
    "Hearth smoke: view after tapping the middle dot: 2" \
    "Hearth smoke: on top after closing: filemanager"

if [[ ! -f "$home/settings/hearth.lua" ]]; then
    echo "Falló: Hearth no guardó $home/settings/hearth.lua" >&2
    exit 1
fi

# Same profile, new KOReader: Hearth must open on the view it was left on.
# Then "Continue reading" must open the last book read.
run_phase restart
expect_in_order \
    "Hearth smoke: view after opening: 2" \
    "Hearth smoke: view after swipe east: 1" \
    "Hearth smoke: button found: History: yes" \
    "Hearth smoke: on top after history: history" \
    "Hearth smoke: on top after closing history: hearth_home" \
    "Hearth smoke: button found: Continue reading: yes" \
    "Hearth smoke: on top after continue: reader" \
    "Hearth smoke: book in the reader: the-garden-of-hours.epub" \
    "Hearth smoke: on top after closing: filemanager"
# Every widget at its smallest and largest sizes, for the screenshots g1-g10.
cp tools/smoke-gallery.lua "$home/settings/hearth.lua"
run_phase gallery
expect_in_order "Hearth smoke: on top after closing: filemanager"

# Edit mode, from fresh settings: the milestone M4 check (a 3×4 widget in a new view).
rm "$home/settings/hearth.lua"
run_phase edit
expect_in_order \
    "Hearth smoke: view after opening: 1" \
    "Hearth smoke: edit after the long press: w2 moving=false sheet=none" \
    "Hearth smoke: edit after Move: w2 moving=false sheet=none toast=shown" \
    "Hearth smoke: edit after tapping it again: none moving=false sheet=none" \
    "Hearth smoke: edit after View: none moving=false sheet=view" \
    "Hearth smoke: view after New view: 2" \
    "Hearth smoke: button found: Reading now: yes" \
    "Hearth smoke: widgets after adding: 4 views: current_book 1,1 4x3 (" \
    "Hearth smoke: widgets after resizing: 4 views: current_book 1,1 3x4 (" \
    "Hearth smoke: edit after Move: w14 moving=true sheet=none" \
    "Hearth smoke: widgets after moving: 4 views: current_book 2,3 3x4 (" \
    "Hearth smoke: edit after Done: off" \
    "Hearth smoke: on top after closing: filemanager"

# The new view survives a restart; then it is renamed and deleted.
run_phase edit-restart
expect_in_order \
    "Hearth smoke: view after opening: 2" \
    "Hearth smoke: widgets after the restart: 4 views: current_book 2,3 3x4 (" \
    "Hearth smoke: edit after the long press: none moving=false sheet=none" \
    "Hearth smoke: button found: view name: yes" \
    "Hearth smoke: text input open: yes" \
    "Hearth smoke: widgets after renaming: 4 views: current_book 2,3 3x4 (Por la noche)" \
    "Hearth smoke: button found: Delete view: yes" \
    "Hearth smoke: view after deleting: 1" \
    "Hearth smoke: widgets after deleting: 3 views: " \
    "Hearth smoke: on top after closing: filemanager"

# The library (milestone M5), with 14 more books: two pages of covers, three of the list.
while IFS='|' read -r file title author; do
    python3 -I tools/sample-epub.py "$home/books/$file.epub" "$title" "$author"
done <<'BOOKS'
a-house-of-paper-birds|A House of Paper Birds|Carmen Olmedo
a-map-of-quiet-rivers|A Map of Quiet Rivers|Marta Ibáñez
a-quiet-winter-kitchen|A Quiet Winter Kitchen|Rosa Méndez
autumn-tea-for-two|Autumn Tea for Two|Julián Ortega
beneath-the-linden-tree|Beneath the Linden Tree|Sofía Durán
candles-in-the-attic|Candles in the Attic|Pablo Cienfuegos
dust-on-the-windowsill|Dust on the Windowsill|Ramón Aguilar
evenings-at-the-harbor|Evenings at the Harbor|Inés Valdés
ink-and-snowfall|Ink and Snowfall|Andrés Peña
moss-on-the-old-wall|Moss on the Old Wall|Diego Treviño
the-cat-who-read-at-night|The Cat Who Read at Night|Elena Márquez
the-fox-and-the-lantern|The Fox and the Lantern|Héctor Salinas
the-keeper-of-small-things|The Keeper of Small Things|Lucía Fernández
the-orchard-letters|The Orchard Letters|Tomás Herrera
BOOKS
run_phase library
expect_in_order \
    "Hearth smoke: on top after Library: hearth_library" \
    "Hearth smoke: library after opening: 16 of 16 books, page 1 of 2, grid all recent sheet=none" \
    "Hearth smoke: library after swipe west: 16 of 16 books, page 2 of 2, grid all recent" \
    "Hearth smoke: library after Reading: 2 of 16 books, page 1 of 1, grid reading recent" \
    "Hearth smoke: library after the sort button: 16 of 16 books, page 1 of 2, grid all recent sheet=sort" \
    "Hearth smoke: library after Title: 16 of 16 books, page 1 of 2, grid all title sheet=none" \
    "Hearth smoke: library after the list button: 16 of 16 books, page 1 of 3, list all title" \
    "Hearth smoke: library after the long press: 16 of 16 books, page 1 of 3, list all title sheet=book a-house-of-paper-birds.epub" \
    "Hearth smoke: status saved by KOReader: abandoned" \
    "Hearth smoke: favorite saved: true" \
    "Hearth smoke: book information over the library: true" \
    "Hearth smoke: library after searching zzzz: 0 of 16 books, page 1 of 1, list all title sheet=none search=zzzz" \
    "Hearth smoke: library after Clear the search: 16 of 16 books" \
    "Hearth smoke: library after searching rios: 1 of 16 books, page 1 of 1, list all title sheet=none search=rios" \
    "Hearth smoke: on top after tapping the book: reader" \
    "Hearth smoke: book in the reader: the-garden-of-hours.epub" \
    "Hearth smoke: on top after closing: filemanager"
grep -ho "Hearth: library of .*" "$log" | sed 's/^/Tiempo de carga: /'

# Stats and inspiration (milestone M6), from fresh settings: the numbers must be the Statistics
# plugin's, and the highlight of the day opens its book at the highlight.
rm "$home/settings/hearth.lua"
run_phase stats
expect_in_order \
    "Hearth smoke: reading days written" \
    "Hearth smoke: stats match the Statistics plugin: yes" \
    "Hearth smoke: streak 4, best 7" \
    "Hearth smoke: finished this year: 2" \
    "Hearth smoke: on top after Reading today: reading progress" \
    "Hearth smoke: on top after Streak: calendar" \
    "Hearth smoke: on top after closing the calendar: hearth_home" \
    "Hearth smoke: button found: Settings: yes" \
    "Hearth smoke: on top after Settings: number picker" \
    "Hearth smoke: yearly goal: 12" \
    "Hearth smoke: note input open: yes" \
    "Hearth smoke: note: Buy jasmine tea" \
    "Hearth smoke: phrase: 2" \
    "Hearth smoke: on top after the highlight: reader" \
    "Hearth smoke: book in the reader: the-garden-of-hours.epub" \
    "Hearth smoke: at the highlight: yes" \
    "Hearth smoke: on top after closing: filemanager"
grep -ho "Hearth: reading stats read in .*" "$log" | head -1 | sed 's/^/Estadísticas: /'

if grep -n "Hearth: widget .* failed to build" "$home"/koreader-*.log; then
    echo "Falló: un widget no se pudo dibujar" >&2
    exit 1
fi

echo "Prueba de humo correcta. Capturas en $home/shots/"
