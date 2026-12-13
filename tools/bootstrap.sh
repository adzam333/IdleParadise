#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION=4.7.2
BASE="https://github.com/godotengine/godot-builds/releases/download/${VERSION}-stable"
mkdir -p "$ROOT/.tools"
mkdir -p "$ROOT/build"
touch "$ROOT/build/.gdignore"
case "$(uname -s)-$(uname -m)" in
  Darwin-*) ARCHIVE="Godot_v${VERSION}-stable_macos.universal.zip" ;;
  Linux-x86_64) ARCHIVE="Godot_v${VERSION}-stable_linux.x86_64.zip" ;;
  *) echo "Install Godot ${VERSION} standard manually and set GODOT_BIN." >&2; exit 1 ;;
esac
cd "$ROOT/.tools"
curl --fail --location --retry 2 "$BASE/$ARCHIVE" -o "$ARCHIVE"
curl --fail --location --retry 2 "$BASE/SHA512-SUMS.txt" -o SHA512-SUMS.txt
grep " $ARCHIVE\$" SHA512-SUMS.txt > selected.sha512
shasum -a 512 -c selected.sha512
unzip -q -o "$ARCHIVE"
if [[ "$ARCHIVE" == *linux* ]]; then
  mv "Godot_v${VERSION}-stable_linux.x86_64" godot
  chmod +x godot
fi
touch _sc_
rm "$ARCHIVE" selected.sha512
bash "$ROOT/tools/godot.sh" --version
