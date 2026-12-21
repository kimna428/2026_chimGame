#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
engine="${GODOT:-$HOME/Downloads/Godot.app/Contents/MacOS/Godot}"
mkdir -p build/{checks,web,android,macos,ios,windows}
touch build/.gdignore
for preset in Web Windows macOS iOS; do
  log="build/checks/$preset.log"
  "$engine" --headless --path . --export-debug "$preset" >"$log" 2>&1 || { tail -25 "$log"; exit 1; }
  if grep -q 'ERROR:' "$log"; then grep 'ERROR:' "$log"; exit 1; fi
  echo "$preset 디버그 내보내기 완료"
done
plutil -lint build/ios/ChimGame.xcodeproj/project.pbxproj build/ios/ChimGame/ChimGame-Info.plist
codesign --verify build/macos/ChimGame.app
bash tools/android.sh
python3 tests/packages.py
