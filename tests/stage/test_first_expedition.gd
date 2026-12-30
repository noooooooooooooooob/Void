extends GutTest

func _run():
	var r = autofree(load("res://Scripts/stage/stage_run.gd").new())
	r.set_accepted(r.first_request(),true)
	r.start_request(r.first_request(),93)
	return r


func _combat(r) -> BattleSession:
	var s := BattleSession.new(r.battle_data(),r.living_party(),93 + r.progress.at)
	s.battle.dodge_rewards = true
	s.battle.teach_dodge = r.expedition.fights == 0
	s.battle.field_statuses = r.field_statuses()
	s.inventory = r.inventory
	return s


# 두 도판을 서로 다른 축척으로 유지한다. 선행 수락과 탭 전환으로 핀이 섞이지 않아야 한다.
func test_office_shows_city_and_outskirts_with_separate_pins():
	var room := preload("res://Scenes/ui/office_screen/office_room.tscn").instantiate()
	var panel := preload("res://Scenes/ui/office_screen/void_map.tscn").instantiate()
	add_child_autofree(room)
	add_child_autofree(panel)
	var r = _run()
	var city := RequestData.new()
	city.code = "LOCAL"
	var first: RequestData = r.first_request()
	var requests: Array[RequestData] = [city,first]
	panel.set_run(r)
	panel.set_requests(requests)
	assert_true(panel.outskirts)
	assert_eq(panel.pins,[first])
	panel.show_area(false)
	assert_null(panel.selected)
	panel.enter()
	assert_same(r.current_request,first)
	r.set_accepted(city,true)
	assert_eq(panel.pins,[city])
	assert_same(panel.selected,city)
	for req in requests:
		panel.focus(req)
		assert_same(panel.selected,req)
		assert_eq(panel.outskirts,req.outskirts)
		assert_eq(panel.pins,[req])
		var chart := panel.get_node("%MapArea/MapPaper").texture as AtlasTexture
		var file := "outskirts" if req.outskirts else "decapolis"
		assert_same(chart.atlas,load("res://Art/expedition/"+file+".png"))
		# 보드에 꽂힌 지도는 위아래를 조금 잘라 쓴다
		assert_eq(chart.region.position.x,140.0)
		assert_eq(chart.region.size,Vector2(360,304))
		# 사무소 벽에도 두 도판이 나란히 걸려 있다 (도트에 맞게 줄인 그림이라 파일은 따로)
		var wall: TextureRect = room.get_node("%WallOutskirts" if req.outskirts else "%WallCity")
		assert_true(wall.is_visible_in_tree())
		assert_eq(wall.size.x,wall.size.y)
		assert_string_ends_with(wall.texture.resource_path,"wall_%s.png" % ("outskirts" if req.outskirts else "city"))
	panel.show_area(false)
	r.set_accepted(first,false)
	r.set_accepted(first,true)
	assert_true(panel.outskirts)
	assert_eq(panel.pins,[first])


func test_sparse_board_pacing_and_space():
	var r = _run()
	var p: StageProgress = r.progress
	var counts := [0,0,0,0,0,0,0,0,0]
	for i in p.nodes.size():
		var node := p.nodes[i]
		counts[node.kind]+=1
		assert_true(Rect2i(60,65,1368,709).has_point(node.cell))
		for j in node.links:
			assert_has(p.nodes[j].links,i)
			assert_gt(Vector2(node.cell).distance_to(p.nodes[j].cell),160.)
			for other in p.nodes:
				if other!=node and other!=p.nodes[j]:
					var near := Geometry2D.get_closest_point_to_segment(other.cell,node.cell,p.nodes[j].cell)
					assert_gt(near.distance_to(other.cell),86.)
	assert_eq(counts,[1,2,3,2,1,2,1,3,1])
	p.complete()
	var options := p.reachable().filter(func(i): return not p.nodes[i].is_open())
	assert_eq(options,[2,3,4])
	assert_eq(p.lamp,6)


