extends Control
## 폐촌의 길과 육각 발판. 기존 StageNodeView 그림을 쓰고 길 사이에는 빈 공간을 남긴다.
const TILE := preload("res://Scenes/ui/stage_map/stage_node_view.tscn")
const UI = preload("res://Scripts/stage/expedition_ui.gd")
const K := StageNode.Kind
const COLORS := [UI.GOLD,UI.RED,UI.GOLD,Color("86d7ff"),Color("f297ec"),UI.JADE,UI.RED,Color("ceacff"),UI.GOLD]
const SEAL_COLORS := {"west":Color("8ec6ff"),"east":Color("ff8f87"),"north":Color("cba1ff")}
var p: StageProgress
var views: Array[StageNodeView] = []
var buttons: Array[Button] = []
var names: Array[Label] = []
var path: Array[int] = []
var chosen := -1
var hover := -1
var ready_core := false


## 노드와 겹치는 투명한 버튼만 입력을 받는다. 발판 밖은 빈 바탕이다.
func build(progress: StageProgress, title: Callable, select: Callable) -> void:
	p = progress
	for i in p.nodes.size():
		var n := p.nodes[i]
		var point := Vector2(n.cell)
		var view: StageNodeView = TILE.instantiate()
		add_child(view)
		view.position = point
		view.set_node(n,81. if n.kind==K.BOSS else 61.,"")
		view.get_node("%Tile").z_index = 0
		view.get_node("%NameLabel").hide()
		_decorate(view,n,i)
		view.get_node("%Fog").hide()
		view.get_node("%Icons").z_index = 1
		view.fade_time = .26
		view.void_color = Color("382745") if n.kind==K.BOSS else Color("282540")
		view.pure_color = Color("143e42")
		views.append(view)
		var b := Button.new()
		add_child(b)
		b.position = point - Vector2(63,62)
		b.size = Vector2(126,135)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.flat = true
		for key in ["normal","hover","pressed","disabled","focus"]:
			b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
		b.pressed.connect(select.bind(i))
		b.mouse_entered.connect(_highlight.bind(i))
		b.mouse_exited.connect(_highlight.bind(-1))
		buttons.append(b)
		var ink: Color = SEAL_COLORS[n.zone] if n.kind==K.CRYSTAL else COLORS[n.kind]
		var label := UI.label(self,title.call(i),Rect2(point+Vector2(-129,67 if n.kind==K.BOSS else 53),Vector2(258,30)),18,ink,true)
		label.add_theme_constant_override("outline_size",8)
		label.z_index = 2
		names.append(label)


# 결정마다 효과 목록과 색을 맞춘다. 수호자가 없는 정예 칸은 왕관 쓴 사냥개다.
func _decorate(view: StageNodeView,n: StageNode,i: int) -> void:
	var icons := view.get_node("%Icons")
	for child in icons.get_children():
		if child is AnimatedSprite2D:
			child.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	match n.kind:
		K.CRYSTAL:
			var tint: Color = SEAL_COLORS[n.zone]
			var gem := icons.get_node("Crystal") as Node2D
			gem.position.y = 10
			gem.scale = Vector2(.9,.9)
			gem.get_node("Body").color = tint
			gem.get_node("Shade").color = tint.darkened(.35)
			gem.get_node("Light").color = tint.lightened(.6)
		K.ELITE,K.BATTLE:
			var beast := view.get_node("%Elite" if n.kind==K.ELITE else "%Battle") as AnimatedSprite2D
			beast.sprite_frames = CrewArt.frames("void_hound")
			beast.offset = Vector2(0,-32)
			beast.position = Vector2(0,28)
			beast.scale = Vector2(1.18,1.18)
			beast.modulate = Color(1.6,1.5,1.75)
			beast.play(&"idle")
			if n.kind == K.ELITE:
				beast.modulate = Color(1.95,1.35,1.15)
				var crown := PackedStringArray(["...G...","G..G..G","GGGGGGG",".ooooo."])
				_emblem(icons,crown,-35)
		K.EVENT:
			icons.get_node("Event").hide()
			var art := PackedStringArray([".........ooo.","..GGG....GoG.","..oso..GGGoo.",".GGGGG.ooooo.",".ooso...GGGGG","GooGG..ooosoG","ooooo.soooooo","sssssssssssss"])
			if i==FirstFloor.VIGIL:
				art = PackedStringArray([".....G.....","....GGG....",".....G.....",".....c.....","....ccc....","...ccccs...","..cccccss..",".cccccccss.","cccccGcccss",".cccGGGc.s.",".ccccGcccs.",".ccc...ccs.",".ccc...ccs."])
			elif i==FirstFloor.FORGE:
				art = PackedStringArray(["........o....",".....o..oo...","....oo.oGo...","....oGGGGo...",".....oGGo....","ccccccccccccc",".sscccccccccs","...sssssssss.",".....sss.....","....scccs....","...scccccs...","..sssssssss.."])
			_emblem(icons,art,0)


