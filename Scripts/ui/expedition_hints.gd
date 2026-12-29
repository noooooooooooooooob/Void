class_name ExpeditionHints
extends Control
## 첫 원정에서만 보이는 안내 두 줄 (`battle_screen.tscn` 의 FirstHints): 공격 예고를 읽는 법, 무너지는 칸의 모양.
## 글의 자리와 모양은 씬에서 고친다. 전투 화면이 다시 그릴 때마다 tell() 로 지금 상황을 알려 준다.

## 보스가 성났을 때 / 평소의 모양 안내 색
@export var fury_color := Color("ff8f80")
@export var calm_color := Color("ffb93c")

var _boss_fury := false  # 성난 소리를 이미 냈는지


## 새 전투를 시작한다
func begin() -> void:
	_boss_fury = false


## 지금 상황에 맞는 안내를 적는다.
## strikes = 모든 적의 칸 공격 합계 {"count": {칸: 횟수}, "damage": {칸: 피해}} (방어도를 빼기 전)
## choosing = 카드를 고르는 중, moving = 이동할 칸을 고르는 중, focused = 칸 공격 예고에 마우스를 올린 중
func tell(session: BattleSession, strikes: Dictionary, choosing: bool, moving: bool, focused: bool) -> void:
	_tell_pattern(session.battle.living(BattleTypes.Side.ENEMY))
	var danger: Dictionary = strikes.count
	var active := session.active
	# 1. 맞을 아군이 있는지
	var threatened := danger.keys().any(func(at): return session.battle.unit_at(BattleTypes.Side.ALLY, at) != null)
	var text := tr("UI_HB_RISK") if threatened else tr("UI_HB_SAFE")
	# 2. 지금 하는 일에 맞는 안내가 있으면 그것
	if danger.is_empty() or choosing:
		text = tr("UI_HB_GUIDE")
	elif moving:
		text = tr("UI_HB_PICK_TILE")
	elif active and danger.has(active.cell):
		text = tr("UI_HB_RISK_TOTAL").format({"damage": strikes.damage[active.cell], "block": active.block})
		if active.move_left > 0:
			text += "   ·   " + tr("UI_HB_STEP")
			if session.battle.escape_ready.has(active):
				text += "   ·   " + tr(escape_key())
	if focused:
		text = tr("UI_HB_FOCUS")
	%DangerHint.text = text


## 피했을 때 받는 것 (깃털 부적이 있으면 이동력, 없으면 카드)
static func escape_key() -> String:
	return "UI_HB_WIND" if StageRun.expedition.charm == "feather" else "UI_HB_DRAW"


# 무너지는 칸의 모양: 모양이 정해진 적(meta "sweep")이 있을 때만
func _tell_pattern(foes: Array[BattleUnit]) -> void:
	%PatternHint.hide()
	for foe in foes:
		var pattern: String = foe.data.get_meta("sweep", "")
		if pattern == "":
			continue
		%PatternHint.show()
		var furious := foe.data.is_boss and foe.hp * 2 <= foe.get_stat(BattleTypes.Stat.HP)
		if furious and not _boss_fury:
			_boss_fury = true
			StageRun.sound.play("omen", -12.0)
		if not foe.data.is_boss:
			%PatternHint.text = tr({"row": "UI_HB_SWEEP_WEST", "column": "UI_HB_SWEEP_EAST", "alternate": "UI_HB_SWEEP_NORTH"}[pattern])
		elif not furious:
			%PatternHint.text = tr("UI_HB_PHASE")
		else:
			%PatternHint.text = tr("UI_HB_FURY" if foe.get_meta("fury_round", false) else "UI_HB_WAKES")
		%PatternHint.add_theme_color_override("font_color", fury_color if furious else calm_color)
		return
