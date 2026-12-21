# 로컬 빌드와 검증

Godot 4.8.stable.official.6b1d9928d 및 같은 버전의 공식 내보내기 템플릿을 사용한다. 기본 실행 파일은 ~/Downloads/Godot.app/Contents/MacOS/Godot이다. 다른 위치라면 GODOT 환경 변수를 지정한다. build/는 Git에서 제외한다. 이 디렉터리 전체에는 테스트용 키와 도구가 있으므로 배포할 때는 대상별 산출물만 사용한다.

|대상|산출물|이번 검사|
|---|---|---|
|macOS|build/macos/ChimGame.app|로컬 코드 서명 검사 및 M4에서 창 실행|
|Web|build/web/|Chrome WebGL 2에서 한글 메뉴, 가방, 전투와 합성 멀티터치 확인|
|Windows x86-64|build/windows/ChimGame.exe|실행 파일 형식 및 내장 팩 검증, 추출한 팩을 Mac용 Godot에서 로드|
|Android|build/android/ChimGame.apk|arm64-v8a와 x86_64, ZIP 무결성 및 APK v2·v3 디버그 서명 확인|
|iOS|build/ios/ChimGame.xcodeproj|Xcode 프로젝트 생성, 프로젝트 및 Info.plist 문법 검사, Mac용 Godot에서 게임 팩 로드|

모두 개발용이다. macOS 배포 공증, Windows 실기 실행, Android 기기 설치 및 iOS 앱 컴파일과 서명은 별도 검증 대상이다. Apple과 Android 앱 식별자는 임시 값 org.chimgame.survival이다.

## 재현

macOS에서 Godot 4.8 템플릿, JDK 17, Python 3, Node 22와 Chrome을 준비한다. 이 작업 공간에는 검증한 Temurin 17이 build/deps/jdk/Contents/Home에 있다. 다른 환경에서는 JAVA_HOME을 지정한다.

```sh
bash tests/check.sh
bash tools/export.sh
node tests/web.mjs
```

- check.sh는 출력과 종료 코드를 함께 검사한다. Godot의 assert 오류가 있어도 프로세스가 성공 코드로 끝나는 경우를 잡는다.
- export.sh는 Web, Windows, macOS, iOS를 내보내고 android.sh와 tests/packages.py를 실행한다. 모든 산출물에 실제 JSON 7종과 고운돋움 OFL.txt가 들어 있는지 비교한다.
- Android는 새 빌드 사본에서만 편집기 플러그인을 켜고 Godot 공식 디버그 템플릿을 사용한다. Google Maven의 Apache 2.0 apksig 8.9.2와 JDK로 별도 서명한다. Android SDK와 시스템 JDK 설정을 바꾸지 않는다. 로컬 테스트 키 build/deps/debug.p12는 배포 서명용으로 쓰지 않는다. SDK를 설정한 환경에서는 Android 프리셋을 직접 사용할 수도 있다.
- iOS는 프로젝트만 내보낸다. 이 Mac에는 Command Line Tools만 있다. 전체 Xcode에서 생성 프로젝트를 열고 Signing & Capabilities에서 실제 팀과 앱 ID를 선택한다. 프로젝트 변수 CHIM_TEAM_ID를 설정하거나 팀 값을 교체한다. 실제 iPhone에서 빌드와 화면 안전 영역을 확인할 때까지 설치용 IPA가 없다.
- Web은 단일 스레드 설정이다. tests/web.mjs는 별도 Chrome 프로필과 루프백 서버로 실행해 build/checks/web-*.png에 화면을 기록한다.
- Godot 편집기가 macOS 공용 설정과 템플릿 경로의 Godot/godot 표기 차이를 경고한다. 프로젝트 내부 경로에서는 해당 경고가 없었다. 공용 폴더명은 변경하지 않았다.

## 성능 재검사

```sh
~/Downloads/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/profile.gd
~/Downloads/Godot.app/Contents/MacOS/Godot --path . --script res://tests/frames.gd
```

첫 검사는 렌더링을 제외한 물리 틱을 측정한다. 둘째 검사는 1280×720에서 적 240개와 적 탄 240개를 두고 전투 로직과 화면 그리기를 포함한 프레임 간격을 측정한다. 180프레임 중 앞 30개를 제외한다. 공격 도구와 피격으로 개체 수가 바뀌지 않게 한 합성 부하이며 일반 플레이나 모바일 성능을 보장하지 않는다.

## 기기에서 남은 확인

- Windows PC에서 EXE 실행, 첫 게임과 재실행 후 프로필 로드, 한글 표시, 우클릭과 숫자키를 확인한다.
- Android 기기에서 APK를 설치하고 조이스틱을 유지한 채 광선을 조준한다. 터치 ID 해제, 가방 교환과 앱 복귀를 확인한다.
- iOS 서명 후 같은 조작과 가로 화면 가장자리, 기기별 프레임 간격, 앱 종료 후 복원을 확인한다.
