@tool  # 에디터에서 자리(Marker2D)를 옮기면 예시로 선 사람들이 따라오게
class_name PartyCrowd
extends Node2D
## 장면 속에 모여 선 파티 (`Scenes/ui/party_crowd/party_crowd.tscn`). 의뢰 안의 방·정화 화면이 하나씩 놓고 set_party() 로 채운다.
## 사람 수마다 서는 자리가 다르다: Spots 아래 One·Two·Three·Four 의 Marker2D (발밑).
## 화면마다 자리를 바꿀 때는 그 화면 씬에서 이 노드를 우클릭 → "편집 가능한 자식"으로 열린 Marker2D 를 옮긴다.

## 발밑에 HP 를 보일지 (정화한 뒤에는 끈다)
@export var show_hp := true
## 에디터에서 몇 명일 때의 자리를 볼지 (게임에는 영향 없음)
@export_range(1, 4) var shown_in_editor := 3


func _ready() -> void:
	set_process(Engine.is_editor_hint())


# 에디터에서만: 예시로 선 사람들을 지금 자리에 맞춘다
func _process(_delta: float) -> void:
	place_samples()


## 예시로 선 사람들을 shown_in_editor 명일 때의 자리에 세운다
func place_samples() -> void:
	var places := %Spots.get_child(shown_in_editor - 1).get_children()
	for i in %People.get_child_count():
		var p: PartyFigure = %People.get_child(i)
		p.visible = i < places.size()
		if p.visible:
			p.position = places[i].get_parent().position + places[i].position
		p.get_node("%Tag").visible = show_hp


## 살아 있는 사람들을 자리에 세운다
func set_party(units: Array[BattleUnit]) -> void:
	var places: Array[Node] = []
	if not units.is_empty():
		places = %Spots.get_child(mini(units.size(), %Spots.get_child_count()) - 1).get_children()
	for i in %People.get_child_count():
		var p: PartyFigure = %People.get_child(i)
		p.visible = i < mini(units.size(), places.size())
		if p.visible:
			p.set_unit(units[i])
			p.global_position = places[i].global_position
			p.get_node("%Tag").visible = show_hp


## 서 있는 사람들 (파티 순서대로)
func people() -> Array[PartyFigure]:
	var out: Array[PartyFigure] = []
	out.assign(%People.get_children().filter(func(p): return p.visible))
	return out


## 고르기 전에 저마다 HP 가 어떻게 되는지 보인다. after(유닛) = 남을 HP
func preview(after: Callable) -> void:
	for p in people():
		p.get_node("%Tag").preview(after.call(p.unit))


## 미리 보기를 그만둔다
func clear_preview() -> void:
	for p in people():
		p.get_node("%Tag").clear_preview()


## 바뀐 HP 로 움직인다
func refresh() -> void:
	for p in people():
		p.get_node("%Tag").move_to(p.unit.hp)
