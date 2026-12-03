#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
godot_bin="${GODOT_BIN:-}"
if [[ -z "$godot_bin" ]]; then
    godot_bin="$(command -v godot || command -v godot4 || true)"
fi
if [[ -z "$godot_bin" && -x /Applications/Godot.app/Contents/MacOS/Godot ]]; then
    godot_bin=/Applications/Godot.app/Contents/MacOS/Godot
fi
if [[ -z "$godot_bin" ]]; then
    echo "Godot 4 was not found. Set GODOT_BIN to its executable." >&2
    exit 1
fi

log_dir="$(mktemp -d "${TMPDIR:-/tmp}/family-battle-tests.XXXXXX")"
trap 'rm -rf -- "$log_dir"' EXIT

# Godot can exit zero after printing an error, so check output as well as status.
"$godot_bin" --headless --editor --path "$project_dir" --import 2>&1 | tee "$log_dir/import.log"
if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$log_dir/import.log"; then
    exit 1
fi

"$godot_bin" --headless --path "$project_dir" --quit-after 1800 res://tests/test_runner.tscn \
    2>&1 | tee "$log_dir/tests.log"
if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$log_dir/tests.log" ||
    ! grep -Eq '^TEST SUMMARY: [1-9][0-9]* passed, 0 failed$' "$log_dir/tests.log"; then
    exit 1
fi
