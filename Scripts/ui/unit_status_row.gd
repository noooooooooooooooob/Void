class_name UnitStatusRow
extends Control
## 전투 화면 양옆의 유닛 한 줄: 먹 붓질 위에 얼굴 · 이름 · 방어도 · HP 막대와 숫자 · 스태미너 막대 · 상태 기호.
## 아군은 `unit_status_row.tscn`, 적은 그것을 좌우로 뒤집은 `unit_status_row_enemy.tscn`.
## 전투 화면이 유닛 수만큼 복제해 StatusColumn 에 넣는다. 높이와 자리는 StatusColumn 이 정한다.

## 기호 줄 수가 달라졌거나, 펼쳤거나, 줄이 사라졌다 (StatusColumn 이 다시 쌓는다)
signal layout_changed
## 상태 기호에 마우스를 올림 / 내림. 설명 쪽지는 전투 화면이 띄운다
signal status_hovered(icon: StatusIcon)
signal status_unhovered
## 줄에 마우스를 올림 / 내림
signal hovered(unit: BattleUnit)
signal unhovered(unit: BattleUnit)

## 상태 기호 한 칸 씬 (상태 수만큼 복제)
const STATUS_ICON := preload("res://Scenes/ui/battle_screen/status_icon.tscn")
## 아군 HP 가 이 비율 아래면 숫자가 붉어진다
const LOW_HP := 0.3

## 붓질 그림들. 줄마다 하나씩 돌아가며 쓴다
@export var strokes: Array[Texture2D] = []
## 쓰러진 적 줄이 사라지는 시간 (초). 아군 줄은 사라지지 않고 "쓰러짐"으로 남는다
@export var leave_time := 0.38
## 붓질의 진하기: 평소 / 지금 차례·마우스를 올림 / 펼침
@export var stroke_alpha := Vector3(0.985, 0.998, 1.0)

## 이 줄이 보여 주는 유닛
var unit: BattleUnit
## 지금 차례인 유닛의 줄인가 (이름과 얼굴 테두리가 등불색)
var is_active := false:
	set(on):
		is_active = on
		_paint()
## 화면 어딘가에서 이 유닛을 보고 있는가 (장면의 유닛에 마우스를 올림·카드로 겨눔). 얼굴 테두리가 희다
var looked := false:
	set(on):
		if looked != on:
			looked = on
			_paint()
## +N 에 마우스를 올려 기호를 전부 펼친 상태인가. 줄 밖으로 나가면 접힌다
var opened := false

var _hover := false
var _max_lines := 1
var _shown := {}      # 지금 보여 주는 값 {hp, block, stamina, statuses, alive}
var _next := {}       # 고르는 동안의 값 {hp, stamina, block}. 비면 없음
var _leaving: Tween


func _ready() -> void:
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	%More.mouse_entered.connect(_open.bind(true))
	_paint()


## 보여 줄 유닛을 정하고 바로 그린다. frames 를 주면 얼굴을 그 그림에서 찾는다 (전투 배경이 다른 그림을 입힌 유닛)
func set_unit(u: BattleUnit, frames: SpriteFrames = null) -> void:
	unit = u
	_shown = {}
	%Portrait.set_unit(u.data, u.side == BattleTypes.Side.ALLY, frames)
	if not strokes.is_empty():
		%Stroke.texture = strokes[get_index() % strokes.size()]
		%Flash.texture = %Stroke.texture
	refresh()


## 유닛의 지금 값으로 다시 그린다
func refresh() -> void:
	if unit == null:
		return
	var sts := []
	for inst in unit.statuses:
		sts.append([inst.data, inst.stacks])
	_render({"hp": unit.hp, "block": unit.block, "stamina": unit.stamina, "statuses": sts, "alive": unit.alive})


## 연출 중 결과를 보여 줄 때: 실제 유닛 값 대신 그 단계가 끝났을 때의 값으로 그린다.
## s = PerformanceStep.state 의 한 유닛 값 (hp, block, stamina, statuses, alive)
func show_state(s: Dictionary) -> void:
	if unit:
		_render(s)


## 고르는 동안: 이대로 쓰면 남을 HP·스태미너와 얻을 방어도를 보인다
func preview(hp_after: int, stamina_after: int, block_gain: int) -> void:
	_next = {"hp": hp_after, "stamina": stamina_after, "block": block_gain}
	_numbers()


## 고르기를 그만두면 지금 값으로 되돌린다
func clear_preview() -> void:
	if not _next.is_empty():
		_next = {}
		_numbers()


