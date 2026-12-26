@tool
class_name BattleMood
extends Node2D
## 깊이 안개 셰이더 (depth_targets 의 재질이 이것일 때만 값을 넣는다)
const DEPTH_FOG_SHADER := preload("res://Scenes/backgrounds/parts/depth_fog.gdshader")
## 전투 배경의 분위기(무드). 배경 씬(Scenes/backgrounds/*.tscn)에 battle_mood.tscn 을 맨 앞 자식으로 넣고 인스펙터 값으로 맞춘다.
## @tool 이라 에디터 2D 화면에서 값을 바꾸면 바로 보인다 (설계 docs/superpowers/specs/2026-11-27-battle-mood-design.md).
##
## 값은 자식 노드에 들어간다:
## - Sky (TextureRect, 세로 그라데이션): 맨 뒤 하늘. 배경 그림의 하늘이 투명하면 이것이 보인다
## - Darkness (CanvasModulate): 월드 층(0층) 전체를 어둡게. UI 는 다른 층이라 안 어두워짐
## - CharacterFill (PointLight2D, 커링 마스크 2): 캐릭터만 비추는 보조광. 어두운 장면에서도 캐릭터가 보이고 노말맵 음영이 산다.
##   멀리(FILL_DISTANCE) 둔 아주 큰 점광이라 화면 안에서는 한 방향 빛처럼 보인다.
##   DirectionalLight2D 를 안 쓰는 이유: range_item_cull_mask 를 무시하고 배경까지 비춘다 (2026-11-27 시험으로 확인)
## - PostLayer/Post (CanvasLayer 1 의 화면 셰이더): 비네트·냉난 대비. 1층이라 월드에만 걸림
## - Glow (WorldEnvironment): 빛 번짐. background_canvas_max_layer = 1 이라 UI 층(2~4)은 안 번짐
## - haze_targets 의 노드들: 공기원근 셰이더(haze_material)를 건다 (먼 배경 그림)
## - 배경 씬(부모) 안 부품: 빛나는 물품(MoodLight) 밝기·헤일로 배율, 빛줄기(MoodRays) 색·세기와 해·달(SkyBody) 위치,
##   바닥 안개 색·진하기·속도. 그룹으로 찾고, 나중에 추가된 부품도 받는다 (설계 2026-11-27-battle-mood-sliders-design.md)

## 화면 가운데 (기준 해상도 1920×1080). 보조광 위치의 기준
const SCREEN_CENTER := Vector2(960, 540)
## 보조광을 화면 가운데에서 떨어뜨려 두는 거리 (픽셀). 멀수록 캐릭터마다 빛 방향이 같아진다
const FILL_DISTANCE := 4000.0

## 월드를 어둡게 하는 색 (흰색 = 그대로). 배경·캐릭터에 곱해지고, 빛을 받은 곳만 다시 밝아진다
@export var darkness := Color(0.32, 0.36, 0.55):
	set(v):
		darkness = v
		_apply()
## 하늘 위쪽 색
@export var sky_top := Color(0.03, 0.04, 0.1):
	set(v):
		sky_top = v
		_apply()
## 하늘 아래쪽(지평선) 색
@export var sky_bottom := Color(0.15, 0.17, 0.3):
	set(v):
		sky_bottom = v
		_apply()

@export_group("캐릭터 보조광")
## 보조광 색
@export var fill_color := Color(0.75, 0.8, 1.0):
	set(v):
		fill_color = v
		_apply()
## 보조광 세기 (0 = 끔)
@export_range(0.0, 3.0, 0.05) var fill_energy := 0.9:
	set(v):
		fill_energy = v
		_apply()
## 보조광이 오는 쪽 (도, 화면 가운데 기준). 0 = 오른쪽, -90 = 위, 180 = 왼쪽
@export_range(-180.0, 180.0, 1.0) var fill_angle := -45.0:
	set(v):
		fill_angle = v
		_apply()

@export_group("빛나는 물품")
## 배경 안 빛나는 물품(MoodLight, 그룹 mood_light) 전부의 밝기 배율. 물품마다 정한 밝기에 곱한다 (0 = 모두 끔)
@export_range(0.0, 3.0, 0.05) var light_scale := 1.0:
	set(v):
		light_scale = v
		_apply()
