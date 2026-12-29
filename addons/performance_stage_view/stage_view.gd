@tool
class_name PerformanceStageView
extends Control
## 에디터 하단 "연출 화면" 창 (addons/performance_stage_view). 연출 씬을 열고 애니메이션 막대를 끌면,
## 그 프레임을 실제 전투 화면처럼(배경·격자판·행위자·적 하나·실제 칸 거리로 늘린 위치·카메라 구도) 보여 준다.
## (설계 docs/superpowers/specs/2026-11-19-performance-stage-view-design.md,
##  배경 고르기·칸 하나씩 docs/superpowers/specs/2026-11-21-stage-view-background-pick-design.md)
##
## 연출에 관계있는 것만 보인다: 아군은 행위자 하나, 적은 하나(목록에서 고름, 기본 = 시험 전투의 첫 적), 격자 칸도 그 둘이 선 칸 하나씩.
## 유닛은 그림만 보이고, 그림 묶음이 없는 유닛만 편 색 박스로 대신한다 (2026-11-21).
##
## 편집 중인 연출 씬을 복제해(mirror) SubViewport 의 무대에 올리고, sync() 마다 원본의 지금 상태(애니메이션이 넣은 값)를
## 복제본에 옮긴 뒤 실제 게임과 같은 식(PerformanceSpace·CameraMath)으로 배치한다.
## 피격 반응 (2026-11-21, 설계 docs/superpowers/specs/2026-11-21-hit-reaction-preview-design.md):
## - 막대 끌기·▶ 둘 다: 직전 hit 키에서 지난 시간으로 적의 번쩍임·넉백·흔들림·hit 애니메이션을 계산해 그린다 (같은 시각 = 같은 모양)
## - ▶ 재생 중 hit 키를 지나는 순간: 효과음, 화면 흔들림, 슬로우모션(연출 씬 AnimationPlayer 속도를 잠깐 바꿨다 되돌림)
## - 위 줄 "치명타" 체크: ▶ 재생 중 show_results 키를 지나는 순간 게임의 치명타 강조(화면 흔들림 × crit_shake_boost,
##   슬로우모션 시간 × crit_hitstop_boost)도 보여 준다 (2026-11-21)
## 숫자·UI·자동 피격 이펙트는 없다 (이펙트는 연출 씬 안에 직접 짠다. 숫자는 F6 연출 미리보기 씬에서 본다).

## 배경 목록에서 배경을 골랐다 (path = 배경 씬 경로). 플러그인이 받아 기억해 둔다
signal background_selected(path: String)

## 적 목록에서 적(대상) 유닛을 골랐다 (path = 유닛 .tres 경로). 플러그인이 받아 기억해 둔다
signal enemy_selected(path: String)

## 내 칸 / 적 칸 목록에서 칸을 골랐다 (cell = 그 편 격자 칸 좌표). 플러그인이 받아 기억해 둔다
signal actor_cell_selected(cell: Vector2i)
signal enemy_cell_selected(cell: Vector2i)

## 칸을 고르지 않음 (전투 데이터의 자리를 씀)
const NO_CELL := Vector2i(-1, -1)

## 배경 목록을 채울 폴더 (안의 .tscn 이 배경 씬)
const BACKGROUNDS_DIR := "res://Scenes/backgrounds/"
## 적 목록을 채울 폴더 (하위 폴더 포함, 안의 UnitData .tres 전부 — 그림 있는 아군 유닛도 대상으로 세워 볼 수 있게)
const UNITS_DIR := "res://entities/units/"
## 적/아군 가르기에 쓰는 전투 데이터 폴더 (여기 전투들의 enemies 에 나온 유닛 = 적)
const BATTLES_DIR := "res://battles/"

## 피격 반응 공통값을 읽어 올 전투 화면 씬
const BATTLE_SCREEN := "res://Scenes/ui/battle_screen/battle_screen.tscn"
## 전투 화면(BattleScreen)에서 읽는 피격 반응 값 이름
const REACTION_KEYS := [&"hit_shake", &"hit_unit_shake", &"shake_time", &"flash_color", &"flash_time",
	&"knockback", &"knockback_return", &"hitstop_time", &"hitstop_speed", &"hit_sound", &"pitch_jitter",
	&"crit_shake_boost", &"crit_hitstop_boost", &"hitstop_freeze", &"shake_cycles", &"shake_side", &"camera_push", &"camera_push_time", &"hit_effect",
	&"squash", &"squash_return"]
## 연출 씬 루트(CardPerformance)에 카드별 값이 있으면 공통값 대신 쓰는 값
## (수치는 0 미만 = 공통값, 소리는 비면 공통값, 색은 알파 0 = 공통값 — 2026-11-21 부터 피격 반응 값 전부 카드별 가능.
##  치명타 배율은 공통값만. 찌그러짐 배율(Vector2)은 x·y 둘 다 0 보다 크면 카드별 값)
const OVERRIDE_KEYS := [&"hit_shake", &"hit_unit_shake", &"shake_time", &"flash_color", &"flash_time",
	&"knockback", &"knockback_return", &"hitstop_time", &"hitstop_speed", &"hit_sound", &"pitch_jitter", &"hitstop_freeze", &"camera_push", &"hit_effect",
	&"squash", &"squash_return"]

## 원본 → 복제본으로 옮길 속성 (노드 종류 상관없이 있는 것만).
## 끝의 넷은 스머지(SmearDriver) 값 — 인스펙터에서 바꾸면 씬을 다시 열지 않아도 바로 보이게 (2026-11-25)
const COPY_PROPS := [&"position", &"rotation", &"scale", &"visible", &"modulate", &"self_modulate", &"z_index",
	&"sprite_frames", &"animation", &"frame", &"flip_h", &"flip_v", &"offset", &"texture", &"zoom",
	&"min_move", &"length_ratio", &"max_length", &"decay_time"]

@onready var _background_list: OptionButton = %BackgroundList
@onready var _enemy_list: OptionButton = %EnemyList
@onready var _actor_cell_list: OptionButton = %ActorCellList
@onready var _enemy_cell_list: OptionButton = %EnemyCellList
@onready var _hint: Label = %Hint
@onready var _world: Control = %World
@onready var _background: Control = %Background
@onready var _units: Control = %Units
## 게임 유닛 박스 씬 — 유닛 그림의 기본 배율을 여기서 읽는다
const TOKEN_SCENE := "res://Scenes/ui/battle_screen/unit_token.tscn"
@onready var _template: Node2D = %UnitTemplate  # 유닛 하나의 틀: 편 색 박스(Box) + 그림(Sprite), 유닛 박스와 같은 크기·배율

## 편 색 (unit_token.gd 의 기본값과 같게)
const ALLY_COLOR := Color("2f6f6a")
const ENEMY_COLOR := Color("7a2f3a")
@onready var _perf_layer: Node2D = %PerfLayer
@onready var _impact_back: ColorRect = %ImpactBack  # 임팩트 프레임 동안 배경을 덮는 판 (World 안, 배경 바로 위)
## 임팩트 프레임 실루엣 셰이더 (2026-12-07)
const IMPACT_SILHOUETTE := preload("res://Scripts/performances/impact_silhouette.gdshader")
var _impact_saved: Array = []  # 임팩트 프레임 동안 바꾼 material: [노드, 원래 material] — 구간을 벗어나면 되돌림

