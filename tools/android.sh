#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
engine="${GODOT:-$HOME/Downloads/Godot.app/Contents/MacOS/Godot}"
java_home="${JAVA_HOME:-$PWD/build/deps/jdk/Contents/Home}"
mkdir -p build/deps build/checks build/android
touch build/.gdignore
if ! test -f build/deps/apksig.jar; then
  curl -fsSL https://dl.google.com/dl/android/maven2/com/android/tools/build/apksig/8.9.2/apksig-8.9.2.jar -o build/deps/apksig.jar
fi
echo 'c070ed1394629d74641aa0906f60b2ffa1ee77e6366a1f93437f59717b1aeb89  build/deps/apksig.jar' | shasum -a 256 -c -
if ! test -f build/deps/debug.p12; then
  "$java_home/bin/keytool" -genkeypair -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -storetype PKCS12 -dname "CN=Android Debug,O=Android,C=US" -storepass android -keystore build/deps/debug.p12
fi
# 에디터 설정과 실제 프로젝트를 건드리지 않도록 별도 내보내기 사본을 사용한다.
stage=$(mktemp -d "$PWD/build/android-source.XXXXXX")
cp -R assets data scenes scripts project.godot export_presets.cfg "$stage/"
mkdir -p "$stage/addons/pack"
cp tools/android_template.gd "$stage/addons/pack/"
printf '[plugin]\nname="ChimGame Pack"\nauthor="ChimGame"\nversion="1"\ndescription="APK"\nscript="android_template.gd"\n' > "$stage/addons/pack/plugin.cfg"
printf '\n[editor_plugins]\nenabled=PackedStringArray("res://addons/pack/plugin.cfg")\n' >> "$stage/project.godot"
"$engine" --headless --path "$stage" --import >build/checks/android-import.log 2>&1
"$engine" --headless --path "$stage" --editor --quit-after 1200 -- --apk >build/checks/package.log 2>&1
grep '패키징 OK' build/checks/package.log
"$java_home/bin/java" -cp build/deps/apksig.jar tools/SignDebug.java
unzip -tq build/android/ChimGame.apk
