extends Control
## 첫 원정 지도. 경로를 미리 본 뒤 확정하면 칸마다 등불을 지불한다.
## 상점·야영·이벤트는 칸을 소비하기 전까지 이 화면에서 처리한다.
const UI = preload("res://Scripts/stage/expedition_ui.gd")
const K := StageNode.Kind
const BOARD := preload("res://Scripts/stage/village_board.gd")
const LOC := ["START","BATTLE","EVENT","SHOP","BOSS","REST","ELITE","CRYSTAL","LOOT"]
const PAGE := Rect2(0,78,1488,837)
var p: StageProgress
var run: FirstFloor
var body: Control
var board: BOARD
var wave := false
var token: AnimatedSprite2D
var route: Array[int] = []
var focus := -1
var busy := false
var mode := "travel"
var deck_user := 0
var message := ""
var info: Control
var vista: Node2D
const SITE = preload("res://Scripts/stage/expedition_site.gd")


func _ready() -> void:
	if not StageRun.expedition:
		StageRun.start_request(StageRun.first_request())
		return
	p = StageRun.progress
	run = StageRun.expedition
	UI.panel(self,Rect2(0,0,1920,1080),Color("100f1c"),Color("241d2e"))
	board = BOARD.new()
	UI.place(self,board,PAGE)
	board.build(p,_title,select_site)
	UI.label(self,tr("UI_HB_FLOOR"),Rect2(34,8,800,62),24,UI.GOLD)
	UI.label(self,tr("UI_HB_BELL"),Rect2(1190,8,255,62),25,UI.PAPER,true)
	var living := StageRun.living_party()
	var lead: String = living[0].data.get_meta("skin") if living else "protagonist"
	token = CrewArt.actor(self,lead,_point(p.at)+Vector2(0,25),2.)
	token.z_index = 3
	body = Control.new()
	UI.place(self,body,Rect2(0,0,1920,1080))
	if p.can_purify():
		var crystal := StageRun.EXPLORE.crystal_of(p.current().zone)
		StageRun.purify()
		wave = true
		message = tr("UI_HB_ZONE") % crystal.loc_name()
		StageRun.sound.play("chime",-10.)
	if run.fights > 0 and run.charm == "" and not p.is_finished():
		mode = "charm"
		StageRun.sound.play("bell",-12.)
	if p.is_finished():
		mode = "clear"
		StageRun.sound.play("bell",-8.)
	_select_default()
	_refresh()


func _point(i: int) -> Vector2:
	var v := Vector2(p.nodes[i].cell)
	return PAGE.position + v


func _title(i: int) -> String:
	var n := p.nodes[i]
	if i == FirstFloor.VIGIL:
		return tr("UI_HB_VIGIL")
	if i == FirstFloor.FORGE:
		return tr("UI_HB_FORGE")
	if n.kind == K.CRYSTAL:
		return StageRun.EXPLORE.crystal_of(n.zone).loc_name()
	return tr("UI_HB_" + LOC[n.kind])


func _select_default() -> void:
	focus = p.at
	route.clear()
	if mode != "travel":
		return
	# 정화로 옆 전투가 사라지면 이미 지나온 발판 너머의 새 목적지까지 제안한다.
	var options := p.reachable()
	var best := INF
	for i in options:
		var n := p.nodes[i]
		if n.is_open() or (n.kind==K.BOSS and run.seals(p)==0):
			continue
		var path := p.route_to(i)
		var distance := float(path.size())
		for j in path:
			distance += p.lamp_cost(j)
		if n.kind==K.BOSS and p.current().kind==K.CRYSTAL:
			distance = 0.
		if distance<best:
			best = distance
			focus = i
			route = path


## 선택한 칸과 이동 경로를 표시한다. 진행 중인 선택은 다른 칸으로 건너뛰지 못한다.
func select_site(i: int) -> void:
	if busy or mode != "travel" or i < 0 or i >= p.nodes.size():
		return
	message = ""
	focus = i
	route = p.route_to(i)
	if p.nodes[i].kind == K.BOSS and run.seals(p) == 0:
		route.clear()
	_refresh()
	StageRun.sound.play("click",-16.)


