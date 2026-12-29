class_name UnitToken
extends Control
## 격자 위에 서 있는 유닛 하나 (전투 그림 + 상태 이펙트). 전투 화면이 유닛 수만큼 unit_token.tscn 을 복제한다.
## 이름·HP·방어도는 화면 옆 상태 패널에만 보인다 — 그림 밑 글자는 뺐다 (2026-11-27 사용자 결정, 어두운 무드에서 같이 어두워져서).
## 클릭하면 그 유닛을 알린다 (카드 대상 고르기). 죽으면 흐리게 표시한다.

## 박스가 눌렸을 때
signal pressed(unit: BattleUnit)
## 머리 위 행동 예고 아이콘에 마우스가 올라왔을 때 (전투 화면이 카드 정보·대상 강조를 띄운다)
signal intent_hovered(unit: BattleUnit, intent: EnemyIntent)
## 행동 예고 아이콘에서 마우스가 떠났을 때
signal intent_unhovered()

## 행동 예고 아이콘 한 칸의 틀 (예고 개수만큼 복제)
const INTENT_ICON := preload("res://Scenes/ui/battle_screen/intent_icon.tscn")

## 편별 박스 색 (아군 / 적)
@export var ally_color := Color("2f6f6a")
@export var enemy_color := Color("7a2f3a")
## 대상으로 강조할 때 더하는 밝기
@export var highlight_boost := 0.35
## 행동 예고 아이콘 줄과 그림 꼭대기 사이 간격 (px, 화면 기준)
@export var intent_gap := 6.0
## 상태 이펙트 그림의 배율. UnitData.battle_scale 과 같은 단위 (10 = 128px 픽셀 그림을 화면 2배로).
## 이펙트는 유닛 그림의 자식이라 흔들림·숨김을 같이 따라가고, 크기만 이 값으로 맞춘다.
@export var effect_scale := 10.0

## 이 박스가 보여 주는 유닛
var unit: BattleUnit
## 조준 중에 어두워진 비율 (0 = 그대로). 행동 예고 아이콘은 그대로 둔다.
## 피격 번쩍임(그림의 modulate)·쓰러짐(박스의 modulate.a)과 섞이지 않게 self_modulate 의 색에만 넣는다
var dim := 0.0:
	set(v):
		if dim == v:
			return
		dim = v
		if is_node_ready():
			_apply_dim()
## 본능을 고르는 동안 사라진 비율 (0 = 그대로, 1 = 안 보임). 고르는 사람만 남기려고 전투 화면이 움직인다
var fade := 0.0:
	set(v):
		if fade != v:
			fade = v
			modulate.a = _shown_alpha * (1.0 - fade)
## 예고의 숫자를 알려 주는 함수: 예고(EnemyIntent) → 지금 대상에게 줄 결과값. 전투 화면이 넣는다. 비우면 숫자 없이 그림만
var amount_of := Callable()
## 이 전투에서만 쓰는 그림 묶음. 비어 있으면 유닛 데이터의 그림을 쓴다.
var stage_frames: SpriteFrames
## 이 전투의 그림 한 칸 너비(화면 px). 0이면 유닛의 battle_scale을 따른다.
var stage_frame_size := 0.0

