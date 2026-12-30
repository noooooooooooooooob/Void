class_name ShopCard
extends LookButton
## 상점 진열대의 카드 한 장 (`Scenes/ui/shop_screen/shop_card.tscn`). 평소에는 그림·이름·숫자와 값만 보이고,
## 가리키면 설명까지 있는 큰 카드와 "산다"가 그 자리에 펼쳐진다. 펼친 카드 어디를 눌러도 pressed (사는 것은 상점 화면이).

## 펼친 카드와 "산다" 사이 (px)
@export var plate_gap := 12.0

## 진열한 카드
var card: CardData
## 이 카드가 들어갈 덱의 주인
var owner_unit: BattleUnit
## 이미 샀는지
var is_sold := false


func _ready() -> void:
	super()
	%Open.hide()


## 카드를 진열한다. of = 카드 주인
func set_offer(c: CardData, of: BattleUnit) -> void:
	card = c
	owner_unit = of
	%Card.set_card(c, of.data)
	%Big.set_card(c, of.data)
	# 설명 길이마다 카드 높이가 다르다
	%BuyPlate.position.y = %Big.size.y + plate_gap


## 값과, 지금 살 수 있는지
func set_price(price: int, can_pay: bool) -> void:
	%Price.show_price(price, can_pay)
	%PlatePrice.show_price(price, can_pay)
	%BuyPlate.disabled = not can_pay
	%BuyPlate.text = "UI_SHOP_BUY" if can_pay else "UI_SHOP_SHORT"


## 팔린 자리로 바꾼다
func set_sold() -> void:
	look(false)
	is_sold = true
	%Card.hide()
	%Price.hide()
	%Sold.show()
	mouse_default_cursor_shape = Control.CURSOR_ARROW


## 펼친 동안은 큰 카드와 "산다"까지가 이 버튼이다
func _has_point(at: Vector2) -> bool:
	return (_open_area() if %Open.visible else Rect2(Vector2.ZERO, size)).has_point(at)


func _open_area() -> Rect2:
	return Rect2(%Open.position, Vector2(%Big.size.x, %BuyPlate.position.y + %BuyPlate.size.y))


func _show_look() -> void:
	%Open.visible = is_looked and not is_sold
	%Price.visible = not %Open.visible and not is_sold  # 큰 카드와 "산다" 사이로 비치지 않게
	if %Open.visible:
		%Big.show_tips()
	else:
		%Big.hide_tips()
