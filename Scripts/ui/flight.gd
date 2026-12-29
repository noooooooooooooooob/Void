class_name Flight
extends Control
## 날아가는 것 하나 (`Scenes/ui/flight/flight.tscn`): 공허 조각 · 아이템 · 카드. 무엇을 받았는지 눈으로 따라가게 한다.
## 화면이 복제해서 show_shard()·show_item()·show_card() 로 모습을 정하고 fly() 를 부른다. 닿으면 arrived 를 내고 스스로 지워진다.
## 노드의 원점 = 날아가는 것의 가운데.

## 닿았다 (이 뒤에 지워진다)
signal arrived

## 날아가는 시간 (초)
@export var seconds := 0.43
## 가운데쯤에서 위로 솟는 높이 (px)
@export var rise := 30.0
## 떠나기까지 기다리는 시간 (초). 여러 개를 줄지어 보낼 때
@export var delay := 0.0

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _size_from := Vector2.ZERO
var _size_to := Vector2.ZERO


## 공허 조각 하나로 보인다
func show_shard() -> void:
	_show(%Shard)


## 아이템 그림으로 보인다
func show_item(picture: Texture2D) -> void:
	%Item.texture = picture
	_show(%Item)


## 카드로 보인다. 날아가는 동안 크기가 from 에서 to 로 바뀐다
func show_card(category: String, from: Vector2, to: Vector2) -> void:
	%Card.category = category
	_size_from = from
	_size_to = to
	_show(%Card)


## from 에서 to 로 날아간다 (부모 좌표)
func fly(from: Vector2, to: Vector2) -> void:
	_from = from
	_to = to
	_step(0.0)
	hide()
	var tw := create_tween()
	tw.tween_callback(show).set_delay(delay)
	tw.tween_method(_step, 0.0, 1.0, seconds)
	tw.tween_callback(_arrive)


func _show(what: Control) -> void:
	for c: Control in [%Shard, %Item, %Card]:
		c.visible = c == what


# k = 0(떠남) ~ 1(닿음)
func _step(k: float) -> void:
	position = (_from.lerp(_to, smoothstep(0.0, 1.0, k)) - Vector2(0.0, sin(k * PI) * rise)).round()
	if %Card.visible:
		%Card.size = _size_from.lerp(_size_to, k).snappedf(UiInk.DOT)
		%Card.position = (-%Card.size * 0.5).snappedf(UiInk.DOT)


func _arrive() -> void:
	arrived.emit()
	queue_free()
