"""Configure only the requested Godot editor settings file, without launching its UI."""

import json
import os
from pathlib import Path
import tempfile


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    sdk = Path(os.environ["ANDROID_SDK_ROOT"]).resolve()
    java = Path(os.environ["JAVA_HOME"]).resolve()
    if not sdk.is_dir() or not java.is_dir():
        raise SystemExit("ANDROID_SDK_ROOT and JAVA_HOME must be installed directories.")
    path = Path(os.environ.get(
        "GODOT_EDITOR_SETTINGS_PATH",
        str(root / ".tools/editor_data/editor_settings-4.7.tres"),
    ))
    text = path.read_text()
    header, separator, body = text.partition("\n[resource]\n")
    if not separator or 'type="EditorSettings"' not in header:
        raise SystemExit("Not a Godot EditorSettings resource; file left unchanged.")
    values = {
        "export/android/android_sdk_path": str(sdk),
        "export/android/java_sdk_path": str(java),
        "export/android/debug_keystore": str(root / ".tools/debug.keystore"),
        "export/android/debug_keystore_user": "androiddebugkey",
        "export/android/debug_keystore_pass": "android",
        "export/android/shutdown_adb_on_exit": False,
    }
    lines = body.splitlines()
    for key, value in values.items():
        matches = [i for i, line in enumerate(lines) if line.startswith(key + " = ")]
        if len(matches) > 1:
            raise SystemExit("Duplicate editor setting; file left unchanged: " + key)
        assignment = key + " = " + json.dumps(value)
        if matches:
            lines[matches[0]] = assignment
        else:
            lines.append(assignment)
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as output:
        output.write(header + separator + "\n".join(lines) + "\n")
        temporary = Path(output.name)
    temporary.replace(path)
    print("Configured Android SDK and JDK in the specified editor settings file.")


if __name__ == "__main__":
    main()
