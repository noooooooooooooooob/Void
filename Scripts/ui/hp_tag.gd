class_name HpTag
extends Control
## 장면 속 사람의 발밑에 붙는 HP: 숫자와 막대 (`Scenes/ui/hp_tag/hp_tag.tscn`).
## 양옆의 유닛 줄이 없는 화면(보상·이벤트·휴식·상점)이 사람 수만큼 놓고 set_hp() 로 채운다.
## preview() 를 부르면 고르기 전에 "36 ▶ 30" 처럼 바뀔 값을 미리 보이고, move_to() 는 바뀐 값으로 움직인다.
## 너비는 씬에서 바꾼다 (기본 96px, 막대가 따라 넓어진다).

## HP 가 이 비율 이하면 숫자가 붉어진다
const LOW := 0.3

## 바뀐 만큼 막대가 따라 움직이는 시간 (초). 설정 "먹 움직임"을 끄면 바로 바뀐다
@export var move_time := 0.7

var _hp := 0
var _max := 1
var _after := -1   # 미리 보는 값. -1 이면 없음
var _moving: Tween  # 막대가 따라 움직이는 중


## 지금 HP 와 최대 HP
func set_hp(hp: int, max_hp: int) -> void:
	if _moving:
		_moving.kill()
	_hp = hp
	_max = maxi(max_hp, 1)
	_after = -1
	_paint()


## HP 가 hp 로 바뀌었다. 숫자는 바로 바뀌고, 막대는 잃은 만큼이 하얗게 남았다가 줄어들거나 얻은 만큼 차오른다
func move_to(hp: int) -> void:
	var from := _hp
	set_hp(hp, _max)
	if from == hp or not GameSettings.ink_motion:
		return
	_show_moving(from)
	_moving = create_tween()
	_moving.tween_method(_show_moving, float(from), float(hp), move_time)


## 이대로 고르면 after 가 된다고 미리 보인다. 지금과 같으면 아무것도 더 보이지 않는다
func preview(after: int) -> void:
	_after = clampi(after, 0, _max)
	_paint()


## 미리 보기를 그만둔다
func clear_preview() -> void:
	_after = -1
	_paint()


## 초록 막대가 차 있는 비율 (0~1)
func fill_ratio() -> float:
	return %Fill.size.x / %Back.size.x if %Fill.visible else 0.0


## 지금 숫자의 색
func number_color() -> Color:
	return %Number.get_theme_color("font_color")


func _paint() -> void:
	var changes := _after >= 0 and _after != _hp
	# 1. 숫자: 하나, 또는 "지금 ▶ 바뀔 값"
	%Number.visible = not changes
	%Number.text = str(_hp)
	%Number.add_theme_color_override("font_color", UiInk.BAD if _hp <= _max * LOW else UiInk.WHITE)
	%After.visible = changes
	if changes:
		%BeforeNumber.text = str(_hp)
		%AfterNumber.text = str(_after)
		%AfterNumber.add_theme_color_override("font_color", UiInk.GOOD if _after > _hp else UiInk.BAD)
	# 2. 막대: 초록 = 남는 만큼, 그 옆 = 잃거나 얻을 만큼
	var low := _width(mini(_hp, _after) if changes else _hp)
	var high := _width(maxi(_hp, _after)) if changes else low
	%Fill.size.x = low
	%Fill.visible = low > 0.0
	%Next.position.x = %Back.position.x + low
	%Next.size.x = high - low
	%Next.visible = high > low
	%Next.color = UiInk.LAMP if _after > _hp else UiInk.WHITE


# 움직이는 동안의 막대: 초록 = 지금 HP 까지(차오르는 중이면 now 까지), 그 옆의 흰색 = 아직 남아 있는 잃은 만큼
func _show_moving(now: float) -> void:
	var low := _width(minf(_hp, now))
	var high := _width(maxf(_hp, now)) if now > _hp else low
	%Fill.size.x = low
	%Fill.visible = low > 0.0
	%Next.position.x = %Back.position.x + low
	%Next.size.x = high - low
	%Next.visible = high > low
	%Next.color = UiInk.WHITE


# 막대에서 value 만큼의 너비 (도트에 맞춘다). 살아 있으면 적어도 한 도트
func _width(value: float) -> float:
	if value <= 0.0:
		return 0.0
	return maxf(snappedf(%Back.size.x * value / _max, UiInk.DOT), UiInk.DOT)
