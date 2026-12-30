@tool  # 에디터에서 제목을 바꾸면 바로 보이게
class_name DeckSection
extends VBoxContainer
## 덱 보기의 한 묶음 (`Scenes/ui/office_screen/deck_section.tscn`): 제목 · 장수 · 한 줄 설명, 그 아래에 카드 일곱 장씩.
## 덱 보기(deck_view.tscn)에 셋이 놓여 있다: 시작 덱, 사용 가능한 카드, 아직 잠긴 카드.

## 카드에 마우스를 올림 / 내림 (잠긴 카드는 알리지 않는다)
signal card_hovered(shown: DeckCard)
signal card_unhovered

## 카드 한 장의 틀 (카드 수만큼 복제)
const CARD := preload("res://Scenes/ui/office_screen/deck_card.tscn")
const LOCKED := preload("res://Scenes/ui/office_screen/locked_card.tscn")

## 제목과 설명, 카드가 없을 때의 글 (번역 키)
@export var title_key := "":
	set(v):
		title_key = v
		_refresh()
@export var note_key := "":
	set(v):
		note_key = v
		_refresh()
@export var empty_key := "":
	set(v):
		empty_key = v
		_refresh()
## 카드에 차례로 꽂는 핀들
@export var pins: Array[Texture2D] = []
## 잠긴 카드의 종이들 (차례로 돌아가며 쓴다)
@export var locked_papers: Array[Texture2D] = []


func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		_clear()  # 에디터에서 보려고 놓아 둔 예시 카드


## 카드를 꽂는다. 같은 카드는 한 자리에 겹치고 장수를 적는다. unit = 카드 주인
func show_cards(cards: Array[CardData], unit: UnitData) -> void:
	_clear()
	# 1. 같은 카드끼리 센다 (처음 나온 순서)
	var counts := {}
	for card in cards:
		counts[card] = counts.get(card, 0) + 1
	# 2. 꽂는다
	for card: CardData in counts:
		var shown: DeckCard = CARD.instantiate()
		if not pins.is_empty():
			shown.pin = pins[%Cards.get_child_count() % pins.size()]
		%Cards.add_child(shown)
		shown.set_card(card, counts[card], unit)
		shown.mouse_entered.connect(card_hovered.emit.bind(shown))
		shown.mouse_exited.connect(card_unhovered.emit)
	_write_count(cards.size())


## 잠긴 카드를 꽂는다
func show_locked(cards: Array[CardData]) -> void:
	_clear()
	for card in cards:
		var shown: LockedCard = LOCKED.instantiate()
		if not locked_papers.is_empty():
			shown.paper = locked_papers[%Cards.get_child_count() % locked_papers.size()]
		%Cards.add_child(shown)
		shown.set_card(card)
	_write_count(cards.size())


# 장수. 한 장도 없으면 그렇다고 적는다
func _write_count(total: int) -> void:
	%Count.text = tr("UI_DECK_COUNT") % total if total > 0 else ""
	%Cards.visible = total > 0
	%Empty.visible = total == 0


func _refresh() -> void:
	if is_node_ready():
		%SectionTitle.text = title_key
		%SectionNote.text = note_key
		%Empty.text = empty_key


func _clear() -> void:
	for old in %Cards.get_children():
		%Cards.remove_child(old)
		old.queue_free()
