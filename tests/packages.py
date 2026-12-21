"""모든 플랫폼에 실제 데이터와 글꼴 라이선스가 포함됐는지 대조한다."""
from pathlib import Path
from zipfile import ZipFile
import struct

build = Path("build")
files = sorted(Path("data").glob("*.json")) + [Path("assets/ui/OFL.txt")]
assert len(files) == 10
with ZipFile(build / "android/ChimGame.apk") as apk:
    for file in files:
        assert apk.read("assets/" + str(file)) == file.read_bytes(), file
    assert any("blue.svg-" in name and name.endswith(".ctex") for name in apk.namelist())
    assert "assets/project.binary" in apk.namelist()
    assert "assets/scenes/main/main.gdc" in apk.namelist()
    assert not any(name.startswith("assets/tests/") for name in apk.namelist())
    for arch in ("arm64-v8a", "x86_64"):
        assert "lib/" + arch + "/libgodot_android.so" in apk.namelist()
    assert "org.chimgame.survival" in apk.read("AndroidManifest.xml").decode("utf-16-le", errors="ignore")
    print("Android APK 검사 통과")

for path in (
    build / "web/index.pck",
    build / "windows/ChimGame.exe",
    build / "macos/ChimGame.app/Contents/Resources/2026_chimGame.pck",
    build / "ios/ChimGame.pck",
):
    data = path.read_bytes()
    if path.suffix == ".exe":
        assert data[:2] == b"MZ" and data[-4:] == b"GDPC"
        offset = struct.unpack_from("<I", data, 60)[0]
        assert data[offset:offset+6] == b"PE\0\0\x64\x86"
        size = struct.unpack_from("<Q", data, len(data) - 12)[0]
        data = data[-size-12:-12]
        (build / "checks/windows.pck").write_bytes(data)
    assert data[:4] == b"GDPC", path
    assert b"blue.svg-" in data, path
    for file in files:
        assert file.read_bytes() in data, (path, file)
    print(path, "게임 데이터 검사 통과")
