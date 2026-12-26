@tool
class_name LanternShadow
extends SpriteShadow
## 밤에 빛나는 물품(석등) 하나가 만드는 유닛 그림자. 부품 Scenes/backgrounds/parts/lantern_shadow.tscn 의 루트.
## 유닛 그림(전투 유닛의 Sprite, 카드 연출의 Actor)의 자식으로, 석등마다 하나씩(lamp_index) 둔다.
## 석등 발밑의 반대쪽 바닥으로 눕고, 가까울수록 진하고 짧다. 진하기와 거리는 물품의 MoodLight 가 정한다.
## 설계 docs/superpowers/specs/2026-12-24-lantern-shadow-design.md

## 유닛 하나가 받는 석등 그림자의 최대 수 (연출 큐가 Actor 에 붙이는 수)
const COUNT := 2
## 그림자 길이 (대상 키 대비): 석등 바로 옆 / 닿는 거리의 끝
const NEAR_LENGTH := 0.5
const FAR_LENGTH := 1.3
## 석등과 같은 높이나 뒤에 서도 남기는 세로 폭 (방향의 아래쪽 성분 최솟값). 0 이면 선처럼 납작해진다
const MIN_DOWN := 0.22
## 끝으로 갈수록 옅어지는 정도 (0~1)
const FADE := 0.7

## 몇 번째 석등의 그림자인지 (배경 안에서 그림자를 켠 MoodLight 순서, 0부터). 그만큼 석등이 없으면 안 보인다
@export_range(0, 7, 1) var lamp_index := 0


func _process(_delta: float) -> void:
	update()


## 지금 석등·시각·유닛 자리로 그림자를 맞춘다
func update() -> void:
	# 1. 석등과 밤인 정도. 하나라도 없으면 숨김
	var lamp := _lamp()
	var mood := get_tree().get_first_node_in_group(BattleMood.GROUP) as BattleMood
	var target := get_parent() as Node2D
	if lamp == null or mood == null or target == null:
		visible = false
		return
	var way := target.global_position - lamp.floor_point()
	var far := minf(way.length() / lamp.unit_shadow_range, 1.0)
	# 진하기는 가까이서 천천히, 끝에서 빨리 줄어 격자 가운데서도 조금 남는다
	var alpha := lamp.unit_shadow * (1.0 - far * far) * WetFloor.night_part(mood.time_of_day) * lamp.glow
	visible = alpha > 0.0
	if not visible:
		return
	# 2. 모양: 석등 반대쪽으로 눕힌다
	sync_from_target()
	transform = lay_down(way, lerpf(NEAR_LENGTH, FAR_LENGTH, far))
	_set_look(Color(mood.shadow_color, clampf(alpha, 0.0, 1.0)), FADE)


## 그림자 변환. way = 석등 발밑 → 유닛 발밑. 둘 다 바닥 위 자리라 화면 방향을 그대로 쓴다
static func lay_down(way: Vector2, length: float) -> Transform2D:
	var d := way.normalized() if way != Vector2.ZERO else Vector2.DOWN
	d.y = maxf(d.y, MIN_DOWN)
	return Transform2D(Vector2(1, 0), -length * d, Vector2.ZERO)


## 이 그림자를 만드는 석등 (없으면 null)
func _lamp() -> MoodLight:
	var n := lamp_index
	for l in get_tree().get_nodes_in_group(BattleMood.LIGHT_GROUP):
		if l is MoodLight and l.unit_shadow > 0.0:
			if n == 0:
				return l
			n -= 1
	return null
