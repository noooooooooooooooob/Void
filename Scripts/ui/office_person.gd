class_name OfficePerson
extends AnimatedSprite2D
## 사무소에 서 있는 사람 (`Scenes/ui/office_screen/office_person.tscn`). 할 말이 있는 사람은 가리키면 흰 테두리가 생기고,
## 누르면 clicked 를 알린다 (말풍선은 사무소 방 OfficeRoom 이 띄운다). 주인공은 할 말이 비어 있다.

## 눌렀다
signal clicked

## 이름 (번역 키, `dialogue/names.csv`)
@export var name_key := ""
## 눌렀을 때 하는 말 (번역 키). 비면 누를 수 없다
@export var line_key := ""
## 말풍선 꼬리가 가리킬 자리 (발밑에서, 그림 픽셀)
@export var head := Vector2(0, -56)


func _ready() -> void:
	%Click.visible = line_key != ""
	%Click.pressed.connect(clicked.emit)
	%Click.mouse_entered.connect(func(): %Outline.show_color(UiInk.WHITE))
	%Click.mouse_exited.connect(func(): %Outline.hide_outline())


## 말풍선 꼬리가 가리킬 화면 좌표
func head_on_screen() -> Vector2:
	return get_global_transform_with_canvas() * head