@onready var _body: ColorRect = %Body     # 배경 (편 색)
@onready var _sprite: AnimatedSprite2D = %Sprite  # 전투 그림 (유닛의 battle_frames)
@onready var _effect_behind: AnimatedSprite2D = $Sprite/EffectBehind  # 상태 이펙트 (그림 뒤)
@onready var _effect_front: AnimatedSprite2D = $Sprite/EffectFront    # 상태 이펙트 (그림 앞)
@onready var _emission: EmissionOverlay = $Sprite/Emission  # 발광 겹침 그림 (유닛의 battle_emission_frames, 조명 무시)
@onready var _outline: TargetOutline = $Sprite/Outline  # 조준 아웃라인 (그림 뒤)
@onready var _intent_row: HBoxContainer = %IntentRow  # 머리 위 행동 예고 아이콘 줄 (적만)
@onready var _base_scale := _sprite.scale    # 씬에 정한 기본 그림 크기 (battle_scale 1 일 때)
var _highlight := false
var _shown_alpha := 1.0  # 살아 있으면 1, 쓰러졌으면 흐리게
var _pending_impact := Callable()
var _used_frames: SpriteFrames  # _used 를 잰 그림 묶음
var _used := Rect2()            # 그 그림에서 투명하지 않은 부분 (그림 px)
## 예고 아이콘을 고치는 중인지. 호버 중인 아이콘을 지우면 Godot 이 그 자리에서 mouse_exited 를 보내고,
## 전투 화면이 다시 그리며 이 함수로 돌아온다 — 그때는 건너뛴다 (지우는 중 remove_child 가 실패해 무한 반복했음, 2026-12-08)
var _refreshing_intents := false


func _ready() -> void:
	# 한 동작이 끝나면 서 있는 동작(idle)으로 돌아간다 (idle 은 반복이라 끝나지 않는다)
	_sprite.animation_finished.connect(_play_idle)
	_sprite.animation_changed.connect(_finish_impact)
	_sprite.frame_changed.connect(_check_impact)
	_setup_sprite()
	refresh()  # 트리에 들어가기 전에 set_unit 을 불렀으면 여기서 그린다


## 보여 줄 유닛을 정하고 바로 그린다 (트리에 들어가기 전이면 _ready 에서 그린다).
func set_unit(u: BattleUnit) -> void:
	unit = u
	_setup_sprite()
	refresh()


## 유닛의 지금 값으로 다시 그린다.
func refresh() -> void:
	if unit == null or not is_node_ready():
		return
	var base := ally_color if unit.side == BattleTypes.Side.ALLY else enemy_color
	_body.color = base.lightened(highlight_boost) if _highlight else base
	_show_alive(unit.alive)
	_refresh_effects()
	_refresh_intents()


## 연출 중 결과를 보여 줄 때: 실제 유닛 값 대신 그 단계가 끝났을 때의 값으로 흐림(쓰러짐)만 다시 그린다. HP·방어도는 상태 패널이 보여 준다.
## s = PerformanceStep.state 의 한 유닛 값 {"hp": int, "block": int, "alive": bool}
func show_state(s: Dictionary) -> void:
	if unit == null or not is_node_ready():
		return
	_show_alive(s.alive)


# 쓰러진 유닛은 흐리게
func _show_alive(alive: bool) -> void:
	_shown_alpha = 1.0 if alive else 0.35
	modulate.a = _shown_alpha * (1.0 - fade)


## 전투 그림 노드 (연출이 숨기고, 피격 반응이 흔든다)
func sprite() -> AnimatedSprite2D:
	return _sprite


## 캐릭터 그림의 가운데 (전역 좌표, 피격 이펙트 자리 — 2026-12-09). 그림이 없거나 숨었으면 박스 가운데
func sprite_center() -> Vector2:
	if _sprite.visible and _sprite.sprite_frames:
		return center_of(_sprite)
	return get_global_rect().get_center()


## 가운데 기준(centered) 그림 s 의 그림 가운데 (전역 좌표) = 위치 + offset × 배율.
## 피격 반응으로 잠깐 옮겨진 자리는 빼고 원래 자리로 잰다 — 흔들림(Shaker 의 원래 위치), 넉백(BattleScreen._knockback 의 원래 offset),
## 찌그러짐(BattleScreen._squash 의 원래 배율)
static func center_of(s: Node2D) -> Vector2:
	var off: Vector2 = s.get(&"offset") if &"offset" in s else Vector2.ZERO
	off = s.get_meta(&"_kb_home", off)
	return _home_transform(s) * off


# 피격 반응(흔들림·찌그러짐)을 뺀 그림의 원래 전역 변환
static func _home_transform(s: Node2D) -> Transform2D:
	var local := Transform2D(s.rotation, s.get_meta(&"_sq_home", s.scale), s.skew, Shaker.origin(s))
	var parent := s.get_parent() as CanvasItem
	return parent.get_global_transform() * local if parent else local


