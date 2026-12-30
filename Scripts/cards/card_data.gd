@tool
class_name CardData
extends Resource
## 카드 한 장의 데이터. cards/data/<덱 이름>/<카드 이름>.tres 로 저장된다.
##
## 칸은 두 그룹으로 나뉜다.
## - "웹 에디터" 그룹: 웹 카드 에디터가 담당. 카드 가져오기 때마다 덮어쓴다. 여기서 고쳐도 다음 가져오기에 사라진다.
## - "Godot" 그룹: Godot 에서 조합하는 비용·조건·효과. 카드 가져오기를 해도 유지된다.
##
## 이름과 값은 웹 에디터 내보내기 형식에 맞춘다 (attackType → attack_type 처럼 snake_case 로만 바꿈).
## 전투 규칙(설계 문서 3.3, 4.1~4.4): docs/superpowers/specs/2026-11-03-card-effect-system-design.md

@export_group("웹 에디터")
## 웹 에디터의 카드 id. 파일 이름과 같다. 다시 가져올 때 같은 카드를 찾는 기준.
@export var id: String
## 덱 전용 카드면 웹 에디터의 덱 id, 공용 카드면 "".
@export var deck_id: String
## 언어별 카드 이름 묶음 ({"ko": ..., "en": ...}). 화면에는 loc_name() 으로 읽는다.
@export var name_loc: Dictionary[String, String] = {}
## 언어별 카드 설명 묶음. 화면에는 loc_description() 으로 읽는다.
@export var description_loc: Dictionary[String, String] = {}
## 사용할 때 드는 SP. 전투에서 자동으로 SP 비용으로 처리된다 (costs 에 따로 넣지 않는다).
@export var sp: int = 1
## 분류: attack 공격(빨강) / skill 스킬(파랑) / special 특수(보라) / enemy 적 전용(검정, 플레이어 덱에 안 나옴)
@export_enum("attack", "skill", "special", "enemy") var category: String = "attack"
## 공격 종류
## melee  근접: 같은 행의 맨 앞 적에게 자동 적용. 그 행에 적이 없으면 못 씀
## ranged 원거리: 상대 편 아무 유닛을 기준으로 지정
## ally   아군: 아군 아무나(자신 포함)
## self   자신: 대상 지정 없이 즉시 사용
@export_enum("melee", "ranged", "ally", "self") var attack_type: String = "melee"
## 광역 범위: 기준 유닛에서의 칸 오프셋 목록 (화면 기준: x = 화면 오른쪽이 +, y = 행, 각각 −2..2 — 웹 에디터 5×5 를 보이는 대로). 비어 있으면 단일 대상.
@export var area: Array[Vector2i] = []
## 키워드 id 목록. 이름·설명은 cards/keywords/ 안의 KeywordData 에 있다 (KeywordData.find 로 id 로 찾음).
@export var keywords: PackedStringArray = []
## 카드 그림 경로 (보통 res://cards/art/...). 없으면 "".
@export_file("*.png", "*.jpg", "*.webp", "*.gif") var art: String
## 강화 단계 (최대 5). 각 단계도 CardData 이고, 같은 규칙으로 웹 에디터 칸만 덮어쓴다.
@export var upgrades: Array[CardData] = []

@export_group("Godot")
## 이 급부터 전투 보상과 상점에 나온다 (2026-12-30, Godot 담당 칸 — 카드 가져오기가 덮어쓰지 않음). TRAINEE(수습) = 처음부터.
## 덱 보기에서는 급이 모자라면 "아직 잠긴 카드"에 꽂힌다. 강화 카드에는 뜻이 없다 (원래 카드의 급을 본다).
@export var unlock_grade: UnitGrade.Rank = UnitGrade.Rank.TRAINEE
## 빌드 분류 (홍연 3단계 2026-12-05, 사용자 결정: 웹 에디터엔 없고 Godot 담당 칸 — 카드 가져오기가 덮어쓰지 않음).
## none 없음(세지 않음) / bleed 출혈 / frenzy 광폭 / survival 생존 / link 연계 / common 공용.
## 전투에서 쓴 카드의 빌드를 세어, 본능 고르기 후보 1장을 "가장 많이 쓴 빌드"에서 뽑는다.
@export_enum("none", "bleed", "frenzy", "survival", "link", "common") var build: String = "none"
## 덮치기 칸 수 (홍연 4단계 2026-12-08, Godot 담당 칸 — 카드 가져오기가 덮어쓰지 않음). 0 이면 보통 카드.
## 0 보다 크면 "덮치기 카드": 쓸 때 내 진영의 칸을 하나 고르고(지금 칸 포함, 이 칸 수 이내, 이동력 안 씀),
## 그 칸으로 이동한 뒤 그 행의 근접 대상을 친다. 그 행에 적이 없으면 이동만 하고 공격은 없다 (사용자 결정).
@export var dash_range: int = 0
## 칸 공격 (2026-12-24, Godot 담당 칸 — 카드 가져오기가 덮어쓰지 않음). 적의 원거리 공격 카드에서만 뜻이 있다.
## 켜면 라운드 시작에 노린 칸(광역 범위 area 포함, 화면의 붉은 칸)을 그대로 친다. 비어 있으면 빗나가고, 다른 아군이 서 있으면 그 아군이 맞는다.
## 끄면 지목 공격: 노린 아군이 옮겨도 따라간다. 적마다가 아니라 카드마다 정한다 (사용자 결정).
@export var tile_strike: bool = false
## 추가 비용 (SP 외). 예: 상태 수치 소모(StatusCost). 모두 지불할 수 있어야 카드를 쓸 수 있다.
@export var costs: Array[CardCost] = []
## 사용 조건. 예: 특정 상태 수치 이상(HasStatusCondition). 모두 만족해야 카드를 쓸 수 있다.
@export var conditions: Array[CardCondition] = []
## 효과 목록. 위에서부터 차례로 실행된다. 예: 피해 → 상태 부여.
@export var effects: Array[CardEffect] = []
## 이 카드를 쓸 때 사용자가 재생할 애니메이션 이름 (사용자 UnitData.battle_frames 안의 이름. 예: "punch").
## 비워 두거나 사용자에게 그 애니메이션이 없으면 재생하지 않는다.
@export var animation: StringName
## 이 카드를 쓸 때 재생할 연출 씬 (루트 = CardPerformance). 비우면 연출 없이 결과를 바로 보여 준다.
## 이동 좌표·시간·피격 반응 변경 등은 전부 연출 씬 안에서 정한다. Godot 담당 칸이라 카드 가져오기가 덮어쓰지 않는다.
@export var performance: PackedScene
## 카드 그림으로 쓸 동작 한 장 (주인의 전투 그림에서 고른다). 위의 art 에 그림이 있으면 그 그림이 먼저다.
## 비우면 공격 카드는 공격 동작의 마지막 장, 나머지는 서 있는 모습. 공용 카드는 유닛마다 UnitData.card_poses 에서 고른다.
@export var pose: CardPose


## 지금 언어의 이름
func loc_name() -> String:
	return Loc.pick(name_loc)


## 지금 언어의 설명
func loc_description() -> String:
	return Loc.pick(description_loc)
