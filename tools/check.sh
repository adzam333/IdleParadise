#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
mkdir -p build
touch build/.gdignore
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
run_godot() {
  bash tools/godot.sh "$@" 2>&1 | tee "$LOG"
  if grep -Eq 'SCRIPT ERROR:|ERROR:|FAIL:' "$LOG"; then
    echo "Godot reported an error even if its process exited successfully." >&2
    return 1
  fi
}
run_godot --headless --path . --editor --import
run_godot --headless --path . --script tests/run_tests.gd
run_godot --headless --path . --script tests/caretaker_tests.gd
run_godot --headless --path . --script tests/era_tests.gd
run_godot --headless --path . --script tests/pacing_tests.gd
run_godot --headless --path . --script tests/content_checks.gd
run_godot --headless --path . --script tests/ui_smoke.gd -- --test-mode
run_godot --headless --path . --quit-after 120 -- --test-mode
if [[ -x .tools/venv/bin/gdlint ]]; then
  .tools/venv/bin/gdlint scripts tests
  .tools/venv/bin/gdformat --check scripts tests
  python3 -m py_compile tools/configure_android.py
else
  echo "Lint tools missing: python3 -m venv .tools/venv && .tools/venv/bin/pip install -r tools/requirements.txt" >&2
  exit 127
fi