## 상태 기호 칸들 (접혀서 안 보이는 것 포함)
func icons() -> Array[StatusIcon]:
	var out: Array[StatusIcon] = []
	out.assign(%StatusIcons.get_children())
	return out


## 상태 기호를 전부 보이는 데 필요한 줄 수. 상태가 없으면 0
func needed_lines() -> int:
	return _flow(icons(), 9999)[1]


## StatusColumn 이 부른다: base = 기호 줄을 뺀 높이, lines = 보일 기호 줄 수
func lay_out(base: int, line_height: int, lines: int) -> void:
	_max_lines = lines
	size.y = base + lines * line_height
	%Strip.position.y = base
	%Strip.size.y = lines * line_height
	# 넘치는 기호는 숨기고 몇 개인지 +N 으로
	var list := icons()
	var fit: int = _flow(list, lines)[0]
	for i in list.size():
		list[i].visible = i < fit
	%More.visible = fit < list.size()
	%More.text = "+%d" % (list.size() - fit)
	_paint()


# 기호를 줄로 나눠 본다 (HFlowContainer 와 같은 셈). [들어가는 기호 수, 줄 수]
func _flow(list: Array[StatusIcon], max_lines: int) -> Array:
	var width: float = %Strip.size.x
	var sep: int = %StatusIcons.get_theme_constant("h_separation")
	var lines := 0
	var x := 0.0
	var starts := []   # 마지막 줄 기호들의 끝 x
	for i in list.size():
		var w := list[i].get_combined_minimum_size().x
		if lines == 0 or x + sep + w > width:
			if lines == max_lines:
				# 자리가 끝났다: 마지막 줄에 +N 자리를 비운다
				var fit := i
				while starts.size() > 1 and starts[-1] > width - %More.custom_minimum_size.x - sep:
					starts.pop_back()
					fit -= 1
				return [fit, lines]
			lines += 1
			x = w
			starts = [x]
		else:
			x += sep + w
			starts.append(x)
	return [list.size(), lines]


func _on_hover(on: bool) -> void:
	_hover = on
	if not on:
		_open(false)
	_paint()
	if unit:
		if on:
			hovered.emit(unit)
		else:
			unhovered.emit(unit)


func _open(on: bool) -> void:
	if opened != on:
		opened = on
		layout_changed.emit()


func _render(s: Dictionary) -> void:
	var before := _shown
	_shown = s
	# 1. 맞으면 붓질이 잠깐 붉게
	if not before.is_empty() and s.hp < before.hp and s.alive:
		%AnimationPlayer.stop()
		%AnimationPlayer.play(&"hit")
	# 2. 쓰러짐: 아군 줄은 남고 적 줄은 사라진다
	if s.alive:
		if _leaving:
			_leaving.kill()
			_leaving = null
		modulate.a = 1.0
		if not visible:
			show()
			layout_changed.emit()
	elif unit.side != BattleTypes.Side.ALLY and (before.is_empty() or before.alive):
		_leave()
	# 3. 상태 기호와 숫자
	_draw_statuses(s.statuses if s.alive else [])
	_numbers()
	_paint()


# 쓰러진 적의 줄이 흐려지며 사라진다
func _leave() -> void:
	if leave_time <= 0.0 or not is_inside_tree():
		hide()
		layout_changed.emit()
		return
	_leaving = create_tween()
	_leaving.tween_property(self, "modulate:a", 0.0, leave_time)
	_leaving.tween_callback(hide)
	_leaving.tween_callback(layout_changed.emit)


## statuses = [[StatusData, 수치], ...]
func _draw_statuses(statuses: Array) -> void:
	# 1. 나쁜 효과 → 좋은 효과 → 타고난 것 순서. 숨은 상태(혈안의 레벨 효과 등)는 안 보인다.
	#    패시브는 수치가 0 이어도 늘 보인다 (사용자 결정 2026-12-05)
	var list := []
	for tag in [BattleTypes.StatusTag.DEBUFF, BattleTypes.StatusTag.BUFF, BattleTypes.StatusTag.PASSIVE]:
		list.append_array(statuses.filter(func(pair): return pair[0].tag == tag and not pair[0].hidden))
	# 2. 있던 칸을 다시 쓰고 모자라면 만들고 남으면 뺀다.
	#    갱신마다 새로 만들면 마우스 아래 칸이 바뀌어 열린 설명이 닫힌다 (코드 리뷰 2026-12-02)
	var box: Node = %StatusIcons
	while box.get_child_count() < list.size():
		var icon: StatusIcon = STATUS_ICON.instantiate()
		box.add_child(icon)
		icon.mouse_entered.connect(func(): status_hovered.emit(icon))
		icon.mouse_exited.connect(func(): status_unhovered.emit())
	while box.get_child_count() > list.size():
		# remove_child 먼저 — queue_free 는 프레임 끝이라 개수가 바로 안 줄어듦
		var extra := box.get_child(box.get_child_count() - 1)
		box.remove_child(extra)
		extra.queue_free()
	for i in list.size():
		box.get_child(i).set_status(list[i][0], list[i][1], unit)
	# 3. 폭이 달라졌을 수 있으니 다시 접는다
	layout_changed.emit()