func _refresh() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var kind := "rest" if mode == "upgrade" and p.at!=FirstFloor.FORGE else mode
	if vista and kind != vista.kind:
		vista.queue_free()
		vista = null
	if kind in ["shop","rest","charm"] and not vista:
		vista = SITE.new()
		vista.kind = kind
		vista.stock = run.shop
		add_child(vista)
		move_child(vista,body.get_index())
		vista.modulate.a = 0.
		create_tween().tween_property(vista,"modulate:a",1.,.25)
	board.visible = vista == null
	token.visible = board.visible
	board.refresh(focus,route,not busy and mode=="travel",run.seals(p)>0,wave)
	wave = false
	# 하단 일행 패널. 실제 덱과 남은 체력을 확인할 수 있다.
	for i in StageRun.party.size():
		var u := StageRun.party[i]
		var x := 18+i*367
		var plate := UI.button(body,"",Rect2(x,930,350,130),_inspect.bind(i),UI.JADE if u.alive else UI.RED)
		plate.disabled = mode != "travel"
		var face := CrewArt.actor(plate,FirstFloor.KEYS[i],Vector2(61,119),2)
		face.modulate.a = 1. if u.alive else .38
		UI.label(plate,u.data.loc_name(),Rect2(123,11,220,39),21)
		var cap := u.get_stat(BattleTypes.Stat.HP)
		UI.panel(plate,Rect2(123,58,201,8),Color("483442"),Color.TRANSPARENT)
		if u.hp>0:
			UI.panel(plate,Rect2(123,58,201.*u.hp/cap,8),UI.JADE,Color.TRANSPARENT)
		UI.label(plate,"%d / %d    ·    " % [u.hp,cap] + tr("UI_HB_DECK") % u.run_deck.size(),Rect2(123,75,225,36),16,UI.DIM)
	info = UI.panel(body,Rect2(1491,12,417,1056),Color("191625"),UI.RIM)
	var tag := "H & B    /    01"
	if run.charm != "":
		tag += "   ◆   " + tr("UI_HB_" + run.charm.to_upper())
	UI.label(info,tag,Rect2(24,15,372,38),17,UI.GOLD)
	UI.label(info,tr("UI_HB_LAMP").format({"lamp":p.lamp,"erosion":p.erosion,"stones":StageRun.wallet.shards}),Rect2(24,60,380,43),19)
	UI.label(info,tr("UI_HB_SEALS") % run.seals(p),Rect2(24,117,355,42),21,UI.JADE)
	for i in StageRun.EXPLORE.crystals.size():
		var c := StageRun.EXPLORE.crystals[i]
		var done := p.is_purified(c.zone)
		var effect := tr("UI_HB_CLEAN") if done else tr(["UI_HB_IRON","UI_HB_MUTE","UI_HB_WRATH"][i])
		var label := UI.label(info,("✓  " if done else "◆  ")+c.loc_name(),Rect2(25,165+i*40,192,36),17,UI.JADE if done else BOARD.SEAL_COLORS[c.zone])
		var value := UI.label(info,effect,Rect2(204,165+i*40,184,36),16,UI.JADE if done else UI.PAPER)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for part in [label,value]:
			part.tooltip_text = c.loc_effect() if not done else tr("UI_HB_CLEAN")
			part.mouse_filter = MOUSE_FILTER_PASS
	var text := tr("UI_HB_GOAL") if run.seals(p)==0 else tr("UI_HB_OPEN")
	_para(tr("UI_HB_PAYINFO") if mode == "clear" else text,294,98,17)
	UI.panel(info,Rect2(23,396,369,2),UI.RIM,UI.RIM)
	if mode == "charm":
		_head(tr("UI_HB_CHARM"))
		_para(tr("UI_HB_KEEP"),475,64,17)
		for i in BelfryRules.CHARMS.size():
			var id: String = BelfryRules.CHARMS[i]
			var key := "UI_HB_" + id.to_upper()
			var y := 550 + i*155
			var accent: Color = [UI.JADE,UI.GOLD,UI.RED][i]
			var pick := _action(tr(key),y,_choose.bind(id),accent,56)
			var x := 312 + i*432
			var plate := UI.button(body,str(i+1)+"    "+tr(key),Rect2(x-162,804,324,60),_choose.bind(id),accent,22)
			plate.tooltip_text = tr(key + "_TEXT")
			# 그림을 클릭해도 아래의 이름표와 같은 선택이다.
			var icon := Button.new()
			UI.place(body,icon,Rect2(x-168,271,336,515))
			icon.flat = true
			icon.focus_mode = Control.FOCUS_NONE
			icon.mouse_filter = Control.MOUSE_FILTER_STOP
			icon.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			icon.tooltip_text = plate.tooltip_text
			icon.pressed.connect(_choose.bind(id))
			for style in ["normal","hover","pressed"]:
				icon.add_theme_stylebox_override(style,StyleBoxEmpty.new())
			icon.mouse_entered.connect(func(): plate.grab_focus())
			pick.tooltip_text = tr(key + "_TEXT")
			_para(tr(key + "_TEXT"),y+58,84,17)
	elif mode == "travel":
		_travel_panel()
	elif mode == "shop":
		_pond()
	elif mode == "rest":
		_head(tr("UI_HB_REST"))
		_para(tr("UI_HB_RESTNOTE"),493,100)
		var total := 0
		var y := 596
		for u in StageRun.party:
			var heal := StageRun.rest_amount(u)
			total += heal
			_para(u.data.loc_name(),y,40,17)
			var line := "%d  →  %d HP" % [u.hp,u.hp + heal] if u.alive else "—"
			var amount := _para(line,y,40,17,UI.JADE if heal > 0 else UI.DIM)
			amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			y += 42
		var recover := _action(tr("UI_HB_HEAL"),796,_heal)
		recover.disabled = busy or total == 0
		_action(tr("UI_HB_TEMPER"),868,_options.bind("upgrade"),UI.JADE)
	elif mode == "event":
		_event_panel()
	elif mode in ["upgrade","deck"]:
		_deck()
	elif mode == "bag":
		_bag()
	elif mode == "abort":
		_head(tr("UI_HB_LEAVE"))
		_para(tr("UI_HB_SURE"),500,100)
		_action(tr("UI_HB_CANCEL"),650,_options.bind("travel"))
		_action(tr("UI_HB_ABORT"),726,StageRun.leave_run,UI.RED)
	elif mode == "clear":
		_head(tr("UI_HB_CORE"))
		_para(tr("UI_HB_STATS").format({"wins":run.fights,"dodges":run.dodges,"cards":run.upgraded}),487,82)
		_para(tr("UI_HB_RECORD").format({"steps":run.moves,"spent":run.spent}),548,55,17)
		_para(tr("UI_HB_PAY") % (180+run.seals(p)*30),612,68,21,UI.GOLD)
		_action(tr("UI_HB_GATE" if run.tutorial else "UI_HB_HOME"),715,StageRun.finish_run,UI.JADE)
	if message != "":
		_para(message,887,62,16,UI.JADE)