## 빛나는 물품 헤일로 세기 배율 (0 = 헤일로 없음)
@export_range(0.0, 3.0, 0.05) var halo_scale := 1.0:
	set(v):
		halo_scale = v
		_apply()

@export_group("빛줄기")
## 빛줄기(MoodRays, 그룹 mood_rays) 색. 빛줄기는 화면 위 바깥에서 나란히 들어오고, 기울기만 보이는 해·달(SkyBody) 중 첫 번째 쪽을 따른다
@export var rays_color := Color(1, 0.8, 0.55):
	set(v):
		rays_color = v
		_apply()
## 빛줄기 세기 (modulate 알파, 더하기라 HDR 에서 1 을 넘으면 더 밝다. 0 = 안 보임)
@export_range(0.0, 3.0, 0.01) var rays_strength := 0.4:
	set(v):
		rays_strength = v
		_apply()

@export_group("안개")
## 바닥 안개(그룹 mood_fog) 색
@export var fog_color := Color(0.55, 0.6, 0.8):
	set(v):
		fog_color = v
		_apply()
## 안개 진하기 (0 = 안 보임, 1 = 가장 진함)
@export_range(0.0, 1.0, 0.01) var fog_density := 0.25:
	set(v):
		fog_density = v
		_apply()
## 안개 흐르는 속도 (초당 UV, 음수면 반대 방향)
@export_range(-0.1, 0.1, 0.001) var fog_speed := 0.01:
	set(v):
		fog_speed = v
		_apply()

@export_group("화면")
## 비네트 (화면 가장자리 어둡게, 0~1)
@export_range(0.0, 1.0, 0.01) var vignette := 0.6:
	set(v):
		vignette = v
		_apply()
## 냉난 대비 (어두운 곳 cool, 밝은 곳 warm 을 곱하는 정도, 0~1)
@export_range(0.0, 1.0, 0.01) var split_tone := 0.6:
	set(v):
		split_tone = v
		_apply()
## 냉난 대비의 어두운 쪽 색
@export var cool := Color(0.88, 0.95, 1.0):
	set(v):
		cool = v
		_apply()
## 냉난 대비의 밝은 쪽 색
@export var warm := Color(1.0, 0.95, 0.82):
	set(v):
		warm = v
		_apply()
## 빛 번짐 세기 (glow intensity). 0 이면 끔
@export_range(0.0, 2.0, 0.05) var bloom := 0.8:
	set(v):
		bloom = v
		_apply()
## 빛 번짐 문턱 (이 밝기를 넘는 곳만 번짐, glow_hdr_threshold). 낮을수록 많이 번진다
@export_range(0.0, 2.0, 0.05) var bloom_threshold := 0.9:
	set(v):
		bloom_threshold = v
		_apply()

@export_group("공기원근")
## 공기원근을 걸 노드 (먼 배경 그림). 이 노드 기준 경로. 없는 경로·빈 경로는 건너뜀
@export var haze_targets: Array[NodePath] = []:
	set(v):
		haze_targets = v
		_apply()
## 멀수록 섞이는 공기 색
@export var haze_color := Color(0.35, 0.4, 0.6):
	set(v):
		haze_color = v
		_apply()
## 공기 색을 섞는 비율 (0~1)
@export_range(0.0, 1.0, 0.01) var haze_amount := 0.35:
	set(v):
		haze_amount = v
		_apply()
## 흐림 거리 (그림 픽셀 단위, 0 = 안 흐림)
@export_range(0.0, 4.0, 0.1) var haze_blur := 1.5:
	set(v):
		haze_blur = v
		_apply()
## 비가 가장 셀 때 가장 먼 곳이 뒤 하늘 색에 묻히는 비율 (0 = 없음). 비 세기를 따라 줄고, 비가 없으면 0 과 같다.
## 재질(haze_material)의 depth_map(밝을수록 가까움)·far_color(하늘 그림 색)를 채워야 거리대로 묻힌다
@export_range(0.0, 1.0, 0.01) var rain_far_haze := 0.0:
	set(v):
		rain_far_haze = v
		_apply()
