#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
: "${ANDROID_SDK_ROOT:?Set ANDROID_SDK_ROOT to your Android SDK directory}"
: "${JAVA_HOME:?Set JAVA_HOME to your JDK 17 directory}"
if [[ ! -f .tools/templates/android_debug.apk ]]; then
  echo "Run bash tools/android_templates.sh first." >&2
  exit 1
fi
mkdir -p build
touch build/.gdignore
if [[ ! -f .tools/debug.keystore ]]; then
  "$JAVA_HOME/bin/keytool" -genkeypair -keystore .tools/debug.keystore \
    -storepass android -alias androiddebugkey -keypass android \
    -dname "CN=Android Debug,O=Android,C=US" -keyalg RSA -keysize 2048 -validity 10000
fi
bash tools/godot.sh --headless --path . --editor --import
python3 tools/configure_android.py
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
bash tools/godot.sh --headless --path . --export-debug Android build/idle-paradise-debug.apk \
  2>&1 | tee "$LOG"
if grep -Eq 'SCRIPT ERROR:|ERROR:' "$LOG"; then
  echo "Android export reported an error." >&2
  exit 1
fi
test -s build/idle-paradise-debug.apk
echo "Debug APK: build/idle-paradise-debug.apk"
