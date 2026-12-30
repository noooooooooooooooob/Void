class_name ActivePanel
extends Control
## 전투 화면 왼쪽 아래: 지금 차례인 아군의 SP 불꽃 · 이동 · 궁극기 (`battle_screen.tscn` 의 BottomLeft).
## 적 차례에는 통째로 숨는다. 버튼을 누른 뒤의 일은 전투 화면이 한다.

## 버튼 모양: 평소 / 지금 고른 것·지금 할 일
@export var calm_button := &"SmallButton"
@export var lit_button := &"LampSmallButton"


## 아군 u 의 차례. 누구 차례인지는 위의 순서와 옆줄의 얼굴 테두리가 알린다
func show_ally(u: BattleUnit) -> void:
	show()
	%SpFlames.set_sp(u.sp, u.get_stat(BattleTypes.Stat.SP))
	%MoveButton.text = tr("UI_BATTLE_MOVE") % u.move_left


## 이동 버튼: 누를 수 있는지, 이동할 칸을 고르는 중인지
func set_move(enabled: bool, on: bool) -> void:
	%MoveButton.disabled = not enabled
	%MoveButton.set_pressed_no_signal(on)
	%MoveButton.theme_type_variation = lit_button if on else calm_button


## 궁극기 버튼. 궁극기가 없는 유닛(ult = null)이면 안 보이고, 쓸 수 있으면(usable) 등불색.
## 못 쓸 때도 눌러지기는 한다 — 누르면 전투 화면이 왜 못 쓰는지 알려 준다
func set_ultimate(ult: CardData, usable: bool) -> void:
	%UltimateButton.visible = ult != null
	%UltimateButton.theme_type_variation = lit_button if usable else &"DimSmallButton"
	%UltimateButton.disabled = false
	if ult:
		%UltimateButton.tooltip_text = "%s\n%s" % [ult.loc_name(), ult.loc_description()]


## 연출 미리보기용: 궁극기 버튼을 규칙과 상관없이 늘 보인다. ready_to_play = 재생할 연출이 있는지
func always_ultimate(ready_to_play: bool) -> void:
	%UltimateButton.show()
	%UltimateButton.disabled = not ready_to_play
	%UltimateButton.theme_type_variation = lit_button if ready_to_play else calm_button
