class_name DeckPick
extends Control
## 살아 있는 사람들의 의뢰 덱에서 카드 한 장을 고르는 화면 (`Scenes/ui/shop_screen/deck_pick.tscn`). 상점의 카드 빼기·카드 강화가 연다.
## 먹이 화면을 덮은 뒤 카드가 놓인다. 위의 탭으로 사람을 바꾸고, 카드에 올리면 설명까지 있는 큰 카드가 펼쳐진다.
## 무엇을 할지는 연 화면이 정한다 (picked). 먹이 덮는 움직임은 AnimationPlayer 의 "open".

## 카드를 골랐다. index = 그 사람 의뢰 덱의 칸
signal picked(unit: BattleUnit, index: int)
## 고를 수 없는 카드를 눌렀다
signal refused
## 먹이 화면을 다 덮었다 (뒤의 화면을 숨겨도 된다)
signal covered
## 고르지 않고 닫았다
signal closed

## 카드 한 장의 틀 (카드 수만큼 복제)
const CARD := preload("res://Scenes/ui/shop_screen/deck_pick_card.tscn")
## 카드를 늘어놓는 순서 (분류)
const ORDER: Array[String] = ["attack", "skill", "special", "enemy"]

## 펼친 카드의 자리: 놓인 카드에서 옮기는 거리와, 벗어나지 않을 범위 (px)
@export var open_shift := Vector2(-51, -42)
@export var open_area := Rect2(12, 90, 1896, 972)

## 지금 보이는 사람
var unit: BattleUnit

var _party: Array[BattleUnit] = []
var _can_pick := Callable()


func _ready() -> void:
	hide()
	%Tabs.picked.connect(_on_tab)
	%CloseButton.pressed.connect(close)
	%Player.animation_finished.connect(_on_covered.unbind(1))


## 연다. can_pick(카드) = 이 카드를 고를 수 있는지
func open(title_key: String, party: Array[BattleUnit], can_pick: Callable) -> void:
	_party = party
	_can_pick = can_pick
	%Title.text = title_key
	var tabs := %Tabs.get_children()
	for i in tabs.size():
		tabs[i].visible = i < party.size()
		if i < party.size():
			tabs[i].text = party[i].data.loc_name()
	%Tabs.selected = 0
	_show_unit(party[0])
	_appear()


# 먹이 덮으며 나타난다
func _appear() -> void:
	show()
	%Player.play(&"open")
	%Player.advance(0.0 if GameSettings.ink_motion else %Player.current_animation_length)


## 고르지 않고 닫는다
func close() -> void:
	if visible:
		hide()
		closed.emit()


## 놓인 카드들
func cards() -> Array[DeckPickCard]:
	var out: Array[DeckPickCard] = []
	out.assign(%Cards.get_children())
	return out


## 첫 카드를 잡아 둔다 (다시 보일 때도)
func grab_first(hidden := true) -> void:
	if not cards().is_empty():
		cards()[0].grab_focus(hidden)


func _on_covered() -> void:
	grab_first(not KeyFocus.in_use(self))
	covered.emit()


# 위의 탭을 골랐다
func _on_tab(index: int) -> void:
	_show_unit(_party[index])


# 이 사람의 의뢰 덱을 늘어놓는다
func _show_unit(who: BattleUnit) -> void:
	unit = who
	_lay_out(who.run_deck)


# 카드 묶음을 늘어놓는다 (unit 의 카드로 그린다)
func _lay_out(deck: Array[CardData]) -> void:
	_close_card()
	for old in %Cards.get_children():
		%Cards.remove_child(old)
		old.queue_free()
	# 1. 같은 카드끼리 모은다 (카드 → 처음 놓인 칸)
	var first := {}
	for i in deck.size():
		if not first.has(deck[i]):
			first[deck[i]] = i
	# 2. 분류 → 덱에 놓인 순서
	var list := first.keys()
	list.sort_custom(func(a, b): return [ORDER.find(a.category), first[a]] < [ORDER.find(b.category), first[b]])
	# 3. 놓는다
	for card: CardData in list:
		var c: DeckPickCard = CARD.instantiate()
		%Cards.add_child(c)
		c.set_card(card, deck.count(card), first[card], unit.data, _can_pick.call(card))
		c.pressed.connect(_pick.bind(c))
		c.looked.connect(_on_looked.bind(c))
	%Empty.visible = list.is_empty()
	%Scroll.scroll_vertical = 0


func _pick(c: DeckPickCard) -> void:
	if c.can_pick:
		picked.emit(unit, c.index)
	else:
		refused.emit()


# 가리킨 카드를 그 위에 크게 펼친다 (화면 밖으로 나가지 않게)
func _on_looked(on: bool, c: DeckPickCard) -> void:
	if not on:
		_close_card()
		return
	%Scroll.ensure_control_visible(c)
	var big: CardView = %OpenCard
	big.set_card(c.card, unit.data)
	big.set_dimmed(not c.can_pick)
	var spot: Vector2 = c.global_position - %Content.global_position + open_shift
	big.position = spot.clamp(open_area.position, (open_area.end - big.size).max(open_area.position))
	big.show()
	big.show_tips()


func _close_card() -> void:
	%OpenCard.hide_tips()
	%OpenCard.hide()
