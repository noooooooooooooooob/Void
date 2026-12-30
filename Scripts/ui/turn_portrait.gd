class_name TurnPortrait
extends Control
## 위쪽 행동 순서의 얼굴 하나. 지금 차례는 `turn_portrait_now.tscn`(크게, 등불색 테두리와 화살표), 나머지는 `turn_portrait.tscn`.
## TurnOrderRow 가 남은 행동 수만큼 복제한다. 속도는 마우스를 올렸을 때 설명 쪽지로 보인다 (전투 화면이 띄움).

## 마우스를 올림 / 내림
signal hovered(portrait: TurnPortrait)
signal unhovered

## 지금 차례 표시인지 (씬에서 정한다)
@export var is_current := false

## 이 얼굴의 유닛
var unit: BattleUnit
## 이번 행동의 속도
var speed := 0


func _ready() -> void:
	mouse_entered.connect(func(): hovered.emit(self))
	mouse_exited.connect(func(): unhovered.emit())


## u 의 행동 하나를 보여 준다. at_speed = 이번 행동의 속도. frames 를 주면 얼굴을 그 그림에서 찾는다
func set_entry(u: BattleUnit, at_speed: int, frames: SpriteFrames = null) -> void:
	unit = u
	speed = at_speed
	%Portrait.set_unit(u.data, u.side == BattleTypes.Side.ALLY, frames)


## 화면 어딘가에서 이 유닛을 보고 있으면 얼굴 밑에 줄을 긋는다
func set_marked(on: bool) -> void:
	%Mark.visible = on
