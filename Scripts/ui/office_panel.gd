@tool  # 에디터에서 이름판의 제목과 "준비 중" 쪽지가 바로 바뀌어 보이게
class_name OfficePanel
extends Control
## 사무소의 나무 보드 하나 (`Scenes/ui/office_screen/office_panel.tscn`). 화면을 꽉 채우고, 왼쪽 위 이름판과 오른쪽 위 닫기 꼬리표를 가진다.
## 사무소 씬에 이 씬을 7번 넣고 인스펙터 칸만 다르게 한다. 내용(게시판·지도 …)은 이 노드의 자식으로, 화면 가운데 1920×1080 에 맞춰 놓는다.
## 창이 16:9 보다 넓거나 높으면 보드 그림만 끝까지 늘어나고 내용은 가운데에 그대로 있다.
## 어떤 보드를 언제 열지는 OfficeScreen 이 정한다 (먹이 덮은 사이에 바꾼다).

## 닫기 꼬리표를 눌렀다 (OfficeScreen 이 받아서 닫는다)
signal close_requested

## 이름판에 쓰는 제목의 번역 키 ("UI_OFFICE_MENU_REQUESTS")
@export var title_key := "":
	set(v):
		title_key = v
		_refresh()
## "준비 중입니다" 쪽지를 꽂아 둘지. 내용을 채운 보드는 끈다
@export var show_placeholder := true:
	set(v):
		show_placeholder = v
		_refresh()


func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		%CloseButton.pressed.connect(close_requested.emit)


## 보드를 보인다
func open() -> void:
	show()


## 보드를 숨긴다
func close() -> void:
	hide()


# --- 보드들이 같이 쓰는 글쇠 ---

## 방향 글쇠(화살표·WASD)가 가리키는 쪽. 방향 글쇠가 아니거나 뗄 때는 (0, 0), 누르고 있으면 되풀이된다
static func direction_of(event: InputEvent) -> Vector2i:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_A, KEY_LEFT:
				return Vector2i.LEFT
			KEY_D, KEY_RIGHT:
				return Vector2i.RIGHT
			KEY_W, KEY_UP:
				return Vector2i.UP
			KEY_S, KEY_DOWN:
				return Vector2i.DOWN
	return Vector2i.ZERO


## 고른 것을 쓰는 글쇠(Enter·Space·E)를 막 눌렀는지
static func confirms(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E)


# 이름판과 쪽지를 지금 값으로
func _refresh() -> void:
	if is_node_ready():
		%Title.text = title_key
		%Note.visible = show_placeholder
