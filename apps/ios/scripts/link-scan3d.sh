#!/bin/bash
# 复制 face3dapp 扫描 SDK framework 到 Vendor（真机安装禁止绝对路径软链）。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IOS_DOCS="${FACE3DAPP_IOS:-$HOME/Documents/ios}"
VENDOR="$ROOT/Vendor/Frameworks"
GEN_DIR="$ROOT/Config/Generated"

if [[ ! -d "$IOS_DOCS" ]]; then
  echo "错误: 找不到 iOS SDK 目录: $IOS_DOCS"
  exit 1
fi

mkdir -p "$VENDOR" "$GEN_DIR"

copy_framework() {
  local name="$1"
  local src="$2"
  local dst="$VENDOR/$name"
  if [[ ! -d "$src" ]]; then
    echo "跳过（不存在）: $name"
    return 1
  fi
  rm -rf "$dst"
  ditto "$src" "$dst"
  # 清理 framework 包内误放的绝对路径软链（会导致真机安装失败）
  find "$dst" -type l \( -name "*.framework" -o -name "*.dylib" \) -delete 2>/dev/null || true
  echo "复制: $name"
  return 0
}

TAO_OK=0
SCAN3D_OK=0

if copy_framework "huaga_tao.framework" "$IOS_DOCS/framework/huaga_tao.framework"; then
  TAO_OK=1
fi

resolve_scan3d_framework() {
  local candidate
  for candidate in \
    "$IOS_DOCS/framework/huaga_scan3d.framework" \
    "$IOS_DOCS/build/Release-iphoneos/huaga_scan3d.framework" \
    "$IOS_DOCS/build/Debug-iphoneos/huaga_scan3d.framework"
  do
    if [[ -d "$candidate" ]]; then
      echo "$candidate"
      return 0
    fi
  done
  local derived
  derived="$(find "$HOME/Library/Developer/Xcode/DerivedData" -path "*/Build/Products/*-iphoneos/huaga_scan3d.framework" -type d 2>/dev/null | head -1 || true)"
  if [[ -n "$derived" && -d "$derived" ]]; then
    echo "$derived"
    return 0
  fi
  return 1
}

if SCAN3D_SRC="$(resolve_scan3d_framework)"; then
  copy_framework "huaga_scan3d.framework" "$SCAN3D_SRC"
  SCAN3D_OK=1
else
  rm -rf "$VENDOR/huaga_scan3d.framework"
  echo "警告: 未找到 huaga_scan3d.framework"
fi

if [[ "$TAO_OK" -eq 1 && "$SCAN3D_OK" -eq 1 ]]; then
  cat > "$GEN_DIR/Scan3dLink.xcconfig" <<'EOF'
OTHER_LDFLAGS = $(inherited) -framework huaga_scan3d -framework huaga_tao -lc++
EOF
  echo "生成: Config/Generated/Scan3dLink.xcconfig"
else
  rm -f "$GEN_DIR/Scan3dLink.xcconfig"
fi

echo ""
echo "完成 → $VENDOR"
