#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [[ -n "${GODOT_BIN:-}" ]]; then
  exec "$GODOT_BIN" "$@"
fi
if [[ -x "$ROOT/.tools/Godot.app/Contents/MacOS/Godot" ]]; then
  exec "$ROOT/.tools/Godot.app/Contents/MacOS/Godot" "$@"
fi
if [[ -x "$ROOT/.tools/godot" ]]; then
  exec "$ROOT/.tools/godot" "$@"
fi
if command -v godot >/dev/null 2>&1; then
  exec godot "$@"
fi
echo "Godot is missing. Run bash tools/bootstrap.sh or set GODOT_BIN." >&2
exit 127
