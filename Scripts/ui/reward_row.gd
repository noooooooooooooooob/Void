class_name RewardRow
extends Button
## 보상 목록의 한 줄 (`reward_row.tscn`). 밝은 덩어리 = 아직 안 받은 것, 누르면 받는다(pressed). 받고 나면 먹 위의 흐린 글로 남는다.
## 무엇을 줄지는 set_shards()·set_item()·set_cards() 가 채우고, 규칙은 보상 화면(RewardPanel)이 맡는다.

## 이미 받은 줄인가
var is_taken := false
## 왼쪽에 고를 것이 열려 있는 줄인가 (등불색, 왼쪽을 가리키는 뿔)
var selected := false:
	set(on):
		selected = on
		theme_type_variation = &"LampButton" if on else &"RowButton"
		%Pointer.visible = on


func _ready() -> void:
	# 누르는 동안 글과 그림도 버튼과 같이 내려간다
	button_down.connect(func(): %Lift.position.y = UiInk.DOT)
	button_up.connect(func(): %Lift.position.y = 0.0)


## 공허 조각 count 개
func set_shards(count: int) -> void:
	_show_picture(%Shards)
	_write(tr("UI_REWARD_SHARDS") % count, tr("UI_REWARD_SHARDS_LINE"))


## 소비 아이템 하나
func set_item(item: ConsumableData) -> void:
	%Item.texture = item.picture()
	_show_picture(%Item)
	_write(item.loc_name(), item.one_line())


## 카드 후보들 가운데 한 장
func set_cards(cards: Array[CardData]) -> void:
	for i in %Cards.get_child_count():
		var c: MiniCard = %Cards.get_child(i)
		c.visible = i < cards.size()
		if c.visible:
			c.category = cards[i].category
	_show_picture(%Cards)
	_write(tr("UI_REWARD_CARD"), tr("UI_REWARD_CARD_LINE").format({"count": cards.size()}))


## 오른쪽에 붙는 붉은 말 ("가방 5/5"). 비우면 없다
func set_note(text: String) -> void:
	%Note.text = text


## 받았다: 덩어리가 납작해지며 사라지고 흐린 글이 남는다. line = 어떻게 받았는지, new_title = 이름이 바뀌면(고른 카드), card = 고른 카드
func take(line_text: String, new_title := "", card: CardData = null) -> void:
	is_taken = true
	selected = false
	disabled = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	%DoneName.text = new_title if new_title != "" else %Name.text
	%DoneLine.text = line_text
	if card:
		%Got.category = card.category
		_show_picture(%Got)
	_play("take")


## 나타날 차례를 기다린다 (줄이 위에서부터 하나씩 나타난다)
func appear(delay: float) -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.0).set_delay(delay)


## 지금 적힌 이름
func title() -> String:
	return %DoneName.text if is_taken else %Name.text


## 지금 적힌 한 줄 설명
func line() -> String:
	return %DoneLine.text if is_taken else %Line.text


## 오른쪽에 붙은 말
func note() -> String:
	return %Note.text


## 그림 칸의 가운데 (화면 좌표). 받은 것이 여기서 날아간다
func picture_center() -> Vector2:
	return %Picture.get_global_rect().get_center()


func _write(name_text: String, line_text: String) -> void:
	%Name.text = name_text
	%Line.text = line_text


func _show_picture(what: Control) -> void:
	for c: Control in %Picture.get_children():
		c.visible = c == what


func _play(anim: String) -> void:
	%Player.play(anim)
	if not GameSettings.ink_motion:
		%Player.advance(%Player.current_animation_length)
