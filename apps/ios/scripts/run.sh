#!/bin/bash
# 编译并安装到默认真机 Kitty，可选启动 App。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=/dev/null
source "$ROOT/scripts/device-default.sh"

INSTALL="${1:-install}"   # install | build | launch
DEVICE="${MAGICFACE_DEVICE_ID}"
SCHEME="MagicFaceApp"
DERIVED="$HOME/Library/Developer/Xcode/DerivedData"

cd "$ROOT"
./scripts/link-scan3d.sh >/dev/null
./scripts/xcodegen.sh >/dev/null

echo "→ 目标设备: ${MAGICFACE_DEVICE_NAME} (${DEVICE})"

xcodebuild \
  -scheme "$SCHEME" \
  -destination "id=${DEVICE}" \
  -configuration Debug \
  -allowProvisioningUpdates \
  build | xcpretty 2>/dev/null || xcodebuild \
  -scheme "$SCHEME" \
  -destination "id=${DEVICE}" \
  -configuration Debug \
  -allowProvisioningUpdates \
  build

APP="$(find "$DERIVED" -path "*/Build/Products/Debug-iphoneos/MagicFace.app" -type d 2>/dev/null | head -1)"
if [[ -z "$APP" ]]; then
  echo "错误: 找不到 MagicFace.app"
  exit 1
fi

if [[ "$INSTALL" == "build" ]]; then
  echo "✓ 编译完成: $APP"
  exit 0
fi

xcrun devicectl device install app --device "$DEVICE" "$APP"
echo "✓ 已安装到 ${MAGICFACE_DEVICE_NAME}"

if [[ "$INSTALL" == "launch" || "$INSTALL" == "install-launch" ]]; then
  BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist" 2>/dev/null || true)"
  if [[ -z "$BUNDLE_ID" ]]; then
    echo "警告: 无法读取 Bundle ID，跳过启动"
  else
    xcrun devicectl device process launch --device "$DEVICE" "$BUNDLE_ID"
    echo "✓ 已启动 ($BUNDLE_ID)"
  fi
fi
