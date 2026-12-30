@tool
class_name StatusData
extends Resource
## 상태(버프 / 디버프 / 패시브) 하나의 데이터. 게임에서 쓸 상태는 .tres 로 만들어 둔다.
## 예: 출혈, 핏방울, 피의 갈망 (노션 "버프 상태" DB)
##
## 상태 = 트리거(언제 → 무엇을) + 스탯 보정 + 카드 대체. (설계 문서 4.5)
## - 같은 상태가 다시 걸리면 수치를 하나로 합친다 (부여자별로 나누지 않음).
## - 수치 감소 규칙은 상태마다 다르므로 공통 시스템이 없다. 각자 트리거로 정한다.
##   예) "차례 종료 시 수치 −1" = TURN_END 트리거 + ModifyStacksEffect(−1)

## 숫자가 뜻하는 것: 수치 / 남은 차례 / 남은 횟수
enum CountKind { STACKS, TURNS, TIMES }

## 상태 id. 같은 id 면 같은 상태로 보고 수치를 합친다. 비용·배율·트리거가 이 id 로 상태를 찾는다.
@export var id: String
## 언어별 이름 묶음 ({"ko": ..., "en": ...}). 화면에는 loc_name() 으로 읽는다.
@export var name_loc: Dictionary[String, String] = {}
## 언어별 설명 묶음 (툴팁 등). loc_description() 으로 읽는다.
@export var description_loc: Dictionary[String, String] = {}
## 종류 (BUFF 버프 / DEBUFF 디버프 / PASSIVE 패시브). 규칙에는 영향 없고 분류·표시용.
@export var tag: BattleTypes.StatusTag = BattleTypes.StatusTag.BUFF
## 수치를 쓰는 상태인지. true 면 수치가 0 이하가 되는 순간 사라진다.
## 단, 태그가 PASSIVE 면 0 이 되어도 사라지지 않는다 (핏방울처럼 쌓았다 쓰는 카운터용).
## 수치 없이 계속 유지되는 상태는 false.
@export var uses_stacks: bool = true
## 최대 수치 (0 = 제한 없음). 더 걸려도 이 값에서 멈춘다. 예) 상처가 힘 중첩 5 (홍연 3단계 2026-12-05)
@export var max_stacks: int = 0
## true 면 이미 걸린 상태에 다시 걸 때 수치를 더하지 않고 큰 쪽을 남긴다 (max(지금, 새 수치)).
## 예) 표식: 출혈 — 핏빛 표식(1) 위에 짙은 표식(2)이면 2, 반대여도 2 (홍연 4단계 2026-12-08)
@export var keep_higher_stacks: bool = false
## 라운드당 트리거 발동 횟수 제한 (0 = 제한 없음). 이 상태의 트리거들이 실제로 효과를 실행한 횟수를 합쳐 센다.
## 라운드가 시작될 때 0 으로 돌아간다. 예) 표식: 출혈 "라운드당 3회"
@export var max_triggers_per_round: int = 0
## 새 라운드 시작 시 방어도가 초기화되지 않게 하는 상태인지 (방어도 유지 예외용).
@export var keeps_block: bool = false
## 도발: 이 상태를 가진 유닛이 있으면 상대 편의 근접·원거리 공격은 이 유닛만 노릴 수 있다.
@export var taunts: bool = false
## 대신 맞기: 이 상태를 가진 유닛이 받을 공격을 상태를 건 유닛이 대신 받는다.
## 카드 공격만 해당하고, 상태로 생긴 피해(출혈 등)는 대신 받지 않는다. 건 유닛이 죽으면 효과가 없다.
@export var guarded_by_applier: bool = false
## 대신 맞을 때 피해를 몇 % 줄일지 (0 = 그대로). guarded_by_applier 일 때만 쓴다.
@export var guard_reduction: float = 0.0
## 언제 무엇을 할지 목록
@export var triggers: Array[StatusTrigger] = []
## 이 상태를 가진 동안 적용되는 스탯 보정
@export var modifiers: Array[StatModifier] = []
## 카드 대체: { 원본 CardData: 대체 CardData }.
## 이 상태를 가진 유닛이 원본 카드를 보거나 쓰면 대체 카드로 취급한다.
@export var replacements: Dictionary = {}

