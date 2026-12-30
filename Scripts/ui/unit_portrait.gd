class_name UnitPortrait
extends Control
## 얼굴 칸 (`Scenes/ui/unit_portrait/unit_portrait.tscn`). 전투 화면의 상태 줄·순서, 사원 명부가 쓴다.
## 일러스트 얼굴(UnitData.face)이 있으면 그것을 칸에 가득 채운다 (사용자 결정 2026-12-30).
## 없으면 (적, 일러스트가 아직 없는 사람) 전투 그림(idle 첫 장)의 머리를 저절로 찾아(PixelFigure) 배경과 같은 도트 크기로 보인다.
## 이때는 전투 그림을 바꾸면 얼굴도 저절로 바뀐다. 자리가 어긋나는 유닛은 UnitData.portrait_shift 로 맞춘다.

## 테두리 색 (지금 차례 = 등불색, 마우스를 올림 = 흰색)
@export var frame_color := Color.BLACK:
	set(c):
		frame_color = c
		if is_node_ready():
			%Frame.color = c

## 지금 보여 주는 유닛 데이터. 바꿀 때는 set_unit() 으로
var data: UnitData
var _frames: SpriteFrames


func _ready() -> void:
	%Frame.color = frame_color
	resized.connect(_lay_out)


## 보여 줄 유닛. ally = 바탕색(아군 초록 / 적 빨강). frames 를 주면 그 그림을 쓴다 (전투 배경이 다른 그림을 입힌 유닛)
func set_unit(shown: UnitData, ally: bool, frames: SpriteFrames = null) -> void:
	data = shown
	_frames = frames if frames else data.battle_frames
	%Back.color = UiInk.ALLY_BACK if ally else UiInk.ENEMY_BACK
	_lay_out()


func _lay_out() -> void:
	if data == null:
		return
	var face: TextureRect = %Face
	# 0. 일러스트 얼굴. 도트가 아니라서 부드럽게 줄인다
	if data.face:
		face.texture = data.face
		face.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		face.position = Vector2.ZERO
		face.size = size
		return
	var tex: Texture2D = null
	if _frames and _frames.has_animation(&"idle") and _frames.get_frame_count(&"idle") > 0:
		tex = _frames.get_frame_texture(&"idle", 0)
	face.texture = tex
	if tex == null:
		return
	# 1. 도트 크기 그대로
	var figure := PixelFigure.of(tex)
	face.size = figure.size()
	face.texture_filter = figure.filter(tex)
	# 2. 머리 가운데를 칸 가운데에. 작은 칸은 정수리를 조금 잘라 얼굴이 크게 보이게 한다
	var above := 1.0 if size.y / PixelFigure.DOT >= 24.0 else -2.0
	var corner := Vector2(figure.head_x - size.x / PixelFigure.DOT / 2.0, figure.used.position.y - above) + Vector2(data.portrait_shift)
	face.position = (-corner).round() * PixelFigure.DOT
