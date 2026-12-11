class_name InstinctCard
extends PanelContainer
## 본능 고르기 화면의 카드 한 장 (홍연 3단계 2026-12-05). 이름·빌드·그림·설명을 보여 주고, 클릭하면 picked 를 낸다.
## 전투 화면(battle_screen.gd)이 후보 수만큼 instinct_card.tscn 을 복제해 InstinctRow 에 넣는다.
## 본능은 카드가 아니라서 card_view 를 쓰지 않는다 (SP·분류 색이 없음).

## 이 카드를 클릭했을 때
signal picked()

## 빌드 → 색 (테두리·빌드 글자·그림이 없을 때 판 색). 키는 InstinctData.build 값
@export var build_colors: Dictionary = {
	"bleed": Color(0.76, 0.25, 0.23),
	"frenzy": Color(0.86, 0.47, 0.16),
	"survival": Color(0.31, 0.6, 0.36),
	"link": Color(0.3, 0.5, 0.82),
	"common": Color(0.5, 0.5, 0.56),
}

@onready var _name: Label = %Name                  # 본능 이름
@onready var _build: Label = %Build                # 빌드 이름 (출혈·광폭…)
@onready var _art: TextureRect = %Art              # 그림
@onready var _fallback: ColorRect = %ArtFallback   # 그림이 없을 때 빌드 색 판
@onready var _description: Label = %Description   # 설명

## 보여 주는 본능
var instinct: InstinctData


## 본능 데이터로 칸을 채운다.
func set_instinct(data: InstinctData) -> void:
	instinct = data
	var color: Color = build_colors.get(data.build, Color.GRAY)
	_name.text = data.loc_name()
	_build.text = tr(InstinctData.BUILD_KEYS[data.build]) if InstinctData.BUILD_KEYS.has(data.build) else data.build
	_build.add_theme_color_override("font_color", color)
	_description.text = data.loc_description()
	_art.texture = data.art
	_art.visible = data.art != null
	_fallback.visible = data.art == null
	_fallback.color = color
	# 테두리 색: 스타일은 씬에서 resource_local_to_scene 으로 카드마다 따로
	var box := get_theme_stylebox("panel") as StyleBoxFlat
	if box:
		box.border_color = color


## 왼쪽 클릭으로 고른다
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit()
		accept_event()
