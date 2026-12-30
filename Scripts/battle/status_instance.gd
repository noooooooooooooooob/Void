class_name StatusInstance
extends RefCounted
## 유닛에 실제로 붙어 있는 상태 하나. 데이터(StatusData)는 공유하고, 수치·부여자는 유닛마다 따로.

## 상태 데이터 (트리거, 보정, 카드 대체)
var data: StatusData
## 이 상태를 가진 유닛.
## 유닛도 statuses 로 이 인스턴스를 들고 있으므로 약한 참조(WeakRef)로 둔다 — 서로 강하게 잡으면 메모리에서 안 풀린다.
var owner: BattleUnit:
	get:
		return _owner.get_ref() if _owner else null
	set(value):
		_owner = weakref(value) if value else null
## 마지막으로 이 상태를 건 유닛. 트리거 효과의 행위자가 된다 (예: 출혈 피해를 "준 쪽").
## 장비·패시브는 자기 자신이 건 것이라 owner 와 같은 이유로 약한 참조.
var applier: BattleUnit:
	get:
		return _applier.get_ref() if _applier else null
	set(value):
		_applier = weakref(value) if value else null
## 현재 수치
var stacks: int = 0
## 아직 붙어 있는지. 제거되면 false 가 되고, 이후 트리거는 무시된다.
var active: bool = true
## 추가 설명 줄: 상태가 붙은 뒤 생긴 사실 (예: 혈안 — 레벨업 때 고른 본능 카드 "본능: 송곳니").
## 상태 아이콘 툴팁이 데이터 설명 아래에 줄마다 보여 준다. 상태가 사라지면 같이 사라진다.
var notes: PackedStringArray = PackedStringArray()
## 레벨 (레벨이 있는 상태만 씀, 기본 0). 예) 혈안 0~4 — LevelUpEffect 가 올리고 LevelBelowCondition 이 본다 (홍연 2단계 2026-12-05)
var level: int = 0
## notes 중 강조(노란 글씨)할 줄 번호. −1 이면 강조 없음. 예) 혈안 — 지금 레벨의 단계 줄
var highlighted_note: int = -1


## 강조된 줄 (예: 혈안 — 지금 단계의 설명). 없으면 ""
func current_note() -> String:
	return notes[highlighted_note] if highlighted_note >= 0 and highlighted_note < notes.size() else ""


## 이번 라운드에 이 상태의 트리거가 효과를 실행한 횟수 (StatusData.max_triggers_per_round 용). 라운드 시작에 0.
var triggers_this_round: int = 0
## 이 상태의 트리거들이 BattleEvents 에 구독한 id. 제거할 때 전부 해제한다.
var subscription_ids: Array[int] = []

var _owner: WeakRef
var _applier: WeakRef
