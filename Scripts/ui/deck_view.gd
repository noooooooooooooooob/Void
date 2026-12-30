class_name DeckView
extends OfficePanel
## 한 사람의 덱을 펼친 보드 (`Scenes/ui/office_screen/deck_view.tscn`). 사원 명부의 "덱 보기"가 연다.
## 위에서부터 시작 덱 → 사용 가능한 카드 → 아직 잠긴 카드 (2026-12-30 사용자 결정). 잠긴 카드가 없으면 그 묶음은 숨긴다.
## 카드에 마우스를 올리면 설명까지 있는 큰 카드가 그 위에 펼쳐진다. 휠·↑↓·W/S 로 굴린다.

## 글쇠로 한 번에 굴리는 거리 (px)
@export var key_step := 282
## 펼친 카드의 자리: 꽂힌 카드에서 옮기는 거리와, 벗어나지 않을 범위 (px, 내용 칸 안)
@export var open_shift := Vector2(-51, -42)
@export var open_area := Rect2(42, 99, 1830, 939)

## 지금 보이는 사람
var unit: UnitData


func _ready() -> void:
	super()
	%OpenCard.hide()
	for section: DeckSection in [%Start, %Open, %Locked]:
		section.card_hovered.connect(_open_card)
		section.card_unhovered.connect(_close_card)


## 이 사람의 덱을 펼친다. pool = 모든 카드 (CardPool.load_all)
func show_deck(who: UnitData, pool: Array[CardData]) -> void:
	unit = who
	_close_card()
	# 1. 이름판과 지금 급
	%Title.text = tr("UI_DECK_TITLE").format({"name": who.loc_name()})
	%GradeNow.text = tr("UI_DECK_GRADE_NOW") % UnitGrade.loc_name(who.grade)
	# 2. 세 묶음
	var open_cards := CardPool.open_cards(who, pool)
	var locked := CardPool.locked_cards(who, pool)
	%Start.show_cards(who.deck, who)
	%Open.show_cards(open_cards, who)
	%Locked.show_locked(locked)
	%Locked.visible = not locked.is_empty()
	# 3. 카드가 하나도 없는 사람
	var none := who.deck.is_empty() and open_cards.is_empty() and locked.is_empty()
	%NoCards.visible = none
	%Scroll.visible = not none
	%Scroll.scroll_vertical = 0


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var way := direction_of(event)
	if way.y != 0:
		_close_card()
		%Scroll.scroll_vertical += way.y * key_step
		get_viewport().set_input_as_handled()


# 큰 카드를 꽂힌 카드 위에 펼친다 (보드 밖으로 나가지 않게)
func _open_card(shown: DeckCard) -> void:
	var big: CardView = %OpenCard
	big.set_card(shown.card, unit)
	var spot: Vector2 = shown.global_position - %Content.global_position + open_shift
	big.position = spot.clamp(open_area.position, (open_area.end - big.size).max(open_area.position))
	big.show()
	big.show_tips()


func _close_card() -> void:
	%OpenCard.hide_tips()
	%OpenCard.hide()
