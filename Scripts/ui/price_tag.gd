class_name PriceTag
extends HBoxContainer
## 값 하나: 공허 조각 그림과 수 (`Scenes/ui/shop_screen/price_tag.tscn`). 조각이 모자라면 수가 붉어진다.
## 상점의 진열 아래, "산다"·"강화" 버튼 안에 놓인다.

## 조각의 색: 살 수 있을 때 / 모자랄 때
@export var shard_color := Color("c3adff")
@export var poor_shard_color := Color("9c8a80")
## 수의 색: 살 수 있을 때 / 모자랄 때
@export var number_color := Color("e8ecee")
@export var poor_number_color := Color("ff8f80")

## 조각이 모자란 값인지
var is_poor := false


## 값과, 지금 낼 수 있는지
func show_price(price: int, can_pay: bool) -> void:
	is_poor = not can_pay
	%Number.text = str(price)
	%Shard.modulate = shard_color if can_pay else poor_shard_color
	%Number.add_theme_color_override("font_color", number_color if can_pay else poor_number_color)