var _ally_sprites: Array[Node2D] = []  # 아군 그림(틀의 Sprite) (시험 전투 아군 순서)
var _ally_frames: Array[SpriteFrames] = []  # 아군 그림 묶음 (없으면 null)
var _ally_emission: Array[SpriteFrames] = []  # 아군 발광 그림 묶음 (없으면 null, 2026-12-21)
var _enemy_sprite: Node2D              # 적 하나(대상)의 그림
var _ally_cells: Array[GridCell] = []  # 아군마다 선 칸 (판이 없는 배경이면 null)
var _enemy_cell: GridCell              # 적 하나가 선 칸
var _battle: BattleData                # 무대 전투 (칸 크기·자리·유닛). 배경만 _background_path 로 바꿔 쓴다
var _background_path := ""             # 고른 배경 씬 경로 (빈 값 = 전투 데이터의 배경)
var _enemy_path := ""                  # 고른 적 유닛 경로 (빈 값 = 전투 데이터의 첫 적)
var _actor_cell_pick := NO_CELL        # 고른 행위자 칸 (NO_CELL = 행위자의 전투 데이터 칸). 행위자가 바뀌어도 유지
var _enemy_cell_pick := NO_CELL        # 고른 적 칸 (NO_CELL = 첫 적의 칸)
var _actor := 0                        # 행위자 아군 번호
var _source: Node                      # 편집 중인 연출 씬 루트
var _mirror: Node2D                    # 무대에 올린 복제본
var _hit_fx: AnimatedSprite2D             # 피격 이펙트 미리보기 그림 (hit_effect 씬 루트가 AnimatedSprite2D 일 때)
var _hit_fx_scene: PackedScene           # 미리보기 그림을 만든 이펙트 씬 (바뀌면 다시 만듦)
var _hit_fx_sig := ""                    # 그때 이펙트 씬 루트에 저장돼 있던 값 (고쳐 저장하면 달라져 다시 만듦)
var _shape := PackedStringArray()      # 원본 노드 경로 목록 (바뀌면 다시 복제)
var _defaults := {}                    # 피격 반응 공통값 (연출 씬이 바뀔 때 다시 읽음)
var _last_time := -1.0                 # 지난 sync 때 타임라인 시각 (▶ 중 hit 키를 지났는지 보려고)
var _slow_player: AnimationPlayer      # 슬로우모션을 건 연출 씬 AnimationPlayer (없으면 null)
var _slow_prev := 1.0                  # 걸기 전 배속
var _slow_until := 0                   # 슬로우모션이 끝나는 시각 (Time.get_ticks_msec)
var _freeze_until := 0                 # 완전 정지가 끝나는 시각 — 지나면 _slow_speed 배속으로 (2026-12-07)
var _slow_speed := 1.0                 # 정지 뒤 슬로우모션 배속
var _shake_until := 0                  # 화면 흔들림이 끝나는 시각 (msec)
var _shake_strength := 0.0             # 화면 흔들림 세기 (픽셀)
var _shake_ms := 1                     # 화면 흔들림 길이 (msec)
var _shake_dir := Vector2.ZERO         # 화면 흔들림 방향 (공격 방향, 길이 1 — 2026-12-07)
var _push_until := 0                   # 카메라 밀어 주기가 끝나는 시각 (msec)
var _push_ms := 1                      # 카메라 밀어 주기 길이 (msec)
var _push_dist := 0.0                  # 카메라 밀어 주기 거리 (px)
@onready var _hit_sound: AudioStreamPlayer = %HitSound
@onready var _crit_check: CheckBox = %CritCheck  # 켜면 결과 키 때 치명타 강조


func _ready() -> void:
	_background_list.item_selected.connect(_on_background_item)
	_enemy_list.item_selected.connect(_on_enemy_item)
	_actor_cell_list.item_selected.connect(_on_actor_cell_item)
	_enemy_cell_list.item_selected.connect(_on_enemy_cell_item)
	_fill_background_list()
	_fill_enemy_list()


## 배경 폴더 dir 바로 안의 배경 씬(.tscn) 경로들, 이름 순 (내보낸 게임의 .remap 은 뗌)
static func background_paths(dir: String = BACKGROUNDS_DIR) -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for f in DirAccess.get_files_at(dir):
		var file := f.trim_suffix(".remap")
		if file.get_extension() == "tscn":
			out.append(dir.path_join(file))
	out.sort()
	return out


## 배경을 바꿔 무대를 다시 깐다. 칸 크기·자리·유닛은 그대로 무대 전투 것.
## path 가 없는 파일이거나 빈 값이면 전투 데이터의 배경을 쓴다
func set_background(path: String) -> void:
	if not is_node_ready():
		await ready
	_background_path = path if not path.is_empty() and ResourceLoader.exists(path) else ""
	_select_background_item()
	if _battle:
		set_battle(_battle)


## 유닛 폴더 dir 아래(하위 폴더 포함)의 UnitData .tres 경로들, 경로 순 (그림 묶음 등 다른 리소스는 뺌)
static func enemy_paths(dir: String = UNITS_DIR) -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for p in ResDir.tres_paths(dir):
		if load(p) is UnitData:
			out.append(p)
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(enemy_paths(dir.path_join(sub)))
	out.sort()
	return out


## path 유닛이 dir 의 전투 데이터 중 하나라도 enemies 에 나오면 적 유닛 (유닛 데이터에 편 표시가 없어서 — 2026-11-21 내 판단)
static func is_enemy_unit(path: String, dir: String = BATTLES_DIR) -> bool:
	for p in ResDir.tres_paths(dir):
		var b := load(p) as BattleData
		if b and b.enemies.any(func(s: BattleSlot): return s and s.unit and s.unit.resource_path == path):
			return true
	return false


## 적(대상) 유닛을 바꿔 무대를 다시 깐다. 서는 칸은 무대 전투의 첫 적 칸 그대로.
## path 가 UnitData 가 아니거나 빈 값이면 전투 데이터의 첫 적을 쓴다
func set_enemy(path: String) -> void:
	if not is_node_ready():
		await ready
	_enemy_path = path if not path.is_empty() and ResourceLoader.exists(path) and load(path) is UnitData else ""
	_select_enemy_item()
	if _battle:
		set_battle(_battle)


## 행위자가 설 칸을 고른다 (격자 밖이면 무시). 무대를 다시 깐다
func set_actor_cell(cell: Vector2i) -> void:
	if not is_node_ready():
		await ready
	if _battle and not _in_grid(cell, _battle.ally_cols, _battle.rows):
		return
	_actor_cell_pick = cell
	if _battle:
		set_battle(_battle)


## 적이 설 칸을 고른다 (격자 밖이면 무시). 무대를 다시 깐다
func set_enemy_cell(cell: Vector2i) -> void:
	if not is_node_ready():
		await ready
	if _battle and not _in_grid(cell, _battle.enemy_cols, _battle.rows):
		return
	_enemy_cell_pick = cell
	if _battle:
		set_battle(_battle)


## 무대를 깐다: 배경 씬, 격자판 칸, 아군 전원과 첫 적 하나의 그림 (사용자 결정: 적은 하나만)
func set_battle(data: BattleData) -> void:
	# 창이 트리에 들어가기 전에 불리면 노드가 준비될 때까지 기다린다
	if not is_node_ready():
		await ready
	# 유닛을 다시 만들므로 임팩트 모양은 끈다 (다음 sync 가 새 그림에 다시 씌움)
	_draw_impact(false)
	# 1. 지난 무대 지우기 (트리에서 바로 빼서 프레임 끝까지 겹쳐 보이지 않게)
	for c in _background.get_children():
		_background.remove_child(c)
		c.queue_free()
	for c in _units.get_children():
		if c != _template:
			_units.remove_child(c)
			c.queue_free()
	_ally_sprites.clear()
	_ally_frames.clear()
	_ally_emission.clear()
	_ally_cells.clear()
	_enemy_sprite = null
	_enemy_cell = null
	_battle = data
	_select_background_item()
	_select_enemy_item()
	if data == null:
		return
	# 2. 배경 씬과 격자판 (판이 없는 배경이면 그림을 판 대신 대략 자리에). 고른 배경이 있으면 그것
	var boards := {}
	var bg_scene: PackedScene = load(_background_path) if not _background_path.is_empty() else data.background
	if bg_scene:
		var bg := bg_scene.instantiate()
		_background.add_child(bg)
		for b in _find_boards(bg):
			boards[b.side] = b
	# 3. 유닛 그림: 칸 중심 = 실제 유닛 박스 그림 자리. 선 칸도 기억 (보일 칸 고르기용)
	#    행위자는 고른 칸이 있으면 거기에 (전투 데이터는 건드리지 않게 복제)
	_actor = clampi(_actor, 0, maxi(data.allies.size() - 1, 0))
	for i in data.allies.size():
		var s: BattleSlot = data.allies[i]
		if i == _actor and _in_grid(_actor_cell_pick, data.ally_cols, data.rows):
			s = s.duplicate()
			s.cell = _actor_cell_pick
		_ally_sprites.append(_add_unit(s, BattleTypes.Side.ALLY, data, boards))
		_ally_frames.append(s.unit.battle_frames if s.unit else null)
		_ally_emission.append(s.unit.battle_emission_frames if s.unit else null)
		_ally_cells.append(_cell_of(BattleTypes.Side.ALLY, s.cell, data, boards))
	if not data.enemies.is_empty():
		# 고른 적이 있으면 첫 적 칸에 그 유닛을 세운다 (전투 데이터는 건드리지 않게 복제)
		var slot: BattleSlot = data.enemies[0]
		if not _enemy_path.is_empty():
			slot = slot.duplicate()
			slot.unit = load(_enemy_path)
		if _in_grid(_enemy_cell_pick, data.enemy_cols, data.rows):
			slot = slot.duplicate()
			slot.cell = _enemy_cell_pick
		_enemy_sprite = _add_unit(slot, BattleTypes.Side.ENEMY, data, boards)
		# 아군 캐릭터를 적 자리에 세우면 아군 쪽(왼쪽)을 보도록 좌우 반전 (아군 그림은 오른쪽을 봄)
		_enemy_sprite.flip_h = not _enemy_path.is_empty() and not is_enemy_unit(_enemy_path)
		_enemy_cell = _cell_of(BattleTypes.Side.ENEMY, slot.cell, data, boards)
	_fill_cell_lists(data)
	_update_visible()


