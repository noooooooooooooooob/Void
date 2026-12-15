class_name CrystalData
extends Resource
## 공허 지도의 결정 하나 (stage/crystals/*.tres). 정화하기 전까지 의뢰의 모든 전투에 효과(상태)를 건다.
## ExploreData.crystals 에 넣으면 같은 zone 의 결정 칸이 이 결정이 된다.

## 결정이 있는 구역 (StageGenerator.CRYSTAL_CELLS 의 값: north / west / east)
@export var zone := ""
## 언어별 이름 묶음. 화면에는 loc_name() 으로 읽는다
@export var name_loc: Dictionary[String, String] = {}
## 정화 전까지 전투 시작 때 거는 상태. 효과 글도 이 상태의 설명을 쓴다
@export var status: StatusData
## 상태를 거는 편
@export var side: BattleTypes.Side = BattleTypes.Side.ENEMY


## 지금 언어의 이름
func loc_name() -> String:
	return Loc.pick(name_loc)


## 지금 언어의 효과 글
func loc_effect() -> String:
	return status.loc_description() if status else ""
