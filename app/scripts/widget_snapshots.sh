#!/bin/zsh
# Compiles the widget views with scripts/widget_snapshots.swift and renders
# them to PNGs in the booted simulator.  Usage: scripts/widget_snapshots.sh <out-dir>
set -euo pipefail
OUT=${1:?output directory}
mkdir -p "$OUT"
cd "$(dirname "$0")/.."
UDID=$(xcrun simctl list devices booted -j | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; print(next(x["udid"] for v in d.values() for x in v if x["state"]=="Booted"))')
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
TMP=$(mktemp -d)
xcrun --sdk iphonesimulator swiftc -parse-as-library -D WIDGET_SNAPSHOT \
  -target "$(uname -m)-apple-ios17.0-simulator" -sdk "$SDK" \
  ios/Shared/TwofoldShared.swift ios/TwofoldWidgets/TwofoldWidgets.swift \
  scripts/widget_snapshots.swift -o "$TMP/snap"
xcrun simctl spawn "$UDID" "$TMP/snap" "$OUT"
