@tool  # 에디터에서 장면을 바꾸면 사진과 제목이 바로 보이게
class_name JournalPhoto
extends Button
## 일지에 걸린 장면 한 장 (`Scenes/ui/office_screen/journal_photo.tscn`): 사진, 번호와 제목, 고르면 "다시 보기".
## 장면을 더할 때는 `journal.tscn` 에 놓인 사진 가운데 아직 먹에 잠긴 것을 골라 컷신·제목·사진 칸을 채운다.
## 컷신 칸이 비어 있으면 아직 겪지 않은 장면이라 먹에 잠긴 종이로 보인다.

## 다시 볼 컷신 씬 (비우면 아직 겪지 않은 장면)
@export_file("*.tscn") var cutscene := "":
	set(v):
		cutscene = v
		_refresh()
## 장면 번호 (1 부터)
@export var number := 1:
	set(v):
		number = v
		_refresh()
## 제목의 번역 키 ("UI_STORY_01")
@export var title_key := "":
	set(v):
		title_key = v
		_refresh()
## 장면 사진 (528×297, `Art/ui/ink/journal/`)
@export var picture: Texture2D:
	set(v):
		picture = v
		_refresh()
## 고른 장면인지. 겪은 장면만 등불색 테두리와 "다시 보기"가 나온다
@export var selected := false:
	set(v):
		selected = v
		_paint()

@export_group("모습")  # i18n-ignore (인스펙터 묶음 이름)
## 종이: 겪은 장면 / 아직인 장면 (`Art/ui/ink/paper/journal_*.png`, `journal_locked_*.png`)
@export var paper: Texture2D:
	set(v):
		paper = v
		_refresh()
@export var locked_paper: Texture2D:
	set(v):
		locked_paper = v
		_refresh()
## 핀: 겪은 장면 / 아직인 장면
@export var pin: Texture2D
@export var locked_pin: Texture2D
## 고른 종이의 테두리
@export var selected_outline: Material
## 고르면 떠오르는 높이 (px)
@export var lift := 3.0

var _home := Vector2.ZERO  # 씬에서 정한 종이의 자리


func _ready() -> void:
	_home = %Body.position
	_refresh()


## 이미 겪은 장면인지
func is_known() -> bool:
	return cutscene != ""


func _refresh() -> void:
	if not is_node_ready():
		return
	%Paper.texture = paper if is_known() else locked_paper
	%Pin.texture = pin if is_known() else locked_pin
	%Known.visible = is_known()
	%Locked.visible = not is_known()
	%Picture.texture = picture
	%Number.text = str(number)
	%LockedNumber.text = str(number)
	%Title.text = title_key
	_paint()


# 고른 모습
func _paint() -> void:
	if not is_node_ready():
		return
	var on := selected and is_known()
	%Paper.material = selected_outline if on else null
	%Again.visible = on
	%Body.position = _home - Vector2(0.0, lift if on else 0.0)
