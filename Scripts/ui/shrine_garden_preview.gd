extends BattleScreen
## F6으로 신사 정원 의뢰의 실제 파티와 적을 시험한다. 진행 중인 의뢰를 만들지 않는다.

## 미리 볼 의뢰. 일반 전투와 배경, 파티를 지정한 의뢰를 넣는다.
@export var request: RequestData


func _ready() -> void:
	# 다른 의뢰에서도 쓸 수 있는 전투 원본에는 배경과 파티를 덮어쓰지 않는다.
	battle_data = request.battle.duplicate() as BattleData
	# 실제 두 의뢰는 산 신사로 통합했다. 정원 시안의 F6 비교 화면만 따로 유지한다.
	battle_data.background = preload("res://Scenes/backgrounds/shrine_garden.tscn")
	battle_data.allies = request.party
	super._ready()
