extends Control
## 첫 원정 지도. 경로를 미리 본 뒤 확정하면 칸마다 등불을 지불한다.
## 상점·야영·이벤트는 칸을 소비하기 전까지 이 화면에서 처리한다.
const UI = preload("res://Scripts/stage/expedition_ui.gd")
const K := StageNode.Kind
const ICON := ["◆","⚔","?","≈","✦","✚","⚔","♦","✧"]
const SITE_COLORS := [UI.GOLD,UI.RED,UI.GOLD,Color("88d9ff"),Color("e7acff"),UI.JADE,UI.RED,Color("ccaeff"),UI.GOLD]
const LOC := ["START","BATTLE","EVENT","SHOP","BOSS","REST","ELITE","CRYSTAL","LOOT"]
const PAGE := Rect2(0,78,1488,837)
var p: StageProgress
var run: FirstFloor
var body: Control
var layer: Control
var token: AnimatedSprite2D
var route: Array[int] = []
var focus := -1
var busy := false
var mode := "travel"
var sites: Array[Button] = []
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
	var photo := UI.picture(self,preload("res://Art/expedition/village.png"),PAGE)
	photo.modulate = Color(.84,.84,.93)
	layer = Control.new()
	UI.place(self,layer,Rect2(0,0,1920,1080))
	layer.draw.connect(_roads)
	UI.label(self,tr("UI_HB_FLOOR"),Rect2(34,8,800,62),24,UI.GOLD)
	UI.label(self,tr("UI_HB_BELL"),Rect2(1190,8,255,62),25,UI.PAPER,true)
	for i in p.nodes.size():
		var node := p.nodes[i]
		var c := SITE_COLORS[node.kind] as Color
		var b := UI.button(self,ICON[node.kind],Rect2(_point(i)-Vector2(31,31),Vector2(62,62)),select_site.bind(i),c,29)
		b.tooltip_text = _title(i)
		b.add_theme_stylebox_override("normal",UI.box(Color("161326f5"),c,3))
		sites.append(b)
		var l := UI.label(b,_title(i),Rect2(-71,65,204,33),17,c,true)
		l.add_theme_stylebox_override("normal",UI.box(Color("100e1ce0"),Color("493649")))
	var living := StageRun.living_party()
	var lead: String = living[0].data.get_meta("skin") if living else "protagonist"
	token = CrewArt.actor(self,lead,_point(p.at)-Vector2(0,24),2.)
	body = Control.new()
	UI.place(self,body,Rect2(0,0,1920,1080))
	if p.can_purify():
		var crystal := StageRun.EXPLORE.crystal_of(p.current().zone)
		StageRun.purify()
		message = tr("UI_HB_ZONE") % crystal.loc_name()
		UI.tone(self,880,.56)
	if p.is_finished():
		mode = "clear"
		UI.tone(self,988,.7)
	_select_default()
	_refresh()


func _point(i: int) -> Vector2:
	var v := Vector2(p.nodes[i].cell)
	return (PAGE.position + v * PAGE.size / Vector2(1672,941)).round()


func _title(i: int) -> String:
	var n := p.nodes[i]
	if n.kind == K.CRYSTAL:
		return StageRun.EXPLORE.crystal_of(n.zone).loc_name()
	return tr("UI_HB_" + LOC[n.kind])


func _roads() -> void:
	for pair in FirstFloor.ROADS:
		var a := _point(pair[0])
		var b := _point(pair[1])
		var clear := p.nodes[pair[0]].is_open() and p.nodes[pair[1]].is_open()
		layer.draw_line(a,b,Color("100b24cd"),7,true)
		layer.draw_dashed_line(a,b,UI.JADE if clear else Color("e7c990b0"),3,10,true)
	var prev := p.at
	for to in route:
		layer.draw_line(_point(prev),_point(to),UI.GOLD,5,true)
		prev = to


func _select_default() -> void:
	focus = p.at
	route.clear()
	if mode != "travel":
		return
	for i in p.current().links:
		if not p.nodes[i].is_open() and (p.nodes[i].kind != K.BOSS or run.seals(p)>0):
			focus = i
			route = p.route_to(i)
			break


## 선택한 칸과 이동 경로를 표시한다. 진행 중인 선택은 다른 칸으로 건너뛰지 못한다.
func select_site(i: int) -> void:
	if busy or mode != "travel" or i < 0 or i >= p.nodes.size():
		return
	message = ""
	focus = i
	route = p.route_to(i)
	_refresh()
	UI.tone(self,493,.13)