func _head(title: String) -> void:
	UI.label(info,title,Rect2(24,417,375,56),27,UI.GOLD)


func _para(value: String,y: int,h: int,px:=18,c:=UI.PAPER) -> Label:
	var l := UI.label(info,value,Rect2(26,y,365,h),px,c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _action(value: String,y: int,fn: Callable,c:=UI.GOLD,h:=53) -> Button:
	var b := UI.button(info,value,Rect2(24,y,369,h),fn,c,17)
	b.disabled = busy
	return b


func _choose(key: String) -> void:
	if mode != "charm" or not run.choose_charm(StageRun.party,key):
		return
	StageRun.sound.play("chime",-12.)
	mode = "travel"
	_select_default()
	_refresh()


func _travel_panel() -> void:
	var n := p.nodes[focus]
	_head(_title(focus))
	var locked := n.kind == K.BOSS and run.seals(p)==0
	var hint := "MAPHELP"
	if not n.cleared:
		match n.kind:
			K.BOSS: hint = "LOCK" if locked else "VSBOSS"
			K.SHOP: hint = "PONDHINT"
			K.EVENT: hint = _event_hint(focus)
			K.ELITE: hint = "ELITE_NOTE"
			K.REST: hint = "RESTNOTE"
			K.LOOT: hint = "CACHE_NOTE"
			_: hint = "VS"
	var desc := tr("UI_HB_"+hint)
	if n.kind == K.CRYSTAL and not n.cleared:
		var remaining := p.battles_left(n.zone)
		var result := tr("UI_HB_BREAK") % remaining if remaining>0 else tr("UI_HB_CLEAR_ZONE")
		desc = tr("UI_HB_SWEEP_" + n.zone.to_upper()) + "\n" + StageRun.EXPLORE.crystal_of(n.zone).loc_effect() + "\n" + result
	_para(desc,481,132)
	var cost := 0
	for i in route:
		cost += p.lamp_cost(i)
	var caption := tr("UI_HB_DONE") if focus == p.at else tr("UI_HB_BLOCKED")
	if not route.is_empty():
		caption = tr("UI_HB_ROUTE").format({"steps":route.size(),"cost":mini(cost,p.lamp),"risk":maxi(0,cost-p.lamp)})
	if locked:
		caption = tr("UI_HB_SEALED")
	_para(caption,622,52,17,UI.RED if cost>p.lamp or locked else UI.JADE)
	var go := _action(tr("UI_HB_FIGHT" if n.is_battle() and not n.cleared else "UI_HB_WALK"),699,travel,UI.JADE,65)
	go.disabled = busy or route.is_empty() or locked
	var extra := tr("UI_HB_OVER")
	if not n.cleared and n.is_battle():
		extra = tr("UI_HB_PRIZE") % run.encounter_at(focus,p).shard_reward
		if n.kind==K.BOSS:
			extra = tr("UI_HB_PAY") % (180+run.seals(p)*30)
	if cost>p.lamp:
		extra = tr("UI_HB_OVER")
	_para(extra,787,88,16,UI.DIM)
	var bag := UI.button(info,tr("UI_HB_BAG") % StageRun.inventory.items.size(),Rect2(24,966,190,54),_options.bind("bag"))
	bag.disabled = busy
	UI.button(info,tr("UI_HB_LEAVE"),Rect2(225,966,168,54),_options.bind("abort"),UI.RED,17).disabled = busy


## 도착한 칸에서만 전투와 선택을 연다. 이전 경로를 재사용하지 않는다.
func travel() -> void:
	if busy or mode != "travel" or (p.nodes[focus].kind == K.BOSS and run.seals(p)==0):
		return
	var path := p.route_to(focus)
	if path.is_empty():
		return
	busy = true
	_refresh()
	for i in path:
		p.step(i)
		token.flip_h = token.position.x > _point(i).x
		var walk := create_tween()
		walk.tween_property(token,"position",_point(i)+Vector2(0,25),.26).set_trans(Tween.TRANS_SINE)
		await walk.finished
		StageRun.sound.play("step",-13.,.84)
	var n := p.current()
	if not n.is_open() and n.is_battle():
		StageRun.enter_current()
		return
	busy = false
	if n.is_open():
		_select_default()
	elif n.kind == K.LOOT:
		message = tr("UI_HB_FUEL") % StageRun.EXPLORE.loot_lamp if StageRun.pick_loot() else tr("UI_HB_FRESH") % StageRun.EXPLORE.loot_shards
		_select_default()
	else:
		p.enter()
		match n.kind:
			K.SHOP: _make_stock()
			K.REST: mode = "rest"
			K.EVENT: mode = "event"
	_refresh()


func _options(next: String) -> void:
	if busy:
		return
	mode = next
	message = ""
	_refresh()


func _complete(note: String) -> void:
	if not p.entering:
		return
	p.complete()
	mode = "travel"
	message = note
	run.shop = null
	_select_default()
	_refresh()
	StageRun.sound.play("glass",-14.)


func _event_hint(index: int) -> String:
	match index:
		FirstFloor.VIGIL: return "VIGIL_NOTE"
		FirstFloor.FORGE: return "FORGE_NOTE"
	return "BEAST"


# 예배당·대장간·무너진 돌담은 각각 다른 자원을 주고받는다.
func _event_panel() -> void:
	_head(_title(p.at))
	_para(tr("UI_HB_"+_event_hint(p.at)),483,150)
	if p.at == FirstFloor.VIGIL:
		var u := run.patient(StageRun.party)
		var name_text := u.data.loc_name() if u else tr("UI_HB_HEALTHY")
		var heal := _action(tr("UI_HB_MEND") % name_text,654,_mend,UI.JADE)
		heal.disabled = not u or not StageRun.wallet.can_pay(FirstFloor.VIGIL_COST)
	elif p.at == FirstFloor.FORGE:
		var forge := _action(tr("UI_HB_FORGE_SP"),654,_options.bind("upgrade"))
		forge.disabled = p.lamp < FirstFloor.FORGE_COST
		_action(tr("UI_HB_GIFT"),726,_gift,UI.JADE).disabled = StageRun.inventory.is_full()
		_action(tr("UI_HB_PASS"),798,_complete.bind(""))
		return
	else:
		_action(tr("UI_HB_SEARCH"),654,_event.bind(true),UI.RED)
	_action(tr("UI_HB_DETOUR"),726,_event.bind(false),UI.JADE)


func _mend() -> void:
	if mode=="event" and p.at==FirstFloor.VIGIL and run.mend(StageRun.party,StageRun.wallet):
		_complete(tr("UI_HB_MENDED"))


func _gift() -> void:
	if mode=="event" and p.at==FirstFloor.FORGE and StageRun.inventory.add(FirstFloor.SHIELD):
		_complete(FirstFloor.SHIELD.loc_name())


func _event(search: bool) -> void:
	if mode != "event":
		return
	if search:
		StageRun.event_take_shards()
		_complete(tr("UI_HB_FRESH") % StageRun.EXPLORE.event_shards)
	else:
		StageRun.event_take_lamp()
		_complete(tr("UI_HB_FUEL") % StageRun.EXPLORE.event_lamp)


func _heal() -> void:
	if mode == "rest":
		StageRun.rest_party()
		_complete(tr("UI_HB_CAMPDONE"))


func _inspect(index: int) -> void:
	deck_user = index
	_options("deck")


func _deck() -> void:
	var u := StageRun.party[deck_user]
	var upgrade := mode == "upgrade"
	_head(tr("UI_HB_TEMPER") if upgrade else u.data.loc_name())
	for i in StageRun.party.size():
		var b := UI.button(info,str(i+1),Rect2(25+93*i,489,82,43),_switch.bind(i),UI.JADE if i==deck_user else UI.GOLD)
		b.tooltip_text = StageRun.party[i].data.loc_name()
	_para(u.data.loc_name() + "   ·   " + tr("UI_HB_DECK") % u.run_deck.size(),537,44,18)
	var scroll := ScrollContainer.new()
	UI.place(info,scroll,Rect2(24,591,375,326))
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	var list := VBoxContainer.new()
	scroll.add_child(list)
	for i in u.run_deck.size():
		var card := u.run_deck[i]
		var b := UI.button(list,"%d SP     %s" % [card.sp,card.loc_name()],Rect2(),_temper.bind(i),UI.PAPER,17)
		b.custom_minimum_size = Vector2(337,44)
		b.tooltip_text = card.loc_description()
		b.disabled = not upgrade or card.sp<=0 or not u.alive or card.has_meta("tempered")
	_action(tr("UI_HB_BACK"),963,_options.bind(_upgrade_back() if upgrade else "travel"))


func _switch(i: int) -> void:
	deck_user = i
	_refresh()


func _upgrade_back() -> String:
	return "event" if p.at == FirstFloor.FORGE else "rest"


func _temper(i: int) -> void:
	if mode!="upgrade":
		return
	var u := StageRun.party[deck_user]
	var done := run.forge(p,u,i) if p.at==FirstFloor.FORGE else run.temper(u,i)
	if done:
		_complete(tr("UI_HB_POWER") % u.run_deck[i].loc_name())


func _make_stock() -> void:
	mode = "shop"
	var data := ShopData.new()
	data.item_price = 25
	data.card_price = 35
	var rng := RandomNumberGenerator.new()
	rng.seed = run.seed_value + p.at
	run.shop = Shop.new(data,StageRun.living_party(),StageRun.wallet,StageRun.inventory,[],StageRun.item_pool(),rng)
	for i in 2:
		var u := run.shop.party[(i + p.at) % run.shop.party.size()]
		run.shop.cards.append(FirstFloor.special(FirstFloor.KEYS.find(u.data.get_meta("skin"))))
		run.shop.card_owners.append(u)


func _pond() -> void:
	_head(tr("UI_HB_SHOP"))
	_para(tr("UI_HB_STONES"),471,86,16)
	var shop := run.shop
	for i in shop.items.size():
		var item := shop.items[i]
		if item:
			var b := _action("%s    ·    %d" % [item.loc_name(),shop.data.item_price],567+i*59,_buy.bind(i,false),UI.JADE,49)
			b.tooltip_text = item.loc_description()
			b.disabled = StageRun.inventory.is_full() or not StageRun.wallet.can_pay(shop.data.item_price)
	for i in shop.cards.size():
		var card := shop.cards[i]
		if card:
			var b := _action("%s    ·    %d" % [card.loc_name(),shop.data.card_price],752+i*59,_buy.bind(i,true),UI.GOLD,49)
			b.tooltip_text = shop.card_owners[i].data.loc_name()+"  ·  "+card.loc_description()
			b.disabled = not StageRun.wallet.can_pay(shop.data.card_price)
	_action(tr("UI_HB_EXITPOND"),965,_complete.bind(""))


func _buy(i: int,card: bool) -> void:
	if mode != "shop":
		return
	var shop := run.shop
	var value: Resource = shop.cards[i] if card else shop.items[i]
	if not value:
		return
	var before := StageRun.wallet.shards
	var bought := shop.buy_card(i) if card else shop.buy_item(i)
	if bought:
		vista.ripple = 1.
		run.spent += before - StageRun.wallet.shards
		message = tr("UI_HB_BOUGHT") % value.loc_name()
		_refresh()
		StageRun.sound.play("droplet",-10.)


func _bag() -> void:
	_head(tr("UI_HB_BAG") % StageRun.inventory.items.size())
	_para(tr("UI_HB_BAGNOTE") if StageRun.inventory.items else tr("UI_HB_EMPTY"),486,89,17)
	for i in StageRun.inventory.items.size():
		var item := StageRun.inventory.items[i]
		var l := _para(item.loc_name(),590+i*65,54,17)
		l.tooltip_text = item.loc_description()
		l.mouse_filter = MOUSE_FILTER_PASS
		UI.button(info,tr("UI_HB_DROP"),Rect2(279,598+i*65,111,43),_discard.bind(i),UI.RED,16)
	_action(tr("UI_HB_BACK"),965,_options.bind("travel"))


func _discard(i: int) -> void:
	StageRun.inventory.remove_at(i)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if busy or not p or not event is InputEventKey or not event.pressed or event.echo:
		return
	if mode == "charm" and event.keycode in [KEY_1, KEY_2, KEY_3]:
		_choose(BelfryRules.CHARMS[event.keycode - KEY_1])
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_ESCAPE:
		if mode in ["bag","deck","abort"]:
			_options("travel")
		elif mode == "upgrade":
			_options(_upgrade_back())
	elif mode == "travel":
		if event.keycode in [KEY_LEFT,KEY_RIGHT]:
			var choices := p.reachable()
			if not choices.is_empty():
				select_site(choices[wrapi(choices.find(focus)+(1 if event.keycode==KEY_RIGHT else -1),0,choices.size())])
		elif event.keycode == KEY_ENTER:
			travel()
		elif event.keycode == KEY_TAB:
			_options("bag")
