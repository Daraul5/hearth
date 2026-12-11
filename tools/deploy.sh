#!/usr/bin/env bash
# Copia hearth.koplugin al Kindle por MTP con kindle-mtp (~/Proyectos/kindle-mtp-toolkit): solo
# los archivos que git no ignora (tools/stage-plugin.sh).
# --force: kindle-mtp se salta los archivos con el mismo nombre y tamaño, y un archivo
# editado puede conservar su tamaño.
set -euo pipefail
cd "$(dirname "$0")/.."

# kindle-mtp del PATH, o el compilado en ../kindle-mtp-toolkit/ (o el que indique KINDLE_MTP).
mtp="${KINDLE_MTP:-$(command -v kindle-mtp || true)}"
if [[ -z "$mtp" && -x ../kindle-mtp-toolkit/kindle-mtp ]]; then
    mtp="../kindle-mtp-toolkit/kindle-mtp"
fi
if [[ -z "$mtp" ]]; then
    echo "Falta kindle-mtp. Compílalo en ~/Proyectos/kindle-mtp-toolkit (make) o instálalo (sudo make install)." >&2
    exit 1
fi

if [[ "${SKIP_CHECK:-0}" != 1 ]]; then
    make --no-print-directory check
fi

stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
tools/stage-plugin.sh "$stage"
"$mtp" send --force "$stage/hearth.koplugin" /koreader/plugins/hearth.koplugin
echo "Listo. Reinicia KOReader en el Kindle."
echo "Si algo falla: $mtp get /koreader/crash.log ./crash.log"
