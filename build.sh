#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
BUILD_DIR="$SCRIPT_DIR/build"
DIST_DIR="$SCRIPT_DIR/dist"
APP_PATH="$DIST_DIR/喝水提醒.app"
CONTENTS_DIR="$APP_PATH/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
MODULE_CACHE="$BUILD_DIR/ModuleCache"
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"

/bin/mkdir -p "$BUILD_DIR" "$DIST_DIR" "$MACOS_DIR" "$RESOURCES_DIR" "$MODULE_CACHE" "$ICONSET_DIR"

COMMON_FLAGS=(
  -fobjc-arc
  -fmodules
  -fmodules-cache-path="$MODULE_CACHE"
  -mmacosx-version-min=13.0
  -Wall
  -Wextra
)

echo "[1/5] 运行核心逻辑测试"
/usr/bin/clang "${COMMON_FLAGS[@]}" -O1 \
  -I"$SCRIPT_DIR/Sources" \
  "$SCRIPT_DIR/Sources/WRCore.m" \
  "$SCRIPT_DIR/Tests/WRCoreTests.m" \
  -framework Foundation \
  -o "$BUILD_DIR/WRCoreTests"
"$BUILD_DIR/WRCoreTests"

echo "[2/5] 生成水杯图标"
/usr/bin/clang "${COMMON_FLAGS[@]}" -O1 \
  "$SCRIPT_DIR/Tools/WRIconGenerator.m" \
  -framework Cocoa \
  -o "$BUILD_DIR/WRIconGenerator"
"$BUILD_DIR/WRIconGenerator" "$BUILD_DIR/AppIcon1024.png"
/usr/bin/sips -z 16 16 "$BUILD_DIR/AppIcon1024.png" --out "$ICONSET_DIR/icon_16x16.png" >/dev/null
/usr/bin/sips -z 32 32 "$BUILD_DIR/AppIcon1024.png" --out "$ICONSET_DIR/icon_16x16@2x.png" >/dev/null
/usr/bin/sips -z 32 32 "$BUILD_DIR/AppIcon1024.png" --out "$ICONSET_DIR/icon_32x32.png" >/dev/null
/usr/bin/sips -z 64 64 "$BUILD_DIR/AppIcon1024.png" --out "$ICONSET_DIR/icon_32x32@2x.png" >/dev/null
/usr/bin/sips -z 128 128 "$BUILD_DIR/AppIcon1024.png" --out "$ICONSET_DIR/icon_128x128.png" >/dev/null
/usr/bin/sips -z 256 256 "$BUILD_DIR/AppIcon1024.png" --out "$ICONSET_DIR/icon_128x128@2x.png" >/dev/null
/usr/bin/sips -z 256 256 "$BUILD_DIR/AppIcon1024.png" --out "$ICONSET_DIR/icon_256x256.png" >/dev/null
/usr/bin/sips -z 512 512 "$BUILD_DIR/AppIcon1024.png" --out "$ICONSET_DIR/icon_256x256@2x.png" >/dev/null
/usr/bin/sips -z 512 512 "$BUILD_DIR/AppIcon1024.png" --out "$ICONSET_DIR/icon_512x512.png" >/dev/null
/usr/bin/ditto "$BUILD_DIR/AppIcon1024.png" "$ICONSET_DIR/icon_512x512@2x.png"
/usr/bin/clang "${COMMON_FLAGS[@]}" -O1 \
  "$SCRIPT_DIR/Tools/WRICNSBuilder.m" \
  -framework Foundation \
  -o "$BUILD_DIR/WRICNSBuilder"
"$BUILD_DIR/WRICNSBuilder" "$ICONSET_DIR" "$BUILD_DIR/AppIcon.icns"
/usr/bin/sips -g format -g pixelWidth -g pixelHeight "$BUILD_DIR/AppIcon.icns"

echo "[3/5] 编译原生菜单栏 App"
/usr/bin/clang "${COMMON_FLAGS[@]}" -Os \
  -I"$SCRIPT_DIR/Sources" \
  "$SCRIPT_DIR/Sources/WRCore.m" \
  "$SCRIPT_DIR/Sources/WRBottleView.m" \
  "$SCRIPT_DIR/Sources/WRReminderScheduler.m" \
  "$SCRIPT_DIR/Sources/WRRestOverlayController.m" \
  "$SCRIPT_DIR/Sources/WRMainViewController.m" \
  "$SCRIPT_DIR/Sources/WRAppDelegate.m" \
  "$SCRIPT_DIR/Sources/main.m" \
  -framework Cocoa \
  -framework QuartzCore \
  -framework UserNotifications \
  -framework ServiceManagement \
  -o "$MACOS_DIR/WaterReminder"

echo "[4/5] 组装并签名应用包"
/usr/bin/ditto "$SCRIPT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
/usr/bin/ditto "$BUILD_DIR/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
/usr/bin/plutil -lint "$CONTENTS_DIR/Info.plist"
/usr/bin/codesign --force --sign - --identifier com.tallie.waterreminder --timestamp=none "$APP_PATH"

echo "[5/5] 验证应用包"
/usr/bin/codesign --verify --deep --strict --verbose=2 "$APP_PATH"
/usr/bin/file "$MACOS_DIR/WaterReminder"
/usr/bin/du -sh "$APP_PATH"
echo "完成：$APP_PATH"
