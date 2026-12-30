class_name RewardPanel
extends Control
## 전투가 끝난 뒤의 화면 (`reward_panel.tscn`, 전투 화면의 맨 위 층). 두 가지로 연다.
##
## - open(): 의뢰 전투에서 이겼을 때. 큰 글자 "이겼다" → 먹이 덮는 사이에 보상 화면으로 바뀐다.
##   왼쪽 = 모여 선 사람들, 오른쪽 = 받을 것 목록. **무엇이든 줄을 눌러야 받는다** (사용자 결정 2026-12-30).
##   카드 줄을 누르면 왼쪽에 카드 3장이, 가방이 가득 찼으면 버릴 아이템 5개가 열린다. "계속"은 언제든 누를 수 있고 안 받은 것은 두고 간다.
## - finish(): 보상이 없을 때 (패배, 의뢰 밖의 시험 전투). 큰 글자와 버튼 하나. 패배면 먹이 화면을 다 덮는다.
##
## 규칙은 BattleReward 가 맡고 여기서는 보여 주기만 한다. 자리·글씨·색은 씬에서, 움직임은 AnimationPlayer
## ("win"·"lose"·"choice_open"·"choice_close")에서, 사람들이 서는 자리는 씬의 Spots 에서 고친다.
## 글쇠: 1~9 줄(열려 있으면 그 번째 카드·아이템), 방향 글쇠와 엔터, Esc·우클릭 = 나중에.

## 먹이 화면을 다 덮었다. 전투 화면이 정보를 걷고 gather() 로 사람들을 모은다
signal covered
## 고른 카드가 주인에게 닿았다
signal card_claimed(owner: BattleUnit)
## "계속"(이겼을 때) 또는 "사무소로"·"다시 하기" 를 눌렀다
signal closed

## 왼쪽에 열린 것: 없음 / 카드 3장 / 가방에서 버릴 것
enum Choice { NONE, CARDS, SWAP }

## 보상 한 줄의 틀 (보상 수만큼 복제)
const ROW := preload("res://Scenes/ui/battle_screen/reward_row.tscn")
## 날아가는 것 하나의 틀
const FLIGHT := preload("res://Scenes/ui/flight/flight.tscn")

@export_group("나타나는 순서")  # i18n-ignore 에디터 인스펙터 묶음 이름
## 첫 보상 줄이 나타나기까지의 시간 (초)
@export var first_row_delay := 0.14
## 그다음 줄마다 더 기다리는 시간 (초)
@export var row_step := 0.07
## 왼쪽의 카드·아이템이 하나씩 나타나는 간격 (초)
@export var choice_step := 0.05

## HP 글이 발밑에서 얼마나 아래인지 (px)
@export var tag_drop := 12.0

@export_group("날아가는 것")  # i18n-ignore 에디터 인스펙터 묶음 이름
## 공허 조각을 받을 때 날아가는 조각 수
@export var shard_flights := 5
## 조각 사이의 간격 (초)
@export var shard_gap := 0.055
## 아이템이 가방 칸까지 날아가는 시간 (초)
@export var item_time := 0.48
## 카드가 주인에게 날아가는 시간 (초)
@export var card_time := 0.38
## 날아가는 카드의 크기: 떠날 때 / 닿을 때 (px)
@export var card_size_from := Vector2(192, 252)
@export var card_size_to := Vector2(27, 39)
## 카드가 닿는 자리: 주인의 발밑에서 얼마나 위인지 (px)
@export var card_above_feet := 99.0

var _reward: BattleReward
var _bag: Inventory
var _purse: Wallet
var _choice := Choice.NONE
var _shard_row: RewardRow
var _item_row: RewardRow
var _card_row: RewardRow
var _shown_shards := 0               # 지금 적힌 조각 수 (날아가는 동안은 실제보다 적다)
var _party: Array[BattleUnit] = []   # 모여 선 사람들
var _feet := PackedVector2Array()    # 그 발밑 자리 (화면 px)
var _after_banner := Callable()      # 큰 글자가 끝나면 할 일. 비면 큰 글자가 떠 있지 않다
var _pop: Tween
var _light: Tween