## 편집 중인 연출 씬 루트를 받는다. 연출 씬이 아니면 비우고 안내를 띄운다
func set_source(perf: Node) -> void:
	if not is_node_ready():
		await ready
	release_slowmo()
	_draw_impact(false)  # 다른 씬으로 바뀌면 임팩트 모양도 끈다
	_source = perf if _is_performance(perf) else null
	_defaults = {}
	_last_time = -1.0
	_rebuild_mirror()


## 행위자 아군 번호를 정한다 (플러그인이 연출 카드의 주인으로 자동 지정 — 고르는 목록은 없음, 2026-11-21)
func set_actor(index: int) -> void:
	var changed := index != _actor
	_actor = index
	# 고른 칸은 행위자에게 붙으므로 행위자가 바뀌면 다시 깐다
	if changed and _actor_cell_pick != NO_CELL and _battle and is_node_ready():
		set_battle(_battle)
		return
	_update_visible()
	_select_cell_items()


## 지금 상태를 옮겨 그린다 (에디터 프레임마다 플러그인이 부른다)
func sync() -> void:
	# 완전 정지 시간이 지났으면 슬로우모션 배속으로 (2026-12-07)
	if _slow_player and Time.get_ticks_msec() >= _freeze_until and is_instance_valid(_slow_player) and _slow_player.speed_scale == 0.0 and _slow_speed > 0.0:
		_slow_player.speed_scale = _slow_speed
	# 슬로우모션 시간이 지났으면 먼저 풀어 둔다
	if _slow_player and Time.get_ticks_msec() >= _slow_until:
		release_slowmo()
	if _source == null or not is_instance_valid(_source):
		_draw_impact(false)  # 원본이 set_source 없이 지워졌을 때도 임팩트 모양을 끈다
		_set_world(Transform2D.IDENTITY)
		return
	if _paths(_source) != _shape:
		_rebuild_mirror()
	# 1. 원본의 지금 상태 → 복제본
	for path in _shape:
		var from := _source.get_node_or_null(path)
		var to := _mirror.get_node_or_null(path)
		if from and to:
			for p in COPY_PROPS:
				if p in from and p in to:
					# 동작 이름은 복제본에 들어 있는 그림 묶음에 그 이름이 있을 때만 옮긴다 (없는 이름·빈 묶음이면 엔진 에러).
					# 행위자에게 유닛 그림 묶음을 씌울 때는 아래에서 있는 이름만 다시 맞춘다
					if p == &"animation" and to is AnimatedSprite2D 							and (to.sprite_frames == null or not to.sprite_frames.has_animation(from.get(p))):
						continue
					to.set(p, from.get(p))
	# 행위자의 그림 묶음으로 (실제 게임은 play(행위자 battle_frames)). 묶음이 없는 아군이면 씬의 것 그대로.
	# 원본에서 동작 이름·프레임 번호를 옮겨 받은 뒤 묶음만 바꾼다
	var frames: SpriteFrames = _ally_frames[_actor] if _actor < _ally_frames.size() else null
	var m_actor := _mirror.get_node_or_null(^"Actor")
	if frames and m_actor is AnimatedSprite2D:
		var anim_name: StringName = m_actor.animation
		var fr: int = m_actor.frame
		m_actor.sprite_frames = frames
		# 기준점은 발밑 (원본 씬의 offset 대신 게임과 같은 SpritePivot 규약)
		m_actor.offset = SpritePivot.foot_offset(frames, m_actor.offset)
		if frames.has_animation(anim_name):
			m_actor.animation = anim_name
			m_actor.frame = fr
	# 행위자의 발광 그림 (실제 게임은 play(battle_frames, battle_emission_frames)). 원본에서 옮겨 받은 값을 덮어쓴다
	var m_emission := _mirror.get_node_or_null(^"Actor/Emission") as EmissionOverlay
	if m_emission:
		m_emission.set_frames(_ally_emission[_actor] if _actor < _ally_emission.size() else null)
	# 1-1. 행위자 동작 장: 에디터에선 원본 Actor 가 재생되지 않아 frame 이 0 에 머문다.
	#      게임처럼 Actor:animation 키에서 지난 시간으로 장을 정한다 (2026-12-07)
	if m_actor is AnimatedSprite2D:
		_apply_actor_frame(m_actor, _perform(_source), _source_time())
	# 1-2. 연기(SmokePuff): 에디터에선 Call Method 키가 불리지 않으므로 puff 키에서 지난 시간으로 보이기·장을 정한다 (2026-12-09)
	_apply_puffs(_perform(_source), _source_time())
	# 2. 행위자 그림 자리에 Home, 같은 크기로 (실제 게임 PerformanceQueue 와 같은 식)
	_update_visible()
	var sprite := _ally_sprites[_actor] if _actor < _ally_sprites.size() else null
	var actor := _mirror.get_node_or_null(^"Actor") as Node2D
	var home := _local_pos(_mirror, ^"Home", Vector2.ZERO)
	var target := _local_pos(_mirror, ^"Target", home)
	_mirror.visible = true
	if sprite:
		var sx := _in_world(sprite)
		var s := PerformanceSpace.root_scale(sx.get_scale(), actor.scale if actor else Vector2.ONE)
		_mirror.scale = s
		_mirror.position = PerformanceSpace.root_position(sx.origin, home, s)
	# 3. Target → 적 그림 자리로 늘리기 (복제본의 직계 Node2D, Home·Target 제외)
	var real_target := target
	if _enemy_sprite:
		# 유닛(틀) 자리 기준 — 그림 자신은 피격 흔들림으로 움직이므로
		real_target = _mirror.transform.affine_inverse() * _in_world(_enemy_sprite.get_parent() as Node2D).origin
	for c in _mirror.get_children():
		if c is Node2D and c.name != &"Home" and c.name != &"Target":
			c.position = PerformanceSpace.map_point(c.position, home, target, home, real_target)
	# 4. Target 미리보기 그림은 에디터용
	var t_node := _mirror.get_node_or_null(^"Target")
	if t_node:
		for c in t_node.get_children():
			if c is CanvasItem:
				c.visible = false
	# 5. 피격 반응: 지금 시각의 적 모양, ▶ 중이면 hit 키를 지나는 순간의 실시간 반응
	var now_t := _source_time()
	if now_t >= 0.0:
		_draw_hit_reaction(now_t, sprite)
		_play_hit_events(now_t)
	# 5-0. 피격 이펙트: hit 키부터 재생 길이 동안 적 자리에 (2026-12-09)
	_draw_hit_effect(now_t)
	# 5-1. 임팩트 프레임: 막대가 impact 키 구간 안이면 검은 판 + 행위자·적 실루엣 (2026-12-07)
	_draw_impact(now_t >= 0.0 and impact_at(_perform(_source), now_t))
	# 6. 카메라: perform 0초 자세 대비 지금 자세 (둘 다 같은 식으로 늘린 위치)
	var cam := _mirror.get_node_or_null(^"Camera") as Node2D
	var src_cam := _source.get_node_or_null(^"Camera") as Node2D
	var anim := _perform(_source)
	if cam == null or src_cam == null:
		_set_world(Transform2D.IDENTITY)
		return
	var v0 := camera_values_at(anim, src_cam, 0.0) if anim else {"position": src_cam.position, "rotation": src_cam.rotation, "zoom": _zoom_of(src_cam)}
	var p0 := PerformanceSpace.map_point(v0.position, home, target, home, real_target)
	var cam0 := CameraMath.camera_xform(p0, v0.rotation, v0.zoom)
	var now := CameraMath.camera_xform(cam.position, cam.rotation, _zoom_of(cam))
	_set_world(CameraMath.world_xform(_mirror.transform, cam0, now))


