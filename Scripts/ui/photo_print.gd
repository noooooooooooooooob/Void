@tool  # 에디터에서 사진을 바꾸면 바로 보이게
class_name PhotoPrint
extends PanelContainer
## 흰 테두리가 있는 인화지에 뽑은 사진 (의뢰 쪽지·의뢰서·공허 지도의 장소 쪽지). 씬: `Scenes/ui/photo_print/photo_print.tscn`.
## 사진은 늘이거나 줄이지 않고 칸의 아래 가운데에 맞춘다. 칸이 낮아지면 위쪽부터 잘린다.
## 테두리 두께는 테마 변형으로 고른다: PhotoPaper(3도트) · PhotoPaperSmall(2도트)

## 도트가 아니라 일러스트를 뽑은 사진인지 (사원의 얼굴). 창 크기가 달라져도 부드럽게 줄어든다
@export var illustration := false:
	set(v):
		illustration = v
		_refresh()
## 사진 (없으면 까만 인화지)
@export var picture: Texture2D:
	set(v):
		picture = v
		_refresh()
## 바랜 사진인지 (끝낸 의뢰). 색은 Wash 노드에서
@export var washed := false:
	set(v):
		washed = v
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if is_node_ready():
		%Picture.texture = picture
		%Picture.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if illustration else TEXTURE_FILTER_PARENT_NODE
		%Blank.visible = picture == null
		%Wash.visible = washed
