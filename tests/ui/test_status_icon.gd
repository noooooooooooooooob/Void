extends GutTest
# 상태 아이콘 칸 + 툴팁 (설계 2026-12-02-status-icons-design.md)

const Tag := BattleTypes.StatusTag

func _icon() -> StatusIcon:
	var i: StatusIcon = load("res://Scenes/ui/battle_screen/status_icon.tscn").instantiate()
	add_child_autofree(i)
	return i

func _data(id: String, name: String, desc := "설명", tag := Tag.BUFF, uses := true) -> StatusData:
	var s := Fixture.status(id, uses)
	s.name_loc = {"ko": name}
	s.description_loc = {"ko": desc}
	s.tag = tag
	return s

func _tip(i: StatusIcon) -> Control:
	var t: Control = i._make_custom_tooltip("")
	autofree(t)
	return t


func test_icon_shows_texture_when_set():
	var d := _data("bleed", "출혈")
	d.icon = PlaceholderTexture2D.new()
	var i := _icon()
	i.set_status(d, 1)
	assert_true(i.get_node("%Picture").visible)
	assert_false(i.get_node("%Fallback").visible)

func test_fallback_color_and_letter():
	var i := _icon()
	i.set_status(_data("vulnerable", "취약", "x", Tag.DEBUFF), 1)
	assert_true(i.get_node("%Fallback").visible)
	assert_false(i.get_node("%Picture").visible)
	assert_eq(i.get_node("%Fallback").color, Color(0.8, 0.27, 0.27))
	assert_eq(StatusIcon.fallback_color(Tag.DEBUFF), Color(0.8, 0.27, 0.27))
	assert_eq(StatusIcon.fallback_color(Tag.BUFF), Color(0.27, 0.47, 0.85))
	assert_eq(StatusIcon.fallback_color(Tag.PASSIVE), Color(0.45, 0.45, 0.5))
	assert_eq(i.get_node("%Letter").text, "취")

func test_fallback_letter_uses_id_when_name_empty():
	var i := _icon()
	i.set_status(_data("weak", ""), 1)
	assert_eq(i.get_node("%Letter").text, "W")

func test_stack_number_hidden_without_stacks():
	var i := _icon()
	i.set_status(_data("frenzy", "광폭", "x", Tag.BUFF, false), 1)
	assert_false(i.get_node("%Stacks").visible)
	i.set_status(_data("bleed", "출혈"), 3)
	assert_true(i.get_node("%Stacks").visible)
	assert_eq(i.get_node("%Stacks").text, "3")

func test_tooltip_built_on_hover_with_notes():
	var u := Fixture.unit(BattleTypes.Side.ALLY, Vector2i.ZERO)
	var d := _data("bleed", "출혈", "드로우 턴에 피해")
	var inst := u.add_status(d, 3, u)
	var i := _icon()
	i.set_status(d, 3, u)
	assert_ne(i.tooltip_text, "")
	inst.notes.append("본능: 송곳니")
	var t := _tip(i)
	assert_eq(t.get_node("%Title").text, "출혈 3")
	assert_eq(t.get_node("%Body").text, "드로우 턴에 피해")
	assert_true(t.get_node("%Notes").visible)
	assert_string_contains(t.get_node("%Notes").text, "본능: 송곳니")

func test_tooltip_without_live_instance():
	var u := Fixture.unit(BattleTypes.Side.ALLY, Vector2i.ZERO)
	var i := _icon()
	i.set_status(_data("frenzy", "광폭", "x", Tag.BUFF, false), 0, u)
	var t := _tip(i)
	assert_eq(t.get_node("%Title").text, "광폭")
	assert_false(t.get_node("%Notes").visible)

func test_tooltip_with_empty_description():
	var i := _icon()
	i.set_status(_data("exhaust", "탈진", ""), 1)
	var t := _tip(i)
	assert_eq(t.get_node("%Title").text, "탈진 1")
	assert_false(t.get_node("%Body").visible)

func test_tooltip_removes_engine_frame():
	# Godot 은 커스텀 툴팁을 TooltipPanel 틀(어두운 기본 상자) 안에 넣는다 → 우리 상자만 보이게 틀을 비운다
	var i := _icon()
	i.set_status(_data("bleed", "출혈"), 1)
	var popup := PopupPanel.new()
	add_child_autofree(popup)
	popup.add_child(i._make_custom_tooltip(""))
	assert_true(popup.get_theme_stylebox("panel") is StyleBoxEmpty)

func test_tooltip_title_uses_id_when_name_empty():
	var i := _icon()
	i.set_status(_data("weak", "", "x"), 2)
	assert_eq(_tip(i).get_node("%Title").text, "weak 2")