## 이 연출을 쓰는 카드를 덱에 가진 아군 번호 → 없으면 이 연출이 분류별 기본 연출인 아군 번호 (2026-12-07) → 없으면 0
static func default_actor(data: BattleData, perf_path: String, cards_dir: String) -> int:
	var ids := {}
	for c in _cards_in(cards_dir):
		if c.performance and c.performance.resource_path == perf_path:
			ids[c.id] = true
	for i in data.allies.size():
		var u: UnitData = data.allies[i].unit
		if u and u.deck.any(func(d: CardData): return d and ids.has(d.id)):
			return i
	for i in data.allies.size():
		var u: UnitData = data.allies[i].unit
		if u == null:
			continue
		for ps in [u.attack_performance, u.skill_performance, u.special_performance]:
			if ps and ps.resource_path == perf_path:
				return i
	return 0


## frames 의 동작 anim 을 처음부터 elapsed 초 재생했을 때의 장 번호 (AnimatedSprite2D 와 같은 계산:
## 장 길이 = duration ÷ 동작 속도). 반복이면 처음으로 돌아가고, 아니면 마지막 장에서 멈춘다. 장이 없으면 0
static func frame_after(frames: SpriteFrames, anim: StringName, elapsed: float) -> int:
	var count := frames.get_frame_count(anim)
	var fps := frames.get_animation_speed(anim)
	if count == 0 or fps <= 0.0:
		return 0
	var total := 0.0
	for f in count:
		total += frames.get_frame_duration(anim, f) / fps
	if total <= 0.0:
		return 0
	var t := maxf(elapsed, 0.0)
	if frames.get_animation_loop(anim):
		t = fmod(t, total)
	var acc := 0.0
	for f in count:
		acc += frames.get_frame_duration(anim, f) / fps
		if t < acc:
			return f
	return count - 1


## 피격 이펙트 미리보기 (게임 BattleScreen._on_hit 의 hit_effect 를 시간의 함수로): 직전 hit 키부터 이펙트 재생 길이 안이면
## 적 유닛 가운데에 지난 시간의 장으로 보이고, 아니면 숨긴다. 이펙트 씬 루트가 AnimatedSprite2D 일 때만 (그 밖의 씬은 미리보기 없음)
func _draw_hit_effect(t: float) -> void:
	var scene: PackedScene = _reaction(&"hit_effect")
	# 이펙트 씬이 바뀌었거나 그 씬을 고쳐 저장했으면(저장된 값이 달라짐) 미리보기 그림을 다시 만든다
	# (스크립트는 빼고 그림만 — 게임용 스크립트가 스스로 지우지 않게)
	var sig := _scene_signature(scene)
	if scene != _hit_fx_scene or sig != _hit_fx_sig:
		_hit_fx_sig = sig
		if _hit_fx:
			_hit_fx.queue_free()
			_hit_fx = null
		_hit_fx_scene = scene
		if scene:
			var inst := scene.instantiate()
			if inst is AnimatedSprite2D:
				inst.set_script(null)
				_hit_fx = inst
				_world.add_child(_hit_fx)
			else:
				inst.free()
	if _hit_fx == null:
		return
	var frames := _hit_fx.sprite_frames
	var times := method_times(_perform(_source), &"hit")
	var kt := -1.0
	for h in times:
		if t >= 0.0 and h <= t:
			kt = h
	var shown := kt >= 0.0 and _enemy_sprite != null and frames != null and frames.has_animation(_hit_fx.animation) 			and t - kt < _anim_length(frames, _hit_fx.animation)
	_hit_fx.visible = shown
	if shown:
		_hit_fx.frame = frame_after(frames, _hit_fx.animation, t - kt)
		_hit_fx.position = _enemy_center()


## 씬 루트에 저장된 값들을 한 줄 글로 (씬을 고쳐 저장했는지 알아보는 데 씀). 씬이 없으면 빈 글
static func _scene_signature(scene: PackedScene) -> String:
	if scene == null:
		return ""
	var st := scene.get_state()
	if st.get_node_count() == 0:
		return ""
	var parts := PackedStringArray()
	for i in st.get_node_property_count(0):
		parts.append("%s=%s" % [st.get_node_property_name(0, i), st.get_node_property_value(0, i)])
	return ";".join(parts)


## 적 그림의 원래 배율 (피격 찌그러짐이 없을 때) = 유닛 박스 그림 배율 × 적 유닛 battle_scale (_add_unit 과 같은 식).
## 메타 등에 기억하지 않고 매번 계산한다 — 독이 열린 채 스크립트가 바뀌어도 어긋나지 않게
func _enemy_rest_scale() -> Vector2:
	var unit: UnitData = null
	if not _enemy_path.is_empty():
		unit = load(_enemy_path) as UnitData
	elif _battle and not _battle.enemies.is_empty():
		unit = _battle.enemies[0].unit
	if unit == null:
		return _enemy_sprite.scale if _enemy_sprite else Vector2.ONE
	return token_sprite_scale() * (unit.battle_scale if unit.battle_scale > 0.0 else 1.0)


## 적 그림의 가운데 (World 좌표, 피격 이펙트 자리 — 게임 UnitToken.sprite_center 와 같은 식)
func _enemy_center() -> Vector2:
	# 피격 반응(넉백 offset·흔들림 position·찌그러짐 scale)을 뺀 원래 자리로 — 안 그러면 이펙트가 넉백 거리만큼 뒤에서 터짐
	var sp := _enemy_sprite as AnimatedSprite2D
	var base := SpritePivot.foot_offset(sp.sprite_frames, (_template.get_node(^"Sprite") as AnimatedSprite2D).offset)
	var rest := Transform2D(sp.rotation, _enemy_rest_scale(), sp.skew, Vector2.ZERO)
	return _in_world(sp.get_parent() as Node2D) * (rest * base)


## 피격 이펙트 미리보기 그림 (없으면 null) — 테스트용
func hit_fx() -> Node2D:
	return _hit_fx


## 복제본의 연기(SmokePuff)마다: 그 노드의 puff 키 중 t 직전 키부터 재생 길이 안이면 지난 시간의 장으로 보이고, 아니면 숨긴다.
## 게임에서는 키 순간 그 자리에 복제본을 띄우지만, 독에서는 막대를 앞뒤로 끌어도 같은 모양이 되게 시간으로 정한다
func _apply_puffs(anim: Animation, t: float) -> void:
	for n in _mirror.find_children("*", "AnimatedSprite2D", true, false):
		if not n is SmokePuff:
			continue
		var puff := n as SmokePuff
		var kt := _last_puff_key(anim, String(_mirror.get_path_to(puff)), t)
		var frames := puff.sprite_frames
		var shown := kt >= 0.0 and frames != null and frames.has_animation(puff.animation) 				and t - kt < _anim_length(frames, puff.animation)
		puff.visible = shown
		if shown:
			puff.frame = frame_after(frames, puff.animation, t - kt)
	# 눈빛(EyeGlare, 2026-12-11): 복제본엔 AnimationPlayer 가 없으므로 원본 노드의 glare 애니메이션으로 지난 시간 모양
	for n in _mirror.find_children("*", "Node2D", true, false):
		if not n is EyeGlare:
			continue
		var path := String(_mirror.get_path_to(n))
		var src := _source.get_node_or_null(path) as EyeGlare
		var kt := _last_puff_key(anim, path, t)
		(n as EyeGlare).preview_at(t - kt if kt >= 0.0 else -1.0, src.glare_animation() if src else null)