func test_early_purification_removes_elite_and_its_reward():
	var r = _run()
	r.complete_node()
	_go(r,4)
	r.complete_node()
	_go(r,9)
	r.complete_node()
	var before: int = r.progress.lamp
	assert_eq(r.progress.battles_left("east"),1)
	assert_eq(r.expedition.encounter_at(8,r.progress).shard_reward,80)
	r.purify()
	assert_eq(r.progress.lamp,before+1)
	assert_true(r.progress.nodes[8].cleared)
	assert_eq(r.wallet.shards,0)
	assert_eq(r.field_statuses().size(),2)


func test_chapel_revives_one_and_forge_only_spends_on_commit():
	var r = _run()
	var u: BattleUnit = r.party[1]
	u.hp = 0
	u.alive = false
	assert_false(r.expedition.mend(r.party,r.wallet))
	r.wallet.add(35)
	assert_true(r.expedition.mend(r.party,r.wallet))
	assert_true(u.alive)
	assert_eq(u.hp,48)
	assert_eq(r.wallet.shards,0)
	var p: StageProgress = r.progress
	p.at=FirstFloor.FORGE
	p.lamp=1
	assert_false(r.expedition.forge(p,u,0))
	p.lamp=3
	assert_false(r.expedition.forge(p,u,-1))
	assert_eq(p.lamp,3)
	assert_true(r.expedition.forge(p,u,0))
	assert_eq(p.lamp,1)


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
	var marked := {}
	for plan in boss.intents:
		if plan.locked_cell != BattleTypes.NO_CELL:
			assert_false(marked.has(plan.locked_cell))
			marked[plan.locked_cell] = true
	assert_gte(marked.size(),2)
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
	for sheet in CrewArt.ENEMY_SHEETS.values():
		assert_eq(sheet.get_height(),64)
		assert_eq(sheet.get_width()%64,0)
	for key in ["hero","holt","wes","ines"]:
		var sheet: Texture2D = load("res://Art/expedition/"+key+".png")
		assert_eq(sheet.get_size(),Vector2(8 * 64,3 * 64))
	for frames in CrewArt.CREW_FRAMES.values():
		for anim in ["idle","attack","hit"]:
			var count := 6 if anim == "hit" else 8
			assert_eq(frames.get_frame_count(anim),count)
			for index in count:
				assert_eq(frames.get_frame_texture(anim,index).get_size(),Vector2(64,64))
	assert_eq(load("res://Art/expedition/charms.png").get_size(),Vector2(3 * 64,64))
	for key in ["office","decapolis","outskirts","village","square","crew","reliquary"]:
		var tex: Texture2D = load("res://Art/expedition/"+key+".png")
		assert_eq(tex.get_size(),Vector2(640,360))


func test_escape_draw_and_feather_sp_are_once_per_round():
	for feather in [false,true]:
		var r = _run()
		if feather:
			r.expedition.fights = 1
			assert_true(r.expedition.choose_charm(r.party,"feather"))
		var s := _combat(r)
		s.battle.teach_dodge = true
		s.start()
		var hero := s.active
		var start := hero.cell
		var cards := hero.hand.size()
		var sp := hero.sp
		watch_signals(s.battle)
		assert_true(s.move(Vector2i(2,1)))
		assert_eq(hero.hand.size(),cards + 1)
		assert_eq(hero.sp,sp + int(feather))
		assert_true(s.battle.force_move(hero,start))
		assert_true(s.move(Vector2i(2,1)))
		assert_eq(hero.hand.size(),cards + 1)
		assert_eq(hero.sp,sp + int(feather))
		assert_signal_emit_count(s.battle,"clean_escape",1)


func test_first_spoils_are_exclusive_and_local():
	var r = _run()
	assert_false(r.expedition.choose_charm(r.party,"aegis"))
	r.complete_node()
	assert_false(r.expedition.choose_charm(r.party,"invalid"))
	assert_true(r.expedition.choose_charm(r.party,"aegis"))
	assert_false(r.expedition.choose_charm(r.party,"fang"))
	_go(r,2)
	r.complete_node()
	_go(r,5)
	var s := _combat(r)
	s.start()
	for ally in r.party:
		assert_eq(ally.block,5)
	var next_run = _run()
	for ally in next_run.party:
		assert_false(ally.data.has_meta("charm"))


