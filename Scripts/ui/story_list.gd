class_name StoryList
extends VBoxContainer
## 일지(사무소 07) 안의 이야기 목록. 씬: `Scenes/ui/office_screen/story_list.tscn`.
## 자식으로 놓인 StoryRow 를 누르면 그 줄의 컷신 경로를 알린다. 저장 기능이 없어 지금은 전부 열려 있다.

## 이야기를 골랐다 (재생할 컷신 씬 경로)
signal story_picked(cutscene: String)


func _ready() -> void:
	for row in rows():
		row.pressed.connect(func(): story_picked.emit(row.cutscene))


## 목록에 놓인 이야기 줄들 (위에서 아래 순서)
func rows() -> Array[StoryRow]:
	var out: Array[StoryRow] = []
	for c in get_children():
		if c is StoryRow:
			out.append(c)
	return out
