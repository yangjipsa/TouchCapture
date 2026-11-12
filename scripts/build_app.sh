#!/bin/zsh
# TouchCapture.app 번들을 만든다. Xcode 없이 Command Line Tools 만으로 동작.
#   ./scripts/build_app.sh            → build/TouchCapture.app
#   ./scripts/build_app.sh --install  → /Applications 에도 복사(로그인 시 자동 실행은 설치본에서 켠다)
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
BIN=$(swift build -c release --show-bin-path)/TouchCapture
APP=build/TouchCapture.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/TouchCapture"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>TouchCapture</string>
  <key>CFBundleDisplayName</key><string>TouchCapture</string>
  <key>CFBundleIdentifier</key><string>kr.touchlabs.touchcapture</string>
  <key>CFBundleExecutable</key><string>TouchCapture</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
</dict>
</plist>
PLIST

# 앱 아이콘(.icns): 없으면 생성
if [[ ! -f Resources/AppIcon.icns ]]; then
  echo "아이콘 생성 중…"
  mkdir -p Resources build
  swift scripts/make_icon.swift build/AppIcon.iconset >/dev/null
  iconutil -c icns build/AppIcon.iconset -o Resources/AppIcon.icns
fi
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

# 임시(ad-hoc) 서명이지만 요구사항을 번들 ID 로 고정해서,
# 다시 빌드해도 화면 기록 권한이 풀리지 않게 한다.
codesign --force --sign - -r='designated => identifier "kr.touchlabs.touchcapture"' "$APP"
echo "빌드 완료: $PWD/$APP"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x TouchCapture 2>/dev/null || true
  rm -rf /Applications/TouchCapture.app
  cp -R "$APP" /Applications/
  echo "설치 완료: /Applications/TouchCapture.app"
fi