## anim 에서 path 노드를 가리키는 puff 키 중 t 이하인 가장 늦은 시각. 없거나 t 를 모르면 -1
static func _last_puff_key(anim: Animation, path: String, t: float) -> float:
	var best := -1.0
	if anim == null or t < 0.0:
		return best
	for i in anim.get_track_count():
		if anim.track_get_type(i) != Animation.TYPE_METHOD or String(anim.track_get_path(i)) != path:
			continue
		for k in anim.track_get_key_count(i):
			var kt := anim.track_get_key_time(i, k)
			if anim.method_track_get_name(i, k) == SmokePuff.METHOD and kt <= t and kt > best:
				best = kt
	return best


## 그림 묶음 frames 의 동작 anim 한 번 재생 길이 (초)
static func _anim_length(frames: SpriteFrames, anim: StringName) -> float:
	var fps := frames.get_animation_speed(anim)
	if fps <= 0.0:
		return 0.0
	var total := 0.0
	for f in frames.get_frame_count(anim):
		total += frames.get_frame_duration(anim, f) / fps
	return total


## 복제본 행위자의 동작·장을 타임라인 시각 t 에 맞춘다: 직전 Actor:animation 키의 동작을 그 키부터 재생한 장.
## Actor:frame 트랙이 있으면(장을 직접 키로 찍은 연출) 원본에서 옮긴 값 그대로 둔다. 시각을 모르거나 직전 키가 없어도 그대로
func _apply_actor_frame(actor: AnimatedSprite2D, anim: Animation, t: float) -> void:
	if anim == null or t < 0.0 or actor.sprite_frames == null:
		return
	if anim.find_track(^"Actor:frame", Animation.TYPE_VALUE) != -1:
		return
	var track := anim.find_track(^"Actor:animation", Animation.TYPE_VALUE)
	if track == -1:
		return
	var key := -1
	for k in anim.track_get_key_count(track):
		if anim.track_get_key_time(track, k) <= t + 0.0001:
			key = k
	if key == -1:
		return
	var name: StringName = anim.track_get_key_value(track, key)
	if not actor.sprite_frames.has_animation(name):
		return
	actor.animation = name
	actor.frame = frame_after(actor.sprite_frames, name, t - anim.track_get_key_time(track, key))


## 애니메이션 anim 의 time 초에서 Camera 의 위치·회전·줌. 트랙이 없는 값은 cam 노드의 지금 값
## (트랙 경로: Camera:position / :position:x / :position:y / :zoom / :zoom:x / :zoom:y / :rotation, 값·Bezier 트랙)
static func camera_values_at(anim: Animation, cam: Node2D, time: float) -> Dictionary:
	var pos := cam.position
	var rot := cam.rotation
	var zoom := _zoom_of(cam)
	for t in anim.get_track_count():
		var path := String(anim.track_get_path(t))
		if not path.begins_with("Camera:"):
			continue
		var v: Variant
		match anim.track_get_type(t):
			Animation.TYPE_BEZIER:
				v = anim.bezier_track_interpolate(t, time)
			Animation.TYPE_VALUE:
				v = anim.value_track_interpolate(t, time)
			_:
				continue
		match path.trim_prefix("Camera:"):
			"position": pos = v
			"position:x": pos.x = v
			"position:y": pos.y = v
			"zoom": zoom = v
			"zoom:x": zoom.x = v
			"zoom:y": zoom.y = v
			"rotation": rot = v
	return {"position": pos, "rotation": rot, "zoom": zoom}


## 슬로우모션을 걸어 둔 연출 씬 AnimationPlayer 의 배속을 원래대로 되돌린다.
## 느려진 값이 씬에 저장되지 않게 플러그인이 저장 직전·창이 숨을 때도 부른다
func release_slowmo() -> void:
	if _slow_player and is_instance_valid(_slow_player):
		_slow_player.speed_scale = _slow_prev
	_slow_player = null


## 화면 흔들림이 진행 중인지 (테스트용)
func is_screen_shaking() -> bool:
	return Time.get_ticks_msec() < _shake_until


## 애니메이션 anim 의 hit Call Method 키 시각들, 빠른 순
static func hit_times(anim: Animation) -> PackedFloat32Array:
	return method_times(anim, &"hit")


## 애니메이션 anim 에서 method 를 부르는 Call Method 키 시각들, 빠른 순
static func method_times(anim: Animation, method: StringName) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if anim == null:
		return out
	for t in anim.get_track_count():
		if anim.track_get_type(t) != Animation.TYPE_METHOD:
			continue
		for k in anim.track_get_key_count(t):
			if anim.method_track_get_name(t, k) == method:
				out.append(anim.track_get_key_time(t, k))
	out.sort()
	return out


# --- 읽기용 (테스트·플러그인) ---

## 아군 i 번 그림
func ally_sprite(i: int) -> Node2D:
	return _ally_sprites[i]


## 적 하나(대상)의 그림
func enemy_sprite() -> Node2D:
	return _enemy_sprite


## 무대에 올린 연출 복제본 (연출 씬이 아니면 null)
func mirror() -> Node2D:
	return _mirror


## 카메라가 움직이는 월드 묶음
func world() -> Control:
	return _world


# --- 내부 ---

## 편집 중인 연출 씬의 perform 타임라인 지금 시각 (perform 을 고른 적이 없으면 -1)
func _source_time() -> float:
	var ap := _source.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if ap == null or ap.assigned_animation != &"perform":
		return -1.0
	return ap.current_animation_position


## 피격 반응 값: 연출 씬 루트의 카드별 값이 있으면 그것, 아니면 전투 화면 공통값
func _reaction(key: StringName) -> Variant:
	# 카드가 피격 이펙트를 끈 연출 (CardPerformance.no_hit_effect, 2026-12-27)
	if key == &"hit_effect" and _source and _source.get(&"no_hit_effect") == true:
		return null
	# 처음이거나, 코드가 바뀌어 새 이름이 생겼으면(독이 열린 채 스크립트 갱신) 다시 읽는다
	if _defaults.is_empty() or not _defaults.has(key):
		var bs: Node = load(BATTLE_SCREEN).instantiate()
		for k in REACTION_KEYS:
			_defaults[k] = bs.get(k)
		bs.free()
	var d: Variant = _defaults.get(key)
	if _source and key in OVERRIDE_KEYS:
		var o: Variant = _source.get(key)
		if o is AudioStream or o is PackedScene or (o is float and o >= 0.0) or (o is Color and o.a > 0.0) \
				or (o is Vector2 and o.x > 0.0 and o.y > 0.0):
			return o
	return d


