class_name UnitPortrait
extends Control
## 얼굴 칸 (`Scenes/ui/unit_portrait/unit_portrait.tscn`). 전투 화면의 상태 줄·순서·왼쪽 아래, 사원 명부가 쓴다.
## 얼굴 그림을 따로 그리지 않고 전투 그림(idle 첫 장)의 머리를 저절로 찾아 배경과 같은 도트 크기로 보인다.
## 그래서 캐릭터 그림을 바꾸면 얼굴도 저절로 바뀐다. 자리가 어긋나는 유닛은 UnitData.portrait_shift 로 맞춘다.

## 도트 하나의 화면 크기 (px)
const DOT := 3.0
## 캐릭터 전투 그림 캔버스의 도트 수 (128 그림은 도트를 2배로 키운 것)
const CANVAS := 64.0
## 캔버스가 제각각인 적 그림은 키를 이만큼의 도트로 맞춘다
const FIGURE := 56.0
## 위에서부터 이 높이(도트)까지를 머리로 보고 가운데를 찾는다
const HEAD := 18

## 테두리 색 (지금 차례 = 등불색, 마우스를 올림 = 흰색)
@export var frame_color := Color.BLACK:
	set(c):
		frame_color = c
		if is_node_ready():
			%Frame.color = c

# 그림마다 한 번만 찾는다: 그림의 instance id → [도트로 맞춘 크기, 머리 가운데 x, 머리 끝 y]
static var _found := {}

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
	var tex: Texture2D = null
	if _frames and _frames.has_animation(&"idle") and _frames.get_frame_count(&"idle") > 0:
		tex = _frames.get_frame_texture(&"idle", 0)
	face.texture = tex
	if tex == null:
		return
	# 1. 머리 자리
	var got := _find(tex)
	var dots: Vector2 = got[0]
	face.size = (dots * DOT).round()
	# 도트 그림은 또렷하게, 큰 그림을 줄인 것은 부드럽게
	face.texture_filter = TEXTURE_FILTER_NEAREST if tex.get_width() <= dots.x * DOT else TEXTURE_FILTER_LINEAR
	# 2. 머리 가운데를 칸 가운데에. 작은 칸은 정수리를 조금 잘라 얼굴이 크게 보이게 한다
	var above := 1.0 if size.y / DOT >= 24.0 else -2.0
	var corner := Vector2(got[1] - size.x / DOT / 2.0, got[2] - above) + Vector2(data.portrait_shift)
	face.position = (-corner).round() * DOT


# 그림에서 머리를 찾는다
static func _find(tex: Texture2D) -> Array:
	var key := tex.get_instance_id()
	if _found.has(key):
		return _found[key]
	var got := [Vector2(tex.get_size()) / maxf(tex.get_height() / CANVAS, 1.0), CANVAS / 2.0, 0.0]
	var im := tex.get_image()
	if im and not im.is_empty():
		if im.is_compressed():
			im.decompress()
		# 1. 도트 크기로 줄인다: 64·128 캔버스는 그대로, 나머지는 키를 FIGURE 도트로
		var used := im.get_used_rect()
		var k := im.get_height() / CANVAS
		if im.get_height() != 64 and im.get_height() != 128:
			k = maxf(used.size.y / FIGURE, 0.01)
		var dots := (Vector2(im.get_size()) / k).round()
		im.resize(int(dots.x), int(dots.y), Image.INTERPOLATE_NEAREST)
		# 2. 위쪽 HEAD 도트 안에서 칠해진 점들의 평균 x
		used = im.get_used_rect()
		var sum := 0.0
		var count := 0
		for y in range(used.position.y, mini(used.position.y + HEAD, used.end.y)):
			for x in range(used.position.x, used.end.x):
				if im.get_pixel(x, y).a > 0.15:
					sum += x + 0.5
					count += 1
		got = [dots, sum / count if count else dots.x / 2.0, float(used.position.y)]
	_found[key] = got
	return got
