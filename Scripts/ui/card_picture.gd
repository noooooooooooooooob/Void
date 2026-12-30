@tool
class_name CardPicture
extends Control
## 카드의 그림 칸 (`Scenes/ui/card_view/card_picture.tscn`): 분류 색 바탕 위에 그 카드의 장면 하나.
## 장면은 이 순서로 고른다.
##   1. 카드 그림 (CardData.art) — 칸을 가득 채운다
##   2. 주인의 동작 한 장 (UnitData.card_poses → CardData.pose → 비어 있으면 공격 동작의 마지막 장 / 서 있는 모습)
##   3. 주인을 모르면 바탕색만
## 바탕의 두 색과 비스듬한 경계는 인스펙터에서 고친다. 이 씬을 고치면 모든 카드에 같이 바뀐다.

@export_group("분류 색")  # i18n-ignore 에디터 인스펙터 묶음 이름
## 공격 카드 바탕 / 그늘
@export var attack_color := Color("b8352c")
@export var attack_shade := Color("7e1f1d")
## 스킬 카드 바탕 / 그늘
@export var skill_color := Color("2f6ea3")
@export var skill_shade := Color("1c456c")
## 특수 카드 바탕 / 그늘
@export var special_color := Color("6e52ad")
@export var special_shade := Color("45317a")
## 적 전용 카드 바탕 / 그늘
@export var enemy_color := Color("4a1c1a")
@export var enemy_shade := Color("331211")
## 지금 못 쓰는 카드의 바탕
@export var dimmed_color := Color("33262a")

@export_group("늘 같은 모습")  # i18n-ignore 에디터 인스펙터 묶음 이름
## 정해 두면 어떤 카드든 주인의 이 모습만 보인다 (적의 카드). 비우면 카드마다 다르다
@export var fixed_pose: CardPose
## 정해 두면 어떤 카드든 이 분류의 색을 쓴다 (attack / skill / special / enemy). 비우면 카드의 분류
@export var fixed_category := ""

@export_group("그늘 모양")  # i18n-ignore 에디터 인스펙터 묶음 이름
## 그늘이 시작되는 자리 (칸 너비의 비율). 위쪽 / 아래쪽
@export_range(0.0, 1.0, 0.01) var shade_top := 0.55
@export_range(0.0, 1.0, 0.01) var shade_bottom := 0.3

## 지금 못 쓰는 카드처럼 어둡게
@export var dimmed := false:
	set(on):
		dimmed = on
		if is_node_ready():
			%Dim.visible = on
			queue_redraw()

var _category := "attack"
var _pose: CardPose
var _face_shift := 0  # 얼굴이 아래쪽에 있는 유닛의 그림을 올릴 도트 수 (늘 같은 모습일 때만)


func _ready() -> void:
	%Dim.visible = dimmed
	resized.connect(_place)


## 보여 줄 카드. unit = 카드 주인, frames = 이 전투에서만 쓰는 그림 (첫 원정처럼 배경이 다른 그림을 입힌 유닛)
func show_card(card: CardData, unit: UnitData = null, frames: SpriteFrames = null) -> void:
	_category = fixed_category if fixed_category != "" else card.category
	# 1. 카드에 넣은 그림
	var art := load_art(card.art) if fixed_pose == null else null
	%Art.texture = art
	%Art.visible = art != null
	if art:
		%Art.texture_filter = TEXTURE_FILTER_NEAREST if art.get_width() <= size.x else TEXTURE_FILTER_LINEAR
	# 2. 없으면 주인의 동작
	_pose = null
	%Pose.texture = null
	if art == null and unit:
		_pose = fixed_pose if fixed_pose else _pose_for(card, unit, frames)
		%Pose.texture = _frame_of(_pose, unit, frames)
		_face_shift = unit.portrait_shift.y if fixed_pose else 0
	%Pose.visible = %Pose.texture != null
	_place()
	queue_redraw()


## 지금 바탕의 두 색 [바탕, 그늘]
func colors() -> Array:
	if dimmed:
		return [dimmed_color, dimmed_color]
	match _category:
		"skill":
			return [skill_color, skill_shade]
		"special":
			return [special_color, special_shade]
		"enemy":
			return [enemy_color, enemy_shade]
	return [attack_color, attack_shade]


## 그림 경로 → 텍스처. 경로가 비었으면 null.
## 방금 가져와서 아직 에디터가 import 하지 않은 그림은 파일에서 직접 읽는다.
static func load_art(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return ImageTexture.create_from_image(img) if img else null


# 그 카드의 동작. 정해 둔 것이 없으면 카드의 재생 동작 → 공격이면 공격 동작의 마지막 장 → 서 있는 모습
static func _pose_for(card: CardData, unit: UnitData, frames: SpriteFrames) -> CardPose:
	if unit.card_poses.has(card.id):
		return unit.card_poses[card.id]
	if card.pose:
		return card.pose
	var from := frames if frames else unit.battle_frames
	var pose := CardPose.new()
	pose.animation = &"idle"
	if from and card.animation != &"" and from.has_animation(card.animation):
		pose.animation = card.animation
	elif from and card.category == "attack" and from.has_animation(&"attack"):
		pose.animation = &"attack"
	if pose.animation != &"idle":
		pose.frame = from.get_frame_count(pose.animation) - 1
	return pose


# 전투에서 입힌 그림에 그 장이 있으면 그것, 없으면 유닛의 원래 그림
static func _frame_of(pose: CardPose, unit: UnitData, frames: SpriteFrames) -> Texture2D:
	for f in [frames, unit.battle_frames]:
		if f and f.has_animation(pose.animation) and pose.frame < f.get_frame_count(pose.animation):
			return f.get_frame_texture(pose.animation, pose.frame)
	return null


# 동작 그림을 도트 크기 그대로 놓는다: 그려진 부분이 칸 가운데에서 2도트 오른쪽, 머리 끝이 pose.top
func _place() -> void:
	var tex: Texture2D = %Pose.texture
	if tex == null:
		return
	var figure := PixelFigure.of(tex)
	var cell := Vector2i(size / PixelFigure.DOT)
	var top := _pose.top - _face_shift
	if _pose.from_bottom:
		var room := cell.y - figure.used.size.y
		top = room if room < 0 else roundi(room / 2.0)
	var x := cell.x / 2 - (figure.used.position.x + figure.used.end.x) / 2 + 2 + _pose.side
	%Pose.size = figure.size()
	%Pose.texture_filter = figure.filter(tex)
	%Pose.position = Vector2(x, top - figure.used.position.y) * PixelFigure.DOT


# 바탕: 색 하나 위에 비스듬히 잘린 그늘. 경계가 배경과 같은 도트 계단으로 보이게 한 줄(3px)씩 그린다
func _draw() -> void:
	var tone := colors()
	draw_rect(Rect2(Vector2.ZERO, size), tone[0])
	if tone[0] == tone[1]:
		return
	var rows := ceili(size.y / PixelFigure.DOT)
	for i in rows:
		var at := lerpf(shade_top, shade_bottom, (i + 0.5) / rows) * size.x
		var x := roundf(at / PixelFigure.DOT) * PixelFigure.DOT
		draw_rect(Rect2(x, i * PixelFigure.DOT, size.x - x, minf(PixelFigure.DOT, size.y - i * PixelFigure.DOT)), tone[1])
