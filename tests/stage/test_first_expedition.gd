extends GutTest

func _run():
	var r = autofree(load("res://Scripts/stage/stage_run.gd").new())
	r.set_accepted(r.first_request(),true)
	r.start_request(r.first_request(),93)
	return r


func _combat(r) -> BattleSession:
	var s := BattleSession.new(r.battle_data(),r.living_party(),93 + r.progress.at)
	s.battle.lock_strikes = true
	s.battle.teach_dodge = r.expedition.fights == 0
	s.battle.field_statuses = r.field_statuses()
	s.inventory = r.inventory
	return s


# 벽과 의뢰 패널의 지도는 같은 원형 금박 세계 지도 한 장을 쓴다.
func test_office_and_pin_map_share_the_world_chart():
	var room := preload("res://Scenes/ui/office_screen/office_room.tscn").instantiate()
	var panel := preload("res://Scenes/ui/office_screen/void_map.tscn").instantiate()
	add_child_autofree(room)
	add_child_autofree(panel)
	var chart := panel.get_node("%MapArea/MapPaper").texture as AtlasTexture
	assert_not_null(chart)
	if not chart:
		return
	assert_same(chart.atlas,preload("res://Art/expedition/world.png"))
	assert_eq(chart.region,Rect2(140,0,360,360))
	var found := false
	for child in room.find_children("*","TextureRect",true,false):
		var plate := child.texture as AtlasTexture
		if plate and plate.atlas == chart.atlas and plate.region == chart.region:
			found = true
			assert_eq(child.size.x,child.size.y)
	assert_true(found)


func test_empty_tile_dodges_and_an_occupant_can_intercept():
	for swap in [false,true]:
		var r = _run()
		var s := _combat(r)
		s.start()
		var hero := s.active
		var old := hero.cell
		var enemy := s.battle.living(BattleTypes.Side.ENEMY)[0]
		var plan := enemy.intents[0]
		assert_eq(plan.locked_cell,old)
		assert_true(s.move(Vector2i(2,1)))
		assert_true(s.battle.intent_targets(enemy,plan).is_empty())
		var ally: BattleUnit = r.party[1]
		if swap:
			assert_true(s.battle.force_move(ally,old))
			assert_same(s.battle.intent_origin(enemy,plan),ally)
		var hp := hero.hp
		var hp2 := ally.hp
		watch_signals(s.battle)
		s.battle.run_enemy_turn(enemy)
		assert_eq(hero.hp,hp)
		if swap:
			assert_lt(ally.hp,hp2)
			assert_signal_not_emitted(s.battle,"strike_evaded")
		else:
			assert_signal_emitted_with_parameters(s.battle,"strike_evaded",[enemy,old])
		assert_eq(enemy.intents.size(),0)


func test_boss_has_three_plans_and_upgrades_are_local():
	var r = _run()
	var original: CardData = FirstFloor.CREW[0].deck[0]
	assert_true(r.expedition.temper(r.party[0],0))
	assert_false(r.expedition.temper(r.party[0],0))
	assert_eq(r.party[0].run_deck[0].sp,original.sp-1)
	assert_same(FirstFloor.CREW[0].deck[0],original)
	r.progress.at = 7
	r.progress.enter()
	var s := _combat(r)
	s.start()
	var boss := s.battle.living(BattleTypes.Side.ENEMY)[0]
	assert_true(boss.data.is_boss)
	assert_eq(boss.intents.size(),3)
	assert_eq(s.battle.living(BattleTypes.Side.ENEMY).size(),3)
	r.finish_run()
	assert_true(r.is_active())
	assert_eq(r.office_pay,0)


func _go(r,site: int) -> void:
	var path: Array[int] = r.progress.route_to(site)
	assert_false(path.is_empty())
	for i in path:
		r.progress.step(i)
	r.progress.enter()


func _win(r) -> void:
	var s := _combat(r)
	var bot := AutoPlayer.new(52)
	assert_eq(bot.play_battle(s),BattleTypes.Side.ALLY)
	assert_eq(bot.problems,PackedStringArray())
	r.wallet.add(s.data.shard_reward)
	r.complete_node()


func test_one_floor_through_to_payment():
	var r = _run()
	assert_eq(r.party.size(),4)
	assert_eq(r.inventory.items.size(),1)
	assert_true(r.progress.route_to(7).is_empty())
	_win(r)
	assert_eq(r.wallet.shards,55)
	_go(r,4)
	var rng := RandomNumberGenerator.new()
	var pond := Shop.new(ShopData.new(),r.living_party(),r.wallet,r.inventory,[],r.item_pool(),rng)
	var bag_count: int = r.inventory.items.size()
	assert_true(pond.buy_item(0))
	assert_false(pond.buy_item(0))
	assert_eq(r.inventory.items.size(),bag_count+1)
	r.complete_node()
	_go(r,3)
	r.pick_loot()
	_go(r,2)
	r.event_take_shards()
	r.complete_node()
	_go(r,6)
	r.rest_party()
	r.complete_node()
	_go(r,5)
	_win(r)
	assert_true(r.progress.can_purify())
	r.purify()
	assert_eq(r.expedition.seals(r.progress),1)
	assert_eq(r.progress.lamp_cost(5),0)
	_go(r,7)
	_win(r)
	assert_true(r.progress.is_finished())
	r.finish_run()
	assert_eq(r.office_pay,210)
	assert_false(r.is_active())
	assert_false(r.is_accepted(r.first_request()))
	assert_true(r.party.is_empty())
	assert_eq(r.inventory.items.size(),0)


func test_new_art_grid():
	for sheet in CrewArt.SHEETS.values():
		assert_eq(sheet.get_height(),64)
		assert_eq(sheet.get_width()%64,0)
	for key in ["office","world","village","square","crew"]:
		var tex: Texture2D = load("res://Art/expedition/"+key+".png")
		assert_eq(tex.get_size(),Vector2(640,360))
