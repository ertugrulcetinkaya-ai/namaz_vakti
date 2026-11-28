#!/bin/sh
set -eu

IOS_DIR="$(CDPATH= cd "$(dirname "$0")/.." && pwd)"
if [ ! -f "$IOS_DIR/Local.xcconfig" ]; then
  cat > "$IOS_DIR/Local.xcconfig" <<'EOF'
// Add DEVELOPMENT_TEAM = <your Personal Team ID> here for device signing.
EOF
fi

cd "$IOS_DIR"
xcodegen generate --spec project.yml
