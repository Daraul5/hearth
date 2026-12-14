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
# Three user plugins, as if downloaded, for the "plugins" phase (tools/smoke-plugins.lua), and
# three more with one entry each, so that "Your plugins" has a second page.
for plugin in tools/smoke-plugins/*.koplugin; do
    ln -s "$PWD/$plugin" "$home/plugins/$(basename "$plugin")"
done
for extra in books clock notes; do
    dir="$home/plugins/hearthsmoke$extra.koplugin"
    mkdir -p "$dir"
    printf 'return { fullname = "Smoke %s", description = "Filler for the smoke test." }\n' \
        "$extra" > "$dir/_meta.lua"
    sed "s/hearthsmokegame/hearthsmoke$extra/g; s/Smoke game/Smoke $extra/; s/game opened/$extra opened/" \
        tools/smoke-plugins/hearthsmokegame.koplugin/main.lua > "$dir/main.lua"
done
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
# Every widget at its smallest and largest sizes, for the screenshots g1-g11.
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
# The book whose sheet the library phase opens has a synopsis longer than its card (milestone
# M7), as Calibre writes one: a few paragraphs.
synopsis="$(cat <<'TEXT'
In a narrow house at the end of a rainy street, Clara folds paper birds every evening and hangs them from the ceiling of her late grandmother's sewing room. Each bird carries a word she could not say aloud during the long winter, and by spring the room is so full of them that the light comes in white and trembling.

When a letter arrives from a cousin she has never met, asking about a box of photographs her grandmother promised to keep, Clara begins to open drawers that have stayed shut for thirty years. She finds recipes written in two languages, a map of a village that no longer exists, and a bundle of birds folded by another pair of hands.

The search takes her across the city on slow trams and into kitchens where strangers remember her grandmother better than she does: a baker who still keeps her favorite tin, a retired teacher who learned to fold birds from her, a widower who never returned a borrowed umbrella. Little by little, the paper birds begin to tell a second story, older than her own.

A House of Paper Birds is a quiet novel about inheritance, about the things families say with their hands instead of their voices, and about the courage it takes to open a window in a room that has been closed for too long. It is a book to read with a cup of tea, on an afternoon with nowhere to be.
TEXT
)"
python3 -I tools/sample-epub.py "$home/books/a-house-of-paper-birds.epub" "A House of Paper Birds" \
    "Carmen Olmedo" "$synopsis"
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
    "Hearth smoke: on top after Book sheet: hearth_book" \
    "Hearth smoke: book sheet: synopsis yes can review true" \
    "Hearth smoke: on top after Read all: hearth_sheet" \
    "Hearth smoke: on top after Back to the sheet: hearth_book" \
    "Hearth smoke: icon found: star-outline: yes" \
    "Hearth smoke: review input open: yes" \
    "Hearth smoke: review saved: 4 stars, Small and warm, like tea by the window. status abandoned" \
    "Hearth smoke: book information over the sheet: true" \
    "Hearth smoke: library after closing the book sheet: 16 of 16 books, page 1 of 3, list all title sheet=none" \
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
    "Hearth smoke: on top after Settings: hearth_sheet" \
    "Hearth smoke: button found: quick goal 12: yes" \
    "Hearth smoke: yearly goal: 12" \
    "Hearth smoke: note input open: yes" \
    "Hearth smoke: note: Buy jasmine tea" \
    "Hearth smoke: phrase: 2" \
    "Hearth smoke: on top after the highlight: reader" \
    "Hearth smoke: book in the reader: the-garden-of-hours.epub" \
    "Hearth smoke: at the highlight: yes" \
    "Hearth smoke: on top after closing: filemanager"
grep -ho "Hearth: reading stats read in .*" "$log" | head -1 | sed 's/^/Estadísticas: /'

# The editors of milestone M7, from fresh settings: shortcuts, an action button with a plugin's
# action, the ornament and the yearly goal's sheet.
rm "$home/settings/hearth.lua"
run_phase refine
expect_in_order \
    "Hearth smoke: view after opening: 1" \
    "Hearth smoke: on top after Settings: hearth_sheet" \
    "Hearth smoke: shortcuts at first: hearth_library:-:library history:-:history file_search:-:search show_frontlight_dialog:-:light show_menu:-:settings" \
    "Hearth smoke: icon found: arrow-down: yes" \
    "Hearth smoke: shortcuts after moving down: history:-:history hearth_library:-:library" \
    "Hearth smoke: on top after edit: hearth_sheet" \
    "Hearth smoke: button found: name field: yes" \
    "Hearth smoke: name input open: yes" \
    "Hearth smoke: icon found: heart: yes" \
    "Hearth smoke: shortcuts after saving: history:Lo leído:heart hearth_library:-:library" \
    "Hearth smoke: on top after Done: hearth_home" \
    "Hearth smoke: edit after the shortcuts: w5 moving=false sheet=none" \
    "Hearth smoke: edit after leaving it: none moving=false sheet=none" \
    "Hearth smoke: button found: Action button: yes" \
    "Hearth smoke: on top after adding the action button: hearth_sheet" \
    "Hearth smoke: view after adding the action button: 2" \
    "Hearth smoke: button found: Choose: yes" \
    "Hearth smoke: action found in KOReader's menu: yes" \
    "Hearth smoke: icon found: chart: yes" \
    "Hearth smoke: action button: stats_calendar_view chart named" \
    "Hearth smoke: on top after the action button: calendar" \
    "Hearth smoke: view after swipe west: 3" \
    "Hearth smoke: on top after the yearly goal: hearth_sheet" \
    "Hearth smoke: button found: quick goal 24: yes" \
    "Hearth smoke: yearly goal: 24" \
    "Hearth smoke: view after swipe west: 4" \
    "Hearth smoke: on top after the ornament's Settings: hearth_sheet" \
    "Hearth smoke: button found: Cup: yes" \
    "Hearth smoke: phrase input open: yes" \
    "Hearth smoke: ornament after editing: cup 3 phrases, last Té y un buen libro showing 1" \
    "Hearth smoke: edit after Done: off" \
    "Hearth smoke: ornament after a tap: cup 3 phrases, last Té y un buen libro showing 2" \
    "Hearth smoke: on top after closing: filemanager"

# The reader's own plugins (tools/smoke-plugins/), from fresh settings: a shortcut and a "Plugin"
# widget that open them, and the shelf that opens the library's favorites.
rm "$home/settings/hearth.lua"
run_phase plugins
expect_in_order \
    "Hearth smoke: on top after Add button: hearth_sheet" \
    "Hearth smoke: button found: Plugin: yes" \
    "Hearth smoke: button found: Choose: yes" \
    "Hearth smoke: on top after Choose: hearth_sheet" \
    "Hearth smoke: user plugins: hearthsmokebooks:menu hearthsmokeclock:menu hearthsmokegame:menu hearthsmokemusic:menu hearthsmokenotes:menu hearthsmokequiet:none" \
    "Hearth smoke: icon found: chevron-right: yes" \
    "Hearth smoke: button found: Smoke quiet: yes" \
    "Hearth smoke: on top after the plugin with no menu: hearth_sheet" \
    "Hearth smoke: icon found: chevron-left: yes" \
    "Hearth smoke: button found: Smoke music: yes" \
    "Hearth smoke: on top after choosing a plugin: hearth_sheet" \
    "Hearth smoke: icon found: chevron-right: yes" \
    "Hearth smoke: icon found: chevron-right: yes" \
    "Hearth smoke: icon found: headphones: yes" \
    "Hearth smoke: shortcuts after adding: 6 plugin hearthsmokemusic Smoke music headphones" \
    "Hearth smoke: button found: Plugin: yes" \
    "Hearth smoke: on top after adding the plugin: hearth_sheet" \
    "Hearth smoke: button found: Smoke game: yes" \
    "Hearth smoke: icon found: puzzle: yes" \
    "Hearth smoke: plugin widget: plugin hearthsmokegame Smoke game puzzle" \
    "Hearth smoke: plugin game opened" \
    "Hearth smoke: on top after the plugin widget: hearth_home" \
    "Hearth smoke: view after swipe east: 1" \
    "Hearth smoke: button found: music shortcut: yes" \
    "Hearth smoke: plugin menu: Play Playlist" \
    "Hearth smoke: plugin music play" \
    "Hearth smoke: on top after Play: hearth_home" \
    "Hearth smoke: icon found: edit: yes" \
    "Hearth smoke: button found: Shelf: yes" \
    "Hearth smoke: library from the shelf: hearth_library favorites" \
    "Hearth smoke: on top after the library: hearth_home" \
    "Hearth smoke: on top after closing: filemanager"

# The top menu and the wallpapers (milestone M8), from fresh settings, with two pictures of the
# reader's: one with its night picture, and a hidden file that must not show.
rm "$home/settings/hearth.lua"
mkdir -p "$home/settings/hearth/wallpapers"
cp hearth.koplugin/assets/wallpapers/olas.png "$home/settings/hearth/wallpapers/prueba.png"
cp hearth.koplugin/assets/wallpapers/noche.png "$home/settings/hearth/wallpapers/prueba-noche.png"
cp hearth.koplugin/assets/wallpapers/olas.png "$home/settings/hearth/wallpapers/._prueba.png"
run_phase menu
expect_in_order \
    "Hearth smoke: on top after the tab: hearth_quick_menu" \
    "Hearth smoke: light before +: 12" \
    "Hearth smoke: button found: +: yes" \
    "Hearth smoke: light set to 14" \
    "Hearth smoke: light after +: 14" \
    "Hearth smoke: button found: Wi-Fi: yes" \
    "Hearth smoke: Wi-Fi toggled to true" \
    "Hearth smoke: Wi-Fi after the button: true" \
    "Hearth smoke: night mode before: false" \
    "Hearth smoke: night mode after Dark mode: true" \
    "Hearth smoke: night mode after Dark mode again: false" \
    "Hearth smoke: on top after closing the menu: hearth_home" \
    "Hearth smoke: on top after a swipe down: hearth_quick_menu" \
    "Hearth smoke: on top after a swipe up: hearth_home" \
    "Hearth smoke: button found: KOReader menu: yes" \
    "Hearth smoke: KOReader's menu at home: open" \
    "Hearth smoke: on top after closing KOReader's menu at home: hearth_home" \
    "Hearth smoke: button found: wallpaper button: yes" \
    "Hearth smoke: edit after the wallpaper button: none moving=false sheet=wallpaper" \
    "Hearth smoke: wallpapers after Leaves: nil hojas.png nil nil shows hojas.png" \
    "Hearth smoke: icon found: chevron-right: yes" \
    "Hearth smoke: wallpapers after Prueba: nil prueba.png nil nil shows prueba.png" \
    "Hearth smoke: wallpapers after Use on every view: prueba.png nil nil nil shows prueba.png" \
    "Hearth smoke: edit after closing the wallpaper sheet: none moving=false sheet=view" \
    "Hearth smoke: edit after Done: off" \
    "Hearth smoke: night mode with the wallpaper: true" \
    "Hearth smoke: night mode back to day: false" \
    "Hearth smoke: view after swipe west: 2" \
    "Hearth smoke: size after Rotate: 1448x1072 home 1448x1072" \
    "Hearth smoke: size after Rotate again: 1072x1448 home 1072x1448" \
    "Hearth smoke: on top after closing: filemanager" \
    "Hearth smoke: on top after a tap at the top of the book: hearth_quick_menu" \
    "Hearth smoke: menu book: The Garden of Hours" \
    "Hearth smoke: button found: KOReader menu: yes" \
    "Hearth smoke: KOReader's menu in the book: open" \
    "Hearth smoke: on top after closing KOReader's menu: reader" \
    "Hearth smoke: on top after a swipe down in the book: hearth_quick_menu" \
    "Hearth smoke: button found: Exit book: yes" \
    "Hearth smoke: on top after Exit book: hearth_home" \
    "Hearth smoke: on top after closing: filemanager"
if grep -q "Hearth smoke: on top with Hearth's menu off: hearth_quick_menu" "$log"; then
    echo "Falló: con el menú de Hearth apagado, el libro abrió el de Hearth" >&2
    exit 1
fi
if grep -n "prueba-noche\|\._prueba" "$log" | grep -i "wallpapers after"; then
    echo "Falló: la imagen de noche o el archivo oculto salen como fondos" >&2
    exit 1
fi

# Hearth opening by itself (milestone M9): at start and after a book, already on top as the
# browser shows, but not over KOReader's folders asked for from the library, where the house
# button goes back to Hearth, nor with the setting off. Then KOReader starting with its history
# over the browser (koreader/reader.lua:294-295), which stays in sight.
run_phase start
version="$(sed -n 's/^local VERSION = "\(.*\)"$/\1/p' hearth.koplugin/_meta.lua)"
expect_in_order \
    "Hearth smoke: on top at start: hearth_home" \
    "Hearth smoke: version: $version in the description: yes" \
    "Hearth smoke: on top in the book: reader" \
    "Hearth smoke: on top after Home: hearth_home" \
    "Hearth smoke: on top right after the menu's file browser: hearth_home" \
    "Hearth smoke: on top after the menu's file browser: hearth_home" \
    "Hearth smoke: home screen after the browser laid out again: kept" \
    "Hearth smoke: on top after Library in the book: hearth_library" \
    "Hearth smoke: icon found: folder: yes" \
    "Hearth smoke: on top after the library's folders: filemanager" \
    "Hearth smoke: on top after the browser's house: hearth_home" \
    "Hearth smoke: on top after Home with it off: filemanager" \
    "Hearth smoke: on top after the house with it off: filemanager"
run_phase start-history
expect_in_order "Hearth smoke: on top at start with the history: history"

if grep -n "Hearth: widget .* failed to build" "$home"/koreader-*.log; then
    echo "Falló: un widget no se pudo dibujar" >&2
    exit 1
fi
if grep -n "Hearth: the file browser's house button is not as expected" "$home"/koreader-*.log; then
    echo "Falló: no se pudo cambiar la casita del explorador" >&2
    exit 1
fi

# Rule E3: the slowest opening of the home screen and of the library, up to their first paint,
# in ms (hearth/ui/home_screen.lua, library_screen.lua). On the desktop, far below the Kindle.
for pair in "home screen:el inicio" "library:la biblioteca"; do
    screen=${pair%%:*}
    name=${pair#*:}
    slowest=$(grep -ho "Hearth: $screen painted in [0-9]*" "$home"/koreader-*.log |
        grep -o "[0-9]*$" | sort -n | tail -1)
    if [ -z "$slowest" ]; then
        echo "Falló: no se midió cuánto tarda en abrir $name" >&2
        exit 1
    fi
    echo "Abrir $name: $slowest ms como mucho, hasta pintarse"
done

echo "Prueba de humo correcta. Capturas en $home/shots/"
