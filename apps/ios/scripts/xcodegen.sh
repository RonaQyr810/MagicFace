#!/bin/bash
# 生成工程并保留 Kitty 为默认真机 destination。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=/dev/null
source "$ROOT/scripts/device-default.sh"
SCHEME="$ROOT/MagicFaceApp.xcodeproj/xcshareddata/xcschemes/MagicFaceApp.xcscheme"
KITTY_ID="$MAGICFACE_DEVICE_ID"

cd "$ROOT"
xcodegen generate

# 确保 LaunchAction 指向 Kitty（xcodegen 可能重写 scheme 时补丁）
if [[ -f "$SCHEME" ]]; then
  python3 - "$SCHEME" "$KITTY_ID" <<'PY'
import sys, re
path, kitty_id = sys.argv[1], sys.argv[2]
text = open(path, encoding="utf-8").read()
if "selectedRunnableDestinationKey" not in text:
    text = text.replace(
        "allowLocationSimulation = \"YES\">",
        f'allowLocationSimulation = "YES"\n      runnableDestination = "device"\n      selectedRunnableDestinationKey = "{kitty_id}">',
        1,
    )
else:
    text = re.sub(
        r'selectedRunnableDestinationKey = "[^"]*"',
        f'selectedRunnableDestinationKey = "{kitty_id}"',
        text,
    )
open(path, "w", encoding="utf-8").write(text)
PY
fi

echo "✓ 工程已生成，默认真机: Kitty (${KITTY_ID})"