## 공기원근 셰이더 재질 (mood_haze.gdshader). 대상들이 이 하나를 같이 쓴다. 씬마다 따로(local to scene)
@export var haze_material: ShaderMaterial

@export_group("깊이 안개")
## 깊이 안개를 걸 노드 (바닥이 있는 배경 그림). 재질이 depth_fog.gdshader 인 것만. 거리 기준 줄(far_y·near_y)은 그 재질에서 정한다
@export var depth_targets: Array[NodePath] = []:
	set(v):
		depth_targets = v
		_apply()
## 바닥 가장 먼 곳에 공기 색(haze_color)을 섞는 비율 (0 = 없음). 유닛에는 안 걸린다. 시간대와 상관없이 같은 값
@export_range(0.0, 1.0, 0.01) var depth_fog := 0.0:
	set(v):
		depth_fog = v
		_apply()

@export_group("그림자")
## 바닥 그림자 색 (알파 = 진하기). 유닛·물체의 GroundShadow 가 매 프레임 읽는다 (설계 2026-11-28-ground-shadow-design.md)
@export var shadow_color := Color(0, 0, 0, 0.55)
## 그림자 길이 = 대상 키 × 이 값 (해·달이 있을 때)
@export_range(0.0, 3.0, 0.05) var shadow_length := 1.2
## 그림자 끝이 옅어지는 정도 (0 = 끝까지 같음, 1 = 끝에서 사라짐)
@export_range(0.0, 1.0, 0.01) var shadow_fade := 0.7
## 바닥 기울기: 그림자 방향의 화면 세로 성분에 곱한다 (1 = 그대로, 작을수록 옆으로 눕고 클수록 앞(화면 아래)으로 선다)
@export_range(0.1, 2.0, 0.01) var shadow_tilt := 0.5
## 해·달이 없을 때 그림자 길이 (발밑에 똑바로 앞으로 짧게)
@export_range(0.0, 1.0, 0.01) var shadow_no_sun_length := 0.2

@export_group("시간대")
## 이 배경이 쓰는 시간대 프리셋 (TimeOfDayPreset). 기본은 공유 프리셋 4개(moods/time_of_day/), 배경만 다르게 하려면
## 그 시간대 프리셋을 복제해 고친 것으로 바꿔 끼운다. 비면 시간대를 안 쓰고 위 인스펙터 값 그대로 (설계 2026-11-28-day-cycle-design.md)
@export var presets: Array[TimeOfDayPreset] = []:
	set(v):
		presets = v
		_apply_time()
## 지금 시각 (0~24시). 앞뒤 프리셋 값을 섞어 위 값들에 넣는다. 에디터에서 끌어 시간대를 미리 본다
@export_range(0.0, 24.0, 0.01) var time_of_day := 18.0:
	set(v):
		time_of_day = v
		_apply_time()
## 게임 중 시각이 흐르는지 (끄면 time_of_day 에 고정). 에디터에서는 켜 있어도 흐르지 않는다
@export var time_flows := true
## 하루 한 바퀴(24시간)에 걸리는 실제 시간 (초). 0 이하면 흐르지 않음
@export_range(1.0, 3600.0, 1.0) var day_length_sec := 240.0
## 해·달이 뜨고 지는 높이 (px, 기준 해상도 1920×1080, 위가 0). 반원 궤도의 양 끝이 이 높이의 화면 밖이다.
## 해·달은 배경 그림 뒤라 이 높이를 산·건물 선 아래로 두면 그 뒤로 지는 것처럼 보인다
@export_range(0.0, 1080.0, 1.0) var sky_horizon_y := 700.0:
	set(v):
		sky_horizon_y = v
		_apply_time()


