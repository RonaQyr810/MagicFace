#!/usr/bin/env bash
# GitHub Actions：无 Mac 用户通过 Sideloadly 安装到 iPhone。
# 使用演示认证模式（MAGICFACE_DEMO_AUTH），跳过 CloudAuth 软链占位文件。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "→ 准备工程（演示模式，无签名）"

# Windows 上 CloudAuth 常为指向 Mac 的软链占位，真机演示包不需要它们。
if [[ -d MagicFaceApp/CloudAuth ]]; then
  if head -1 MagicFaceApp/CloudAuth/APIConfig.swift 2>/dev/null | grep -q '^/Users/'; then
    echo "  移除 CloudAuth 软链占位"
    rm -rf MagicFaceApp/CloudAuth
  fi
fi

mkdir -p Config/Generated
if [[ ! -f Config/Generated/Scan3dLink.xcconfig ]]; then
  cat > Config/Generated/Scan3dLink.xcconfig <<'EOF'
OTHER_LDFLAGS = $(inherited) -framework huaga_scan3d -framework huaga_tao -lc++
EOF
fi

xcodegen generate

DERIVED="$ROOT/.derived"
rm -rf "$DERIVED"

echo "→ xcodebuild Release / iphoneos"
xcodebuild \
  -project MagicFaceApp.xcodeproj \
  -scheme MagicFaceApp \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  DEVELOPMENT_TEAM= \
  SWIFT_ACTIVE_COMPILATION_CONDITIONS='$(inherited) MAGICFACE_DEMO_AUTH' \
  build

APP="$(find "$DERIVED" -path '*/Build/Products/Release-iphoneos/*.app' -type d | head -1)"
if [[ -z "$APP" ]]; then
  echo "错误: 未找到 .app"
  find "$DERIVED" -name '*.app' 2>/dev/null || true
  exit 1
fi

echo "→ 打包 IPA: $APP"
rm -f MagicFace.ipa
mkdir -p Payload
cp -r "$APP" Payload/
(cd "$ROOT" && zip -rq MagicFace.ipa Payload)
rm -rf Payload

echo "✓ MagicFace.ipa 已生成 ($(du -h MagicFace.ipa | awk '{print $1}'))"
