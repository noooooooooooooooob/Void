@tool  # 에디터에서 칸 수를 바꾸면 바로 보이게
class_name PageStrip
extends Control
## 미는 줄의 어디쯤을 보고 있는지 (`Scenes/ui/office_screen/page_strip.tscn`): 칸마다 점 하나, 지금 보이는 만큼 등불색.
## 점을 누르면 picked. 어디로 갈지는 화면(Journal)이 정한다. 폭은 점의 수에 맞춰지고 늘 가운데에 있다.

## 점을 눌렀다 (0 부터)
signal picked(index: int)

## 점 하나 (씬에 놓인 것보다 더 필요할 때)
const DOT := preload("res://Scenes/ui/office_screen/page_dot.tscn")

## 칸 수와, 그중 앞에서부터 이미 겪은 칸 수
@export var count := 9:
	set(v):
		count = v
		_arrange()
@export var known := 3:
	set(v):
		known = v
		_paint()
## 한 번에 보이는 칸 수
@export var shown := 3:
	set(v):
		shown = v
		_arrange()
## 맨 왼쪽에 보이는 칸
@export var first := 0.0:
	set(v):
		first = v
		_paint()

@export_group("모습")  # i18n-ignore (인스펙터 묶음 이름)
## 점과 점 사이의 거리와, 맨 앞 점의 가운데까지의 거리 (px)
@export var step := 60.0
@export var side := 42.0
## 등불색 창이 맨 끝 점의 가운데에서 더 나가는 만큼 (px)
@export var window_side := 27.0
## 점의 색: 겪은 칸 / 아직인 칸
@export var known_color := Color("e7d7b0")
@export var unknown_color := Color("8f7a5c")

var _hovered := -1


func _ready() -> void:
	for dot in %Dots.get_children():
		_take(dot)
	_arrange()


## 점들 (왼쪽부터)
func dots() -> Array[Button]:
	var list: Array[Button] = []
	for dot: Button in %Dots.get_children():
		if dot.visible:
			list.append(dot)
	return list


# 점의 수와 폭을 맞춘다
func _arrange() -> void:
	if not is_node_ready():
		return
	while %Dots.get_child_count() < count:
		var dot: Button = DOT.instantiate()
		%Dots.add_child(dot)
		_take(dot)
	for i in %Dots.get_child_count():
		%Dots.get_child(i).visible = i < count
		%Dots.get_child(i).position.x = side + i * step - %Dots.get_child(i).size.x / 2.0
	custom_minimum_size.x = (count - 1) * step + side * 2.0
	%Window.size.x = (shown - 1) * step + window_side * 2.0
	_paint()


func _take(dot: Button) -> void:
	var index := dot.get_index()
	dot.pressed.connect(picked.emit.bind(index))
	dot.mouse_entered.connect(_hover.bind(index))
	dot.mouse_exited.connect(_hover.bind(-1))


func _hover(index: int) -> void:
	_hovered = index
	_paint()


# 창의 자리와 점의 색
func _paint() -> void:
	if not is_node_ready():
		return
	%Window.position.x = snappedf(side - window_side + first * step, UiInk.DOT)
	var inside := Vector2(%Window.position.x, %Window.position.x + %Window.size.x)
	for i in count:
		var middle := side + i * step
		var color := known_color if i < known else unknown_color
		if middle >= inside.x and middle <= inside.y:
			color = UiInk.INK
		elif i == _hovered:
			color = UiInk.WHITE
		%Dots.get_child(i).get_node("Mark").color = color
