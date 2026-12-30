@tool  # 에디터에서 글을 바꾸면 도장 크기가 바로 따라오게
class_name Stamp
extends SubViewportContainer
## 종이에 찍힌 도장 하나. 글과 테두리를 곱게 그려 두면 셰이더(stamp.gdshader)가 도트로 찍고, 잉크가 덜 묻은 자리를 비운다.
## 씬 네 개 (`Scenes/ui/stamp/`): stamp(쪽지의 작은 도장, 오른쪽이 조금씩 올라감) · stamp_big(비스듬히 크게) · stamp_round(둥근 도장) ·
## stamp_grade(사원 명부의 급 도장, stamp_round 를 줄인 것).
## 색은 이 노드의 Self Modulate, 닳은 정도는 Material 의 값, 테두리와 글꼴은 안쪽 Body·Word 노드에서 고친다.
## 글이 길어지면 도장도 커진다. 종이 오른쪽에 놓을 때는 Grow Horizontal 을 Begin 으로 두어 왼쪽으로 자라게 한다.

## 찍을 글의 번역 키 ("UI_STAMP_ACCEPTED"). 번역 표에 없으면 그대로 찍는다
@export var word := "":
	set(v):
		word = v
		_fit()
## 글씨 크기 (px, Body 안의 크기)
@export var word_size := 36:
	set(v):
		word_size = v
		_fit()
## 글이 넘지 말아야 할 폭 (도트). 넘으면 글씨를 줄인다. 0 = 줄이지 않고 도장이 커진다
@export var most_width := 0:
	set(v):
		most_width = v
		_fit()
## 비스듬한 각도 (도, 양수 = 시계 방향)
@export_range(-45, 45) var angle := 0.0:
	set(v):
		angle = v
		_fit()
## 둥근 도장처럼 크기가 정해진 도장의 한 변 (도트). 0 = 글에 맞춘다
@export var fixed_size := 0:
	set(v):
		fixed_size = v
		_fit()
## Body 안에서 도트 하나의 크기 (px). 도트 글꼴을 쓰는 작은 도장은 화면과 같은 3, 기울여 찍는 도장은 6 (글씨의 선이 곱게 나온다)
@export var fine := 3.0

## 도트 하나를 가로·세로로 몇 번 재는지 (stamp.gdshader 의 SAMPLES 와 같게)
const SAMPLES := 3.0


func _ready() -> void:
	_fit()


func _notification(what: int) -> void:
	# 언어가 바뀌면 글의 폭이 달라진다 (글 노드가 먼저 바뀐 뒤에)
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_fit.call_deferred()


# 글씨를 폭에 맞추고 도장 크기를 다시 잰다
func _fit() -> void:
	if not is_node_ready():
		return
	var label: Label = %Word
	var body: Control = %Body
	# 1. 글. 폭을 넘으면 한 도트씩 줄인다 (다섯 도트까지)
	label.text = word
	var px := word_size
	label.add_theme_font_size_override("font_size", px)
	while most_width > 0 and label.get_minimum_size().x > most_width * fine and px > fine * 5:
		px -= int(fine)
		label.add_theme_font_size_override("font_size", px)
	# 2. 기울인 도장이 다 들어가는 도트 수
	body.size = Vector2.ONE * fixed_size * fine if fixed_size > 0 else body.get_combined_minimum_size()
	var dots := Vector2.ONE * fixed_size
	if fixed_size == 0:
		dots = (Transform2D(deg_to_rad(angle), Vector2.ZERO) * Rect2(Vector2.ZERO, body.size / fine)).size.snappedf(0.01).ceil()
	# 3. 가운데에 놓고, 도트 하나가 SAMPLES 칸이 되게 줄여 그린다
	body.pivot_offset = body.size / 2.0
	body.scale = Vector2.ONE * SAMPLES / fine
	body.rotation_degrees = angle
	body.position = dots * SAMPLES / 2.0 - body.pivot_offset
	# 4. 오른쪽이 올라가는 도장은 올라간 만큼 더 높다
	var rise: Variant = (material as ShaderMaterial).get_shader_parameter("rise_every")
	if rise:
		dots.y += floorf((dots.x - 1.0) / rise)
	custom_minimum_size = dots * UiInk.DOT
