@tool  # 에디터에서 효과를 바꾸면 보이는 조각과 높이가 바로 바뀌게
class_name RoomChoice
extends Button
## 방에서 고를 것 하나 (`Scenes/ui/room_screen/room_choice.tscn`): 무엇을 하는지, 그러면 무엇이 얼마나 변하는지. 누르면 pressed.
## 방 씬의 Choices 아래에 이 씬을 놓고 인스펙터 칸만 채우면 고를 것이 하나 늘어난다.
## 숫자는 여기에 적지 않는다: effect 를 고르면 stage/explore_data.tres 의 값이 보인다.

## 가리켰거나(true) 떠났다(false). 글쇠로 골라 테두리가 보일 때도 온다
signal looked(on: bool)

## 고르면 일어나는 일 (규칙은 StageRun, 숫자는 stage/explore_data.tres)
enum Effect {
	NOTHING,  ## 아무 일도 없다 (그냥 간다)
	EVENT_SHARDS,  ## 모두 HP 를 잃고 공허 조각을 얻는다
	EVENT_LAMP,  ## 등불을 얻는다
	LOOT_LAMP,  ## 버려진 짐에 든 등불 기름
	LOOT_SHARDS,  ## 버려진 짐에 든 공허 조각
	REST,  ## 모두 HP 를 회복한다
}

## 무엇을 하는지 적는 글의 번역 키 ("UI_ROOM_HOUSE_ENTER")
@export var title_key := "":
	set(v):
		title_key = v
		_refresh()
## 고르면 일어나는 일
@export var effect := Effect.NOTHING:
	set(v):
		effect = v
		_refresh()
## 고른 뒤 본문 자리에 뜨는 결과 글의 번역 키
@export var result_key := ""
## 버튼의 높이 (px): 변하는 것이 있을 때 / 없을 때
@export var tall := 138.0
@export var low := 96.0

var _looked := false


func _ready() -> void:
	_refresh()
	if Engine.is_editor_hint():
		return
	mouse_entered.connect(look.bind(true))
	mouse_exited.connect(look.bind(false))
	focus_exited.connect(look.bind(false))
	draw.connect(_on_draw)
	# 누르는 동안 글도 버튼과 같이 내려간다
	button_down.connect(func(): %Lift.position.y = UiInk.DOT)
	button_up.connect(func(): %Lift.position.y = 0.0)


## 지금 들어온 칸에서 고를 수 있는지. 버려진 짐은 무엇이 들었는지 칸마다 정해져 있다
func is_offered() -> bool:
	match effect:
		Effect.LOOT_LAMP:
			return StageRun.progress.entering.gives_lamp
		Effect.LOOT_SHARDS:
			return not StageRun.progress.entering.gives_lamp
	return true


## 고른 일을 일으킨다
func apply() -> void:
	match effect:
		Effect.EVENT_SHARDS:
			StageRun.event_take_shards()
		Effect.EVENT_LAMP:
			StageRun.event_take_lamp()
		Effect.LOOT_LAMP, Effect.LOOT_SHARDS:
			StageRun.take_loot()
		Effect.REST:
			StageRun.rest_party()


## 이것을 고르면 u 에게 남는 HP
func hp_after(u: BattleUnit) -> int:
	match effect:
		Effect.EVENT_SHARDS:
			return StageRun.event_hp_after(u)
		Effect.REST:
			return u.hp + StageRun.rest_amount(u)
	return u.hp


## 가리킨 것으로 치거나 그만둔다
func look(on: bool) -> void:
	if _looked == on:
		return
	_looked = on
	looked.emit(on)


# 글쇠로 고르는 중(테두리가 보이는 포커스)이면 마우스를 올린 것과 같다. 포커스 표시가 바뀌면 다시 그려지므로 여기서 본다
func _on_draw() -> void:
	if has_focus(true):
		look(true)
	elif has_focus() and not is_hovered():
		look(false)


func _refresh() -> void:
	if not is_node_ready():
		return
	%Title.text = title_key
	# 1. 변하는 것만 보인다
	%Hurt.visible = effect == Effect.EVENT_SHARDS
	%Heal.visible = effect == Effect.REST
	%Shard.visible = effect in [Effect.EVENT_SHARDS, Effect.LOOT_SHARDS]
	%Lamp.visible = effect in [Effect.EVENT_LAMP, Effect.LOOT_LAMP]
	custom_minimum_size.y = low if effect == Effect.NOTHING else tall
	if Engine.is_editor_hint():
		return
	# 2. 숫자 (에디터에서는 씬에 적힌 예시가 보인다)
	var data := StageRun.EXPLORE
	%HurtText.text = tr("UI_ROOM_ALL_HP").format({"change": "-%d" % data.event_hp_loss})
	%HealText.text = tr("UI_ROOM_ALL_HP").format({"change": "+%d%%" % data.rest_heal_percent})
	%ShardText.text = "+%d" % (data.loot_shards if effect == Effect.LOOT_SHARDS else data.event_shards)
	%LampText.text = "+%d" % (data.loot_lamp if effect == Effect.LOOT_LAMP else data.event_lamp)
