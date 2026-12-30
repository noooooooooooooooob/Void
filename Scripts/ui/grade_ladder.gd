@tool  # 에디터에서 급을 바꾸면 바로 보이게
class_name GradeLadder
extends HBoxContainer
## 수습에서 기사까지 이어진 줄 (`Scenes/ui/office_screen/grade_ladder.tscn`). 지금 급은 등불색 칸, 지나온 길은 굵은 붉은 줄.
## 자식은 급(PanelContainer) → 길(Control, 안에 줄 ColorRect) → 급 … 의 순서로 놓는다. 급은 UnitGrade.Rank 순서.

## 지금 급
@export var grade := UnitGrade.Rank.TRAINEE:
	set(v):
		grade = v
		_refresh()
## 길의 색: 지나온 길 / 남은 길
@export var passed_color := UiInk.WAX
@export var ahead_color := Color("a08450")


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	for rank in UnitGrade.Rank.size():
		# 1. 급의 이름과 칸
		var step: PanelContainer = get_child(rank * 2)
		step.theme_type_variation = &"LadderStepOn" if rank == grade else &"LadderStep"
		var word: Label = step.get_child(0)
		word.text = UnitGrade.KEYS[rank]
		word.add_theme_color_override("font_color", UiInk.INK if rank == grade else UiInk.PAPER_SOFT)
		# 2. 다음 급으로 가는 길: 지나왔으면 굵게
		if rank * 2 + 1 < get_child_count():
			var line: ColorRect = get_child(rank * 2 + 1).get_child(0)
			line.color = passed_color if rank < grade else ahead_color
			line.offset_bottom = line.offset_top + UiInk.DOT * (2.0 if rank < grade else 1.0)
