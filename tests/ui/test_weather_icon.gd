extends GutTest
# 날씨 아이콘 한 칸 + 툴팁 (전투 화면과 공허 지도가 같이 씀, 2026-12-27)

func _icon() -> WeatherIcon:
	var i: WeatherIcon = load("res://Scenes/ui/battle_screen/weather_icon.tscn").instantiate()
	add_child_autofree(i)
	return i

func test_shows_letter_without_picture():
	var i := _icon()
	i.set_weather(load("res://weather/rain.tres"))
	assert_true(i.visible)
	assert_eq(i.weather, load("res://weather/rain.tres"))
	assert_eq(i.get_node("%Letter").text, "비")
	assert_true(i.get_node("%Fallback").visible)

func test_shows_picture_when_set():
	var w: WeatherData = load("res://weather/rain.tres").duplicate()
	w.icon = PlaceholderTexture2D.new()
	var i := _icon()
	i.set_weather(w)
	assert_eq(i.get_node("%Picture").texture, w.icon)
	assert_false(i.get_node("%Fallback").visible)
	assert_false(i.get_node("%Letter").visible)

func test_no_weather_hides():
	var i := _icon()
	i.set_weather(load("res://weather/rain.tres"))
	i.set_weather(null)
	assert_false(i.visible)

func test_tooltip_has_name_and_effect():
	var i := _icon()
	i.set_weather(load("res://weather/rain.tres"))
	assert_ne(i.tooltip_text, "", "비어 있으면 Godot 이 툴팁을 띄우지 않는다")
	var tip: Control = autofree(i._make_custom_tooltip(""))
	assert_eq(tip.get_node("%Title").text, "비")
	assert_eq(tip.get_node("%Body").text, "모든 유닛 공격력 −10%")
	assert_false(tip.get_node("%Notes").visible)