func _ready() -> void:
	_clear_rows()   # 에디터에서 모양을 보려고 넣어 둔 견본 줄
	%Player.animation_finished.connect(func(anim: StringName): if anim in [&"win", &"lose"]: skip())
	%Later.pressed.connect(cancel)
	%Continue.pressed.connect(func(): closed.emit())
	%EndButton.pressed.connect(func(): closed.emit())
	%Bag.mouse_entered.connect(_tell_bag)
	%Bag.mouse_exited.connect(%Tip.hide)
	for i in %Offers.get_child_count():
		var offer: RewardCard = %Offers.get_child(i)
		offer.pressed.connect(_pick_card.bind(i))
		offer.looked.connect(_on_looked.bind(offer))
	for i in %Swaps.get_child_count():
		var swap: SwapChoice = %Swaps.get_child(i)
		swap.pressed.connect(_swap.bind(i))
		swap.looked.connect(_on_looked.bind(swap))


## 이겼다: 큰 글자 뒤에 보상 화면. bag·purse = 받은 것이 들어갈 가방과 지갑
func open(reward: BattleReward, bag: Inventory, purse: Wallet) -> void:
	_reward = reward
	_bag = bag
	_purse = purse
	_show_banner(true, func(): ScreenTransition.swap(_show_page))


## 보상 없이 끝났다. line = 큰 글자 밑의 한 줄 (없으면 ""), button = 버튼의 글
func finish(won: bool, line: String, button: String) -> void:
	%EndLine.text = line
	%EndButton.text = button
	_show_banner(won, _show_end)


## 큰 글자를 더 기다리지 않고 넘어간다. 떠 있지 않으면 아무 일도 없다
func skip() -> void:
	if not _after_banner.is_valid():
		return
	var then := _after_banner
	_after_banner = Callable()
	_finish_animation()
	then.call()


## 하나 되돌린다 (Esc·우클릭·나중에): 큰 글자는 넘기고, 왼쪽에 열린 것은 받지 않고 닫는다. 되돌릴 것이 없으면 false
func cancel() -> bool:
	if _after_banner.is_valid():
		skip()
		return true
	if _choice == Choice.NONE:
		return false
	var row := _card_row if _choice == Choice.CARDS else _item_row
	var keys := KeyFocus.in_use(self)
	_close_choice()
	row.grab_focus(not keys)
	return true


## 숫자 글쇠 n (1~9): 왼쪽이 열려 있으면 그 번째 카드·아이템, 아니면 그 번째 줄
func press_number(n: int) -> void:
	if not %Page.is_visible_in_tree():
		return
	var list: Array = rows() if _choice == Choice.NONE else _choices()
	# 아직 나타나지 않은 카드·아이템은 고르지 않는다
	if n >= 1 and n <= list.size() and list[n - 1].visible:
		list[n - 1].pressed.emit()


## 살아 있는 사람들을 앞마당에 세운다. 순서대로 설 자리(발밑, 화면 px)를 돌려주고 그 밑에 HP 를 붙인다
func gather(units: Array[BattleUnit]) -> PackedVector2Array:
	_party = units
	_feet.clear()
	for tag: HpTag in %Tags.get_children():
		tag.hide()
	if units.is_empty():
		return _feet
	# 사람 수마다 서는 모양이 다르다 (Spots 의 첫째 묶음 = 한 명일 때)
	var places := %Spots.get_child(mini(units.size(), %Spots.get_child_count()) - 1).get_children()
	for i in mini(units.size(), places.size()):
		_feet.append(places[i].global_position)
		var tag: HpTag = %Tags.get_child(i)
		tag.show()
		tag.set_hp(units[i].hp, units[i].get_stat(BattleTypes.Stat.HP))
		tag.global_position = _feet[i] + Vector2(-tag.size.x * 0.5, tag_drop)
	return _feet


## 보상 줄 하나를 목록 끝에 더한다. 무엇인지는 돌려받은 줄의 set_…() 로 채운다
func add_row() -> RewardRow:
	var row: RewardRow = ROW.instantiate()
	%Rows.add_child(row)
	row.pressed.connect(_on_row.bind(row))
	if GameSettings.ink_motion:
		row.appear(first_row_delay + row_step * row.get_index())
	return row


## 보상 줄들 (받은 것 포함)
func rows() -> Array[RewardRow]:
	var out: Array[RewardRow] = []
	out.assign(%Rows.get_children())
	return out


## 왼쪽에 무엇이 열려 있는지
func choice() -> Choice:
	return _choice


## 고를 수 있는 카드들
func offers() -> Array[RewardCard]:
	var out: Array[RewardCard] = []
	out.assign(%Offers.get_children().filter(func(c): return c.card != null))
	return out


