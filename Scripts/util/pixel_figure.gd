class_name PixelFigure
extends RefCounted
## 도트 그림 한 장이 "화면의 도트"로 얼마나 크고, 그 안에서 어디에 그려져 있는지. 얼굴 칸(UnitPortrait)과 카드 그림(CardPicture)이 쓴다.
## 캐릭터 그림은 64 도트가 기준이라 64·128 캔버스는 64 도트로, 캔버스가 제각각인 적 그림은 키를 56 도트로 맞춘다.
## 그림마다 한 번만 재고 기억해 둔다 → PixelFigure.of(그림)

## 도트 하나의 화면 크기 (px)
const DOT := 3.0
## 캐릭터 전투 그림 캔버스의 도트 수 (128 그림은 도트를 2배로 키운 것)
const CANVAS := 64.0
## 캔버스가 제각각인 그림은 키를 이만큼의 도트로 맞춘다
const FIGURE := 56.0
## 위에서부터 이 높이(도트)까지를 머리로 보고 가운데를 찾는다
const HEAD := 18

## 그림 전체의 크기 (도트)
var dots := Vector2(CANVAS, CANVAS)
## 그 안에서 실제로 칠해진 자리 (도트)
var used := Rect2i(0, 0, 64, 64)
## 머리 가운데의 x (도트)
var head_x := CANVAS / 2.0

static var _known := {}  # 그림의 instance id → PixelFigure


## tex 를 잰 결과
static func of(tex: Texture2D) -> PixelFigure:
	var key := tex.get_instance_id()
	if not _known.has(key):
		_known[key] = _measure(tex)
	return _known[key]


## 화면에 그릴 크기 (px)
func size() -> Vector2:
	return (dots * DOT).round()


## 이 그림에 맞는 Texture Filter: 도트 그림은 또렷하게, 큰 그림을 줄인 것은 부드럽게
func filter(tex: Texture2D) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_NEAREST if tex.get_width() <= dots.x * DOT else CanvasItem.TEXTURE_FILTER_LINEAR


static func _measure(tex: Texture2D) -> PixelFigure:
	var got := PixelFigure.new()
	got.dots = Vector2(tex.get_size()) / maxf(tex.get_height() / CANVAS, 1.0)
	got.used = Rect2i(Vector2i.ZERO, Vector2i(got.dots))
	got.head_x = got.dots.x / 2.0
	var im := tex.get_image()
	if im == null or im.is_empty():
		return got
	if im.is_compressed():
		im.decompress()
	# 1. 도트 크기로 줄인다: 64·128 캔버스는 그대로, 나머지는 키를 FIGURE 도트로
	var k := im.get_height() / CANVAS
	if im.get_height() != 64 and im.get_height() != 128:
		k = maxf(im.get_used_rect().size.y / FIGURE, 0.01)
	got.dots = (Vector2(im.get_size()) / k).round()
	im.resize(int(got.dots.x), int(got.dots.y), Image.INTERPOLATE_NEAREST)
	got.used = im.get_used_rect()
	# 2. 머리: 위쪽 HEAD 도트 안에서 칠해진 점들의 평균 x
	var sum := 0.0
	var count := 0
	for y in range(got.used.position.y, mini(got.used.position.y + HEAD, got.used.end.y)):
		for x in range(got.used.position.x, got.used.end.x):
			if im.get_pixel(x, y).a > 0.15:
				sum += x + 0.5
				count += 1
	got.head_x = sum / count if count else got.dots.x / 2.0
	return got
