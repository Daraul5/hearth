#!/usr/bin/env bash
# Crea dist/hearth.koplugin-<versión>.zip, listo para descomprimir en koreader/plugins/.
set -euo pipefail
cd "$(dirname "$0")/.."

make --no-print-directory check
version="$(git describe --tags --always --dirty 2>/dev/null || echo dev)"
mkdir -p dist
rm -f "dist/hearth.koplugin-$version.zip"
zip -qr "dist/hearth.koplugin-$version.zip" hearth.koplugin -x '*.DS_Store'
echo "dist/hearth.koplugin-$version.zip"
