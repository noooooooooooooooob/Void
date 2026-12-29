@tool
class_name SetWeatherEffect
extends CardEffect
## 전투의 날씨를 바꾸는 효과. 지금 날씨는 효과째 없어지고 weather 가 걸린다 (Battle.set_weather).
## 대상은 없다 — 날씨는 전장 전체에 걸린다. 예) 홍연 궁극기 핏빛 비 (2026-12-28)

## 새 날씨 (weather/*.tres). 비우면 날씨 없음
@export var weather: WeatherData


func apply(ctx: EffectContext) -> void:
	ctx.battle.set_weather(weather)
