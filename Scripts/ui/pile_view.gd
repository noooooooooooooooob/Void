class_name PileView
extends DeckPick
## 전투 중인 사람의 덱 · 묘지 · 제외에 있는 카드를 보는 화면 (`Scenes/ui/battle_screen/pile_view.tscn`).
## 전투 화면 오른쪽 아래의 더미(PileButton)를 누르면 열린다. 보기만 하고 고르지는 않는다.
## 덱은 뽑을 순서가 드러나지 않게 분류와 이름 순으로 놓는다. 열려 있는 동안 전투는 멈춘다 (씬 루트의 process_mode 가 Always).
## 닫기: 닫기 버튼 · ESC · 우클릭

## 탭의 순서
enum Pile { DECK, GRAVE, EXILE }

## 탭의 이름과, 비었을 때의 글 (Pile 순서, i18n 키)
const WORDS: Array[String] = ["UI_BATTLE_DECK", "UI_BATTLE_GRAVE", "UI_BATTLE_EXILE"]
const EMPTY_WORDS: Array[String] = ["UI_SHOP_EMPTY_DECK", "UI_PILE_EMPTY_GRAVE", "UI_PILE_EMPTY_EXILE"]


var _numbers := Callable()  # 카드 → 지금 계산된 숫자 (CardNumbers). 없으면 % 로 적는다


func _exit_tree() -> void:
	# 열린 채로 전투를 떠나도 게임이 멈춰 있지 않게
	if visible:
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		close()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## who 의 더미를 연다. pile = 처음 보일 탭, numbers(카드) = 카드에 적을 계산된 숫자 (비우면 %)
func open_pile(who: BattleUnit, pile: Pile, numbers := Callable()) -> void:
	unit = who
	_numbers = numbers
	_can_pick = func(_card: CardData): return true  # 고를 수 없는 카드처럼 어둡게 그리지 않는다
	%Title.text = tr("UI_PILE_TITLE").format({"name": who.data.loc_name()})
	# 탭: 이름과 장수. 제외는 있을 때만
	var tabs := %Tabs.get_children()
	for i in tabs.size():
		tabs[i].visible = i <= Pile.GRAVE or i == Pile.EXILE and not who.exiled.is_empty()
		if tabs[i].visible:
			tabs[i].text = "%s %d" % [tr(WORDS[i]), _cards_in(i).size()]
	%Tabs.selected = pile
	_on_tab(pile)
	get_tree().paused = true
	_appear()


## 닫고 전투를 다시 움직인다
func close() -> void:
	if visible:
		get_tree().paused = false
	super()


func _on_tab(index: int) -> void:
	%Empty.text = EMPTY_WORDS[index]
	%Note.visible = index == Pile.DECK
	var list := _cards_in(index).duplicate()
	list.sort_custom(func(a: CardData, b: CardData): return a.loc_name() < b.loc_name())
	_lay_out(list)


func _cards_in(index: int) -> Array[CardData]:
	return [unit.deck, unit.discard, unit.exiled][index]


# 손패의 카드처럼 계산된 숫자를 적는다
func _lay_out(deck: Array[CardData]) -> void:
	super(deck)
	if _numbers.is_valid():
		for c in cards():
			c.get_node("%Deck/%Card").show_numbers(_numbers.call(c.card))


func _on_looked(on: bool, c: DeckPickCard) -> void:
	super(on, c)
	if on and _numbers.is_valid():
		%OpenCard.show_numbers(_numbers.call(c.card))
