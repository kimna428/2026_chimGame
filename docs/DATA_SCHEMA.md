# JSON 계약 초안

아래는 파일명별 대표 레코드를 모은 설명용 JSON이다. 실제 파일은 각 키의 값만 담는다. 수치는 검산용이며 배포 데이터가 아니다.

```json
{
 "tools.json":{"tools":[{"id":"awl","name_key":"tool.awl","sprite":"","behavior":"thrust","category":"passive_physical","rarity":"common","tags":["metal"],"cooldown":1.2,"mana_cost":0,"damage_ratio":1,"level_step":0.2,"max_level":5,"connections":[{"type":"if_connected_to_tag","tag":"metal","stat":"damage_ratio","bonus":0.25}]}]},
 "localization.json":{"ko":{"tool.awl":"송곳추"}},
 "enemies.json":{"enemies":[{"id":"mote","hp":10,"speed":60,"damage":2,"xp":1}]},
 "stages.json":{"stages":[{"id":"yard","waves":[{"start":0,"enemy":"mote","count":10,"interval":1}]}]},
 "recipes.json":{"recipes":[]},
 "skill_tree.json":{"nodes":[{"id":"force","branch":"strength","requires":[],"stat":"physical_attack","step":2,"max_rank":10}]},
 "balance.json":{"physical_attack":18,"power_xp":[5,10],"license_xp":[100,250],"weights":[80,15,4,1,0],"point_cap":170,"min_interval":0.1,"reduction_cap":0.8},
 "save.json":{"version":1,"license_level":1,"total_xp":0,"ranks":{},"first_results":[],"unlocks":[]}
}
```

## 필드와 제약

- id는 파일 내 고유한 영문 식별 문자열이다. name_key는 ko 표시 문자열 키, sprite는 빈 문자열 또는 res:// 이미지 경로다. 누락 이미지는 도형으로 대체한다. behavior는 허용된 행동 레지스트리 키다.
- category는 passive 또는 active와 physical 또는 magic을 밑줄로 결합한다. rarity는 기획서의 5등급 중 하나다. tags는 중복 없는 문자열 목록이다. cooldown은 양수 초, mana_cost는 비음수 기합, damage_ratio는 1레벨 계수, level_step은 레벨당 가산량, max_level은 양의 정수다.
- connections의 type은 for_each_connected, if_connected_to_tag, for_each_empty_slot 중 하나다. 두 번째만 tag가 필요하다. stat은 허용 능력치 키, bonus는 조건 단위당 가산값이다.
- 적 hp는 양수 체력, speed는 초당 픽셀, damage는 접촉 피해, xp는 구슬 경험치다. waves는 시작 초 start 순으로 정렬한다. enemy를 interval초 간격으로 count마리 생성한다. 마지막 생성 후 전멸을 기본 목표로 제안한다.
- 조합 예시 {"id":"forge","inputs":["awl","coil"],"result":"spark"}는 세 정의가 모두 있을 때만 유효하다. 재료는 순서 없는 두 ID이며 같은 쌍의 중복 식은 거부한다.
- branch는 strength, magic, dexterity 중 하나다. requires는 선행 노드 ID 목록이며 순환을 금지한다. stat에 투자당 step을 더하고 max_rank까지 1포인트씩 쓴다.
- physical_attack은 기본 물리 공격력이다. power_xp는 다음 레벨별 필요량, license_xp는 누적 기준이다. weights는 낮은 등급부터 비음수 가중치 5개로 합이 양수여야 한다. 후보가 있는 등급만 정규화한다. point_cap은 총 투자 한도, min_interval은 최소 초, reduction_cap은 감소율 상한이다.
- save.json만 user://에 둔다. version은 저장 형식, license_level은 total_xp와 대조할 자격증 레벨, ranks는 노드별 투자 정수, first_results와 unlocks는 최초 결과와 해금 ID 목록이다. 런 상태는 저장하지 않는 안이다.

예시에 표시한 필드는 필수로 제안한다. 배열과 객체 형태, 자료형, 유한수와 정수 여부, 범위를 먼저 확인하고 ID 색인 구축 후 참조와 태그, 행동, 번역 키를 검사한다. 오류는 예를 들어 tools.json tools[0].cooldown 위치와 기대 형식을 포함한다.

## 도구 추가 절차

data/tools.json과 data/localization.json에 등록한다. 새 동작만 scripts/tools/에 스크립트를 만들고 behavior_registry.gd에 연결한다. 필요하면 assets/tools/ 이미지, data/recipes.json과 해금 조건을 추가한다. tests/에서 정의 검증, 동일 도구 두 개의 독립 발동, 연결 해제, 이미지 없는 실행을 확인한다.

## Phase 1 추가 필수값

balance.json에 max_hp(최대 체력 100), max_mana(최대 기합 60), magic_attack(기합 공격력 20), starter(시작 도구 ID awl)를 추가했다. 실제 파일은 data/를 기준으로 한다. localization.json의 ui.title, ui.start, ui.back, ui.up, ui.save, ui.reset은 메뉴에 필요하다. 현재 허용 행동은 thrust 하나이며 data_db.gd의 RULES에서 검증한다. 행동 레지스트리는 전투 단계에 추가한다. 저장 검증은 임시로 자격증 레벨 상승당 1포인트와 도구 ID 기반 해금을 가정한다.