## 배경 부품 그룹 (부품 씬이 들어 있음)
const LIGHT_GROUP := &"mood_light"
const SKY_BODY_GROUP := &"mood_sky_body"
const RAYS_GROUP := &"mood_rays"
const FOG_GROUP := &"mood_fog"
## 흐르는 구름 겹 (cloud_drift.gdshader 재질). 공기 색을 받는다
const CLOUD_GROUP := &"mood_cloud"
## BattleMood 자신의 그룹. 배경 씬 밖(전투 화면의 유닛·연출)의 그림자가 이 그룹으로 무드를 찾는다
const GROUP := &"battle_mood"
## 해가 뜨는·지는 시각. 해는 SUNRISE~SUNSET, 달은 SUNSET~다음 SUNRISE 동안 하늘을 지난다
const SUNRISE := 6.0
const SUNSET := 18.0
## 부모가 Control 이 아닐 때 쓰는 화면 크기 (배치 기준 해상도)
const BASE_SCREEN := Vector2(1920, 1080)
## 궤도 양 끝에서 해·달 세기가 0 → 1 로 오르는 구간 (궤도 비율). 0.1 = 앞뒤 10% (하루 240초면 약 12초)
const EDGE_FADE := 0.1
## 완전히 흐릴 때의 먼 배경 안개(공기원근)·바닥 안개·물품 밝기(이보다 어두우면 여기까지)·그림자 진하기(이보다 진하면 여기까지)
const GLOOM_HAZE := 0.55
const GLOOM_FOG := 0.3
const GLOOM_LIGHT := 0.9
const GLOOM_SHADOW := 0.2

var _sky_body: SkyBody      # 기억해 둔 보이는 해·달 (sky_body)
var _sky_dirty := true      # true 면 다음 sky_body() 에서 다시 찾는다
var _sky_factor := 1.0     # 지금 해·달 세기 (sky_factor)
var _flash := Color(0, 0, 0, 0)  # 잠깐 더하는 빛 (set_flash)
var _gloom := 0.0          # 흐린 정도 (set_gloom)
var _gloom_color := Color.WHITE  # 흐려질 때 섞이는 색
var _batch := false        # true 동안은 값 setter 가 _apply 를 부르지 않음 (시간대 값을 한꺼번에 넣을 때)


func _ready() -> void:
	_apply()
	_apply_time()


## 지금 시각의 프리셋 보간값을 무드 값에 한꺼번에 넣고 한 번만 반영한다. 프리셋이 없으면 아무것도 안 함
func _apply_time() -> void:
	if presets.is_empty():
		return
	var v := blend_presets(presets, time_of_day)
	if v.is_empty():
		return  # 빈 칸만 있는 목록 (인스펙터에서 칸만 늘린 상태)
	_batch = true
	for k in TimeOfDayPreset.BLEND_KEYS:
		set(k, v[k])
	_batch = false
	_place_sky_bodies(v[&"sun_color"])  # 해·달 세기(sky_factor)가 빛줄기에 쓰여서 먼저
	_apply()


## 시각 흐름: 게임 중에만 (에디터에서 흐르면 시각이 씬 파일에 계속 바뀌어 저장됨)
func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not time_flows or day_length_sec <= 0.0:
		return
	time_of_day = fposmod(time_of_day + delta * 24.0 / day_length_sec, 24.0)


## 해·달 위치. 하늘을 지나는 동안 반원(가로로 늘인 타원) 궤도를 왼쪽 → 오른쪽으로 돈다 (2026-12-01 사용자 결정, 예전 직선 대체).
## 양 끝 = 지평선 높이 horizon_y 의 화면 밖(x = -지름/2, 화면 너비 + 지름/2), 한가운데(해 12시·달 0시) = 화면 위 가장자리
## y = -지름/6 (원반 1/3 만 보임, 사용자 결정). 궤도 진행에 따라 각도가 고르게 돌아 끝에서는 천천히 오르내린다.
## 자기 시간이 아니면 null (안 보임)
static func body_position(hour: float, is_moon: bool, screen: Vector2, diameter: float, horizon_y: float) -> Variant:
	var t := body_progress(hour, is_moon)
	if t < 0.0:
		return null
	var r := diameter * 0.5
	var top := -diameter / 6.0
	var angle := PI * t  # 0 = 뜨는 쪽(왼쪽), PI = 지는 쪽(오른쪽)
	var rx := screen.x * 0.5 + r
	return Vector2(screen.x * 0.5 - cos(angle) * rx, horizon_y - sin(angle) * (horizon_y - top))


