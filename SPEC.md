1. 프로젝트 개요 및 기술 스택

• 엔진 및 언어: Godot 4.x (GDScript 정적 타입 사용), Compatibility 렌더러(웹 HTML5·Android·iOS 호환)
• 화면 및 입력 대응: 기준 해상도 1280x720 (stretch mode: canvas_items, aspect: expand), PC는 WASD/방향키 이동 + 마우스 조준 + 숫자/우클릭 액티브 발동, 모바일은 화면 좌측 가상 조이스틱 + 우측 액티브 버튼 터치
• 저장소 연동: 현재 2026_chimGame 루트에 project.godot를 두고, 게임 수치·노드·도구 정의는 전부 res://data/*.json으로 분리
• 저작권 주의: 개인·친구 테스트용 프로토타입으로 시작하되, 앱 스토어 정식 출시 전에는 캐릭터명·도구명·스프라이트를 오리지널 디자인으로 교체할 수 있도록 모든 표시 텍스트와 이미지 경로를 데이터 파일에서 참조

2. 디렉터리 구조

코드 보기
다이어그램 SVG 다운로드

3. 핵심 기능 명세


A. 이중 성장과 3갈래 스킬트리

• 런 밖 성장(자격증 레벨): 스테이지 클리어 또는 희귀(Rare)·영웅(Epic) 도구 최초 조합 시 자격증 경험치를 획득해 스킬 포인트를 얻음
• 무료 초기화: 스테이지 진행 중(in_run == true)이 아닐 때만 노드 투자와 전체 초기화를 허용하고 user://save.json에 즉시 저장
• 총 포인트 상한: 3갈래 전체 노드 합산 최대 170포인트로 제한
• 갈래 구성:
	• 토벌력(strength): 사스마타 숙련(물리 공격력), 튼튼한 볼살(최대 체력), 흰 쌀밥 휴식(초당 체력 회복), 예비 몽둥이(액티브 충전 수), 안전모 착용(피해 감소), 끈질긴 버티기(지속시간)
	• 기합(magic): 우사기 괴성(기합 공격력), 큰 목소리(최대 기합), 숨 고르기(초당 기합 회복), 목 아끼기(기합 소모 감소), 쿠리만쥬의 안주(시작 보너스), 빠른 재정비(쿨타임 감소)
	• 눈치(dexterity): 쪼르르 달리기(이동 속도), 제초 아르바이트(Power Exp 획득량), 허둥지둥 연타(공격·발동 속도), 싫은 건 패스(Banish 횟수), 반짝이 스티커(Enchant 횟수), 뽑기 운빨(상위 등급 확률), 급소 콕 찌르기(치명타 확률), 대박 한 방(치명타 피해)
• 런 내 성장(Power Level): 처치한 적이 떨어뜨리는 구슬로 경험치를 채워 레벨업하며, 선택지 카드에서 Banish(이번 런에서 제외)와 Enchant(선택지 강화)를 지원

B. 가방 슬롯·인접 연결·조합

• 그리드 규칙: 초기 3x2(6칸) 가방으로 시작하고, 모바일 조작 편의를 위해 드래그 앤 드롭과 칸 탭 후 대상 칸 탭(스왑)을 둘 다 지원
• 연결 조건 평가: 상하좌우 인접 칸을 기준으로 for_each_connected, if_connected_to_tag, for_each_empty_slot 규칙을 평가해 출격 직전과 도구 교체 시 stat_calculator.gd가 최종 수치를 다시 계산
• 등급 및 조합: common, rare, epic, legendary, mythic 5등급을 지원하고, 조합 가능한 재료 쌍은 가방 UI에서 연결선으로 표시

C. 도구 13종 및 발동 규칙

• 패시브 물리(자동): pink_sasumata(최근접 찌르기), blue_sasumata(회전 참격 고리), thorn_weed(피격·접촉 반격), weed_trap(이동 경로 덫 설치)
• 액티브 물리(수동): ambush_poke(최고 체력 적 뒤로 이동 후 강타)
• 패시브 기합(자동): pochette_barrier(주기적 보호막), hayahaya_cyclone(주변 밀어내기 회오리), boomerang_rod(왕복 투사체), spicy_ramen_fire(폭발 구슬), hot_broth_breath(전방 부채꼴 연속 피해)
• 액티브 기합(수동): urayaha_beam(지정 방향 관통 광선), cracker_mine(지연 광역 지뢰), scurry_escape(이동·커서 방향 순간이동)

4. 데이터 스키마 (res://data/tools.json)

json
{
  "tools": [
    {
      "id": "pink_sasumata",
      "name": "분홍 사스마타",
      "sprite": "res://assets/tools/pink_sasumata.png",
      "category": "passive_physical",
      "rarity": "common",
      "tags": ["sasumata", "physical"],
      "cooldown": 1.2,
      "mana_cost": 0,
      "damage_ratio": 1.0,
      "connections": [
        { "type": "if_connected_to_tag", "tag": "sasumata", "stat": "damage_ratio", "bonus": 0.25 }
      ]
    },
    {
      "id": "urayaha_beam",
      "name": "우라야하 빔",
      "sprite": "res://assets/tools/urayaha_beam.png",
      "category": "active_magic",
      "rarity": "rare",
      "tags": ["shout", "magic"],
      "cooldown": 6.0,
      "mana_cost": 25,
      "damage_ratio": 2.8,
      "connections": [
        { "type": "for_each_empty_slot", "stat": "damage_ratio", "bonus": 0.1 }
      ]
    }
  ]
}
코드를 사용할 때는 주의가 필요합니다.

5. Codex 단계별 구현 순서 및 완료 기준

1. 1단계(기반·데이터): project.godot, data/*.json, data_db.gd, game_state.gd, stat_calculator.gd를 생성하고, 임시 도형(ColorRect/Polygon2D)만으로 에러 없이 실행되는지 확인
2. 2단계(전투 MVP): stage.tscn에 이동·가상 조이스틱·적 스폰·경험치 구슬을 구현하고, 우선 4종(pink_sasumata, pochette_barrier, urayaha_beam, scurry_escape)이 자동·수동으로 발동되게 연결
3. 3단계(가방·스킬트리 UI): hub.tscn에서 3x2 가방 배치(드래그·탭 겸용), 인접 연결선 표시, 3갈래 스킬트리 투자·초기화, user://save.json 저장·불러오기를 연결
4. 4단계(확장·빌드): 나머지 도구 9종, 조합식, Banish·Enchant 레벨업 선택지를 추가하고, Web(HTML5)과 Android 디버그 빌드가 각각 정상 동작하는지 검증
원하시면 Codex에 바로 붙여넣을 수 있도록 다음 파일의 전체 초안을 이어서 작성해 드릴게요:
• 3갈래 20개 노드가 모두 들어간 data/skill_tree.json 전체 파일
• 도구 13종이 모두 들어간 data/tools.json 전체 파일
• 인접 칸 연결 보너스를 계산하는 stat_calculator.gd 코드