#!/bin/sh
set -eu

IOS_DIR="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"
"$IOS_DIR/scripts/generate.sh"

DEVICE_OUTPUT="$(xcrun devicectl list devices 2>&1 || true)"
DEVICE_ID="$(printf '%s\n' "$DEVICE_OUTPUT" | awk '
  tolower($NF) == "physical" {
    state = ""
    for (i = 1; i <= NF; i++) {
      if (tolower($i) == "connected" || tolower($i) == "available") state = tolower($i)
    }
    if (state == "") next
    for (i = 1; i <= NF; i++) {
      value = $i
      gsub(/[<>]/, "", value)
      if (value ~ /^[[:xdigit:]-]+$/ && value ~ /[[:digit:]]/ && length(value) >= 20 && length(value) <= 40) {
        print value
        exit
      }
    }
  }
')"

if [ -z "$DEVICE_ID" ]; then
  echo "USB ile bağlı iPhone bulunamadı. iPhone'u kabloyla Mac'e bağlayın ve 'Bu bilgisayara güven' seçeneğine dokunun." >&2
  echo "Geliştirici Modu'nu Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu bölümünden açın." >&2
  exit 0
fi

if ! grep -Eq '^[[:space:]]*DEVELOPMENT_TEAM[[:space:]]*=[[:space:]]*[A-Z0-9]{10}[[:space:]]*$' "$IOS_DIR/Local.xcconfig"; then
  echo "ios/Local.xcconfig içinde Apple Development Team ID gerekli." >&2
  echo "Xcode → Settings → Accounts bölümündeki Personal Team kimliğini DEVELOPMENT_TEAM değerine yazın." >&2
  exit 1
fi

cd "$IOS_DIR"
xcodebuild \
  -project "$IOS_DIR/NamazVakti.xcodeproj" \
  -scheme NamazVakti \
  -configuration Release \
  -destination "id=$DEVICE_ID" \
  -derivedDataPath "$IOS_DIR/build" \
  -allowProvisioningUpdates \
  build

APP_PATH="$IOS_DIR/build/Build/Products/Release-iphoneos/NamazVakti.app"
xcrun devicectl device install app --device "$DEVICE_ID" "$APP_PATH"