## 해·달이 궤도를 지나간 정도 (0~1, 왼쪽 → 오른쪽). 하늘에 없으면 -1.
## 양 끝(0·1)은 원반이 화면 밖에 완전히 나간 자리라 없는 것으로 친다 — 6·18시에 해와 달이 동시에 기준이 되어 그림자가 뒤집히지 않게
static func body_progress(hour: float, is_moon: bool) -> float:
	var start := SUNSET if is_moon else SUNRISE
	var span := fposmod(SUNRISE - SUNSET, 24.0) if is_moon else SUNSET - SUNRISE
	var t := fposmod(hour - start, 24.0) / span
	return t if t > 0.0 and t < 1.0 else -1.0


## 지금 해·달의 세기 (0~1). 궤도 끝 EDGE_FADE 구간에서 0 으로 줄어 그림자는 짧게·빛줄기는 약하게 넘어간다.
## 시간대를 안 쓰는 배경(프리셋 없음)은 늘 1
func sky_factor() -> float:
	return _sky_factor if not presets.is_empty() else 1.0


## 배경 안 해·달을 지금 시각 자리에 놓고, 자기 시간이 아니면 숨긴다. 해 원반 색 = 프리셋 보간값
func _place_sky_bodies(sun_color: Color) -> void:
	if not is_inside_tree() or get_parent() == null:
		return
	var screen := (get_parent() as Control).size if get_parent() is Control else BASE_SCREEN
	_sky_factor = 0.0
	for b in _parts(SKY_BODY_GROUP):
		var body := b as SkyBody
		var pos = body_position(time_of_day, body.is_moon, screen, body.body_size, sky_horizon_y)
		body.visible = pos != null
		if pos != null:
			body.position = pos
			var t := body_progress(time_of_day, body.is_moon)
			_sky_factor = maxf(_sky_factor, clampf(minf(t, 1.0 - t) / EDGE_FADE, 0.0, 1.0))
		if not body.is_moon:
			body.body_color = sun_color


## 프리셋들을 시각 hour 에서 섞은 값. 키 = TimeOfDayPreset.BLEND_KEYS + sun_color.
## 시각 순으로 앞(hour 이하 중 마지막)·뒤(hour 초과 중 첫째) 프리셋을 선형 보간하고, 24시를 넘어 이어진다 (밤 → 낮).
## 프리셋이 하나면 그 값, 없으면 빈 사전
static func blend_presets(list: Array[TimeOfDayPreset], hour: float) -> Dictionary:
	var ps := list.filter(func(p): return p != null)
	if ps.is_empty():
		return {}
	ps.sort_custom(func(a, b): return a.hour < b.hour)
	# 앞 = hour 이하 중 마지막 (없으면 맨 끝 = 전날), 뒤 = 그다음 (끝이면 맨 처음 = 다음날)
	var i := ps.size() - 1
	for j in ps.size():
		if ps[j].hour <= hour:
			i = j
	var a: TimeOfDayPreset = ps[i]
	var b: TimeOfDayPreset = ps[(i + 1) % ps.size()]
	var span := fposmod(b.hour - a.hour, 24.0)
	var t := fposmod(hour - a.hour, 24.0) / span if span > 0.0 else 0.0
	var out := {}
	for k in TimeOfDayPreset.BLEND_KEYS + [&"sun_color"]:
		var x = a.get(k)
		var y = b.get(k)
		out[k] = x.lerp(y, t) if x is Color else lerpf(x, y, t)
	return out


func _enter_tree() -> void:
	add_to_group(GROUP)
	# 나중에 배경에 놓은 부품(에디터에서 추가, 실행 중 추가)도 값을 받게 한다
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


func _on_node_added(n: Node) -> void:
	var scope := get_parent()
	if scope == null or not scope.is_ancestor_of(n):
		return
	for g in [LIGHT_GROUP, SKY_BODY_GROUP, RAYS_GROUP, FOG_GROUP, CLOUD_GROUP]:
		if n.is_in_group(g):
			if g == SKY_BODY_GROUP:
				_sky_dirty = true  # 새 해·달 → 보이는 해를 다시 찾게
			# 부품이 아직 준비 전이라 한 프레임 뒤에 넣는다
			_apply_parts.call_deferred()
			return