## 캐릭터 그림에서 빈 곳을 뺀 전역 사각형 (에너지 쉴드 크기용, 2026-12-28). idle 첫 장 기준이라 동작이 바뀌어도 같다.
## 그림이 없으면 박스 전체
func body_rect() -> Rect2:
	var frames := _sprite.sprite_frames
	var anim := &"idle" if frames and frames.has_animation(&"idle") else _sprite.animation
	if frames == null or not frames.has_animation(anim) or frames.get_frame_count(anim) == 0:
		return get_global_rect()
	var tex := frames.get_frame_texture(anim, 0)
	if tex == null:
		return get_global_rect()
	# 그림을 읽는 일은 느리므로 그림 묶음이 바뀔 때만 다시 잰다
	if _used_frames != frames:
		_used_frames = frames
		_used = _used_rect(tex)
	var used := _used
	if _sprite.flip_h:
		used.position.x = tex.get_width() - used.end.x
	used.position += _sprite.get_meta(&"_kb_home", _sprite.offset) - tex.get_size() / 2.0
	return _home_transform(_sprite) * used


# 그림에서 투명하지 않은 부분. 읽을 수 없으면 그림 전체
static func _used_rect(tex: Texture2D) -> Rect2:
	var region := Rect2(Vector2.ZERO, tex.get_size())
	var source := tex
	if tex is AtlasTexture and tex.atlas:
		source = tex.atlas
		region = tex.region
	# 조명용 묶음(CanvasTexture)은 기본 그림을 본다
	if source is CanvasTexture:
		source = source.diffuse_texture
	var img := source.get_image() if source else null
	if img == null or img.is_empty():
		return Rect2(Vector2.ZERO, tex.get_size())
	if img.is_compressed():
		img.decompress()
	var used := img.get_region(Rect2i(region)).get_used_rect()
	return Rect2(used) if used.has_area() else Rect2(Vector2.ZERO, tex.get_size())


## 조준 아웃라인 색을 정한다 (투명 = 없음)
func set_outline(c: Color) -> void:
	if _outline.color != c:
		_outline.show_color(c)


## 지금 조준 아웃라인 색 (없으면 투명)
func outline_color() -> Color:
	return _outline.color


# dim 을 그림·발광·상태 이펙트·편 색 박스에 넣는다. 알파는 발광 세기(EmissionOverlay.strength)라 건드리지 않는다
func _apply_dim() -> void:
	var k := 1.0 - dim
	for n: CanvasItem in [_body, _sprite, _emission, _effect_behind, _effect_front]:
		n.self_modulate = Color(k, k, k, n.self_modulate.a)


## 대상 후보로 강조할지 (그림이 없는 유닛의 편 색 박스를 밝힌다)
func set_highlight(on: bool) -> void:
	_highlight = on
	refresh()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(unit)
		accept_event()

## 카드를 쓸 때 전투 화면이 부른다. 카드의 animation 을 한 번 재생하고, 끝나면 idle 로 돌아간다.
## 이름이 비었거나 유닛의 battle_frames 에 그 애니메이션이 없으면 아무것도 안 한다.
func play_card_animation(card: CardData) -> void:
	if unit == null or _sprite.sprite_frames == null:
		return
	var anim := card.animation
	# 강화본(+)은 칸이 비어 있으면 원래 카드의 이름을 쓴다.
	# 1. 기본 덱에서 먼저 찾고, 2. 없으면(상점에서 산 뒤 강화한 카드) 카드 데이터 전체에서 원래 카드를 찾는다
	if anim == &"":
		for base in unit.data.deck:
			if base and card in base.upgrades:
				anim = base.animation
	# 카드 폴더 전체를 읽는 건 무거우므로, 다른 카드 파일 안에 든 강화본일 때만 찾는다
	if anim == &"" and is_embedded_upgrade(card):
		var base := CardPool.find_base(card, CardPool.load_all())
		if base != card:
			anim = base.animation
	if anim == &"" or not _sprite.sprite_frames.has_animation(anim):
		return
	# 새 공격이 이전 공격을 끊어도 이미 판정한 피해 표시는 남긴다.
	_finish_impact()
	if _sprite.animation == anim and _sprite.sprite_frames.has_meta(&"contact_frame"):
		_sprite.set_frame_and_progress(0, 0.0)
	_sprite.play(anim)