@export_group("전투 규칙")
## 받는 피해 % (25 = 25% 더 받음, −25 = 25% 덜 받음). 붙은 상태들의 값을 더한다. 상태 피해(출혈 등)에도 적용.
## 예) 취약 +25, 보호 −25. 피해 = 들어온 피해 × (1 + 주는 쪽 합/100) × (1 + 받는 쪽 합/100), 내림, 최소 1
@export var damage_taken_percent: float = 0.0
## 주는 피해 %. 행위자가 있는 피해(카드·반격)에만 적용 — 상태로 생긴 피해는 아무도 준 것이 아니다.
## 예) 약화 −25, 광폭 +20
@export var damage_dealt_percent: float = 0.0
## 공격받는 피해 %: 받는 피해 % 와 같지만 행위자가 있는 피해(카드·반격)에만 — 상태 피해(출혈 등)에는 안 붙는다.
## 예) 사냥감 +20 ("표식 대상을 공격하는 모든 아군의 피해 +20%", 홍연 4단계 2026-12-08)
@export var damage_taken_percent_attacks: float = 0.0
## 수치당 주는 피해 %: 주는 피해 % 에 수치 × 이 값을 더한다 (행위자가 있는 피해만). 예) 상처가 힘 10 (최대 5중첩)
@export var damage_dealt_percent_per_stack: float = 0.0
## 대상 상태별 주는 피해: 대상이 이 id 의 상태를 가지고 있으면 bonus_vs_status_percent 를 주는 피해 % 에 더한다.
## 행위자가 있는 피해에만 (상태 피해 제외). 비우면 없음. 예) 충혈: "bleed" 20 — 출혈 걸린 적에게 +20% (홍연 2단계 2026-12-05)
@export var bonus_vs_status_id: String = ""
## bonus_vs_status_id 상태가 걸린 대상에게 더하는 주는 피해 % (20 = 20% 더)
@export var bonus_vs_status_percent: float = 0.0
## 조건 상태: 비어 있지 않으면 주인이 이 id 의 상태를 가지고 있을 때만 이 그룹("전투 규칙")의 칸이 적용된다.
## 트리거·스탯 보정은 조건과 상관없이 동작한다. 예) 버티는 짐승: "frenzy" — 광폭일 때만 받는 피해 −20% (홍연 3단계)
@export var requires_status_id: String = ""
## 받는 회복 %. 모든 회복(카드·아이템·재생·흡혈)에 적용, 내림, 최소 1. 예) 치유 감소 −50
@export var heal_received_percent: float = 0.0
## 얻는 방어도 %. 모든 방어도 얻기에 적용, 내림, 최소 1. 예) 균열 −50
@export var block_gained_percent: float = 0.0
## 차례 시작 드로우 장수 증감 (장). 아군에게만 효과 — 적은 1장 뽑기 규칙이라 무시 (사용자 결정 2026-12-02). 예) 방해 −1
@export var draw_change: int = 0
## 흡혈: 주인이 준 피해(최종 피해량)의 이 % 만큼 주인이 회복한다 (내림, 0 이면 없음). 예) 광폭 10
@export var lifesteal_percent: float = 0.0
## 카드 피해 고정 보너스: 주인이 카드로 주는 피해(DamageEffect)의 기준값에 수치 × 이 값을 더한다.
## 공격 × % 다음, 배율·치명·피해 % 앞에 더한다. 반격·상태 피해에는 붙지 않는다. 예) 들끓는 피 1 (홍연 1단계 2026-12-04)
@export var card_damage_bonus_per_stack: float = 0.0
## 불굴: HP 가 0 이 될 때(피해든 HP 감소든) 1 로 버티고 수치 −1 (사용자 결정 2026-12-02).
@export var prevents_death: bool = false
## 면역: 디버프가 걸리려 할 때 막고 수치 −1. 이미 걸린 디버프의 수치 추가도 막는다.
@export var blocks_debuffs: bool = false
## 은신: 원거리 공격의 대상으로 고를 수 없다 (근접·광역은 그대로 맞음, 사용자 결정 2026-12-02).
## 그 편이 모두 은신이면 평소처럼 고를 수 있고, 도발이 있으면 도발이 먼저다.
@export var stealth: bool = false
## 봉인: 이 분류(카드 category 값 attack 공격 / skill 스킬 / special 특수)의 카드를 쓸 수 없다. 비우면 없음.
@export var sealed_category: String = ""

@export_group("표시")
## 상태 칸(아이콘)에 보이지 않는 상태. 규칙은 그대로 적용된다.
## 예) 혈안의 레벨 효과(미몽·반개·개안·충혈·혈안) — 혈안 아이콘 툴팁에 단계 줄로만 보인다 (홍연 2단계 2026-12-05)
@export var hidden: bool = false
## 상태 기호 그림 (`Art/ui/ink/icons/` 의 흰 도트 그림, 아래 색을 입힌다). 비우면 이름 첫 글자로 임시 표시.
@export var icon: Texture2D
## 기호에 입힐 색
@export var icon_color: Color = Color.WHITE
## 숫자의 뜻. 설명 쪽지에 "수치 3" / "3차례 남음" / "3번 남음" 으로 보인다 (규칙에는 영향 없음)
@export var count_kind: CountKind = CountKind.STACKS
## true 면 상태 칸에 수치 대신 레벨(StatusInstance.level)을 보인다. 예) 혈안 — 수치는 본능 코인이라 설명 쪽지에만 나온다
@export var show_level: bool = false

@export_group("전투 이펙트")
## 이 상태를 가진 동안 유닛 그림 **뒤**에 반복 재생할 애니메이션 묶음 (첫 애니메이션을 튼다). 비우면 없음.
## 수치를 쓰는 상태는 수치가 0 이 되어 사라지면 같이 사라진다.
@export var effect_behind: SpriteFrames
## 이 상태를 가진 동안 유닛 그림 **앞**에 반복 재생할 애니메이션 묶음. 비우면 없음.
@export var effect_front: SpriteFrames


# 상태 id → StatusData. find() 가 처음 쓰일 때 폴더를 한 번 훑어 채운다
static var _by_id := {}


## id 로 상태 데이터를 찾는다 (파일 이름은 id 와 다를 수 있다). 없으면 null.
## 상태를 id 로만 아는 효과(출혈 2배 등)가 카드에 그 상태의 기호를 보일 때 쓴다.
static func find(status_id: String) -> StatusData:
	if _by_id.is_empty():
		for path in ResDir.tres_paths("res://statuses/data"):
			var data := load(path) as StatusData
			if data:
				_by_id[data.id] = data
	return _by_id.get(status_id)


## 지금 언어의 이름
func loc_name() -> String:
	return Loc.pick(name_loc)


## 지금 언어의 설명
func loc_description() -> String:
	return Loc.pick(description_loc)
