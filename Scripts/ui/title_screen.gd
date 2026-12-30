class_name TitleScreen
extends Control
## 게임 시작 화면 (메인 씬). 씬: `Scenes/ui/title_screen/title_screen.tscn`.
## 먹이 걷히며 등불이 비추는 만큼 도시가 드러나고, 왼쪽 먹 위에 제목과 메뉴가 있다.
## (설계 docs/superpowers/specs/2026-12-30-ink-and-parchment-ui-design.md)
##
## - 조작: ↑↓·W/S 이동, Enter·Space·E 실행, 마우스는 올리면 커서가 따라오고 누르면 실행
## - 메뉴: 이어하기·불러오기(저장 기능 전까지 비활성) / 새 게임 → 사무소 / 설정 → 설정 창(%SettingsPanel) / 제작진 → "준비 중" / 종료
## - 먹이 걷히는 움직임은 AnimationPlayer 의 "open" ("먹 움직임"을 끄면 없음)

## 메뉴 줄 순서 (씬의 %Menu 자식 순서와 같아야 한다)
enum Item { CONTINUE, NEW_GAME, LOAD, SETTINGS, CREDITS, QUIT }

## 새 게임을 누르면 넘어갈 씬. 인스펙터에서 office_screen.tscn 을 끌어다 넣는다
@export var office_scene: PackedScene
## 저장된 게임이 있는지. 저장 기능이 생기기 전까지 false (이어하기·불러오기 비활성)
@export var save_available := false
## 언어(코드 앞 2글자)마다의 제목 그림. 없는 언어는 ko 그림. 그림은 Art_src/ui/make_logo.py 가 만든다
@export var logos: Dictionary[String, Texture2D] = {}

## 메뉴 커서가 있는 줄 (Item 값, 고를 수 있는 줄이 없으면 -1)
var cursor := -1

var _cursor_rule: MenuCursor
var _items: Array[MainMenuItem] = []  # 메뉴 줄 (Item 순서)


func _ready() -> void:
	# 1. 메뉴 줄 모으기, 저장이 없으면 이어하기·불러오기 비활성
	_items.assign(%Menu.get_children())
	_items[Item.CONTINUE].disabled = not save_available
	_items[Item.LOAD].disabled = not save_available
	for i in _items.size():
		_items[i].hovered.connect(_on_item_hovered.bind(i))
		_items[i].pressed.connect(activate.bind(i))
	_cursor_rule = MenuCursor.new(_items.map(func(item): return not item.disabled))
	_set_cursor(_cursor_rule.first())
	# 2. 제목과 먹
	_show_logo()
	if GameSettings.ink_motion:
		%Player.play(&"open")
		%Player.advance(0.0)  # 첫 장면부터 덮여 있게


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show_logo()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_up") or _is_key(event, KEY_W):
		move_cursor(-1)
	elif event.is_action_pressed("ui_down") or _is_key(event, KEY_S):
		move_cursor(1)
	elif event.is_action_pressed("ui_accept") or _is_key(event, KEY_E):
		# 새 게임은 장면을 바꿔 이 노드가 트리에서 빠지므로, 입력 처리 표시를 먼저 하고 실행한다
		get_viewport().set_input_as_handled()
		activate(cursor)
		return
	else:
		return
	get_viewport().set_input_as_handled()


## 커서를 dir(+1 아래, -1 위) 방향 다음 활성 줄로
func move_cursor(dir: int) -> void:
	_set_cursor(_cursor_rule.step(cursor, dir))


## 메뉴 줄 실행 (index = Item 값). 비활성 줄은 무시
func activate(index: int) -> void:
	if index < 0 or index >= _items.size() or _items[index].disabled:
		return
	_set_cursor(index)
	match index:
		Item.NEW_GAME:
			if office_scene == null:
				push_warning("TitleScreen: office_scene 이 비어 있어요")
				return
			ScreenTransition.go(office_scene)
		Item.SETTINGS:
			%SettingsPanel.open()
		Item.CREDITS:
			# 아직 화면이 없다 (음악을 만든 사람은 설정 창 아래에 적혀 있다)
			%Toast.say(tr("UI_COMMON_PREPARING_NOTICE"))
		Item.QUIT:
			get_tree().quit()
		_:
			# 이어하기·불러오기: 저장 기능이 생기면 여기서 처리
			pass


## 커서를 index 줄로 옮기고 줄 모양을 맞춘다
func _set_cursor(index: int) -> void:
	cursor = index
	for i in _items.size():
		_items[i].set_selected(i == cursor)


## 지금 언어의 제목 그림
func _show_logo() -> void:
	%Logo.texture = logos.get(TranslationServer.get_locale().substr(0, 2), logos.get("ko"))


## 마우스가 줄 위에 올라옴 → 커서 이동 (비활성 줄은 무시)
func _on_item_hovered(index: int) -> void:
	if not _items[index].disabled:
		_set_cursor(index)


## event 가 keycode 키를 누른 순간인지 (W/S 이동용 — ui_up/ui_down 은 화살표만 있어서)
func _is_key(event: InputEvent, keycode: Key) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == keycode
