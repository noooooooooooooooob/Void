@tool  # 에디터에서 사람을 바꾸면 바로 보이게
class_name PartyFigure
extends Node2D
## 장면 속에 선 사람 하나 (`Scenes/ui/party_crowd/party_figure.tscn`). 원점 = 두 발 사이의 바닥.
## 배경과 같은 도트 크기로 그려지고, 발밑에 HP(%Tag)가 붙는다. 여럿을 세우는 것은 PartyCrowd.

## 보이는 사람. 씬에 넣어 둔 것은 자리를 잡을 때 보는 예시이고, 실행하면 set_unit() 이 바꾼다
@export var look: UnitData:
	set(v):
		look = v
		_refresh()
## 서 있는 동작을 몇 번째 장부터 시작할지 (여럿이 똑같이 숨 쉬지 않게)
@export var first_frame := 0
## 가리킬 때의 테두리 색 (light)
@export var light_color := Color("ffb93c")

## 여기 선 사람 (없으면 빈자리)
var unit: BattleUnit


func _ready() -> void:
	_refresh()


## u 를 세우고 지금 HP 를 적는다
func set_unit(u: BattleUnit) -> void:
	unit = u
	look = u.data
	%Tag.set_hp(u.hp, u.get_stat(BattleTypes.Stat.HP))


## 이 사람을 가리킨다: 둘레에 light_color 테두리 (상점에서 카드가 누구 덱에 들어가는지)
func light(on: bool) -> void:
	%Outline.show_color(light_color if on else Color.TRANSPARENT)


## 테두리가 켜져 있는지
func is_lit() -> bool:
	return %Outline.visible


func _refresh() -> void:
	if not is_node_ready() or look == null or look.battle_frames == null:
		return
	var frames := look.battle_frames
	var picture := frames.get_frame_texture(&"idle", 0)
	# 캔버스 크기(64·128)가 달라도 도트 하나가 화면의 도트 하나가 되게, 발은 원점에
	%Sprite.sprite_frames = frames
	%Sprite.scale = Vector2.ONE * PixelFigure.of(picture).size().y / picture.get_height()
	%Sprite.offset = SpritePivot.foot_offset(frames)
	%Emission.set_frames(look.battle_emission_frames)
	if Engine.is_editor_hint():
		return
	%Sprite.play(&"idle")
	%Sprite.frame = first_frame % frames.get_frame_count(&"idle")