## 지금 시각 t 의 적 그림 모양 (게임 BattleScreen._on_hit 의 번쩍임·넉백·흔들림 + UnitToken.play_hit 을 시간의 함수로).
## hit 키가 여러 개면 직전 것 하나만 본다. actor_sprite = 행위자 그림 (넉백 방향 = 행위자 반대쪽)
func _draw_hit_reaction(t: float, actor_sprite: Node2D) -> void:
	var sp := _enemy_sprite as AnimatedSprite2D
	if sp == null:
		return
	var base_offset := SpritePivot.foot_offset(sp.sprite_frames, (_template.get_node(^"Sprite") as AnimatedSprite2D).offset)
	# 1. 반응 없는 모양으로 (원래 배율은 유닛 데이터에서 매번 계산 — 지금 scale 을 기준으로 삼으면 찌그러짐이 프레임마다 쌓인다)
	var base_scale := _enemy_rest_scale()
	sp.modulate = Color.WHITE
	sp.offset = base_offset
	sp.position = Vector2.ZERO
	sp.scale = base_scale
	var frames := sp.sprite_frames
	if frames and frames.has_animation(&"idle") and sp.animation != &"idle":
		sp.animation = &"idle"
	# 2. 직전 hit 키
	var hits := hit_times(_perform(_source))
	var idx := -1
	for i in hits.size():
		if hits[i] <= t:
			idx = i
	if idx < 0:
		return
	var dt := t - hits[idx]
	# 3. 번쩍임: flash_color → 흰색 (flash_time 초)
	var flash_time: float = _reaction(&"flash_time")
	if dt < flash_time:
		sp.modulate = (_reaction(&"flash_color") as Color).lerp(Color.WHITE, dt / flash_time)
	# 4. 넉백: 행위자 반대쪽으로 밀렸다가 knockback_return 초 동안 EASE_OUT QUAD 로 제자리 (게임과 같은 곡선)
	var push: float = _reaction(&"knockback")
	var back: float = _reaction(&"knockback_return")
	if push > 0.0 and back > 0.0 and dt < back and actor_sprite:
		var dir := signf(_in_world(sp.get_parent() as Node2D).origin.x - _in_world(actor_sprite.get_parent() as Node2D).origin.x)
		var sx := absf(_in_world(sp).get_scale().x)
		var left := pow(1.0 - dt / back, 2.0)
		sp.offset = base_offset + Vector2(dir * push * left / (sx if sx != 0.0 else 1.0), 0)
	# 4-1. 찌그러짐: 발밑 기준으로 눌렸다가 탄성 있게 원래 크기 (게임 BattleScreen._squash 와 같은 squash_at 곡선)
	if actor_sprite:
		sp.scale = base_scale * BattleScreen.squash_at(_reaction(&"squash"), dt, _reaction(&"squash_return"))
	# 5. 흔들림: 세기 × 남은 비율 안에서 무작위 (같은 시각이면 같은 모양이 되게 hit 번호·프레임으로 씨앗)
	var shake: float = _reaction(&"hit_unit_shake")
	var shake_time: float = _reaction(&"shake_time")
	if shake > 0.0 and dt < shake_time:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector2i(idx, int(dt * 60.0)))
		var amount := shake * (1.0 - dt / shake_time)
		sp.position = Vector2(rng.randf_range(-amount, amount), rng.randf_range(-amount, amount))
	# 6. hit 애니메이션: 있으면 지난 시간에 맞는 프레임, 다 끝났으면 idle
	if frames and frames.has_animation(&"hit"):
		var fps := frames.get_animation_speed(&"hit")
		var acc := 0.0
		for f in frames.get_frame_count(&"hit"):
			acc += frames.get_frame_duration(&"hit", f) / (fps if fps > 0.0 else 1.0)
			if dt < acc:
				sp.animation = &"hit"
				sp.frame = f
				break


## ▶ 재생 중 막대가 hit 키 / (치명타 체크 시) show_results 키를 지나는 순간의 실시간 반응 (막대 끌기·뒤로 감기에는 안 함)
func _play_hit_events(t: float) -> void:
	var ap := _source.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	var playing := ap != null and ap.is_playing() and _last_time >= 0.0 and t >= _last_time
	var from := _last_time
	_last_time = t
	if not playing:
		return
	var anim := _perform(_source)
	if _crossed(method_times(anim, &"hit"), from, t):
		_on_play_hit(ap)
	if _crit_check.button_pressed and _crossed(method_times(anim, &"show_results"), from, t):
		_on_play_crit(ap)
	# 피 튀기기(BloodBurst, 2026-12-27): 무작위 파티클이라 시간으로 그릴 수 없어, 키를 지나는 순간 한 번 뿜는다
	for n in _mirror.find_children("*", "Node2D", true, false):
		if n is BloodBurst and _last_puff_key(anim, String(_mirror.get_path_to(n)), t) > from:
			(n as BloodBurst).puff()


## times 중 하나가 (from, to] 사이에 있는지
static func _crossed(times: PackedFloat32Array, from: float, to: float) -> bool:
	for h in times:
		if from < h and h <= to:
			return true
	return false


## 치명타 강조 (게임 BattleScreen._emphasize 의 치명타 쪽): 화면 흔들림 × crit_shake_boost, 슬로우모션 시간 × crit_hitstop_boost
func _on_play_crit(ap: AnimationPlayer) -> void:
	var shake: float = _reaction(&"hit_shake")
	var boost: float = _reaction(&"crit_shake_boost")
	_start_screen_shake(shake * boost, _reaction(&"shake_time"))
	var stop: float = _reaction(&"hitstop_time")
	var stop_boost: float = _reaction(&"crit_hitstop_boost")
	_start_slowmo(ap, stop * stop_boost, _reaction(&"hitstop_speed"), (_reaction(&"hitstop_freeze") as float) * stop_boost)


## 애니메이션 anim 의 t 초가 impact 키 구간(키 시각 ~ 키 시각 + 첫 인자 초) 안인지
static func impact_at(anim: Animation, t: float) -> bool:
	if anim == null:
		return false
	for i in anim.get_track_count():
		if anim.track_get_type(i) != Animation.TYPE_METHOD:
			continue
		for k in anim.track_get_key_count(i):
			if anim.method_track_get_name(i, k) != &"impact":
				continue
			var args := anim.method_track_get_params(i, k)
			var dur: float = float(args[0]) if args.size() > 0 else 0.0
			var kt := anim.track_get_key_time(i, k)
			if kt <= t and t < kt + dur:
				return true
	return false


## 임팩트 프레임 모양을 켜거나(on) 끈다. 켤 때 복제 행위자·적 그림의 material 을 기억했다가 끌 때 되돌린다
## (게임 BattleScreen._on_impact 와 같은 모양. 실루엣 색은 전투 화면 공통값 impact_color)
func _draw_impact(on: bool) -> void:
	if on == _impact_back.visible:
		return
	if on:
		var mat := ShaderMaterial.new()
		mat.shader = IMPACT_SILHOUETTE
		var bs: Node = load(BATTLE_SCREEN).instantiate()
		mat.set_shader_parameter(&"color", bs.get(&"impact_color"))
		bs.free()
		for n in [_mirror.get_node_or_null(^"Actor") if _mirror else null, _enemy_sprite]:
			if n is CanvasItem:
				_impact_saved.append([n, n.material])
				n.material = mat
	else:
		for e in _impact_saved:
			if is_instance_valid(e[0]):
				e[0].material = e[1]
		_impact_saved.clear()
	_impact_back.visible = on


## 공격 방향 (무대 기준, 길이 1): 복제 행위자 그림 → 적 그림. 둘 중 하나가 없으면 Vector2.ZERO
func attack_direction() -> Vector2:
	var actor := _mirror.get_node_or_null(^"Actor") as Node2D if _mirror else null
	if actor == null or _enemy_sprite == null or not is_instance_valid(_enemy_sprite):
		return Vector2.ZERO
	var d := _enemy_sprite.global_position - actor.global_position
	return d.normalized() if d.length() > 0.001 else Vector2.ZERO


## 화면(무대 World) 흔들림 시작: strength 픽셀, time 초
func _start_screen_shake(strength: float, time: float) -> void:
	_shake_strength = strength
	_shake_ms = maxi(int(time * 1000.0), 1)
	_shake_until = Time.get_ticks_msec() + _shake_ms
	_shake_dir = attack_direction()


## 슬로우모션 시작: 연출 씬 AnimationPlayer 를 freeze 초 동안 0 배속으로 멈췄다가(2026-12-07) time 초 동안 speed 배속으로.
## 겹치면 처음 배속을 기억해 두고 끝 시각만 바꾼다. 정지 → 슬로우모션 전환과 끝은 sync 가 시각을 보고 한다
func _start_slowmo(ap: AnimationPlayer, time: float, speed: float, freeze := 0.0) -> void:
	freeze = maxf(freeze, 0.0)
	if ap == null:
		return
	var slow := time > 0.0 and speed < 1.0
	if not slow and freeze <= 0.0:
		return
	if _slow_player == null:
		_slow_player = ap
		_slow_prev = ap.speed_scale
	var now := Time.get_ticks_msec()
	_slow_speed = maxf(speed, 0.0) if slow else _slow_prev
	_freeze_until = now + int(freeze * 1000.0)
	_slow_until = _freeze_until + (int(time * 1000.0) if slow else 0)
	ap.speed_scale = 0.0 if freeze > 0.0 else _slow_speed


