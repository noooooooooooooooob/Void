@tool
class_name MainMenuItem
extends Control
## 시작화면 메뉴의 한 줄 (`Scenes/ui/title_screen/main_menu_item.tscn`).
## 커서가 오면 이름이 등불색이 되고 앞에 등불이 켜진다. 고를 수 없으면 어둡다.
## 커서를 어디에 둘지는 TitleScreen 이 정하고, 이 줄은 마우스가 올라왔는지·눌렸는지만 알린다.
## @tool 이라 인스펙터에서 글을 바꾸면 에디터 화면에도 바로 보인다.

## 마우스가 이 줄 위에 올라왔다 (TitleScreen 이 커서를 여기로 옮김)
signal hovered
## 이 줄을 클릭했다 (고를 수 없는 줄이면 알리지 않음)
signal pressed

## 고를 수 없는 줄의 글 색
const OFF := Color("6b717d")

## 이름의 번역 키 ("UI_TITLE_MENU_CONTINUE"). 지금 언어로 번역되어 보인다
@export var title_key := "":
	set(v):
		title_key = v
		_refresh()
## 고를 수 없는 줄 (저장이 없을 때의 이어하기·불러오기). 어둡게 보이고 커서가 건너뛴다
@export var disabled := false:
	set(v):
		disabled = v
		_refresh()

## 지금 커서가 이 줄에 있는지 (set_selected 로 바꾼다)
var selected := false


func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		mouse_entered.connect(func(): hovered.emit())


func _gui_input(event: InputEvent) -> void:
	# 왼쪽 클릭을 뗐을 때 실행 (고를 수 없으면 무시)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		# 처리 표시를 먼저: 새 게임처럼 장면이 바뀌면 이 줄이 트리에서 빠진다
		accept_event()
		if not disabled:
			pressed.emit()


## 커서가 이 줄에 왔는지/떠났는지에 따라 모양을 바꾼다
func set_selected(on: bool) -> void:
	selected = on
	_refresh()


## 글·커서·고를 수 없음을 지금 값으로 맞춘다
func _refresh() -> void:
	if not is_node_ready():
		return
	# 키 그대로 넣어 두면 언어가 바뀔 때 Label 이 알아서 다시 번역한다
	%Title.text = title_key
	%Lamp.visible = selected and not disabled
	%Title.add_theme_color_override("font_color", OFF if disabled else UiInk.LAMP if selected else UiInk.WHITE)
