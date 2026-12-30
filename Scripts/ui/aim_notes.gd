class_name AimNotes
extends Control
## 고르는 동안 유닛들 발밑의 글 묶음 (`battle_screen.tscn` 의 AimNotes). 격자 위, 손패·유닛 줄 아래에 그린다.

## 글 하나 씬 (변화가 있는 유닛 수만큼 복제)
const NOTE := preload("res://Scenes/ui/battle_screen/aim_note.tscn")

## 발밑에서 글까지의 거리 (px)
@export var below_feet := 12.0

var _notes := {}  # BattleUnit → AimNote


## 미리 센 결과를 유닛들 발밑에 적는다. feet_of = 유닛 → 발밑의 화면 자리
func show_forecast(forecast: BattleForecast, feet_of: Callable) -> void:
	# 1. 이제 변화가 없는 유닛의 글을 지운다
	for u in _notes.keys():
		if not forecast.changes.has(u):
			_drop(u)
	# 2. 나머지는 있던 글을 고쳐 쓴다 (마우스를 움직일 때마다 새로 만들지 않게)
	for u: BattleUnit in forecast.changes:
		if not _notes.has(u):
			_notes[u] = NOTE.instantiate()
			add_child(_notes[u])
		_notes[u].set_change(u, forecast.changes[u])
		if _notes[u].visible:
			_notes[u].place(feet_of.call(u) + Vector2(0, below_feet))
		else:
			_drop(u)


## 모두 지운다
func clear() -> void:
	for u in _notes.keys():
		_drop(u)


## u 발밑의 글 (없으면 null)
func note_of(u: BattleUnit) -> AimNote:
	return _notes.get(u)


func _drop(u: BattleUnit) -> void:
	_notes[u].queue_free()
	_notes.erase(u)