## hit 키를 지남: 효과음, 화면 흔들림, 슬로우모션
func _on_play_hit(ap: AnimationPlayer) -> void:
	# 1. 효과음 (음높이는 매번 조금씩 다르게 — 게임과 같게)
	var snd: AudioStream = _reaction(&"hit_sound")
	if snd:
		var jitter: float = _reaction(&"pitch_jitter")
		_hit_sound.stream = snd
		_hit_sound.pitch_scale = 1.0 + randf_range(-jitter, jitter)
		_hit_sound.play()
	# 2. 화면 흔들림 (무대 World 를 흔든다)
	_start_screen_shake(_reaction(&"hit_shake"), _reaction(&"shake_time"))
	# 2-1. 카메라 밀어 주기 (공격 방향으로 쏠렸다 돌아옴, 2026-12-07)
	_push_dist = _reaction(&"camera_push")
	_push_ms = maxi(int(float(_reaction(&"camera_push_time")) * 1000.0), 1)
	_push_until = Time.get_ticks_msec() + _push_ms
	# 3. 히트스톱: 연출 씬 AnimationPlayer 를 hitstop_freeze 초 정지 → hitstop_speed 배속으로 hitstop_time 초 동안
	_start_slowmo(ap, _reaction(&"hitstop_time"), _reaction(&"hitstop_speed"), _reaction(&"hitstop_freeze"))
	# 4. 그림(AnimatedSprite2D)이 아닌 피격 이펙트(파티클 불똥 등): 적 자리에 한 번 띄운다 — 무작위라 막대 끌기에는 없음 (2026-12-09)
	_spawn_hit_effect()


## 피격 이펙트 씬을 적 유닛 가운데에 한 번 띄운다 (게임 BattleScreen._on_hit 과 같게, 방향을 받으면 공격 방향).
## 그림 이펙트는 _draw_hit_effect 가 시간으로 그리므로 여기선 건너뛴다. 이펙트는 스스로 지워진다
func _spawn_hit_effect() -> void:
	var scene: PackedScene = _reaction(&"hit_effect")
	if scene == null or _enemy_sprite == null or not is_instance_valid(_enemy_sprite):
		return
	var e := scene.instantiate()
	if e is AnimatedSprite2D or not e is Node2D:
		e.free()
		return
	if e.has_method(&"set_direction"):
		e.call(&"set_direction", attack_direction())
	_world.add_child(e)
	(e as Node2D).position = _enemy_center()


## 틀을 복제해 칸 중심에 놓고 그림(Sprite)을 돌려준다. 박스는 편 색, 그림 묶음이 있으면 idle
func _add_unit(slot: BattleSlot, side: int, data: BattleData, boards: Dictionary) -> AnimatedSprite2D:
	var u := _template.duplicate() as Node2D
	u.visible = true
	_units.add_child(u)
	u.position = _cell_center(side, slot.cell, data, boards)
	(u.get_node(^"Box") as ColorRect).color = ALLY_COLOR if side == BattleTypes.Side.ALLY else ENEMY_COLOR
	var s := u.get_node(^"Sprite") as AnimatedSprite2D
	if slot.unit and slot.unit.battle_frames:
		s.sprite_frames = slot.unit.battle_frames
		s.animation = &"idle"
		# 기준점은 발밑 (게임 UnitToken 과 같은 SpritePivot 규약)
		s.offset = SpritePivot.foot_offset(s.sprite_frames, s.offset)
	# 크기·필터도 게임 UnitToken 과 같게: 유닛 박스 그림 배율 × battle_scale, 픽셀 그림이면 Nearest
	# (틀의 배율을 따로 두면 유닛 박스 쪽이 바뀔 때 어긋나므로 유닛 박스 씬에서 읽는다)
	if slot.unit:
		var k := slot.unit.battle_scale if slot.unit.battle_scale > 0.0 else 1.0
		s.scale = token_sprite_scale() * k
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if slot.unit.battle_pixel_art 				else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	# 발광 그림 (게임 UnitToken 과 같게: 본체 그림이 있을 때만)
	var em := s.get_node_or_null(^"Emission") as EmissionOverlay
	if em:
		em.set_frames(slot.unit.battle_emission_frames if slot.unit and slot.unit.battle_frames else null)
	return s


## 게임 유닛 박스(unit_token.tscn)의 Sprite 기본 배율 (battle_scale 1 일 때). 씬을 띄우지 않고 저장된 값만 읽는다
static func token_sprite_scale() -> Vector2:
	var st := (load(TOKEN_SCENE) as PackedScene).get_state()
	for i in st.get_node_count():
		if st.get_node_name(i) == &"Sprite":
			for j in st.get_node_property_count(i):
				if st.get_node_property_name(i, j) == &"scale":
					return st.get_node_property_value(i, j)
	return Vector2.ONE


## 칸 중심 (World 좌표). 격자판이 없으면 대략 자리 (아군 왼쪽, 적 오른쪽)
func _cell_center(side: int, cell: Vector2i, data: BattleData, boards: Dictionary) -> Vector2:
	var board: BattleBoard = boards.get(side)
	var cols := data.ally_cols if side == BattleTypes.Side.ALLY else data.enemy_cols
	if board and board.supports(cols, data.rows):
		var used: Dictionary = board.use_cells(cols, data.rows)
		var c: GridCell = used.get(cell)
		if c:
			return _world.get_global_transform().affine_inverse() * (c.get_global_transform() * c.center())
	var x := 960.0 + (-1.0 if side == BattleTypes.Side.ALLY else 1.0) * (100.0 + 130.0 * (cell.x if side == BattleTypes.Side.ENEMY else (cols - 1 - cell.x)))
	return Vector2(x, 400.0 + 130.0 * cell.y)


## side 편 cell 칸의 격자판 칸 (판이 없거나 크기가 안 맞으면 null). _cell_center 와 같은 판 고르기
func _cell_of(side: int, cell: Vector2i, data: BattleData, boards: Dictionary) -> GridCell:
	var board: BattleBoard = boards.get(side)
	var cols := data.ally_cols if side == BattleTypes.Side.ALLY else data.enemy_cols
	if board and board.supports(cols, data.rows):
		return board.use_cells(cols, data.rows).get(cell)
	return null


## 연출에 관계있는 것만 보이게: 아군은 행위자 하나(연출 씬이 있으면 그 그림도 Actor 가 대신하므로 숨김),
## 격자 칸은 행위자 칸과 적 칸 하나씩
func _update_visible() -> void:
	for i in _ally_sprites.size():
		var unit := _ally_sprites[i].get_parent() as CanvasItem
		unit.visible = i == _actor
		# 연출 중 행위자는 Actor 가 대신 그리므로 그림도 박스도 숨긴다
		var replaced := i == _actor and _mirror != null
		_ally_sprites[i].visible = not replaced
		_show_box(_ally_sprites[i], not replaced)
	if _enemy_sprite:
		_show_box(_enemy_sprite, true)
	# 칸: 판의 켜진 칸을 모두 끄고 둘만 켠다
	for c in _background.find_children("*", "GridCell", true, false):
		c.visible = false
	var actor_cell: GridCell = _ally_cells[_actor] if _actor < _ally_cells.size() else null
	for c in [actor_cell, _enemy_cell]:
		if c:
			c.visible = true


## 유닛 sprite 의 편 색 박스: 보일 유닛(shown)이고 그림 묶음이 없을 때만 그림 대신 보인다
func _show_box(sprite: AnimatedSprite2D, shown: bool) -> void:
	(sprite.get_parent().get_node(^"Box") as CanvasItem).visible = shown and sprite.sprite_frames == null


## cell 이 cols×rows 격자 안인지
static func _in_grid(cell: Vector2i, cols: int, rows: int) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < cols and cell.y < rows


