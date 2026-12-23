class_name BelfryRules
extends RefCounted
## 폐촌에서만 쓰는 공격 예고와 장신구. 표시와 판정은 같은 칸 목록을 읽는다.
const ALLY := BattleTypes.Side.ALLY
const ENEMY := BattleTypes.Side.ENEMY
const FEATHER := "feather"
const AEGIS := "aegis"
const FANG := "fang"
const CHARMS := [FEATHER, AEGIS, FANG]


## 공격을 예고할 때 모양과 피해를 함께 정한다. 이미 예고한 뒤에는 바꾸지 않는다.
static func pattern(u: BattleUnit, index: int, round_index: int) -> String:
	var style: String = u.data.get_meta("sweep", "")
	if style == "watcher":
		var enraged := u.hp * 2 <= u.get_stat(BattleTypes.Stat.HP)
		if index == 0:
			if enraged:
				return "cross"
			return "row" if round_index % 2 == 0 else "column"
		if enraged and index == 1:
			return "column" if round_index % 2 == 0 else "row"
	elif index == 0:
		if style == "alternate":
			return "column" if round_index % 2 == 0 else "row"
		return style
	return ""


static func telegraph(battle: Battle, plan: EnemyIntent, shape: String) -> void:
	var at := plan.locked_cell
	plan.locked_tiles.append(at)
	if shape == "":
		return
	for y in battle.grid_rows:
		for x in battle.cols_of(ALLY):
			var p := Vector2i(x,y)
			if p == at:
				continue
			var horizontal := shape in ["row","cross"] and y == at.y
			var vertical := shape in ["column","cross"] and x == at.x
			if horizontal or vertical:
				plan.locked_tiles.append(p)


static func threatened(battle: Battle, cell: Vector2i) -> bool:
	for enemy in battle.living(ENEMY):
		for plan in enemy.intents:
			if plan.covers(cell):
				return true
	return false


## 첫 번째 회피만 보상한다. 일부러 위험 칸을 오가는 행동은 보상하지 않는다.
static func begin_round(battle: Battle) -> void:
	battle.escape_ready.clear()
	for u in battle.living(ALLY):
		if threatened(battle,u.cell):
			battle.escape_ready[u] = true
		if u.data.get_meta("charm","") == AEGIS:
			battle.add_block(u, 5)


static func on_move(battle: Battle, u: BattleUnit, origin: Vector2i) -> void:
	if not battle.escape_ready.has(u) or not threatened(battle,origin) or threatened(battle,u.cell):
		return
	battle.escape_ready.erase(u)
	if u.data.get_meta("charm","") == FEATHER:
		u.sp += 1
	battle.draw(u,1)
	battle.clean_escape.emit(u)


## 네 대원의 기술. 같은 카드를 연못·전투 보상에서 얻어도 동일한 규칙을 적용한다.
class Technique extends DamageEffect:
	func apply(ctx: EffectContext) -> void:
		var b: Battle = ctx.battle
		var u := ctx.actor
		var id := ctx.card.id
		var primary: BattleUnit = ctx.targets.front() if not ctx.targets.is_empty() else null
		if not primary:
			return
		if id == "hb_skill_2":
			b.clear_block(primary,ctx.card)
		super.apply(ctx)
		match id:
			"hb_skill_0":
				if u.move_left < u.get_stat(BattleTypes.Stat.MOVE):
					b.draw(u,1)
			"hb_skill_1":
				for ally in b.living(u.side):
					b.add_block(ally,5,ctx.card)
			"hb_skill_3":
				for other in b.enemies_of(u):
					if other != primary:
						b.apply_damage(u,other,7,ctx.card)
		if u.data.get_meta("charm","") == FANG and primary.alive:
			b.apply_damage(u,primary,6,ctx.card)
