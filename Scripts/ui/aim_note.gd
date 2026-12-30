class_name AimNote
extends HBoxContainer
## 고르는 동안 유닛 발밑에 뜨는 글 (`aim_note.tscn`): 깎일 HP · 막힘 · 얻을 방어도 · 회복 · 걸릴 상태.
## AimNotes 가 유닛마다 하나씩 복제한다. 값은 BattleForecast 가 미리 센 것 — 실제로 쓰면 이대로 된다 (치명타 제외).

## 상태 하나 (기호 + 수치). 걸릴 상태 수만큼 복제
const STATUS := preload("res://Scenes/ui/battle_screen/aim_note_status.tscn")


var _written := []  # 지금 적힌 내용. 마우스를 움직일 때마다 다시 만들지 않으려고


## u 에게 생길 변화를 적는다. 적을 것이 없으면 숨는다
func set_change(u: BattleUnit, c: BattleForecast.Change) -> void:
	var now := [u, u.hp, c.hp, c.damage, c.block_gain, c.statuses.duplicate(true)]
	if now == _written:
		return
	_written = now
	var lost := u.hp - c.hp
	var ally := u.side == BattleTypes.Side.ALLY
	var dies := lost > 0 and c.hp <= 0
	var blocked := lost <= 0 and c.damage > 0
	# 1. HP: 깎임(쓰러지면 등불색과 해골) / 회복 / 전부 막힘
	%Skull.visible = dies
	%Shield.visible = blocked
	%Lost.visible = lost != 0 or blocked
	%Lost.theme_type_variation = &"Strong" if blocked else &"Title54"
	if blocked:
		_write(%Lost, tr("UI_BATTLE_ALL_BLOCKED"), UiInk.WHITE)
	elif lost > 0:
		_write(%Lost, "-%d" % lost, UiInk.LAMP if dies else UiInk.BAD if ally else UiInk.WHITE)
	else:
		_write(%Lost, "+%d" % -lost, UiInk.GOOD)
	# 2. 얻을 방어도
	%GainIcon.visible = c.block_gain > 0
	%Gain.visible = c.block_gain > 0
	%Gain.text = "+%d" % c.block_gain
	# 3. 걸릴 상태 (숨은 상태는 빼고)
	for old in %Statuses.get_children():
		%Statuses.remove_child(old)
		old.queue_free()
	for pair in c.statuses:
		if pair[0].hidden or c.hp <= 0:
			continue
		var part: Control = STATUS.instantiate()
		%Statuses.add_child(part)
		part.get_node("%Symbol").texture = pair[0].icon
		part.get_node("%Symbol").modulate = pair[0].icon_color
		part.get_node("%Text").text = "+%d" % pair[1] if pair[0].uses_stacks else pair[0].loc_name()
	%Statuses.visible = %Statuses.get_child_count() > 0
	visible = %Lost.visible or %Gain.visible or %Statuses.visible


## 가운데가 at.x, 위가 at.y 에 오게 놓는다 (px)
func place(at: Vector2) -> void:
	reset_size()
	position = (at - Vector2(size.x * 0.5, 0)).round()


func _write(l: Label, text: String, color: Color) -> void:
	l.text = text
	l.add_theme_color_override("font_color", color)
