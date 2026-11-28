#!/bin/sh
set -eu

IOS_DIR="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"
"$IOS_DIR/scripts/generate.sh"
SIMULATOR_NAME="$(xcrun simctl list devices available | awk -F'[(]' '/iPhone/ { name = $1; sub(/^[[:space:]]*/, "", name); sub(/[[:space:]]*$/, "", name); print name; exit }')"
if [ -z "$SIMULATOR_NAME" ]; then
  echo "Kullanılabilir iPhone simülatörü bulunamadı." >&2
  exit 1
fi

cd "$IOS_DIR"
xcodebuild -quiet test \
  -project NamazVakti.xcodeproj \
  -scheme NamazVakti \
  -destination "platform=iOS Simulator,name=$SIMULATOR_NAME" \
  -derivedDataPath "$IOS_DIR/build" \
  CODE_SIGNING_ALLOWED=NO
