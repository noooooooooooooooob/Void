class_name RoomScreen
extends Control
## 이벤트·휴식·의뢰 성공을 보여주는 간단한 방 화면. room_screen.tscn 의 스크립트.
## 상점은 상점 화면(shop_screen.tscn)이 맡는다 (2026-11-17).
## 효과는 StageRun 이 처리하고 숫자는 stage/explore_data.tres 에 있다 (2026-12-15):
##   - 이벤트: 첫째 = 전원 HP 를 잃고 공허 조각, 둘째 = 등불
##   - 휴식: "다음"을 누르면 살아 있는 전원이 HP 를 회복한다
##   - 의뢰 성공(보스 승리 뒤): "처음으로" 버튼 → 사무소 (2026-11-21, 그전엔 시작 화면)
## 어떤 방인지는 StageRun.room() 이 정한다. 글자·배치는 room_screen.tscn 에서 에디터로 고친다.

@onready var _title: Label = %TitleLabel
@onready var _body: Label = %BodyLabel
@onready var _choice_a: Button = %ChoiceA
@onready var _choice_b: Button = %ChoiceB
@onready var _next: Button = %NextButton

## 지금 보여주는 방 (StageRun.Room)
var room: int


func _ready() -> void:
	_choice_a.pressed.connect(_on_choice.bind(StageRun.event_take_shards))
	_choice_b.pressed.connect(_on_choice.bind(StageRun.event_take_lamp))
	_next.pressed.connect(_on_next)
	room = StageRun.room()
	# 방 종류마다 글자와 보일 버튼을 바꾼다
	match room:
		StageRun.Room.EVENT:
			_title.text = tr("UI_ROOM_EVENT")
			_body.text = tr("UI_ROOM_EVENT_BODY")
			_choice_a.text = tr("UI_ROOM_CHOICE_A").format({
				"hp": StageRun.EXPLORE.event_hp_loss, "shards": StageRun.EXPLORE.event_shards})
			_choice_b.text = tr("UI_ROOM_CHOICE_B").format({"lamp": StageRun.EXPLORE.event_lamp})
			_show_buttons(true, false)
			_choice_a.grab_focus()
		StageRun.Room.REST:
			_title.text = tr("UI_ROOM_REST")
			_body.text = tr("UI_ROOM_REST_BODY").format({"percent": StageRun.EXPLORE.rest_heal_percent})
			_next.text = tr("UI_ROOM_NEXT")
			_show_buttons(false, true)
			_next.grab_focus()
		StageRun.Room.CLEAR:
			_title.text = tr("UI_ROOM_CLEAR")
			_body.text = tr("UI_ROOM_CLEAR_BODY")
			_next.text = tr("UI_ROOM_RESTART")
			_show_buttons(false, true)
			_next.grab_focus()


## 선택지 A/B 와 다음 버튼 중 무엇을 보일지
func _show_buttons(choices: bool, next: bool) -> void:
	_choice_a.visible = choices
	_choice_b.visible = choices
	_next.visible = next


## 이벤트 선택지: 고른 효과를 적용하고 지도로
func _on_choice(effect: Callable) -> void:
	effect.call()
	StageRun.complete_node()


## 의뢰 성공 "처음으로", 휴식은 회복하고 지도로
func _on_next() -> void:
	if room == StageRun.Room.CLEAR:
		StageRun.finish_run()
	else:
		StageRun.rest_party()
		StageRun.complete_node()