## 지금 값을 자식 노드·공기원근 대상에 넣는다. 준비 전(씬 로드 중 setter)에는 건너뛰고 _ready 에서 한 번에 넣는다
func _apply() -> void:
	if not is_node_ready() or _batch:
		return
	# 1. 어둠
	($Darkness as CanvasModulate).color = _overcast(darkness) + _flash
	# 2. 하늘: 그라데이션 첫 점 = 위, 마지막 점 = 아래
	var g := ($Sky.texture as GradientTexture2D).gradient
	g.set_color(0, _overcast(sky_top))
	g.set_color(g.get_point_count() - 1, _overcast(sky_bottom))
	# 3. 캐릭터 보조광
	var fill := $CharacterFill as PointLight2D
	fill.color = fill_color
	fill.energy = fill_energy
	fill.enabled = fill_energy > 0.0
	fill.position = SCREEN_CENTER + Vector2.from_angle(deg_to_rad(fill_angle)) * FILL_DISTANCE
	# 4. 화면 효과 (비네트·냉난 대비)
	var post := $PostLayer/Post.material as ShaderMaterial
	post.set_shader_parameter("vignette", vignette)
	post.set_shader_parameter("split", split_tone)
	post.set_shader_parameter("cool", cool)
	post.set_shader_parameter("warm", warm)
	# 5. 빛 번짐: 0 이면 꺼서 비용도 아낀다
	var env := ($Glow as WorldEnvironment).environment
	env.glow_enabled = bloom > 0.0
	env.glow_intensity = bloom
	env.glow_hdr_threshold = bloom_threshold
	# 6. 공기원근: 재질 값 넣고 대상에 건다
	if haze_material:
		haze_material.set_shader_parameter("haze", _overcast(haze_color))
		haze_material.set_shader_parameter("amount", lerpf(haze_amount, maxf(haze_amount, GLOOM_HAZE), _gloom))
		haze_material.set_shader_parameter("blur", haze_blur)
		haze_material.set_shader_parameter("far_mix", rain_far_haze * _gloom)
		for p in haze_targets:
			var t := get_node_or_null(p) as CanvasItem if not p.is_empty() else null
			if t and t.material != haze_material:
				t.material = haze_material
	# 7. 깊이 안개: 대상이 가진 재질에 공기 색과 진하기만 넣는다
	for p in depth_targets:
		var d := get_node_or_null(p) as CanvasItem if not p.is_empty() else null
		var m := d.material as ShaderMaterial if d else null
		if m and m.shader == DEPTH_FOG_SHADER:
			m.set_shader_parameter("haze", _overcast(haze_color))
			m.set_shader_parameter("amount", depth_fog)
	# 8. 배경 부품 (빛나는 물품·빛줄기·안개)
	_apply_parts()


## 날씨로 흐려진 정도(0~1)와 색을 넣는다 (Rain). 시간대 색은 그대로 두고 화면에 넣을 때만 덧씌우므로 시각이 흘러도 유지된다
func set_gloom(amount: float, color: Color) -> void:
	_gloom = clampf(amount, 0.0, 1.0)
	_gloom_color = color
	_apply()


## 번개처럼 잠깐 장면 전체에 더하는 빛 (Lightning). 검정·알파 0 = 없음. 시간대 색은 그대로 두고 위에 더한다
func set_flash(add: Color) -> void:
	_flash = add
	if is_node_ready():
		($Darkness as CanvasModulate).color = _overcast(darkness) + _flash


## 지금 그림자 색. 흐리면 옅어진다 (GroundShadow 가 씀)
func current_shadow_color() -> Color:
	return Color(shadow_color, lerpf(shadow_color.a, minf(shadow_color.a, GLOOM_SHADOW), _gloom))


## 색을 흐리게: 채도를 낮춰 흐린 색으로 물들이고 어둡게. 이미 어두운 밤 색은 덜 어둡게 한다
func _overcast(c: Color) -> Color:
	if _gloom <= 0.0:
		return c
	var l := c.get_luminance()
	var gray := Color(l * _gloom_color.r, l * _gloom_color.g, l * _gloom_color.b, c.a) * 1.1
	var k := lerpf(0.9, 0.66, clampf(l, 0.0, 1.0))
	var o := c.lerp(gray, 0.6)
	return c.lerp(Color(o.r * k, o.g * k, o.b * k, c.a), _gloom)


