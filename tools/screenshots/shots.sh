#!/bin/sh
# App Store screenshots, 6.9" (1320×2868): builds the app, opens each scene in the simulator, adds the caption.
#   tools/screenshots/shots.sh [locales]   e.g. "en vi"; default: every locale in captions.json
# Output: docs/appstore/screenshots/<locale>/<n>_<scene>.png
set -e
cd "$(dirname "$0")/../.."
SIM_NAME="iPhone 18 Pro Max"
SIM=$(xcrun simctl list devices available | grep "    $SIM_NAME (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
LOCALES=${1:-$(python3 -c "import json;print(' '.join(json.load(open('tools/screenshots/captions.json'))))")}
RAW=build/screenshots-raw

xcodegen generate -q
xcodebuild build -project Tegami.xcodeproj -scheme Tegami -destination "id=$SIM" -derivedDataPath build/dd \
  -clonedSourcePackagesDirPath build/SourcePackages CODE_SIGNING_ALLOWED=NO -quiet
xcrun simctl boot "$SIM" 2>/dev/null || true
xcrun simctl bootstatus "$SIM" -b >/dev/null
xcrun simctl status_bar "$SIM" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install "$SIM" "$(find build/dd/Build/Products -maxdepth 2 -name Tegami.app | head -1)"
# Warm-up launch: the first launch after install is slow and sometimes returns no process.
xcrun simctl launch "$SIM" com.tegami.tegami -Screenshots home >/dev/null 2>&1 || true
sleep 8

for loc in $LOCALES; do
  mkdir -p "$RAW/$loc" "docs/appstore/screenshots/$loc"
  # Store locale -> app language and explanation language (ja page shows easy Japanese).
  case "$loc" in fr-FR) app=fr; ex=fr ;; es-MX) app=es; ex=es ;; ja) app=ja; ex=ja-easy ;; *) app=$loc; ex=$loc ;; esac
  # The "in your language" and scam scenes have English/Vietnamese content: English set only.
  if [ "$loc" = en ]; then SCENES="result steps counter home vi scam"; else SCENES="result steps counter home"; fi
  n=1
  for scene in $SCENES; do
    xcrun simctl terminate "$SIM" com.tegami.tegami 2>/dev/null || true
    # The first launch after install sometimes returns no process: retry once.
    xcrun simctl launch "$SIM" com.tegami.tegami -Screenshots "$scene" -AppleLanguages "($app)" -explainLanguage "$ex" >/dev/null 2>&1 || {
      sleep 2; xcrun simctl launch "$SIM" com.tegami.tegami -Screenshots "$scene" -AppleLanguages "($app)" -explainLanguage "$ex" >/dev/null; }
    sleep 6
    xcrun simctl io "$SIM" screenshot "$RAW/$loc/$scene.png" >/dev/null 2>&1
    caption=$(python3 -c "import json,sys;print(json.load(open('tools/screenshots/captions.json'))[sys.argv[1]][sys.argv[2]])" "$loc" "$scene")
    swift tools/screenshots/frame.swift "$RAW/$loc/$scene.png" "$caption" "docs/appstore/screenshots/$loc/${n}_$scene.png"
    n=$((n + 1))
  done
  echo "$loc done"
done
