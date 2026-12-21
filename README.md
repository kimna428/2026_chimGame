# 2026_chimGame

가방의 도구 배치로 자동 공격과 수동 스킬을 조율하는 2D 탑다운 생존 로그라이트. 현재 Phase 1 기반 구현 단계다.

## 개발 및 실행

macOS Apple Silicon과 VS Code를 기준으로 Godot 4.x 표준판과 정적 타입 GDScript를 사용한다. Compatibility, 1280×720, canvas_items, expand를 적용했다. 목표 환경은 macOS, Windows, Android, iOS, Web이다.

프로젝트 루트에서 아래 명령으로 버전 확인과 실행이 가능하다. Godot에서 project.godot를 가져온 뒤 F5로 실행해도 된다.

```sh
~/Downloads/Godot.app/Contents/MacOS/Godot --version
~/Downloads/Godot.app/Contents/MacOS/Godot --path .
```

## 예정 조작

PC는 WASD 또는 방향키로 이동하고 마우스로 조준한다. 우클릭과 숫자키로 스킬을 쓴다. 모바일은 왼쪽 스틱과 오른쪽 스킬 버튼을 동시에 쓴다. 가방에서는 드래그하거나 두 칸을 차례로 선택한다.

[원안](SPEC.md) · [게임 규칙](docs/GAME_DESIGN.md) · [구조](docs/ARCHITECTURE.md) · [데이터](docs/DATA_SCHEMA.md) · [계획](docs/ROADMAP.md) · [진행](docs/PROGRESS.md) · [결정 기록](docs/DECISIONS.md)

## Phase 1 확인

출격 준비실에서 저장 후 다시 읽기를 누르면 프로필을 검증한다. 능력치 테스트에서 송곳추를 강화하고 런 초기화로 1레벨 복귀를 확인한다. macOS 저장 위치는 ~/Library/Application Support/2026_chimGame/save.json이다.

자동 검사는 별도의 임시 프로필을 쓴다.

```sh
~/Downloads/Godot.app/Contents/MacOS/Godot --path . --script res://tests/phase1.gd
```
