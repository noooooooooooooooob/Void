extends GutTest
# 공허 지도의 장소 하나: 상태마다 보이는 것(등불 / 체크 / 자물쇠·물음표)과 마우스·선택 표시.

const SCENE := preload("res://Scenes/ui/office_screen/map_place.tscn")


func _place(state: MapPlace.State, selected := false) -> MapPlace:
	var p: MapPlace = SCENE.instantiate()
	p.position = Vector2(500, 500)  # 시험 창의 마우스(0, 0)에 닿지 않게
	add_child_autofree(p)
	var r := RequestData.new()
	r.region_loc = {"ko": "북서부 · 산 신사"}
	p.show_request(r, state, selected)
	return p


func test_each_state_shows_its_own_mark():
	for state in MapPlace.State.values():
		var p := _place(state)
		assert_eq(p.get_node("%Lamp").visible, state == MapPlace.State.ACCEPTED)
		assert_eq(p.get_node("%Check").visible, state == MapPlace.State.CLEANSED)
		assert_eq(p.get_node("%ClosedIcon").visible, state in [MapPlace.State.LOCKED, MapPlace.State.UNKNOWN])
		assert_eq(p.get_node("%ClosedName").visible, state in [MapPlace.State.LOCKED, MapPlace.State.UNKNOWN])
		assert_eq(p.get_node("%Tag").visible, state in [MapPlace.State.ACCEPTED, MapPlace.State.CLEANSED])


func test_name_is_the_last_part_of_the_region():
	assert_eq(_place(MapPlace.State.ACCEPTED).get_node("%Name").text, "산 신사")
	assert_eq(_place(MapPlace.State.LOCKED).get_node("%ClosedName").text, "산 신사")


func test_selected_and_hovered_look_different():
	var plain := _place(MapPlace.State.ACCEPTED)
	var picked := _place(MapPlace.State.ACCEPTED, true)
	var style := func(p: MapPlace) -> StyleBox: return p.get_node("%Tag").get_theme_stylebox("panel")
	var normal: StyleBox = style.call(plain)
	assert_ne(style.call(picked), normal, "고른 곳은 등불색 이름표")
	plain.mouse_entered.emit()
	assert_ne(style.call(plain), normal, "올리면 흰 테두리")
	assert_ne(style.call(plain), style.call(picked))
	plain.mouse_exited.emit()
	assert_same(style.call(plain), normal)


# 정화한 곳은 누를 일이 없다
func test_cleansed_place_is_not_a_button():
	assert_eq(_place(MapPlace.State.CLEANSED).mouse_default_cursor_shape, Control.CURSOR_ARROW)
	assert_true(_place(MapPlace.State.CLEANSED).disabled)
	assert_false(_place(MapPlace.State.LOCKED).disabled, "잠긴 곳은 누르면 조건을 알려 준다")
