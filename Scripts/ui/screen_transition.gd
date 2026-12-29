extends CanvasLayer
## 화면 전환 (autoload `ScreenTransition`, 씬 `Scenes/ui/screen_transition/screen_transition.tscn`).
## 공허의 먹이 화면을 덮고 → 화면을 바꾸고 → 걷힌다. 모든 화면 이동은 여기 `go`·`go_file` 로 한다.
## 모습과 빠르기는 씬의 `Ink`(먹 셰이더)와 AnimationPlayer 의 `close`·`open`
## (먹 움직임을 끈 설정이면 `close_plain`·`open_plain`)에서 고친다.

## 화면이 다 덮였다 (이제 화면을 바꾼다)
signal closed
## 새 화면이 다 보인다
signal opened

## true 면 덮지 않고 바로 바꾼다. 헤드리스(테스트)에서는 처음부터 true
var instant := DisplayServer.get_name() == "headless"
## 전환 중인가. 덮이는 동안 온 요청은 무시한다 (버튼을 두 번 누른 경우)
var busy := false

# 새 화면이 걷히는 동안 온 요청. 다 걷힌 뒤에 이어서 바꾼다
var _next := Callable()
var _swapped := false


## 이 씬으로 화면을 바꾼다
func go(scene: PackedScene) -> void:
	_request(func(): return get_tree().change_scene_to_packed(scene))


## 이 경로의 씬으로 화면을 바꾼다
func go_file(path: String) -> void:
	_request(func(): return get_tree().change_scene_to_file(path))


func _request(change: Callable) -> void:
	if busy:
		if _swapped:
			_next = change
		return
	busy = true
	_swapped = false
	if instant:
		# 씬 안에서 부르면 그 프레임이 끝난 뒤에 바뀐다
		_change_now.call_deferred(change)
	else:
		_play(change)


func _change_now(change: Callable) -> void:
	change.call()
	busy = false
	closed.emit()
	opened.emit()


func _play(change: Callable) -> void:
	# 1. 입력을 막고, 덮이는 동안 옛 화면은 멈춘다 (의뢰 상태가 이미 바뀌었을 수 있다)
	get_tree().root.gui_disable_input = true
	var old := get_tree().current_scene
	var old_mode := old.process_mode if old else Node.PROCESS_MODE_INHERIT
	if old:
		old.process_mode = Node.PROCESS_MODE_DISABLED
	# 2. 덮는다
	var suffix := "" if GameSettings.ink_motion else "_plain"
	%AnimationPlayer.play("close" + suffix)
	await %AnimationPlayer.animation_finished
	closed.emit()
	# 3. 바꾼다. 씬이 없으면 옛 화면을 다시 움직이게 하고 걷기만 한다
	if change.call() == OK:
		await get_tree().scene_changed
		# 새 화면의 첫 그리기(느릴 수 있다)는 덮인 채로 지나간다
		await get_tree().process_frame
		await get_tree().process_frame
	elif is_instance_valid(old):
		push_error("ScreenTransition: 화면을 바꾸지 못했어요")
		old.process_mode = old_mode
	_swapped = true
	# 4. 걷는다
	%AnimationPlayer.play("open" + suffix)
	await %AnimationPlayer.animation_finished
	get_tree().root.gui_disable_input = false
	# 마우스를 움직이지 않아도 지금 가리키는 것이 바로 켜지게
	get_tree().root.update_mouse_cursor_state()
	busy = false
	opened.emit()
	if _next.is_valid():
		var n := _next
		_next = Callable()
		_request(n)
