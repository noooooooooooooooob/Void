@tool
class_name StoryRow
extends Button
## 일지(사무소 07)의 이야기 목록 한 줄. 씬: `Scenes/ui/office_screen/story_row.tscn`.
## 번호와 제목을 보여 주고, 누르면 그 컷신 하나만 재생된다 (재생은 OfficeScreen 이 한다).
## 이야기를 더할 때는 `story_list.tscn` 에 이 씬을 하나 더 넣고 인스펙터 칸을 채운다.

## 이야기 번호 (1 부터). "01" 로 보인다
@export var number := 1:
	set(v):
		number = v
		_refresh()
## 제목의 번역 키 ("UI_STORY_01")
@export var title_key := "":
	set(v):
		title_key = v
		_refresh()
## 재생할 컷신 씬
@export_file("*.tscn") var cutscene: String = ""


func _ready() -> void:
	_refresh()


## 번호·제목 글을 지금 값으로 맞춘다
func _refresh() -> void:
	if not is_node_ready():
		return
	%Number.text = "%02d" % number
	%Title.text = title_key
