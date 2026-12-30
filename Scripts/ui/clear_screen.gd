class_name ClearScreen
extends Control
## 정화했다: 의뢰를 보스까지 끝낸 뒤 (`Scenes/ui/room_screen/clear_screen.tscn`).
## 먹이 사람들 둘레에서부터 걷히며 그 의뢰의 장소가 드러나고, 큰 글자와 한 줄이 뜨고, 다 걷히면 "사무소로" 가 나온다.
## 움직임은 씬의 AnimationPlayer 에서 고친다: "open", 설정 "먹 움직임"을 끄면 "open_plain".


func _enter_tree() -> void:
	# 씬을 바로 실행했을 때(F6)도 뒤 장면과 파티가 보이게 시험 의뢰로
	if not StageRun.is_active():
		StageRun.start_run()


func _ready() -> void:
	%Party.set_party(StageRun.living_party())
	%Line.text = _line_for(StageRun.current_request)
	%OfficeButton.pressed.connect(StageRun.finish_run)
	%Player.animation_finished.connect(_on_opened)
	%Player.play(&"open" if GameSettings.ink_motion else &"open_plain")
	%Player.advance(0.0)  # 첫 화면부터 먹이 덮여 있게


# 다 걷혔다: 마우스 없이도 Enter 로 돌아갈 수 있게
func _on_opened(_anim: StringName) -> void:
	%OfficeButton.grab_focus(not KeyFocus.in_use(self))


# 의뢰마다 적어 둔 한 줄. 없으면 장소 이름으로 만든다
func _line_for(request: RequestData) -> String:
	if request == null:
		return tr("UI_ROOM_CLEAR_LINE_PLAIN")
	if request.loc_cleared() != "":
		return request.loc_cleared()
	if request.loc_place() == "":
		return tr("UI_ROOM_CLEAR_LINE_PLAIN")
	return tr("UI_ROOM_CLEAR_LINE").format({"place": request.loc_place()})