## 버릴 수 있는 아이템들
func swaps() -> Array[SwapChoice]:
	var out: Array[SwapChoice] = []
	out.assign(%Swaps.get_children().filter(func(c): return c.item != null))
	return out


## 버릴 것을 고르는 동안 밑에 적힌 글
func swap_line() -> String:
	return %SwapLine.text


## 보이는 HP 글들 (왼쪽 사람부터)
func hp_tags() -> Array[HpTag]:
	var out: Array[HpTag] = []
	out.assign(%Tags.get_children().filter(func(t): return t.visible))
	return out


## at(화면 px)이 먹에 묻히지 않는 자리인지
func is_in_hole(at: Vector2) -> bool:
	var hole: Vector4 = (%Ink.material as ShaderMaterial).get_shader_parameter("hole")
	var from_center: Vector2 = %Ink.get_global_transform().affine_inverse() * at - Vector2(hole.x, hole.y)
	return (from_center / Vector2(hole.z, hole.w)).length() < 1.0


## 먹이 화면을 다 덮는 끝(패배)인지
func is_flooded() -> bool:
	return %Flood.visible


# ---------------- 큰 글자 ----------------

func _show_banner(won: bool, then: Callable) -> void:
	_after_banner = then
	_choice = Choice.NONE
	%Page.hide()
	%End.hide()
	%Flood.visible = not won
	%Banner.text = tr("UI_BATTLE_VICTORY" if won else "UI_BATTLE_DEFEAT")
	%Banner.add_theme_color_override("font_color", UiInk.LAMP if won else UiInk.BAD)
	%Banner.show()
	show()
	var anim := &"win" if won else &"lose"
	%Player.play(anim)
	# 먹 움직임을 껐으면 다 움직인 모습부터
	if not GameSettings.ink_motion:
		%Player.advance(%Player.get_animation(anim).get_marker_time(&"settled"))


func _show_end() -> void:
	%End.show()
	%EndButton.grab_focus(true)


# ---------------- 보상 화면 ----------------

# 먹이 다 덮은 사이에 부른다
func _show_page() -> void:
	%Banner.hide()
	%Page.show()
	_play(&"RESET")
	covered.emit()
	# 1. 받을 것 목록: 공허 조각 → 아이템 → 카드
	_clear_rows()
	_shard_row = null
	_item_row = null
	_card_row = null
	if _reward.shards > 0:
		_shard_row = add_row()
		_shard_row.set_shards(_reward.shards)
	if _reward.item:
		_item_row = add_row()
		_item_row.set_item(_reward.item)
		if _bag.items.size() >= Inventory.CAPACITY:
			_item_row.set_note(_bag_count())
	if not _reward.cards.is_empty():
		_card_row = add_row()
		_card_row.set_cards(_reward.cards)
	# 2. 내가 가진 것
	_shown_shards = _purse.shards
	%Shards.text = str(_shown_shards)
	%Bag.set_items(_bag.items)
	# 3. 첫 줄을 잡아 둔다: 스페이스·엔터가 "계속"을 눌러 보상을 두고 가지 않게
	_update_rest()
	_focus_after(null, false)


func _clear_rows() -> void:
	for old in %Rows.get_children():
		%Rows.remove_child(old)
		old.queue_free()


# 줄을 눌렀다: 고를 것이 있으면 왼쪽이 열리고, 없으면 바로 받는다
func _on_row(row: RewardRow) -> void:
	if row.is_taken or _after_banner.is_valid():
		return
	var keys := KeyFocus.in_use(self)
	if row == _shard_row:
		var amount := _reward.shards
		_reward.claim_shards(_purse)
		_send_shards(row.picture_center(), amount)
		_received(row, tr("UI_REWARD_TAKEN"), keys)
	elif row == _item_row:
		var item := _reward.item
		if _reward.claim_item(_bag):
			_send_item(row.picture_center(), item, _bag.items.size() - 1)
			_received(row, tr("UI_REWARD_IN_BAG"), keys)
		else:
			_open_choice(Choice.SWAP, row)
	elif row == _card_row:
		_open_choice(Choice.CARDS, row)


# 카드 하나를 골랐다: 주인의 의뢰 덱으로
func _pick_card(index: int) -> void:
	if _choice != Choice.CARDS or index >= _reward.cards.size():
		return
	var keys := KeyFocus.in_use(self)
	var card := _reward.cards[index]
	var of := _reward.card_owners[index]
	_reward.claim_card(index)
	_send_card(offers()[index].center(), card, of)
	_close_choice()
	_received(_card_row, tr("UI_REWARD_IN_DECK") % of.data.loc_name(), keys, card)


