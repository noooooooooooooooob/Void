class_name ActivePanel
extends Control
## 전투 화면 왼쪽 아래: 지금 차례인 사람의 얼굴 · 이름 · SP 불꽃 · 이동 · 궁극기 (`battle_screen.tscn` 의 BottomLeft).
## 적 차례에는 그 적의 얼굴과 이름, "적 차례"만 보인다. 버튼을 누른 뒤의 일은 전투 화면이 한다.

## 버튼 모양: 평소 / 지금 고른 것·지금 할 일
@export var calm_button := &"SmallButton"
@export var lit_button := &"LampSmallButton"


## 아군 u 의 차례. frames 를 주면 얼굴을 그 그림에서 찾는다
func show_ally(u: BattleUnit, frames: SpriteFrames = null) -> void:
	show()
	%ActivePortrait.set_unit(u.data, true, frames)
	# 성까지 있는 이름은 앞 낱말만 ("홍 길동" → "홍") — 큰 글씨라 길면 손패를 덮는다
	%ActiveName.text = u.data.loc_name().get_slice(" ", 0)
	%ActiveName.theme_type_variation = &"Title54"
	%EnemyTurn.hide()
	%SpFlames.show()
	%SpFlames.set_sp(u.sp, u.get_stat(BattleTypes.Stat.SP))
	%MoveButton.show()
	%MoveButton.text = tr("UI_BATTLE_MOVE") % u.move_left


## 적 u 의 차례
func show_enemy(u: BattleUnit, frames: SpriteFrames = null) -> void:
	show()
	%ActivePortrait.set_unit(u.data, false, frames)
	%ActiveName.text = u.data.loc_name()
	%ActiveName.theme_type_variation = &"Strong"
	%EnemyTurn.show()
	%SpFlames.hide()
	%MoveButton.hide()
	%UltimateButton.hide()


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
