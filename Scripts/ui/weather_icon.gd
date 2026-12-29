class_name WeatherIcon
extends Control
## 날씨 아이콘 한 칸 (weather_icon.tscn 의 루트). 전투 화면 위쪽과 공허 지도의 전투 칸이 같이 쓴다.
## 그림(WeatherData.icon)이 있으면 그림, 없으면 색 네모 + 이름 첫 글자.
## 마우스를 올리면 상태 아이콘과 같은 툴팁 상자에 이름과 효과를 보여 준다.
## 설계 docs/superpowers/specs/2026-12-27-battle-weather-design.md

## 툴팁 상자 씬 (제목·설명)
const TOOLTIP_SCENE := "res://Scenes/ui/battle_screen/status_tooltip.tscn"

## 보여 주는 날씨 (null = 숨김). 바꿀 때는 set_weather() 로
var weather: WeatherData


## 보여 줄 날씨를 정한다. null 이면 아이콘을 숨긴다
func set_weather(data: WeatherData) -> void:
	weather = data
	visible = data != null
	if data == null:
		return
	%Picture.texture = data.icon
	%Picture.visible = data.icon != null
	%Fallback.visible = data.icon == null
	%Letter.visible = data.icon == null
	%Letter.text = data.loc_name().left(1)
	# 글자가 비어 있으면 Godot 이 툴팁을 띄우지 않는다 (내용은 _make_custom_tooltip)
	tooltip_text = data.loc_name()


## Godot 이 툴팁을 띄울 때 부른다: 이름과 효과를 넣은 툴팁 상자
func _make_custom_tooltip(_for_text: String) -> Object:
	if weather == null:
		return null
	var tip: Control = load(TOOLTIP_SCENE).instantiate()
	tip.get_node("%Title").text = weather.loc_name()
	tip.get_node("%Body").text = weather.loc_description()
	tip.get_node("%Notes").visible = false
	return tip
