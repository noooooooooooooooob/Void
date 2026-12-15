class_name ExploreData
extends Resource
## 공허 지도 규칙의 숫자 모음 (stage/explore_data.tres). StageRun·StageProgress·방 화면이 읽는다.
## 설계 docs/superpowers/specs/2026-12-15-topdown-office-big-cell-map-design.md

## 의뢰를 시작할 때의 등불 (한 칸 걸을 때마다 1 준다)
@export var start_lamp := 7
## 결정을 정화하면 차는 등불
@export var purify_lamp := 3
## 버려진 짐에서 나오는 등불 / 공허 조각
@export var loot_lamp := 2
@export var loot_shards := 15
## 이벤트 첫째 선택지: 살아 있는 전원이 잃는 HP (1 은 남는다) 와 얻는 공허 조각
@export var event_hp_loss := 6
@export var event_shards := 30
## 이벤트 둘째 선택지: 얻는 등불
@export var event_lamp := 2
## 휴식: 살아 있는 전원이 회복하는 최대 HP 비율 (%)
@export var rest_heal_percent := 30
## 잠식: 등불 없이 걸은 칸 수만큼의 수치로 적 전원에게 거는 상태
@export var erosion_status: StatusData
## 결정들 (구역마다 하나)
@export var crystals: Array[CrystalData] = []


## 그 구역의 결정. 없으면 null
func crystal_of(zone: String) -> CrystalData:
	for crystal in crystals:
		if crystal and crystal.zone == zone:
			return crystal
	return null