# 버릴 아이템을 골랐다: 그 칸에 새 아이템이 들어간다
func _swap(index: int) -> void:
	if _choice != Choice.SWAP or index >= _bag.items.size():
		return
	var keys := KeyFocus.in_use(self)
	var old := _bag.items[index]
	var item := _reward.item
	_reward.swap_item(_bag, index)
	_send_item(_item_row.picture_center(), item, index)
	_close_choice()
	_received(_item_row, Loc.josa(tr("UI_REWARD_SWAPPED") % old.loc_name()), keys)


# 받은 줄을 흐린 글로 바꾸고 다음 줄로
func _received(row: RewardRow, line: String, keys: bool, card: CardData = null) -> void:
	row.take(line, card.loc_name() if card else "", card)
	_update_rest()
	_focus_after(row, keys)


# 다 받았으면 "계속"이 등불색, 남았으면 두고 간다고 적는다
func _update_rest() -> void:
	var left := rows().any(func(r): return not r.is_taken)
	%LeaveNote.visible = left
	%Continue.theme_type_variation = &"" if left else &"LampButton"


# row 다음의 아직 안 받은 줄을 잡는다 (끝이면 처음부터, 없으면 "계속"). keys = 글쇠로 고르는 중이라 테두리를 보인다
func _focus_after(row: RewardRow, keys: bool) -> void:
	var list := rows()
	var at := list.find(row)
	for i in list.size():
		var next := list[(at + 1 + i) % list.size()]
		if not next.is_taken:
			next.grab_focus(not keys)
			return
	%Continue.grab_focus(not keys)


func _bag_count() -> String:
	return tr("UI_BAG_COUNT").format({"count": _bag.items.size(), "max": Inventory.CAPACITY})


# 오른쪽 위 가방에 마우스를 올리면 무엇이 들었는지
func _tell_bag() -> void:
	var names: PackedStringArray = %Bag.names()
	%Tip.show_text(_bag_count(), tr("UI_BAG_EMPTY") if names.is_empty() else ", ".join(names))
	%Tip.place(%Bag.get_global_rect().end + Vector2(0.0, 12.0), true)


# ---------------- 왼쪽: 하나 고르기 ----------------

# 왼쪽을 연다. 같은 줄을 또 누르면 닫힌다. 다른 것이 열려 있으면 내용만 바뀐다
func _open_choice(kind: Choice, row: RewardRow) -> void:
	if _choice == kind:
		cancel()
		return
	var was := _choice
	for r in rows():
		r.selected = r == row
	_choice = kind
	%Offers.visible = kind == Choice.CARDS
	%Swaps.visible = kind == Choice.SWAP
	%SwapLine.visible = kind == Choice.SWAP
	%ChoiceTitle.text = tr("UI_REWARD_PICK_CARD" if kind == Choice.CARDS else "UI_REWARD_PICK_SWAP")
	if kind == Choice.CARDS:
		_fill(%Offers.get_children(), _reward.cards.size(), func(c, i): c.set_card(_reward.cards[i], _reward.card_owners[i]), func(c): c.card = null)
	else:
		_fill(%Swaps.get_children(), _bag.items.size(), func(c, i): c.set_item(_bag.items[i]), func(c): c.item = null)
		_tell_swap(null)
	# 먹이 좁아진 다음에 나타난다 (choice_open 의 Call Method 트랙이 _reveal 을 부른다)
	if was == Choice.NONE:
		_play(&"choice_open")
	else:
		_reveal()


# 앞에서부터 count 칸을 채우고 나머지는 비운다. 나타날 차례가 올 때까지 모두 숨긴다
func _fill(slots: Array, count: int, set_one: Callable, clear_one: Callable) -> void:
	for i in slots.size():
		slots[i].hide()
		if i < count:
			set_one.call(slots[i], i)
		else:
			clear_one.call(slots[i])


func _close_choice() -> void:
	if _choice == Choice.NONE:
		return
	_choice = Choice.NONE
	if _pop:
		_pop.kill()
	for r in rows():
		r.selected = false
	_play(&"choice_close")


func _choices() -> Array:
	return offers() if _choice == Choice.CARDS else swaps()


