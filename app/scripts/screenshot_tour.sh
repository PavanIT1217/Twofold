#!/bin/zsh
# Captures every main screen in a simulator (see
# integration_test/screenshot_tour_test.dart).
#
#   scripts/screenshot_tour.sh <out-dir> [device-id] [light|dark] [extra flutter args]
set -euo pipefail

OUT=${1:?output directory}
DEV=${2:-$(xcrun simctl list devices booted -j | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; print(next(x["udid"] for v in d.values() for x in v if x["state"]=="Booted"))')}
MODE=${3:-light}
shift $(( $# < 3 ? $# : 3 ))
mkdir -p "$OUT"

xcrun simctl boot "$DEV" 2>/dev/null || true
xcrun simctl bootstatus "$DEV" -b >/dev/null
xcrun simctl ui "$DEV" appearance "$MODE"
xcrun simctl status_bar "$DEV" override --time 9:41 --batteryState charged \
  --batteryLevel 100 --cellularBars 4 --wifiBars 3 2>/dev/null || true

cd "$(dirname "$0")/.."
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/screenshot_tour_test.dart -d "$DEV" "$@" 2>&1 |
while IFS= read -r line; do
  print -r -- "$line"
  if [[ "$line" == *"SHOT:"* ]]; then
    name=${line##*SHOT:}
    name=${name%%[[:space:]]*}
    sleep 1
    xcrun simctl io "$DEV" screenshot "$OUT/$name.png" >/dev/null 2>&1
  fi
done
