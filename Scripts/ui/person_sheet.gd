class_name PersonSheet
extends Control
## 사원 명부 오른쪽에 꽂힌 한 사람의 종이 (`Scenes/ui/office_screen/person_sheet.tscn`):
## 이름 · 한 줄 소개 · 급 도장 · 사진 · 능력치 · 패시브 · 장비 · 승급 줄. 내용은 show_person() 이 채운다.
## 능력치는 유닛 데이터의 기본값이다 (장비의 보정은 더하지 않는다).
## 글이 길어 종이보다 높아지면 종이 안에서 굴린다.

## 패시브에 마우스를 올림 / 내림. 설명 쪽지는 명부(Roster)가 띄운다
signal passive_hovered(tag: PassiveTag)
signal passive_unhovered

## 패시브 하나 (패시브 수만큼 복제)
const PASSIVE := preload("res://Scenes/ui/office_screen/passive_tag.tscn")
## 이름의 글씨 (테마 변형). 앞의 것부터 써 보고 칸보다 길면 다음 것으로
const NAME_STYLES: Array[StringName] = [&"PaperTitle78", &"PaperTitle54"]

## 지금 보이는 사람
var unit: UnitData


func _ready() -> void:
	_clear_passives()


## 이 사람을 보인다. pool = 모든 카드 (CardPool.load_all, 다음 급에 열릴 카드 수를 센다)
func show_person(who: UnitData, pool: Array[CardData]) -> void:
	unit = who
	# 1. 이름·소개·급·사진
	_write_name(who.loc_name())
	%Intro.text = who.loc_intro() if who.loc_intro() != "" else tr("UI_ROSTER_NO_INTRO")
	%GradeStamp.word = UnitGrade.MARK_KEYS[who.grade]
	%Photo.picture = who.photo
	# 2. 능력치 (씬에 놓인 줄의 순서: 체력·공격·방어·SP·이동·속도)
	var speed := str(who.speed_min) if who.speed_min == who.speed_max else "%d~%d" % [who.speed_min, who.speed_max]
	var values := [who.max_hp, who.attack, who.defense, who.max_sp, who.move, speed]
	for i in values.size():
		%Stats.get_child(i).value = str(values[i])
	# 3. 패시브
	_clear_passives()
	for status in who.passives:
		var tag: PassiveTag = PASSIVE.instantiate()
		%Passives.add_child(tag)
		tag.set_status(status)
		tag.mouse_entered.connect(passive_hovered.emit.bind(tag))
		tag.mouse_exited.connect(passive_unhovered.emit)
	%Passives.visible = not who.passives.is_empty()
	%NoPassive.visible = who.passives.is_empty()
	# 4. 장비
	for slot: EquipSlot in %Equipment.get_children():
		slot.show_items(who.equipment)
	# 5. 승급
	%Ladder.grade = who.grade
	%NextLine.text = _next_line(pool)
	%Scroll.scroll_vertical = 0


# 이름. 도장에 닿을 만큼 길면 작은 글씨로 (그래도 길면 줄을 바꾼다)
func _write_name(text: String) -> void:
	var label: Label = %PersonName
	label.text = text
	for style in NAME_STYLES:
		label.theme_type_variation = style
		if label.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x <= label.size.x:
			break


# 다음에 카드가 열리는 급과 장수
func _next_line(pool: Array[CardData]) -> String:
	var locked := CardPool.locked_cards(unit, pool)
	if not locked.is_empty():
		var rank := locked[0].unlock_grade
		var count := locked.filter(func(c): return c.unlock_grade == rank).size()
		return Loc.josa(tr("UI_ROSTER_NEXT").format({"grade": UnitGrade.loc_name(rank), "count": count}))
	return tr("UI_ROSTER_TOP_GRADE") if unit.grade == UnitGrade.Rank.KNIGHT else tr("UI_ROSTER_NO_NEXT")


func _clear_passives() -> void:
	for old in %Passives.get_children():
		%Passives.remove_child(old)
		old.queue_free()