## 배경 씬(이 노드의 부모) 안 부품에 장면 값을 넣는다. 다른 씬의 같은 그룹 부품은 건드리지 않는다
func _apply_parts() -> void:
	if not is_inside_tree() or get_parent() == null:
		return
	# 빛나는 물품: 배율만 (색·밝기는 물품마다)
	for l in _parts(LIGHT_GROUP):
		l.mood_brightness_scale = lerpf(light_scale, maxf(light_scale, GLOOM_LIGHT), _gloom)
		l.mood_halo_scale = lerpf(halo_scale, maxf(halo_scale, GLOOM_LIGHT), _gloom)
	# 해·달: 흐리면 구름에 가려진다
	for b in _parts(SKY_BODY_GROUP):
		(b as CanvasItem).modulate.a = 1.0 - _gloom
	# 안개: 색·진하기 = modulate, 속도 = 인스턴스 셰이더 값 (재질은 부품 것 하나를 같이 써서 배경 씬에 사본이 안 생김)
	for f in _parts(FOG_GROUP):
		(f as CanvasItem).modulate = Color(fog_color.r, fog_color.g, fog_color.b, lerpf(fog_density, maxf(fog_density, GLOOM_FOG), _gloom))
		(f as CanvasItem).set_instance_shader_parameter("speed", fog_speed)
	# 구름: 먼 산과 같은 공기 색. 섞는 비율은 겹마다 재질에서 정한다
	for c in _parts(CLOUD_GROUP):
		var m := (c as CanvasItem).material as ShaderMaterial
		if m:
			m.set_shader_parameter(&"haze", _overcast(haze_color))
	_apply_rays()


## 빛줄기를 보이는 해·달 중 트리 순서 첫 번째에 맞춘다. 없으면 똑바로 아래로.
## 해·달이 옮겨지거나 숨겨지면(moved) 다시 부른다
func _apply_rays() -> void:
	if not is_inside_tree() or get_parent() == null:
		return
	var body := sky_body()
	for r in _parts(RAYS_GROUP):
		(r as CanvasItem).modulate = Color(rays_color.r, rays_color.g, rays_color.b, rays_strength * sky_factor())
		if body:
			r.source = body.global_position
			r.has_source = true
		else:
			r.has_source = false


## 배경 씬(부모) 안 보이는 해·달 중 트리 순서 첫 번째. 없으면 null. 빛줄기와 그림자 방향의 기준.
## 그림자가 매 프레임 부르므로 찾은 결과를 기억해 두고, 해·달이 바뀌었을 때(moved·새 부품)만 다시 찾는다
func sky_body() -> SkyBody:
	if not is_inside_tree() or get_parent() == null:
		return null
	# 기억해 둔 해가 지워졌거나 빠졌거나 숨겨졌으면 다시 찾는다 (빠지는 중에 찾아 둔 경우 등)
	if not _sky_dirty and _sky_body != null and (not is_instance_valid(_sky_body) 			or not _sky_body.is_inside_tree() or not _sky_body.is_visible_in_tree()):
		_sky_dirty = true
	if _sky_dirty:
		_sky_dirty = false
		_sky_body = null
		for b in _parts(SKY_BODY_GROUP):
			if not b.moved.is_connected(_on_sky_body_moved):
				b.moved.connect(_on_sky_body_moved)
			if _sky_body == null and (b as CanvasItem).is_visible_in_tree():
				_sky_body = b
	return _sky_body


## 해·달이 옮겨지거나 숨겨지거나 빠짐 → 한 프레임 뒤에 빛줄기를 다시 맞춘다.
## 빠지는 중(EXIT_TREE)에는 그 해가 아직 트리에 있어 바로 맞추면 다시 잡히기 때문
func _on_sky_body_moved() -> void:
	_sky_dirty = true
	_apply_rays.call_deferred()


## 부모 아래에서 그룹 g 에 든 노드들 (트리 순서). 실행 중 추가된 노드도 찾도록 owner 를 따지지 않는다
func _parts(g: StringName) -> Array[Node]:
	var out: Array[Node] = []
	for n in get_parent().find_children("*", "", true, false):
		if n.is_in_group(g):
			out.append(n)
	return out
