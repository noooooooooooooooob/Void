class_name InstinctPick
extends Control
## 본능 고르기 (`instinct_pick.tscn`, 전투 화면의 맨 위 층). 먹이 화면을 덮으면서 고르는 사람 둘레의 원만 남기고,
## 위에 고르는 까닭과 지금까지 깨운 본능, 아래에 본능 카드가 나온다. 넘기기는 없다 — 고를 때까지 닫히지 않는다.
## 나타나는 순서와 빠르기는 AnimationPlayer 의 "open"·"close" 에서 고친다.

## 본능 카드를 골랐을 때 (몇 번째 카드인지)
signal picked(index: int)
## 먹이 가장자리를 다 덮었을 때. 전투 화면이 그 아래의 정보를 숨긴다
signal covered()

## 이미 깨운 본능 하나의 틀
const WOKEN := preload("res://Scenes/ui/battle_screen/woken_instinct.tscn")

## 남기는 원의 가운데가 발밑에서 얼마나 위인지 (px)
@export var above_feet := 60.0

## 지금 고르는 중인지 (닫히는 연출 동안은 이미 꺼져 있다)
var is_open := false

# 고르는 사람의 발밑 자리를 알려 주는 함수 (화면 px)
var _feet := Callable()


func _ready() -> void:
	for i in %Cards.get_child_count():
		var card: InstinctCard = %Cards.get_child(i)
		card.picked.connect(_on_picked.bind(i))


## 연다. u = 고르는 유닛, offers = 후보, feet = u 의 발밑 자리를 돌려주는 함수 (화면 px)
func open(u: BattleUnit, offers: Array[InstinctData], feet: Callable) -> void:
	is_open = true
	_feet = feet
	visible = true
	mouse_filter = MOUSE_FILTER_STOP
	_tell_why(u.get_status("blood_eye"))
	_list_woken(u.picked_instincts)
	for i in %Cards.get_child_count():
		var card: InstinctCard = %Cards.get_child(i)
		card.visible = i < offers.size()
		if card.visible:
			card.set_instinct(offers[i])
		card.wait()
	_follow()
	_play("open")


## 닫는다. 먹이 걷히는 동안에도 아래를 누를 수 있다
func close() -> void:
	if not is_open:
		return
	is_open = false
	mouse_filter = MOUSE_FILTER_IGNORE
	_play("close")


## 보이는 본능 카드들
func cards() -> Array[InstinctCard]:
	var out: Array[InstinctCard] = []
	for c: InstinctCard in %Cards.get_children():
		if c.visible:
			out.append(c)
	return out


## "지금까지" 줄에 적힌 이름들
func woken_names() -> PackedStringArray:
	return PackedStringArray(%Woken.get_children().map(func(c): return c.get_node("%Name").text))


## 먹(ink.gdshader)의 지금 값
func ink_value(key: String) -> Variant:
	return (%Ink.material as ShaderMaterial).get_shader_parameter(key)


# 레벨이 있는 상태(혈안)가 올라서 고르는 것이면 지금 단계의 설명을 적는다
func _tell_why(eye: StatusInstance) -> void:
	%WhyRow.visible = eye != null and eye.current_note() != ""
	if %WhyRow.visible:
		%Why.text = tr("UI_BATTLE_PICK_WHY").format({name = eye.data.loc_name(), level = eye.level, line = eye.current_note()})


# 이 전투에서 이미 깨운 본능들
func _list_woken(list: Array[InstinctData]) -> void:
	for old in %Woken.get_children():
		%Woken.remove_child(old)
		old.queue_free()
	%SoFar.visible = not list.is_empty()
	for d in list:
		var w: WokenInstinct = WOKEN.instantiate()
		%Woken.add_child(w)
		w.set_instinct(d)


# 연출을 튼다. 설정에서 먹 움직임을 껐으면 바로 끝 모습
func _play(anim: String) -> void:
	%Player.play(anim)
	if not GameSettings.ink_motion:
		%Player.advance(%Player.current_animation_length)


# "open" 의 Call Method 트랙이 부른다: index 번째 카드가 나타난다
func _show_card(index: int) -> void:
	var card: InstinctCard = %Cards.get_child(index)
	if card.visible:
		card.appear()


# "open" 의 Call Method 트랙이 부른다: 먹이 가장자리를 다 덮었다
func _cover() -> void:
	covered.emit()


func _on_picked(index: int) -> void:
	if is_open:
		picked.emit(index)


func _process(_delta: float) -> void:
	if is_open:
		_follow()


# 원을 고르는 사람에게 맞춘다 (창 크기가 바뀌어도 맞게 매 프레임)
func _follow() -> void:
	var ink: ShaderMaterial = %Ink.material
	var hole: Vector4 = ink.get_shader_parameter("hole")
	var feet: Vector2 = _feet.call() - global_position
	ink.set_shader_parameter("hole", Vector4(feet.x, feet.y - above_feet, hole.z, hole.w))
