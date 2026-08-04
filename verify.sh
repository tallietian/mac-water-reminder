#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
APP_PATH="$SCRIPT_DIR/dist/喝水提醒.app"
EXECUTABLE="$APP_PATH/Contents/MacOS/WaterReminder"

if [[ ! -d "$APP_PATH" ]]; then
  echo "未找到应用包，请先运行 build.sh" >&2
  exit 1
fi

/usr/bin/plutil -lint "$APP_PATH/Contents/Info.plist"
/usr/bin/codesign --verify --deep --strict --verbose=2 "$APP_PATH"
/usr/bin/file "$EXECUTABLE"
/usr/bin/otool -L "$EXECUTABLE"
"$SCRIPT_DIR/build/WRCoreTests"

PHOTO_COUNT=$(/usr/bin/find "$SCRIPT_DIR/.." -maxdepth 1 -type f -name '*.jpg' | /usr/bin/wc -l | /usr/bin/tr -d ' ')
if [[ "$PHOTO_COUNT" != "5" ]]; then
  echo "原始照片数量异常：预期 5，实际 $PHOTO_COUNT" >&2
  exit 1
fi

if /usr/bin/grep -R -E 'NSURLSession|NSURLConnection|socket\(' "$SCRIPT_DIR/Sources" >/dev/null; then
  echo "发现未预期的网络调用" >&2
  exit 1
fi

SIZE_KB=$(/usr/bin/du -sk "$APP_PATH" | /usr/bin/awk '{print $1}')
if (( SIZE_KB > 5120 )); then
  echo "应用包超过 5 MB：${SIZE_KB} KB" >&2
  exit 1
fi

echo "验证通过：照片 5 张未纳入 App，包体 ${SIZE_KB} KB，无网络调用。"