func _emblem(parent: Node, art: PackedStringArray, y: int) -> void:
	var palette := {"G":UI.GOLD,"o":Color("e98550"),"c":Color("d5cdea"),"s":Color("8773a5")}
	var icon := Node2D.new()
	parent.add_child(icon)
	icon.position = Vector2(-2*art[0].length(),y-2*art.size())
	icon.draw.connect(func():
		for row in art.size():
			for col in art[row].length():
				var key := art[row][col]
				if palette.has(key):
					icon.draw_rect(Rect2(col*4,row*4,4,4),palette[key]))


## 1. 정화된 지대, 현재 위치와 도달 가능 여부를 구분한다. 2. 정화 시 바깥으로 퍼뜨린다.
func refresh(focus: int, route: Array[int], enabled: bool, core_open: bool, wave := false) -> void:
	chosen = focus
	path = route.duplicate()
	ready_core = core_open
	for i in views.size():
		var n := p.nodes[i]
		var v := views[i]
		var pure := p.is_purified(n.zone)
		var unlocked := n.kind != K.BOSS or core_open
		var reach := unlocked and (i==p.at or not p.route_to(i).is_empty())
		var delay := Vector2(n.cell).distance_to(p.current().cell)/1100. if wave and n.zone==p.current().zone else 0.
		v.reach_color = UI.JADE if pure or n.cleared else UI.GOLD
		v.edge_color = Color("665482")
		v.show_state(true,pure,reach,delay)
		if delay>0:
			v.pop(delay)
		v.modulate = Color.WHITE if reach else Color(.83,.79,.93)
		if n.kind==K.BOSS:
			var eye := v.get_node("%Icons/Boss") as Node2D
			eye.modulate = Color.WHITE if unlocked else Color(.8,.72,.88)
			eye.get_node("Eye").scale.y = 1. if unlocked else .32
			eye.get_node("Eye").width = 4. if unlocked else 10.
			eye.get_node("Pupil").visible = unlocked
		buttons[i].disabled = not enabled
	_highlight(-1)


func _highlight(i: int) -> void:
	hover = i
	for j in views.size():
		var n := p.nodes[j]
		var on := j==i or j==chosen
		var v := views[j]
		v.show_path(on or j in path)
		if on:
			v.get_node("%Edge").default_color = UI.PAPER if j==i else UI.GOLD
		else:
			v.get_node("%Edge").default_color = v.reach_color if v.reachable else v.edge_color
		names[j].visible = on or (not n.cleared and (v.reachable or n.kind in [K.CRYSTAL,K.BOSS]))
		if n.cleared and j==p.at and not on:
			names[j].visible = false
	queue_redraw()


func _draw() -> void:
	if not p:
		return
	# 비어 있는 공허. 길이 없는 두 지점 사이에 선이 생기지 않게 한다.
	draw_rect(Rect2(Vector2.ZERO,size),Color("121123"))
	for i in 101:
		var pos := Vector2((i*761+33)%1480,(i*i*67+17)%822)
		draw_rect(Rect2(pos,Vector2(3,3) if i%6==0 else Vector2(2,2)),Color("514166"))
	for pair in FirstFloor.ROADS:
		var a := p.nodes[pair[0]]
		var b := p.nodes[pair[1]]
		var lit := a.cleared and b.cleared
		var near := a.cleared or b.cleared
		var locked := K.BOSS in [a.kind,b.kind] and not ready_core
		var ink := Color("514769") if locked or not near else (UI.JADE if lit else Color("bc9369"))
		draw_line(a.cell,b.cell,Color("090917"),9,true)
		if near and not locked:
			draw_line(a.cell,b.cell,ink,4,true)
		else:
			draw_dashed_line(a.cell,b.cell,ink,3,13,true)
	var prev := p.at
	var shown := path
	if hover>=0 and hover!=chosen and views[hover].reachable:
		shown = p.route_to(hover)
	for next in shown:
		var from := Vector2(p.nodes[prev].cell)
		var to := Vector2(p.nodes[next].cell)
		draw_line(from,to,UI.GOLD,7,true)
		var mid := (from+to)*.5
		var axis := (to-from).normalized()
		var normal := axis.orthogonal()
		draw_colored_polygon(PackedVector2Array([mid+axis*14,mid-axis*10+normal*12,mid-axis*10-normal*12]),UI.PAPER)
		prev = next
	# 두께를 주는 아래쪽 단과 정화 테두리.
	for i in views.size():
		var n := p.nodes[i]
		var v := views[i]
		var hull := PackedVector2Array()
		var r := 82. if n.kind==K.BOSS else 62.
		var accent := UI.GOLD if chosen==i or hover==i else (UI.JADE if n.cleared or p.is_purified(n.zone) else Color("655584"))
		for j in 6:
			hull.append(Vector2(n.cell)+Vector2.from_angle(j*PI/3-PI/2)*r)
		var shadow := hull.duplicate()
		for j in 6:
			shadow[j].y+=10
		draw_colored_polygon(shadow,accent.darkened(.6))
		draw_colored_polygon(hull,accent.darkened(.22) if v.reachable else Color("433657"))