## 내 칸·적 칸 목록을 이 전투의 격자 크기로 채운다 (글자 "열,행", 메타데이터 = 칸 좌표)
func _fill_cell_lists(data: BattleData) -> void:
	for pair in [[_actor_cell_list, data.ally_cols], [_enemy_cell_list, data.enemy_cols]]:
		var list: OptionButton = pair[0]
		list.clear()
		for y in data.rows:
			for x in pair[1]:
				list.add_item("%d,%d" % [x, y])
				list.set_item_metadata(list.item_count - 1, Vector2i(x, y))
	_select_cell_items()


## 목록에서 지금 행위자·적 칸 줄을 고른 상태로
func _select_cell_items() -> void:
	if not is_node_ready() or _battle == null:
		return
	var a := _actor_cell_pick
	if a == NO_CELL and _actor < _battle.allies.size():
		a = _battle.allies[_actor].cell
	var e := _enemy_cell_pick
	if e == NO_CELL and not _battle.enemies.is_empty():
		e = _battle.enemies[0].cell
	for pair in [[_actor_cell_list, a], [_enemy_cell_list, e]]:
		var list: OptionButton = pair[0]
		for i in list.item_count:
			if list.get_item_metadata(i) == pair[1]:
				list.select(i)
				break


func _on_actor_cell_item(index: int) -> void:
	var cell: Vector2i = _actor_cell_list.get_item_metadata(index)
	set_actor_cell(cell)
	actor_cell_selected.emit(cell)


func _on_enemy_cell_item(index: int) -> void:
	var cell: Vector2i = _enemy_cell_list.get_item_metadata(index)
	set_enemy_cell(cell)
	enemy_cell_selected.emit(cell)


## 배경 목록을 폴더에서 채운다
func _fill_background_list() -> void:
	_background_list.clear()
	for p in background_paths():
		_background_list.add_item(p.get_file().get_basename())
		_background_list.set_item_metadata(_background_list.item_count - 1, p)
	_select_background_item()


## 목록에서 지금 배경 줄을 고른 상태로 (고른 배경이 없으면 전투 데이터의 배경)
func _select_background_item() -> void:
	if not is_node_ready():
		return
	var path := _background_path
	if path.is_empty() and _battle and _battle.background:
		path = _battle.background.resource_path
	for i in _background_list.item_count:
		if _background_list.get_item_metadata(i) == path:
			_background_list.select(i)
			return


## 적 목록을 유닛 폴더에서 채운다 (이름 = 유닛 표시 이름, 메타데이터 = 경로)
func _fill_enemy_list() -> void:
	_enemy_list.clear()
	for p in enemy_paths():
		var u: UnitData = load(p)
		_enemy_list.add_item(u.loc_name() if not u.loc_name().is_empty() else p.get_file().get_basename())
		_enemy_list.set_item_metadata(_enemy_list.item_count - 1, p)
	_select_enemy_item()


## 목록에서 지금 적 줄을 고른 상태로 (고른 적이 없으면 전투 데이터의 첫 적)
func _select_enemy_item() -> void:
	if not is_node_ready():
		return
	var path := _enemy_path
	if path.is_empty() and _battle and not _battle.enemies.is_empty() and _battle.enemies[0].unit:
		path = _battle.enemies[0].unit.resource_path
	for i in _enemy_list.item_count:
		if _enemy_list.get_item_metadata(i) == path:
			_enemy_list.select(i)
			return


func _on_enemy_item(index: int) -> void:
	var path: String = _enemy_list.get_item_metadata(index)
	set_enemy(path)
	enemy_selected.emit(path)


func _on_background_item(index: int) -> void:
	var path: String = _background_list.get_item_metadata(index)
	set_background(path)
	background_selected.emit(path)


func _find_boards(node: Node) -> Array[BattleBoard]:
	var out: Array[BattleBoard] = []
	for c in node.get_children():
		if c is BattleBoard:
			out.append(c)
		out.append_array(_find_boards(c))
	return out


func _rebuild_mirror() -> void:
	# 임팩트 모양은 끄고 다시 만든다 (다음 sync 가 새 행위자·적에 다시 씌움)
	_draw_impact(false)
	if _mirror:
		_mirror.queue_free()
		_mirror = null
	_shape = PackedStringArray()
	_hint.visible = _source == null
	_update_visible()
	if _source == null:
		return
	# 씬 파일에서 다시 만들지 않고 지금 노드 그대로 복제 (편집 중 추가한 노드도 포함되게)
	_mirror = _source.duplicate(Node.DUPLICATE_SIGNALS | Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Node2D
	# 복제본은 그림만: 스크립트·애니메이션 플레이어는 뺀다 (원본의 값을 옮겨 받기만 함)
	_mirror.set_script(null)
	# 복제본의 Camera2D 가 켜져 있으면 무대 화면을 가로채 구도가 두 번 들어가므로 끈다
	for c in _mirror.find_children("*", "Camera2D", true, false):
		c.enabled = false
	for ap in _mirror.find_children("*", "AnimationPlayer", true, false):
		ap.get_parent().remove_child(ap)
		ap.free()
	_perf_layer.add_child(_mirror)
	_shape = _paths(_source)
	_update_visible()


## root 아래 노드들의 경로 목록 (AnimationPlayer 제외)
func _paths(root: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for n in root.find_children("*", "", true, false):
		if not n is AnimationPlayer:
			out.append(String(root.get_path_to(n)))
	return out


func _is_performance(n: Node) -> bool:
	if n == null or not n is Node2D:
		return false
	var s: Script = n.get_script()
	return s != null and s.get_global_name() == &"CardPerformance"


## n 의 World 좌표 기준 변환 (카메라로 움직인 World 자신의 변환은 빠짐)
func _in_world(n: Node2D) -> Transform2D:
	return _world.get_global_transform().affine_inverse() * n.get_global_transform()


func _set_world(x: Transform2D) -> void:
	_world.pivot_offset = Vector2.ZERO
	_world.position = x.origin
	# 화면 흔들림: 남은 비율만큼 무작위로 (카메라 구도 위에 더함)
	var left := _shake_until - Time.get_ticks_msec()
	if left > 0 and _shake_strength > 0.0:
		# 공격 방향으로 밀렸다 되튐 (게임 BattleScreen.directional_offset 과 같은 모양, 2026-12-07)
		var t := 1.0 - float(left) / float(_shake_ms)
		if _shake_dir != Vector2.ZERO:
			_world.position += BattleScreen.directional_offset(_shake_dir, _shake_strength, t, randf_range(-1.0, 1.0), _reaction(&"shake_cycles"), _reaction(&"shake_side"))
		else:
			var a := _shake_strength * (1.0 - t)
			_world.position += Vector2(randf_range(-a, a), randf_range(-a, a))
	# 카메라 밀어 주기 (게임 BattleScreen.push_offset 과 같은 모양)
	var p_left := _push_until - Time.get_ticks_msec()
	if p_left > 0 and _push_dist > 0.0 and _shake_dir != Vector2.ZERO:
		_world.position += BattleScreen.push_offset(_shake_dir, _push_dist, 1.0 - float(p_left) / float(_push_ms))
	_world.rotation = x.get_rotation()
	_world.scale = x.get_scale()


static func _local_pos(root: Node, path: NodePath, fallback: Vector2) -> Vector2:
	var n := root.get_node_or_null(path) as Node2D
	return n.position if n else fallback


static func _zoom_of(cam: Node2D) -> Vector2:
	return cam.zoom if cam is Camera2D else Vector2.ONE


static func _perform(root: Node) -> Animation:
	var ap := root.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if ap and ap.has_animation(&"perform"):
		return ap.get_animation(&"perform")
	return null


## dir 아래(하위 폴더 포함) 카드들 (.remap 처리)
static func _cards_in(dir: String) -> Array[CardData]:
	var out: Array[CardData] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for sub in d.get_directories():
		out.append_array(_cards_in(dir.path_join(sub)))
	for f in d.get_files():
		var path := dir.path_join(f.trim_suffix(".remap"))
		if path.ends_with(".tres"):
			var c := load(path) as CardData
			if c:
				out.append(c)
	return out