# HP·방어도·스태미너 숫자와 막대. 고르는 동안이면 남을 값을 색으로 보인다
func _numbers() -> void:
	if _shown.is_empty():
		return
	var ally := unit.side == BattleTypes.Side.ALLY
	var alive: bool = _shown.alive
	var max_hp := maxi(unit.get_stat(BattleTypes.Stat.HP), 1)
	var hp: int = _shown.hp
	var after: int = clampi(_next.get("hp", hp), 0, max_hp)
	# 1. HP
	%HpBar.max_value = max_hp
	%HpBar.value = mini(hp, after)
	%HpNext.visible = after != hp and alive
	if %HpNext.visible:
		_place_part(%HpNext, %HpBar, mini(hp, after), maxi(hp, after))
		%HpNext.color = UiInk.GOOD if after > hp else UiInk.WHITE
	%Hp.text = str(after)
	var color := UiInk.WHITE
	if after > hp:
		color = UiInk.GOOD
	elif after < hp:
		color = UiInk.BAD if ally else UiInk.LAMP
	elif ally and hp <= max_hp * LOW_HP:
		color = UiInk.BAD
	%Hp.add_theme_color_override("font_color", color)
	# 2. 스태미너
	var st: int = _shown.stamina
	var st_after: int = maxi(_next.get("stamina", st), 0)
	%StaminaBar.max_value = maxi(unit.data.max_stamina, 1)
	%StaminaBar.value = mini(st, st_after)
	%StaminaNext.visible = st_after < st and alive
	if %StaminaNext.visible:
		_place_part(%StaminaNext, %StaminaBar, st_after, st)
	%Stamina.text = str(st_after if st_after < st else st)
	%Stamina.add_theme_color_override("font_color", UiInk.LAMP_LIGHT if st_after < st else UiInk.STAMINA_TEXT)
	# 3. 방어도: 이름 줄 오른쪽 끝. 있으면 HP 막대 테두리도 파랗게
	var gain: int = _next.get("block", 0)
	var block: int = _shown.block + gain
	%Block.text = str(block)
	%Block.add_theme_color_override("font_color", UiInk.GOOD if gain > 0 else UiInk.WHITE)
	%Block.visible = block > 0 and alive
	%BlockIcon.visible = %Block.visible
	%BlockFrame.visible = %Block.visible
	# 4. 이름: 길면 작은 글씨
	%Name.text = unit.data.loc_name()
	_fit_name()
	# 5. 쓰러짐
	%Down.visible = not alive
	%Bars.visible = alive
	%Hp.visible = alive
	%Stamina.visible = alive


# 막대 bar 의 from ~ to 값 자리에 조각 part 를 놓는다
func _place_part(part: Control, bar: Range, from: int, to: int) -> void:
	part.anchor_left = from / bar.max_value
	part.anchor_right = to / bar.max_value


# 방어도를 뺀 자리에 이름이 안 들어가면 작은 글씨로
func _fit_name() -> void:
	var l: Label = %Name
	l.theme_type_variation = &""
	var room: float = %Info.size.x
	if %Block.visible:
		room -= %Block.get_combined_minimum_size().x + %BlockIcon.get_combined_minimum_size().x + 2 * %Head.get_theme_constant("separation")
	if l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x > room:
		l.theme_type_variation = &"Small"


# 지금 차례·마우스·쓰러짐에 따른 색
func _paint() -> void:
	if not is_node_ready():
		return
	var alive: bool = _shown.get("alive", true)
	%Stroke.self_modulate.a = stroke_alpha.z if opened else stroke_alpha.y if is_active or _hover or looked else stroke_alpha.x
	%Name.add_theme_color_override("font_color", UiInk.GREY if not alive else UiInk.LAMP if is_active else UiInk.WHITE)
	%Portrait.frame_color = UiInk.LAMP if is_active and alive else UiInk.WHITE if _hover or looked else Color.BLACK
	%Portrait.modulate = Color.WHITE if alive else Color(0.4, 0.4, 0.42)
