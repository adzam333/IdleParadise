#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION=4.7.2
ARCHIVE="Godot_v${VERSION}-stable_export_templates.tpz"
BASE="https://github.com/godotengine/godot-builds/releases/download/${VERSION}-stable"
mkdir -p "$ROOT/.tools"
cd "$ROOT/.tools"
curl --fail --location --retry 2 "$BASE/$ARCHIVE" -o "$ARCHIVE"
curl --fail --location --retry 2 "$BASE/SHA512-SUMS.txt" -o template-SHA512-SUMS.txt
grep " $ARCHIVE\$" template-SHA512-SUMS.txt > template-selected.sha512
shasum -a 512 -c template-selected.sha512
unzip -q -o "$ARCHIVE" templates/android_debug.apk templates/android_release.apk
rm "$ARCHIVE" template-selected.sha512 template-SHA512-SUMS.txt
echo "Android export templates installed in .tools/templates."