## 공격 그림에 접촉 장이 지정된 경우만 그 장에서 피해 표시를 실행한다.
func on_attack_contact(impact: Callable) -> void:
	_finish_impact()
	_pending_impact = impact
	_check_impact()


func _check_impact() -> void:
	if not _pending_impact.is_valid():
		return
	if _sprite.animation == &"attack" and _sprite.is_playing():
		var contact: int = _sprite.sprite_frames.get_meta(&"contact_frame", 0)
		if _sprite.frame < contact:
			return
	_finish_impact()


func _finish_impact() -> void:
	if _pending_impact.is_valid():
		var impact := _pending_impact
		_pending_impact = Callable()
		impact.call()


## 맞는 동작: 연출의 hit 키 때 전투 화면이 부른다. 그림 묶음에 hit 애니메이션이 있으면 한 번 재생하고,
## 끝나면 idle 로 돌아간다 (반복 없이 만들어야 끝남). 없으면 아무것도 안 한다 (2026-11-21)
func play_hit() -> void:
	if _sprite.sprite_frames and _sprite.sprite_frames.has_animation(&"hit"):
		if _sprite.animation == &"hit" and _sprite.sprite_frames.has_meta(&"contact_frame"):
			_sprite.set_frame_and_progress(0, 0.0)
		_sprite.play(&"hit")


## card 가 다른 카드 .tres 안에 든 리소스(강화본)인지. 강화본은 따로 파일이 없어 경로가 "<파일>::<id>" 꼴이다.
static func is_embedded_upgrade(card: CardData) -> bool:
	return card != null and card.resource_path.contains("::")


## 유닛의 애니메이션 묶음을 Sprite 에 넣고(배율·필터 포함) idle 을 튼다. 묶음이 없는 유닛(적 등)은 그림을 숨긴다.
func _setup_sprite() -> void:
	if unit == null or not is_node_ready():
		return
	var frames := stage_frames if stage_frames else unit.data.battle_frames
	_sprite.visible = frames != null
	_sprite.sprite_frames = frames
	# 편 색 박스는 그림이 없는 유닛의 자리 표시 — 그림이 있으면 숨긴다 (대상 표시는 격자 칸이 한다)
	_body.visible = frames == null
	# 유닛 배율은 크기에만 곱한다. 기준점은 발밑 — Sprite 노드 위치(씬에서 정함)에 두 발 가운데가 선다
	var k := unit.data.battle_scale if unit.data.battle_scale > 0.0 else 1.0
	if stage_frame_size > 0.0 and frames and frames.has_animation(&"idle"):
		var width := frames.get_frame_texture(&"idle", 0).get_width()
		k = stage_frame_size / (width * _base_scale.x)
	_sprite.scale = _base_scale * k
	_sprite.offset = SpritePivot.foot_offset(frames, _sprite.offset)
	_sprite.texture_filter = TEXTURE_FILTER_NEAREST if stage_frames or unit.data.battle_pixel_art else TEXTURE_FILTER_PARENT_NODE
	# 발광 그림은 본체 그림이 있을 때만 (없는 유닛은 숨김). 동작·장은 EmissionOverlay 가 본체를 따라간다
	_emission.set_frames(unit.data.battle_emission_frames if frames else null)
	# 이펙트는 그림의 자식이라 그림 배율이 곱해진다 → 나눠서 effect_scale 크기로. 바닥 가운데는 발밑(그림 노드 원점)에 (_show_effect)
	var e := effect_scale / k
	for fx in [_effect_behind, _effect_front]:
		fx.scale = Vector2(e, e)
	_play_idle()