func test_sweep_hits_only_current_occupants_even_when_primary_leaves():
	var r = _run()
	var s := _combat(r)
	s.start()
	var hero := s.active
	var foe := s.battle.living(BattleTypes.Side.ENEMY)[0]
	var plan := foe.intents[0]
	plan.locked_tiles.clear()
	BelfryRules.telegraph(s.battle,plan,"row")
	assert_eq(plan.locked_tiles.size(),s.battle.cols_of(BattleTypes.Side.ALLY))
	var wes: BattleUnit = r.party[2]
	var holt: BattleUnit = r.party[1]
	var hp := hero.hp
	var wes_hp := wes.hp
	var holt_hp := holt.hp
	assert_true(s.battle.force_move(hero,Vector2i(2,2)))
	assert_true(s.battle.force_move(holt,Vector2i(2,1)))
	assert_eq(s.battle.intent_targets(foe,plan).size(),2)
	s.battle.run_enemy_turn(foe)
	assert_eq(hero.hp,hp)
	assert_lt(wes.hp,wes_hp)
	assert_lt(holt.hp,holt_hp)
	assert_eq(wes_hp - wes.hp,holt_hp - holt.hp)


func test_watcher_keeps_existing_locks_until_next_telegraph():
	var r = _run()
	r.progress.at = 7
	r.progress.enter()
	var s := _combat(r)
	s.start()
	var boss := s.battle.living(BattleTypes.Side.ENEMY)[0]
	var old := boss.intents[0].locked_tiles.duplicate()
	assert_true(old.size() in [3,4])
	boss.hp = 210
	assert_eq(boss.intents[0].locked_tiles,old)
	assert_false(boss.get_meta("fury_round"))
	s.battle.enemy_ai.make_intents(boss)
	assert_true(boss.get_meta("fury_round"))
	var cross := boss.intents[0]
	assert_eq(cross.locked_tiles.size(),6)
	for tile in cross.locked_tiles:
		assert_true(tile.x == cross.locked_cell.x or tile.y == cross.locked_cell.y)
	assert_true(boss.intents[1].locked_tiles.size() in [3,4])


func test_signature_cards_have_four_distinct_effects():
	for i in 4:
		var r = _run()
		var s := _combat(r)
		s.start()
		var actor: BattleUnit = r.party[i]
		var foes := s.battle.living(BattleTypes.Side.ENEMY)
		var target := foes[0]
		if i == 1 or i == 3:
			assert_true(s.battle.force_move(target,Vector2i(3,actor.cell.y)))
		if i == 0:
			assert_true(s.move(Vector2i(2,1)))
		if i == 2:
			s.battle.add_block(target,100)
		var hp := target.hp
		var other := foes[1].hp + foes[1].block
		var c := FirstFloor.special(i)
		actor.hand.append(c)
		actor.sp = 3
		var cards := actor.hand.size()
		assert_true(s.battle.play_card(actor,c,target))
		assert_lt(target.hp,hp)
		match i:
			0: assert_eq(actor.hand.size(),cards)
			1:
				for u in r.party:
					assert_eq(u.block,5)
			2: assert_eq(target.block,0)
			3: assert_eq(foes[1].hp + foes[1].block,other - 7)


func test_rest_preview_caps_health_and_skips_fallen():
	var r = _run()
	r.party[0].hp = 24
	r.party[1].hp -= 1
	r.party[2].hp = 0
	r.party[2].alive = false
	assert_eq(r.rest_amount(r.party[0]),22)
	assert_eq(r.rest_amount(r.party[1]),1)
	assert_eq(r.rest_amount(r.party[2]),0)
	assert_eq(r.rest_amount(r.party[3]),0)
	r.rest_party()
	assert_eq(r.party[0].hp,46)
	assert_eq(r.party[1].hp,96)
	assert_eq(r.party[2].hp,0)


func test_audio_files_decode():
	var tracks := preload("res://Scripts/stage/expedition_sound.gd").MUSIC
	var effects := preload("res://Scripts/stage/expedition_sound.gd").FX
	assert_eq(tracks.size(),3)
	assert_eq(effects.size(),13)
	for key in tracks:
		assert_gt(tracks[key].get_length(),100.,key)
	for key in effects:
		assert_gt(effects[key].get_length(),0.02,key)
