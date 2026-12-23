extends Node2D
## 신사 정원의 등롱, 꽃잎과 반딧불을 640×360 격자에 그린다.
## 시간과 순번만 사용해 전투 난수 순서를 바꾸지 않는다.

const LANTERN := preload("res://Art/shrine_garden/lantern.png")
const GRADE := preload("res://Scenes/backgrounds/parts/garden_grade.gdshader")
const BELLS := [Vector2(126, 84), Vector2(163, 62), Vector2(201, 76),
	Vector2(477, 69), Vector2(512, 86)]
const HOOKS := [Vector2(126, 32), Vector2(163, 30), Vector2(201, 14), Vector2(477, 56), Vector2(512, 49)]
const PETALS := [Color("ff9070"), Color("d53c4a"), Color("ffca82"), Color("f66541")]

var _clock := 0.0
var _halo: GradientTexture2D
@onready var _mood: BattleMood = $"../BattleMood"


func _ready() -> void:
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unlit
	# 공용 후처리 머티리얼을 수정하지 않고 이 정원에서만 새 셰이더를 적용한다.
	var post: ColorRect = _mood.get_node("PostLayer/Post")
	var grade := ShaderMaterial.new()
	grade.shader = GRADE
	for key in ["vignette", "split", "cool", "warm"]:
		grade.set_shader_parameter(key, post.material.get_shader_parameter(key))
	post.material = grade
	# 등롱과 반딧불이 같은 빛 번짐 텍스처를 공유한다.
	_halo = GradientTexture2D.new()
	_halo.width = 96
	_halo.height = 96
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(.5, .5)
	_halo.fill_to = Vector2(1, .5)
	_halo.gradient = Gradient.new()
	_halo.gradient.offsets = PackedFloat32Array([0, .3, 1])
	_halo.gradient.colors = PackedColorArray([Color("ffb44ba0"), Color("ff803c45"), Color("ff511000")])
	_sync_light()
	# 시각을 바꾸거나 시간을 멈춰도 무드가 적용된 직후의 시각으로 하늘을 그린다.
	RenderingServer.frame_pre_draw.connect(_sync_light)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_sync_light):
		RenderingServer.frame_pre_draw.disconnect(_sync_light)


func _sync_light() -> void:
	_mood.haze_material.set_shader_parameter("hour", _mood.time_of_day)


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _draw() -> void:
	var night := clampf(-cos((_mood.time_of_day - 12.) * PI / 12.), 0., 1.)
	# 매단 지점은 고정하고 등만 정수 좌표로 흔든다.
	for i in BELLS.size():
		var p: Vector2 = BELLS[i]
		var sway := sin(_clock * 1.2 + i * 1.7)
		var hook: Vector2 = HOOKS[i]
		var at := p + Vector2(roundf(2. * sway), 0)
		draw_line(hook, at, Color("3b1828"), 1)
		draw_texture_rect(_halo, Rect2(at - Vector2(43, 44), Vector2(86, 80)), false,
			Color(1., 1., 1., .76 + .16 * sway + night * .3))
		draw_texture(LANTERN, at - Vector2(9, 12))
	# 꽃잎은 바람에 흘리고 반딧불은 난간 근처에 둔다.
	for i in 84:
		var phase := i * 2.39
		var y := fposmod(phase * 31. + _clock * (5. + i % 12), 274.)
		var x := fposmod(phase * 65. + _clock * (12. + 2. * (i % 7)) + 9. * sin(y * .057 + phase), 660.) - 10.
		var p := Vector2(roundf(x), roundf(y + 2. * sin(phase + _clock)))
		var turn := sin(_clock * 2.1 + phase)
		var color: Color = PETALS[i % PETALS.size()]
		color.a = (.55 + turn * .28) * (1. - night * .45)
		draw_rect(Rect2(p, Vector2(2 + roundi(turn), 1)), color)
		if i % 3 == 0:
			draw_rect(Rect2(p + Vector2(1, 1), Vector2(2, 1)), color.darkened(.27))
	for i in 32:
		var p := Vector2(fposmod(89. * i + _clock * 2., 640.), 162. + sin(_clock + i) * 5. + i * 31 % 70).round()
		var k := .5 + .47 * sin(_clock * 1.8 + i)
		draw_rect(Rect2(p, Vector2.ONE), Color(1., .82, .46, k))
		draw_texture_rect(_halo, Rect2(p - Vector2(5, 5), Vector2(11, 11)), false, Color(1, 1, 1, k*.68))
