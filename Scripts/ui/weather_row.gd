class_name WeatherRow
extends HFlowContainer
## 종이 위의 날씨 줄: 이 의뢰에 나올 수 있는 날씨마다 기호와 이름 (의뢰서·공허 지도의 장소 쪽지). 씬: `Scenes/ui/weather_row/weather_row.tscn`.
## 마우스를 올리면 그 날씨의 효과가 뜬다. 칸이 좁으면 다음 줄로 넘어간다.

## 날씨 하나 (기호 Icon + 이름 Name)
const ENTRY := preload("res://Scenes/ui/weather_row/weather_entry.tscn")


## 날씨들을 보인다. 비어 있으면 "없음"
func show_weathers(list: Array[WeatherData]) -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	if list.is_empty():
		_add(tr("UI_BOARD_NO_WEATHER"))
	for weather in list:
		var entry := _add(weather.loc_name())
		entry.tooltip_text = weather.line()
		var icon: TextureRect = entry.get_node("Icon")
		icon.show()
		icon.texture = weather.symbol
		icon.self_modulate = UiInk.on_paper(weather.symbol_color)
		icon.custom_minimum_size.y = UiInk.odd_dots(weather.symbol.get_height())


## 보이는 이름들 (테스트용)
func names() -> Array:
	return get_children().map(func(entry: Node) -> String: return entry.get_node("Name").text)


# 이름 하나를 더한다 (기호는 숨긴 채로)
func _add(text: String) -> Control:
	var entry: Control = ENTRY.instantiate()
	entry.get_node("Icon").hide()
	entry.get_node("Name").text = text
	add_child(entry)
	return entry