## 유닛이 가진 상태 중 이펙트가 있는 첫 상태의 이펙트를 그림 앞뒤에 반복 재생한다. 없으면 숨긴다.
## 상태가 사라지면(수치 0 등) 다음 refresh 때 같이 사라진다.
func _refresh_effects() -> void:
	var behind: SpriteFrames = null
	var front: SpriteFrames = null
	if unit.alive:
		for inst in unit.statuses:
			if inst.data.effect_behind or inst.data.effect_front:
				behind = inst.data.effect_behind
				front = inst.data.effect_front
				break
	_show_effect(_effect_behind, behind)
	_show_effect(_effect_front, front)


## 이펙트 노드 하나에 묶음을 넣고 튼다. 같은 묶음이면 처음부터 다시 틀지 않는다 (refresh 가 자주 불리므로).
func _show_effect(fx: AnimatedSprite2D, frames: SpriteFrames) -> void:
	fx.visible = frames != null
	if frames == fx.sprite_frames:
		return
	fx.sprite_frames = frames
	fx.offset = SpritePivot.foot_offset(frames)
	if frames and not frames.get_animation_names().is_empty():
		fx.play(frames.get_animation_names()[0])


## 머리 위 예고 아이콘을 unit.intents 에 맞춘다: 개수만큼(모자라면 틀을 복제, 남으면 지움), 순서대로 그 예고를 보여 준다.
## 아군·죽은 유닛은 예고가 없어 비어 있다. 줄은 그림 꼭대기 바로 위 가운데에 둔다.
func _refresh_intents() -> void:
	if _refreshing_intents:
		return
	_refreshing_intents = true
	var shown: Array = unit.intents.duplicate() if unit.alive else []
	while _intent_row.get_child_count() > shown.size():
		var extra := _intent_row.get_child(_intent_row.get_child_count() - 1)
		_intent_row.remove_child(extra)
		extra.queue_free()
	while _intent_row.get_child_count() < shown.size():
		var icon: IntentIcon = INTENT_ICON.instantiate()
		icon.hovered.connect(func(u, i): intent_hovered.emit(u, i))
		icon.unhovered.connect(func(): intent_unhovered.emit())
		_intent_row.add_child(icon)
	for i in shown.size():
		(_intent_row.get_child(i) as IntentIcon).set_intent(unit, shown[i], amount_of.call(shown[i]) if amount_of.is_valid() else 0)
	_place_intent_row()
	_refreshing_intents = false


## 예고 which 의 딱지만 테두리를 등불색으로 (null = 모두 원래대로)
func light_intent(which: EnemyIntent) -> void:
	for icon: IntentIcon in _intent_row.get_children():
		icon.set_lit(which != null and icon.intent == which)


## 예고 줄을 그림 꼭대기(그림이 없으면 박스 위) 위 가운데로 옮긴다.
func _place_intent_row() -> void:
	var top := 0.0
	var frames := _sprite.sprite_frames
	if _sprite.visible and frames and frames.has_animation(_sprite.animation) and frames.get_frame_count(_sprite.animation) > 0:
		var tex := frames.get_frame_texture(_sprite.animation, 0)
		# Sprite 는 가운데 기준(centered): 꼭대기 = 위치 + (offset.y − 높이/2) × 배율
		top = _sprite.position.y + (_sprite.offset.y - tex.get_height() / 2.0) * _sprite.scale.y
	var row_size := _intent_row.get_combined_minimum_size()
	_intent_row.size = row_size
	_intent_row.position = Vector2((size.x - row_size.x) / 2.0, top - intent_gap - row_size.y)


## 서 있는 동작(idle)을 튼다. 묶음에 idle 이 없으면 그대로 둔다.
func _play_idle() -> void:
	if _sprite.sprite_frames and _sprite.sprite_frames.has_animation(&"idle"):
		_sprite.play(&"idle")
