class_name RoomScreen
extends Control
## 의뢰 안의 방 하나: 빈집(이벤트)·버려진 짐·휴식. 왼쪽에 장면과 살아 있는 파티, 먹이 그 둘레를 두르고, 오른쪽에 글과 고를 것.
## 방마다 씬이 하나이고 모두 `room_screen.tscn` 을 상속한다 (house_room·loot_room·rest_room). 어떤 칸이 어떤 씬을 여는지는 StageRun.scene_for.
## 새 방을 만들 때는 씬을 상속해서(씬 → 새로 상속된 씬) 장면·글·고를 것(RoomChoice)만 바꾼다. 이 스크립트는 고칠 것이 없다.
##
## - 고를 것을 가리키면 HP 가 얼마가 되는지 사람들 발밑에 보인다
## - 고르면 효과가 한 번만 적용되고, 결과 한 줄을 읽을 틈(Leave 타이머)을 준 뒤 지도로 돌아간다
## - 글쇠: ↑/↓ 와 Enter, 숫자 1~9, ESC = 설정

## 이 방이 열리는 칸. 의뢰 없이 바로 실행했을 때(F6) 이런 칸에 들어간 것처럼 시작한다
@export var kind := StageNode.Kind.EVENT
## 설정 "먹 움직임"을 껐을 때 결과를 보여 주는 시간 (초). 켰을 때는 Leave 타이머의 시간
@export var plain_wait := 0.5

var _picked := false  # 이미 골랐는가 (빠르게 두 번 눌러도 한 번만)


func _enter_tree() -> void:
	# 자식(뒤 장면)이 준비되기 전에 의뢰가 있어야 한다
	if not StageRun.is_active():
		_start_alone()


func _ready() -> void:
	%Party.set_party(StageRun.living_party())
	_show_counts()
	for c: RoomChoice in %Choices.get_children():
		c.visible = c.is_offered()
		c.pressed.connect(_pick.bind(c))
		c.looked.connect(_on_looked.bind(c))
	%Leave.timeout.connect(StageRun.complete_node)
	choices()[0].grab_focus(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		%SettingsPanel.open()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_9:
		var i: int = event.keycode - KEY_1
		if i < choices().size():
			_pick(choices()[i])


## 지금 고를 수 있는 것들 (위에서부터)
func choices() -> Array[RoomChoice]:
	var out: Array[RoomChoice] = []
	out.assign(%Choices.get_children().filter(func(c): return c.visible))
	return out


# 고른 일을 일으키고, 결과를 잠시 보여 준 뒤 지도로
func _pick(c: RoomChoice) -> void:
	if _picked:
		return
	_picked = true
	%Party.clear_preview()
	c.apply()
	%Choices.hide()
	%Body.text = c.result_key
	%Party.refresh()
	_show_counts()
	if not GameSettings.ink_motion:
		%Leave.wait_time = plain_wait
	%Leave.start()


# 가리킨 것을 고르면 저마다 HP 가 어떻게 되는지
func _on_looked(on: bool, c: RoomChoice) -> void:
	var party: PartyCrowd = get_node_or_null("%Party")
	if _picked or party == null:  # null = 화면이 지워지는 중 (버튼이 포커스를 잃으며 부른다)
		return
	if on:
		party.preview(c.hp_after)
	else:
		party.clear_preview()


func _show_counts() -> void:
	%LampCount.text = str(StageRun.progress.lamp)
	%ShardCount.text = str(StageRun.wallet.shards)


# 의뢰 없이 바로 실행했을 때: 시험 의뢰를 시작하고 이 방의 칸에 들어간 것으로 친다
func _start_alone() -> void:
	StageRun.start_run()
	for node in StageRun.progress.nodes:
		if node.kind == kind:
			StageRun.progress.entering = node
			return
