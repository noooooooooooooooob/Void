@tool  # 에디터에서 이름과 그림을 바꾸면 바로 보이게
class_name ShopThing
extends LookButton
## 상점 아래 칸에 놓인 것 하나 (`Scenes/ui/shop_screen/shop_thing.tscn`): 소비 아이템, 또는 카드 빼기·카드 강화.
## 가리키면 그림이 떠오르고 상점 화면이 설명 쪽지를 띄운다. 누르면 pressed.

## 이름과 설명 (번역 키). 아이템을 진열하면 아이템의 것을 쓴다
@export var title_key := "":
	set(v):
		title_key = v
		_refresh()
@export var note_key := ""
## 그림
@export var picture: Texture2D:
	set(v):
		picture = v
		_refresh()
## 가리켰을 때 떠오르는 높이 (px)
@export var raise_height := 6.0
## 이름의 색: 평소 / 가리켰을 때
@export var name_color := Color("ffe9cf")
@export var lit_color := Color("ffb93c")
## 조각이 모자란 물건의 진하기
@export_range(0.0, 1.0, 0.05) var poor_alpha := 0.35
## 가리킨 그림의 테두리
@export var outline: Material

## 진열한 아이템 (카드 빼기·강화면 null)
var item: ConsumableData
## 이미 샀는지
var is_sold := false

var _picture_y := 0.0


func _ready() -> void:
	_picture_y = %Picture.position.y
	_refresh()
	if not Engine.is_editor_hint():
		super()


## 아이템을 진열한다
func set_item(i: ConsumableData) -> void:
	item = i
	picture = i.picture()


## 값과, 지금 살 수 있는지
func set_price(price: int, can_pay: bool) -> void:
	%Price.show_price(price, can_pay)
	%Picture.self_modulate.a = 1.0 if can_pay else poor_alpha


## 이름
func title() -> String:
	return item.loc_name() if item else tr(title_key)


## 무엇을 하는지 한 줄
func note() -> String:
	return item.one_line() if item else tr(note_key)


## 팔린 자리로 바꾼다
func set_sold() -> void:
	look(false)
	is_sold = true
	%Picture.hide()
	%Price.hide()
	%Sold.show()
	mouse_default_cursor_shape = Control.CURSOR_ARROW


func _show_look() -> void:
	var lit := is_looked and not is_sold
	%Picture.position.y = _picture_y - (raise_height if lit else 0.0)
	%Picture.material = outline if lit else null
	%Name.add_theme_color_override("font_color", lit_color if lit else name_color)


func _refresh() -> void:
	if not is_node_ready() and not is_inside_tree():
		return
	%Name.text = item.loc_name() if item else title_key
	%Picture.texture = picture
