extends GutTest
# 종이 위에 놓는 부품들: 사진, 날씨 줄, 종이 위에서 읽히는 색, 두 줄로 고르게 나누기.

const PHOTO := preload("res://Scenes/ui/photo_print/photo_print.tscn")
const WEATHER := preload("res://Scenes/ui/weather_row/weather_row.tscn")


func test_photo_shows_its_picture_or_a_blank_print():
	var p: PhotoPrint = PHOTO.instantiate()
	add_child_autofree(p)
	assert_null(p.get_node("%Picture").texture)
	assert_true(p.get_node("%Blank").visible, "사진이 아직 없으면 까만 인화지")
	p.picture = PlaceholderTexture2D.new()
	assert_same(p.get_node("%Picture").texture, p.picture)
	assert_false(p.get_node("%Blank").visible)
	assert_false(p.get_node("%Wash").visible)
	p.washed = true
	assert_true(p.get_node("%Wash").visible)


# 사진 칸이 낮아지면 위쪽이 잘리고 발밑(아래쪽)은 늘 보인다
func test_photo_keeps_its_bottom_when_the_frame_is_low():
	var p: PhotoPrint = PHOTO.instantiate()
	add_child_autofree(p)
	var tex := PlaceholderTexture2D.new()
	tex.size = Vector2(630, 384)
	p.picture = tex
	p.size = Vector2(648, 200)
	await wait_physics_frames(2)
	var shown: Control = p.get_node("%Picture")
	var window: Control = shown.get_parent()
	assert_true(window.clip_contents)
	assert_eq(shown.get_global_rect().end.y, window.get_global_rect().end.y)
	assert_eq(shown.size, tex.size, "늘이거나 줄이지 않는다")


func test_weather_row_shows_symbols_in_paper_colours():
	var row: WeatherRow = WEATHER.instantiate()
	add_child_autofree(row)
	var clear: WeatherData = load("res://weather/clear.tres")
	row.show_weathers([clear] as Array[WeatherData])
	assert_eq(row.names(), [clear.loc_name()])
	var icon: TextureRect = row.get_child(0).get_node("Icon")
	assert_same(icon.texture, clear.symbol)
	assert_eq(icon.self_modulate, UiInk.on_paper(clear.symbol_color))
	row.show_weathers([] as Array[WeatherData])
	assert_eq(row.names(), [tr("UI_BOARD_NO_WEATHER")])


# 먹 위에서 쓰는 밝은 색은 종이 위에서 안 보인다. 같은 색을 어둡게 바꿔 쓴다
func test_colours_are_darkened_for_paper():
	var paper := _light(UiInk.PAPER)
	for w: String in ["clear", "rain", "fog", "wind", "heat"]:
		var c := UiInk.on_paper((load("res://weather/%s.tres" % w) as WeatherData).symbol_color)
		assert_gte((paper + .05) / (_light(c) + .05), 3.0, "%s 기호의 대비" % w)
	assert_almost_eq(UiInk.on_paper(UiInk.RED).h, UiInk.RED.h, .01, "색조는 그대로")


# 먹 위의 흐린 색(피의 갈망·낮잠)을 그대로 어둡게만 하면 종이 위에서 흙빛이 된다
func test_muted_colours_get_vivid_on_paper():
	for c in [Color("a8605a"), Color("7fa9cf")]:
		assert_gt(UiInk.on_paper(c).s, .6, c.to_html(false))
	assert_lt(UiInk.on_paper(Color("8a919d")).s, .3, "안개의 회색은 회색으로")


func _light(c: Color) -> float:
	return c.srgb_to_linear().get_luminance()


func test_words_are_split_into_two_even_lines():
	var l := Label.new()
	add_child_autofree(l)
	for q in [["산 신사의 끊긴 종소리", "산 신사의\n끊긴 종소리"], ["하수도에서 올라온 검은 것", "하수도에서\n올라온 검은 것"], ["보라색 방의 초대장", "보라색 방의\n초대장"], ["푸른 궁전의 소문", "푸른 궁전의\n소문"], ["소문", "소문"], ["", ""]]:
		UiInk.put_even(l, q[0])
		assert_eq(l.text, q[1])


# 두 줄로 나눠도 칸보다 넓으면 그냥 두고 글 상자가 알아서 줄을 바꾸게 한다
func test_words_too_long_for_two_lines_are_left_to_the_label():
	var l := Label.new()
	add_child_autofree(l)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 120
	l.size.x = 120
	var long := "아주 긴 제목을 가진 의뢰가 게시판에 새로 붙었다"
	UiInk.put_even(l, long)
	assert_eq(l.text, long)