func _refresh() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var kind := "rest" if mode == "upgrade" else mode
	if vista and kind != vista.kind:
		vista.queue_free()
		vista = null
	if kind in ["shop","rest"] and not vista:
		vista = SITE.new()
		vista.kind = kind
		vista.stock = run.shop
		add_child(vista)
		move_child(vista,body.get_index())
		vista.modulate.a = 0.
		create_tween().tween_property(vista,"modulate:a",1.,.25)
	layer.queue_redraw()
	for i in sites.size():
		var n := p.nodes[i]
		var button := sites[i]
		button.disabled = busy or mode != "travel"
		button.text = "✓" if n.cleared else ICON[n.kind]
		button.modulate = Color.WHITE if i==focus or i==p.at or not p.route_to(i).is_empty() else Color(.77,.72,.86,.92)
		var color: Color = UI.GOLD if i == focus else (UI.JADE if n.cleared else SITE_COLORS[n.kind])
		var style := UI.box(Color("553243") if i == focus else Color("141126"),color,4 if i == focus else 2)
		style.set_corner_radius_all(28)
		button.add_theme_stylebox_override("normal",style)
		button.add_theme_stylebox_override("disabled",style)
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
	UI.label(info,"H & B    /    01",Rect2(24,15,230,38),17,UI.GOLD)
	UI.label(info,tr("UI_HB_LAMP").format({"lamp":p.lamp,"erosion":p.erosion,"stones":StageRun.wallet.shards}),Rect2(24,60,380,43),19)
	UI.label(info,tr("UI_HB_SEALS") % run.seals(p),Rect2(24,117,355,42),21,UI.JADE)
	for i in StageRun.EXPLORE.crystals.size():
		var c := StageRun.EXPLORE.crystals[i]
		var done := p.is_purified(c.zone)
		var label := UI.label(info,("✓  " if done else "◆  ")+c.loc_name(),Rect2(25,165+i*40,357,36),17,UI.JADE if done else UI.GOLD)
		label.tooltip_text = c.loc_effect()
		label.mouse_filter = MOUSE_FILTER_PASS
	var text := tr("UI_HB_GOAL") if run.seals(p)==0 else tr("UI_HB_OPEN")
	_para(tr("UI_HB_PAYINFO") if mode == "clear" else text,294,98,17)
	UI.panel(info,Rect2(23,396,369,2),UI.RIM,UI.RIM)
	if mode == "travel":
		_travel_panel()
	elif mode == "shop":
		_pond()
	elif mode == "rest":
		_head(tr("UI_HB_REST"))
		_para(tr("UI_HB_RESTNOTE"),493,100)
		_action(tr("UI_HB_HEAL"),630,_heal)
		_action(tr("UI_HB_TEMPER"),700,_options.bind("upgrade"),UI.JADE)
	elif mode == "event":
		_head(tr("UI_HB_EVENT"))
		_para(tr("UI_HB_BEAST"),492,130)
		_action(tr("UI_HB_SEARCH"),654,_event.bind(true),UI.RED)
		_action(tr("UI_HB_DETOUR"),726,_event.bind(false),UI.JADE)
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


func _travel_panel() -> void:
	var n := p.nodes[focus]
	_head(_title(focus))
	var locked := n.kind == K.BOSS and run.seals(p)==0
	var hint := "MAPHELP"
	if not n.cleared:
		match n.kind:
			K.BOSS: hint = "LOCK" if locked else "VSBOSS"
			K.SHOP: hint = "PONDHINT"
			K.EVENT: hint = "BEAST"
			K.REST: hint = "RESTNOTE"
			K.LOOT: hint = "LOOTHELP"
			_: hint = "VS"
	var desc := tr("UI_HB_"+hint)
	if n.kind == K.CRYSTAL and not n.cleared:
		desc = StageRun.EXPLORE.crystal_of(n.zone).loc_effect()
	_para(desc,481,132)
	var cost := 0
	for i in route:
		cost += p.lamp_cost(i)
	var caption := tr("UI_HB_DONE") if focus == p.at else tr("UI_HB_BLOCKED")
	if not route.is_empty():
		caption = tr("UI_HB_ROUTE").format({"steps":route.size(),"cost":mini(cost,p.lamp),"risk":maxi(0,cost-p.lamp)})
	_para(caption,622,52,17,UI.RED if cost>p.lamp else UI.JADE)
	var go := _action(tr("UI_HB_FIGHT" if n.is_battle() and not n.cleared else "UI_HB_WALK"),699,travel,UI.JADE,65)
	go.disabled = busy or route.is_empty() or locked
	_para(tr("UI_HB_OVER"),787,88,16,UI.DIM)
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
		walk.tween_property(token,"position",_point(i)-Vector2(0,24),.26).set_trans(Tween.TRANS_SINE)
		await walk.finished
		UI.tone(self,440,.11)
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
	UI.tone(self,739,.34)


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
	_action(tr("UI_HB_BACK"),963,_options.bind("rest" if upgrade else "travel"))


func _switch(i: int) -> void:
	deck_user = i
	_refresh()


func _temper(i: int) -> void:
	var u := StageRun.party[deck_user]
	if mode == "upgrade" and run.temper(u,i):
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
		UI.tone(self,988,.5)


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
	if event.keycode == KEY_ESCAPE:
		if mode in ["bag","deck","abort"]:
			_options("travel")
		elif mode == "upgrade":
			_options("rest")
	elif mode == "travel":
		if event.keycode in [KEY_LEFT,KEY_RIGHT]:
			var choices := p.reachable()
			if not choices.is_empty():
				select_site(choices[wrapi(choices.find(focus)+(1 if event.keycode==KEY_RIGHT else -1),0,choices.size())])
		elif event.keycode == KEY_ENTER:
			travel()
		elif event.keycode == KEY_TAB:
			_options("bag")
