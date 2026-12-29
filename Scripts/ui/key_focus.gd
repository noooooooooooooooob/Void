class_name KeyFocus
extends Node
## 마우스와 글쇠를 같이 쓰는 화면의 도우미. 화면 씬 안에 하나 넣으면 그 화면의 버튼들에 적용된다.
##
## - 화면이 열릴 때 스크립트가 grab_focus(true) 로 첫 버튼을 잡아 두면 테두리는 안 보인다.
## - 방향 글쇠·엔터·스페이스를 처음 누르면 지금 자리에 테두리가 나타나기만 한다 (엉뚱한 버튼이 바로 눌리지 않게).
## - 마우스를 움직이면 테두리를 다시 감춘다 (마우스가 가리키는 것과 테두리가 둘 다 밝지 않게).

const KEYS: Array[StringName] = [&"ui_accept", &"ui_up", &"ui_down", &"ui_left", &"ui_right"]


func _input(event: InputEvent) -> void:
	var at := get_viewport().gui_get_focus_owner()
	if at == null or not get_parent().is_ancestor_of(at):
		return
	if event is InputEventMouseMotion:
		if at.has_focus(true):
			at.grab_focus(true)
	elif not at.has_focus(true) and KEYS.any(func(k): return event.is_action_pressed(k)):
		at.grab_focus(false)
		get_viewport().set_input_as_handled()


## 지금 글쇠로 고르는 중인가 (테두리가 보이는가). 스크립트가 다음 버튼을 잡을 때 grab_focus(not KeyFocus.in_use(self)) 로 쓴다
static func in_use(on: Control) -> bool:
	var at := on.get_viewport().gui_get_focus_owner()
	return at != null and at.has_focus(true)
