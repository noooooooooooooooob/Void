class_name RequestPlace
extends Control
## 지금 의뢰의 장소: 그 의뢰의 전투 배경을 맑은 낮으로 보여 준다. 버려진 짐·휴식·정화 화면의 뒤 장면.
## 자식으로 놓인 배경은 에디터에서 보기 위한 것이고, 실행하면 지금 의뢰의 배경으로 바뀐다 (의뢰에 배경이 없으면 그대로).
## 배경의 조명은 0층에만 닿으므로 이 노드도 CanvasLayer 밖(0층)에 둔다.

## 하루 가운데 몇 시인지 (시간대가 있는 배경만)
@export_range(0.0, 24.0, 0.1) var time_of_day := 12.0


func _ready() -> void:
	var scene := StageRun.battle_background(StageRun.battle_data())
	if scene and (get_child_count() == 0 or get_child(0).scene_file_path != scene.resource_path):
		for old in get_children():
			remove_child(old)
			old.queue_free()
		add_child(scene.instantiate())
	# 전투가 아니므로 격자의 모서리 표시는 숨긴다
	for board: BattleBoard in find_children("*", "BattleBoard", true, false):
		board.hide()
	for mood: BattleMood in find_children("*", "BattleMood", true, false):
		mood.time_of_day = time_of_day
	for rain: Rain in find_children("*", "Rain", true, false):
		rain.amount = 0.0
