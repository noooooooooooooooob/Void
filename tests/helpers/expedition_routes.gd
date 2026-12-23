extends SceneTree
## 폐촌 길 선택 비교용. 복사본에서 --headless -s res://tests/helpers/expedition_routes.gd -- 24
## 첫 인수는 각 경로의 반복 수다. 승률 자체보다 같은 시드에서의 차이와 막힌 동선을 본다.
const TRACKS := {
	"west":[1,2,5,6,7],
	"east":[1,4,9,3,7],
	"north":[1,3,13,12,7],
	"supply":[1,2,4,9,3,13,7],
	"smith":[1,2,6,15,12,7],
	"elite":[1,3,8,14,12,13,7],
	"double":[1,4,9,3,13,12,7],
	"detour":[1,2,6,15,11,10,12,14,13,7],
	"all":[1,2,5,6,15,12,14,13,3,9,7],
}
const K := StageNode.Kind
var blocked := 0
# 같은 경로에서 두 번째 상점/회복 기회가 주는 차이를 따로 비교한다.
var skip_site := -1


func _initialize():
	call_deferred("compare")


func compare() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() else 12
	if args.size()>1:
		skip_site = int(args[1])
	for track in TRACKS:
		if skip_site>=0 and not skip_site in TRACKS[track]:
			continue
		var totals := [0,0,0,0,0,0]
		for n in count:
			var run = load("res://Scripts/stage/stage_run.gd").new()
			var seed_in := 93 + 17*n
			run.start_request(run.first_request(),seed_in)
			var bot := AutoPlayer.new(52+n)
			for i in TRACKS[track]:
				if not visit(run,bot,i,totals):
					break
				if i == 1:
					run.expedition.choose_charm(run.party,BelfryRules.CHARMS[n % 3])
			if run.progress.is_finished():
				totals[0] += 1
			if bot.problems:
				blocked += 1
			run.free()
		print(track," / ",count,"  [wins, reached boss, survivors at boss, lamp, erosion, fights] ",totals)
	print("blocked ",blocked)
	quit(1 if blocked else 0)


func visit(r,bot: AutoPlayer,i: int,totals: Array) -> bool:
	var p: StageProgress = r.progress
	var floor_run: FirstFloor = r.expedition
	if i!=1:
		var path := p.route_to(i)
		if path.is_empty():
			blocked += 1
			return false
		for step in path:
			p.step(step)
		if p.current().is_open():
			return true
		p.enter()
	var k := p.current().kind
	if k == K.BOSS:
		if floor_run.seals(p)<1:
			blocked += 1
			return false
		totals[1]+=1
		totals[2]+=r.living_party().size()
		totals[3]+=p.lamp
		totals[4]+=p.erosion
	if p.current().is_battle():
		totals[5]+=1
		var s := BattleSession.new(r.battle_data(),r.living_party(),floor_run.seed_value+i)
		s.battle.dodge_rewards = true
		s.battle.teach_dodge = i == 1
		s.battle.field_statuses = r.field_statuses()
		s.inventory = r.inventory
		if bot.play_battle(s) != BattleTypes.Side.ALLY:
			return false
		r.wallet.add(s.data.shard_reward)
		r.complete_node()
		if p.can_purify():
			r.purify()
		if k != K.BOSS:
			var u: BattleUnit = r.living_party()[0]
			u.run_deck.append(FirstFloor.special(FirstFloor.KEYS.find(u.data.get_meta("skin"))))
			var item: ConsumableData = r.roll_item_drop(1. if i==1 or k==K.ELITE else .4,r.item_pool(),bot.rng)
			if item and not r.inventory.is_full():
				r.inventory.add(item)
		return true
	if k==K.LOOT:
		r.pick_loot()
		return true
	if i == skip_site:
		p.complete()
		return true
	if k == K.SHOP:
		var rng := RandomNumberGenerator.new()
		rng.seed = floor_run.seed_value+i
		var data := ShopData.new()
		data.item_price=25
		var pond := Shop.new(data,r.living_party(),r.wallet,r.inventory,[],r.item_pool(),rng)
		for item_idx in pond.items.size():
			pond.buy_item(item_idx)
	elif k == K.REST:
		r.rest_party()
	elif k == K.EVENT:
		if i==FirstFloor.VIGIL:
			if not floor_run.mend(r.party,r.wallet):
				r.event_take_lamp()
		elif i==FirstFloor.FORGE:
			floor_run.forge(p,r.living_party()[0],0)
		else:
			r.event_take_shards()
	p.complete()
	return true
