class_name OfficeTag
extends Button
## 사무소 물건의 종이 이름표 (`Scenes/ui/office_screen/office_tag.tscn`). 물건(OfficeProp) 아래에 이름 Tag 로 놓는다.
## 누르면 그 물건을 연다. 이름표뿐 아니라 물건 그림 위 어디를 눌러도 되고, 그때도 이름표가 밝아진다.
## 자리: 크기를 0 으로 두고 자라는 방향(Layout → Grow Direction)을 정하면 글 길이가 바뀌어도 그 점에 붙어 있다.

## 바라보는 물건일 때 이름 앞에 붙는 글쇠 그림 (E)
@export var key_icon: Texture2D
## 바라보는 물건일 때 이름표가 올라가는 높이 (px)
@export var near_lift := 9.0

## 주인공이 바라보는 물건인지. 등불색으로 커지고 글쇠가 붙는다
var near := false:
	set(v):
		if near == v:
			return
		near = v
		theme_type_variation = &"TagNearButton" if near else &"TagButton"
		icon = key_icon if near else null
		var lift := -near_lift if near else near_lift
		offset_top += lift
		offset_bottom += lift

## 오른쪽 위 붉은 딱지의 수 (새 의뢰 수). 0 이면 딱지가 없다
var count := 0:
	set(v):
		count = v
		%Count.text = str(count)
		%Badge.visible = count > 0


func _ready() -> void:
	count = count


## 이름표와, 이름표가 붙은 물건의 네모 전체가 눌리는 자리다
func _has_point(at: Vector2) -> bool:
	var on_tag := Rect2(Vector2.ZERO, size).has_point(at)
	var object := get_parent() as OfficeProp
	return on_tag or (object != null and Rect2(-position, object.size).has_point(at))
