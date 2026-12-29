#!/usr/bin/env bash
# Run from the extracted source. Keep this folder after linking.
set -eu
cd -- "$(dirname -- "$0")"
case "${1:-}" in
    ""|--dependencies-only) ;;
    *) echo "Usage: bash setup.sh [--dependencies-only]" >&2; exit 2 ;;
esac
for tool in python3 serpantinum; do
    command -v "$tool" >/dev/null || { echo "Missing $tool. See README.md." >&2; exit 1; }
done
serpantinum plugin validate .
deps="$HOME/.local/share/krishiv.openrgb/python"
python3 -m pip install --only-binary=:all: --require-hashes --target "$deps" --upgrade -r requirements.txt
python3 -I -c 'import sys; sys.path.insert(0, sys.argv[1]); from openrgb import OpenRGBClient' "$deps"
if [[ "${1:-}" == "--dependencies-only" ]]; then
    echo "SDK installed. Refresh OpenRGB in the bar."
    exit 0
fi
python3 -I bridge.py scan
serpantinum plugin link "$PWD"
echo "In Settings → Plugins, enable OpenRGB and allow Run programs."
echo "In Settings → Bar → General, drag OpenRGB onto the bar."
if command -v openrgb >/dev/null; then
    echo "For hands-free startup, enable Start OpenRGB automatically in plugin settings."
else
    echo "No native openrgb command found. Install OpenRGB or enable its SDK Server on 127.0.0.1:6742."
fi
