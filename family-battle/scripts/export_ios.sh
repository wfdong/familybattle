#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 2 || ( "$1" != debug && "$1" != release ) || "$2" != *.xcodeproj ]]; then
    echo "Usage: $0 debug|release /absolute/output/FamilyBattle.xcodeproj" >&2
    exit 2
fi
mode="$1"
build_number="${IOS_BUILD_NUMBER:-1}"
if [[ ! "$build_number" =~ ^[1-9][0-9]{0,3}$ ]]; then
    echo "IOS_BUILD_NUMBER must be a positive integer from 1 to 9999." >&2
    exit 2
fi
output="$(python3 -c 'import os,sys; print(os.path.abspath(sys.argv[1]))' "$2")"
project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
godot="${GODOT_BIN:-$(command -v godot || true)}"
godot="${godot:-/Applications/Godot.app/Contents/MacOS/Godot}"
if [[ "$("$godot" --version)" != 4.7.2.stable.* ]]; then
    echo "Use Godot 4.7.2 with its matching iOS export templates." >&2
    exit 2
fi
if [[ ! -f "$project/export_presets.cfg" ]]; then
    echo "Create a local iOS preset with the bundle identifier and existing signing configuration first." >&2
    exit 2
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/family-battle-ios.XXXXXX")"
trap 'rm -rf -- "$work"' EXIT
stage="$work/project"
plugin="$stage/ios/storekit"
source="$project/native/storekit"
mkdir -p "$plugin" "$work/abi" "$(dirname -- "$output")"
rsync -a --exclude '/.godot' --exclude '/build' --exclude '/export_credentials.cfg' --exclude '.DS_Store' \
    "$project/" "$stage/"
(cd "$work/abi" && "$godot" --headless --dump-gdextension-interface)
cp "$source/storekit.gdextension.in" "$plugin/storekit.gdextension"
cat > "$work/abi/editor_stub.c" <<'C'
#include <stdint.h>
#include <stddef.h>
void family_store_command(int64_t command, int64_t value) {}
char *family_store_drain(void) { return NULL; }
C
# Godot opens the extension during export on the macOS host. This inert editor
# library is excluded from the pack and cannot generate a purchase event.
xcrun --sdk macosx clang -dynamiclib -std=c17 -I "$work/abi" \
    "$source/godot_bridge.c" "$work/abi/editor_stub.c" -o "$plugin/editor_stub.dylib"

build_slice() {
    local sdk_name="$1" triple="$2" variant="$3"
    local sdk_path
    local store_flags=()
    if [[ "$mode" == debug ]]; then
        store_flags=(-D FAMILY_LOCAL_STOREKIT)
    fi
    sdk_path="$(xcrun --sdk "$sdk_name" --show-sdk-path)"
    mkdir -p "$work/$variant"
    xcrun --sdk "$sdk_name" swiftc -target "$triple" -sdk "$sdk_path" -parse-as-library \
        -whole-module-optimization -O ${store_flags[@]+"${store_flags[@]}"} -module-cache-path "$work/module-cache" \
        -emit-object "$source/StoreBridge.swift" "$source/TransactionPolicy.swift" -o "$work/$variant/store.o"
    xcrun --sdk "$sdk_name" clang -target "$triple" -isysroot "$sdk_path" -std=c17 -O2 \
        -I "$work/abi" -c "$source/godot_bridge.c" -o "$work/$variant/godot.o"
    xcrun libtool -static -o "$work/$variant/libFamilyBattleStoreKit.a" "$work/$variant/store.o" "$work/$variant/godot.o"
}
build_slice iphoneos arm64-apple-ios15.0 device
build_slice iphonesimulator arm64-apple-ios15.0-simulator simulator_arm64
build_slice iphonesimulator x86_64-apple-ios15.0-simulator simulator_x86
mkdir -p "$work/simulator"
xcrun lipo -create "$work"/simulator_*/libFamilyBattleStoreKit.a -output "$work/simulator/libFamilyBattleStoreKit.a"
xcodebuild -create-xcframework -library "$work/device/libFamilyBattleStoreKit.a" \
    -library "$work/simulator/libFamilyBattleStoreKit.a" -output "$plugin/FamilyBattleStoreKit.xcframework"

# Apply shipping resource settings to the temporary preset. Preserve the user's local signing options.
python3 - "$stage/export_presets.cfg" "$build_number" <<'PY'
import re
import sys
from pathlib import Path

preset = Path(sys.argv[1])
sections = re.split(r'(?m)(?=^\[preset\.\d+\])', preset.read_text())
for index, block in enumerate(sections):
    if not re.search(r'(?m)^name="iOS"$', block) or not re.search(r'(?m)^platform="iOS"$', block):
        continue
    if not re.search(r'(?m)^application/bundle_identifier="com\.roger\.familybattle"$', block):
        sys.exit("The local iOS preset must use com.roger.familybattle.")
    values = {
        "exclude_filter": '"tests/*,scripts/*,export_assets/*,native/*,ios/storekit/editor_stub.dylib"',
        "application/short_version": '""',
        "application/version": f'"{sys.argv[2]}"',
        "application/min_ios_version": '"15.0"',
        "application/export_project_only": "true",
        "icons/icon_1024x1024": '"res://export_assets/app_icon_1024.png"',
        "storyboard/image_scale_mode": "1",
        "storyboard/custom_image@2x": '"res://assets/illustrations/launch_mascots.png"',
        "storyboard/custom_image@3x": '"res://export_assets/launch_mascots@3x.png"',
        "storyboard/use_custom_bg_color": "true",
        "storyboard/custom_bg_color": "Color(1, 0.964706, 0.909804, 1)",
        # Godot 4.7.2 mask values for C617.1 (app-container metadata) and
        # 35F9.1 (elapsed in-app time). Family Battle has no disk-space feature.
        "privacy/file_timestamp_access_reasons": "2",
        "privacy/system_boot_time_access_reasons": "1",
        "privacy/disk_space_access_reasons": "0",
    }
    for key, value in values.items():
        block, count = re.subn(rf"(?m)^{re.escape(key)}=.*$", f"{key}={value}", block)
        if count != 1:
            sys.exit(f"The iOS preset must contain exactly one {key}. Resave the preset in Godot 4.7.2.")
    sections[index] = block
    preset.write_text("".join(sections))
    break
else:
    sys.exit("The local Godot configuration has no preset named iOS.")
PY

"$godot" --headless --editor --path "$stage" --import > "$work/import.log" 2>&1
if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$work/import.log"; then
    cat "$work/import.log" >&2
    exit 1
fi
"$godot" --headless --path "$stage" "--export-$mode" iOS "$output"

# Godot emits empty permission placeholders. Family Battle has no camera,
# microphone or photo-library feature. Preserve any explicit local descriptions.
python3 - "$output" <<'PY'
import plistlib
import sys
from pathlib import Path

project = Path(sys.argv[1])
info = project.parent / project.stem / f"{project.stem}-Info.plist"
data = plistlib.loads(info.read_bytes())
keys = ("NSCameraUsageDescription", "NSMicrophoneUsageDescription", "NSPhotoLibraryUsageDescription")
empty = [key for key in keys if key in data and not data[key].strip()]
if empty:
    for key in empty:
        del data[key]
    info.write_bytes(plistlib.dumps(data, sort_keys=False))
PY
