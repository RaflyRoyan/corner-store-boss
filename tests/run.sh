#!/usr/bin/env bash
# Menjalankan semua test. Set GODOT jika godot tidak ada di PATH.
cd "$(dirname "$0")/.." || exit 1
godot="${GODOT:-$(command -v godot || ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/Godot_*_console.exe 2>/dev/null | tail -1)}"
"$godot" --headless --path . --import >/dev/null 2>&1
"$godot" --headless --path . -s tests/run_tests.gd
