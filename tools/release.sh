#!/usr/bin/env bash
# Crea dist/hearth.koplugin-<versión>.zip, listo para descomprimir en koreader/plugins/, con
# solo los archivos que git no ignora (tools/stage-plugin.sh).
set -euo pipefail
cd "$(dirname "$0")/.."

make --no-print-directory check
version="$(git describe --tags --always --dirty 2>/dev/null || echo dev)"
mkdir -p dist
zipfile="$PWD/dist/hearth.koplugin-$version.zip"
rm -f "$zipfile"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
tools/stage-plugin.sh "$stage"
(cd "$stage" && zip -qr "$zipfile" hearth.koplugin)
echo "dist/hearth.koplugin-$version.zip"
