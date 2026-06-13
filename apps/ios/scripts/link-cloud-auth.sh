#!/bin/bash
# 将 face3dapp 云端认证相关源文件软链到 MagicFaceApp，供 Xcode 编译。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IOS_DOCS="${FACE3DAPP_IOS:-$HOME/Documents/ios}"
TARGET="$ROOT/MagicFaceApp/CloudAuth"
SRC_UI="$IOS_DOCS/face3dapp/ui"
SRC_API="$SRC_UI/API"

if [[ ! -d "$SRC_UI" ]]; then
  echo "错误: 找不到 face3dapp 目录: $SRC_UI"
  exit 1
fi

mkdir -p "$TARGET"

link() {
  local name="$1"
  local src="$2"
  if [[ ! -f "$src" ]]; then
    echo "跳过（不存在）: $name"
    return
  fi
  ln -sf "$src" "$TARGET/$name"
  echo "链接: $name"
}

link APIConfig.swift "$SRC_UI/APIConfig.swift"
link AppEnvironment.swift "$SRC_UI/AppEnvironment.swift"
link KeychainTokenStore.swift "$SRC_API/KeychainTokenStore.swift"
link YanzhichengAPIClient.swift "$SRC_API/YanzhichengAPIClient.swift"
link YanzhichengAPIModels.swift "$SRC_API/YanzhichengAPIModels.swift"

if [[ -f "$IOS_DOCS/face3dapp/YanzhichengClientSecrets.plist" ]]; then
  ln -sf "$IOS_DOCS/face3dapp/YanzhichengClientSecrets.plist" "$TARGET/YanzhichengClientSecrets.plist"
  echo "链接: YanzhichengClientSecrets.plist"
fi

# 清理错误路径（旧版脚本误写到 apps/apps/）
WRONG="$ROOT/../apps/ios/MagicFaceApp/CloudAuth"
if [[ -d "$WRONG" ]]; then
  rm -rf "$(dirname "$(dirname "$WRONG")")/apps" 2>/dev/null || true
fi

echo ""
echo "完成 → $TARGET"
echo "在 Xcode 中将 CloudAuth 目录加入 MagicFaceApp target，并添加 YanzhichengClientSecrets.plist 到 Copy Bundle Resources。"
