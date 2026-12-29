class_name SpFlames
extends Control
## 지금 차례인 사람의 SP (`sp_flames.tscn`). 켜진 불꽃 하나 = SP 1, 꺼진 불꽃 = 최대치까지 빈 자리.
## 불꽃은 씬에 놓아 둔 것(Flames 아래)을 켜고 끄기만 한다. 그보다 많으면 불꽃 하나와 숫자로 바뀐다.

## 켜진 불꽃 / 꺼진 불꽃 그림
@export var lit_texture: Texture2D
@export var unlit_texture: Texture2D
## 불꽃 사이 간격 (px)
@export var step := 42
## 불꽃이 이보다 많으면 tight_step 간격으로 촘촘하게
@export var tight_over := 5
@export var tight_step := 30

## 쓸 불꽃이 꺼져 보이는 순간인가. AnimationPlayer 의 spend 가 켰다 껐다 한다
@export var spend_dark := false:
	set(on):
		spend_dark = on
		if is_node_ready():
			_paint()

var _sp := 0
var _slots := 0
var _spend := 0


## SP 를 보여 준다. 불꽃 자리는 최대치만큼, 넘쳐 있으면 그만큼 더
func set_sp(sp: int, max_sp: int) -> void:
	_sp = sp
	_slots = maxi(sp, max_sp)
	var flames := %Flames.get_children()
	var many := _slots > flames.size()
	%Flames.visible = not many
	%Many.visible = many
	%Count.text = str(sp)
	var gap := tight_step if _slots > tight_over else step
	for i in flames.size():
		flames[i].visible = i < _slots
		flames[i].position.x = i * gap
	%Poor.size.x = maxi(_slots, 1) * gap
	_paint()


## 고른 카드가 쓸 SP. 그만큼의 불꽃이 깜빡인다 (0 = 없음)
func set_spend(amount: int) -> void:
	if _spend == amount:
		return
	_spend = amount
	if amount > 0:
		%AnimationPlayer.play(&"spend")
	else:
		%AnimationPlayer.play(&"RESET")
	_paint()


## SP 가 모자라서 못 쓴다: 불꽃 밑에 붉은 줄이 깜빡인다
func warn() -> void:
	%PoorPlayer.stop()
	%PoorPlayer.play(&"poor")


## 켜진 불꽃 수 (숫자로 보일 때는 그 숫자)
func lit() -> int:
	return _sp


## 불꽃 자리 수 (켜진 것 + 꺼진 것)
func shown() -> int:
	return _slots


## 깜빡이는 불꽃 수
func spending() -> int:
	return _spend


func _paint() -> void:
	var flames := %Flames.get_children()
	for i in flames.size():
		var on: bool = i < _sp and not (spend_dark and i >= _sp - _spend)
		flames[i].texture = lit_texture if on else unlit_texture