# 카드·아이템이 왼쪽부터 하나씩 올라오고, 첫 칸을 잡는다
func _reveal() -> void:
	if _choice == Choice.NONE:
		return
	var keys := KeyFocus.in_use(self)
	var list := _choices()
	if _pop:
		_pop.kill()
	_pop = create_tween()
	for c in list:
		_pop.tween_callback(c.appear)
		if c == list[0]:
			_pop.tween_callback(c.grab_focus.bind(not keys))
		if GameSettings.ink_motion:
			_pop.tween_interval(choice_step)


# 하나만 떠오르게 한다 (마우스가 가리키는 것과 글쇠로 고른 것이 다를 때 나중 것만)
func _on_looked(on: bool, which: Button) -> void:
	if on:
		for c in _choices():
			if c != which:
				c.look(false)
	if which is SwapChoice:
		_tell_swap(which.item if on else null)


# 무엇을 버리고 무엇을 받는지. old 가 없으면 넣을 자리가 없다고만
func _tell_swap(old: ConsumableData) -> void:
	if _reward.item == null:
		return
	var new_name := _reward.item.loc_name()
	%SwapLine.theme_type_variation = &"Strong" if old else &""
	%SwapLine.add_theme_color_override("font_color", UiInk.LAMP if old else UiInk.GREY)
	if old:
		%SwapLine.text = Loc.josa(tr("UI_REWARD_SWAP").format({"old": old.loc_name(), "new": new_name}))
	else:
		%SwapLine.text = Loc.josa(tr("UI_REWARD_NO_ROOM") % new_name)


# ---------------- 날아가는 것 ----------------

# 조각이 오른쪽 위 숫자로 날아가고, 닿을 때마다 숫자가 오른다
func _send_shards(from: Vector2, amount: int) -> void:
	if not GameSettings.ink_motion:
		_count(_purse.shards)
		return
	for i in shard_flights:
		var f := _flight()
		f.show_shard()
		f.delay = i * shard_gap
		f.rise = 30.0 + i % 3 * 24.0
		f.arrived.connect(func(): _count(_purse.shards if i == shard_flights - 1 else _shown_shards + amount / shard_flights))
		f.fly(from + Vector2(i % 3 * 15 - 15, i % 2 * 18 - 9), %ShardIcon.get_global_rect().get_center())


func _count(shards: int) -> void:
	_shown_shards = shards
	%Shards.text = str(shards)
	# 오를 때 잠깐 밝다
	%Shards.add_theme_color_override("font_color", UiInk.LAMP)
	if _light:
		_light.kill()
	_light = create_tween()
	_light.tween_callback(%Shards.remove_theme_color_override.bind("font_color")).set_delay(0.18)


# 아이템이 가방의 slot 칸으로 날아간다
func _send_item(from: Vector2, item: ConsumableData, slot: int) -> void:
	if GameSettings.ink_motion:
		%Bag.conceal(slot)
		var f := _flight()
		f.show_item(item.picture())
		f.seconds = item_time
		f.rise = 72.0
		f.arrived.connect(%Bag.land)
		f.fly(from, %Bag.slot_center(slot))
	%Bag.set_items(_bag.items)


# 카드가 작아지며 주인에게 날아간다
func _send_card(from: Vector2, card: CardData, of: BattleUnit) -> void:
	var at := _party.find(of)
	if not GameSettings.ink_motion or at < 0 or at >= _feet.size():
		return
	var f := _flight()
	f.show_card(card.category, card_size_from, card_size_to)
	f.seconds = card_time
	f.rise = 0.0
	f.arrived.connect(func(): card_claimed.emit(of))
	f.fly(from, _feet[at] - Vector2(0.0, card_above_feet))


func _flight() -> Flight:
	var f: Flight = FLIGHT.instantiate()
	%Flights.add_child(f)
	return f


# ---------------- 입력과 연출 ----------------

func _play(anim: StringName) -> void:
	%Player.play(anim)
	if not GameSettings.ink_motion or anim == &"RESET":
		_finish_animation()


func _finish_animation() -> void:
	if %Player.is_playing():
		%Player.advance(%Player.current_animation_length)


## 큰 글자는 아무 데나 눌러도 넘어간다
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		skip()


## 우클릭 = 나중에. 카드·줄 위에서도 되게 버튼보다 먼저 받는다
func _input(event: InputEvent) -> void:
	if _choice != Choice.NONE and is_visible_in_tree() and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		cancel()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _after_banner.is_valid() and event.is_action_pressed("ui_accept"):
		skip()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_9:
		press_number(event.keycode - KEY_0)
		get_viewport().set_input_as_handled()
