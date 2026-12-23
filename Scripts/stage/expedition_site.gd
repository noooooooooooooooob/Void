extends Node2D
## 지도에서 휴식처와 연못으로 들어갈 때의 짧은 장면. 불씨와 물결은 전투 난수를 쓰지 않는다.
const SQUARE := preload("res://Art/expedition/square.png")
const RELIQUARY := preload("res://Art/expedition/reliquary.png")
const CHARMS := preload("res://Art/expedition/charms.png")
# 640×360 가운데를 3배 정수 배율로 보여 준다. 줄여서 픽셀 간격이 섞이지 않게 한다.
const VIEW := Rect2(0,0,496,279)
const CROP := Rect2(72,39,496,279)
var kind := ""
var clock := 0.
var ripple := 0.
var stock: Shop


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2(3,3)
	position = Vector2(0,78)
	if kind == "charm":
		return
	for i in 4:
		if not StageRun.party[i].alive:
			continue
		var x: int = [85,151,352,418][i]
		var sprite := CrewArt.actor(self,FirstFloor.KEYS[i],Vector2(x,178+18*(i%2)),1.)
		sprite.flip_h = i>=2


func _process(delta: float) -> void:
	clock += delta
	ripple = maxf(0,ripple-delta)
	queue_redraw()


func _draw() -> void:
	if kind == "charm":
		draw_texture_rect_region(RELIQUARY,VIEW,CROP)
		for i in 3:
			var bob := roundi(3.0 * sin(clock * 2.0 + i))
			draw_texture_rect_region(CHARMS,Rect2(72+144*i,89+bob,64,64),Rect2(i*64,0,64,64))
		return
	var pond := kind == "shop"
	var tint := Color(.39,.6,.78) if pond else Color(.59,.41,.55)
	draw_texture_rect_region(SQUARE,VIEW,CROP,tint)
	for i in 44:
		var p := Vector2(fposmod(i*39.+clock*6.,496.),159.+sin(clock+i)*7.+i%23)
		draw_rect(Rect2(p.floor(),Vector2.ONE),Color(1.,.8,.42,.55+.44*sin(i+clock*2.)))
	if pond:
		_water()
	else:
		_fire()


func _oval(center: Vector2,r: Vector2,c: Color) -> void:
	var points := PackedVector2Array()
	for i in 64:
		points.append((center+Vector2.from_angle(i*TAU/64)*r).round())
	draw_colored_polygon(points,c)


func _water() -> void:
	var center := Vector2(248,224)
	_oval(center+Vector2(0,5),Vector2(222,48),Color("0c1125"))
	for i in 44:
		var a := i*TAU/44
		var p := center+Vector2.from_angle(a)*Vector2(203,39)
		_oval(p,Vector2(20,8),Color("242038"))
		_oval(p-Vector2(0,4),Vector2(18,6),Color("514867").lightened(.09*sin(i)))
	_oval(center,Vector2(193,37),Color("63cfbf"))
	_oval(center+Vector2(0,1),Vector2(191,35),Color("134661"))
	_oval(center+Vector2(0,4),Vector2(164,30),Color("17314c"))
	for i in 85:
		var v := Vector2(sin(i*43.+clock*.07)*142,cos(i*3.48)*22)
		var tint := Color("8debe3")
		tint.a = .26+.24*sin(clock*3.+i)
		draw_rect(Rect2((center+v).round(),Vector2(3+i%17,1)),tint)
	if ripple>0:
		for i in 3:
			var r := (1.-ripple)*118.-i*10.
			if r>4:
				var pts := PackedVector2Array()
				for j in 65:
					pts.append((center+Vector2.from_angle(TAU*j/64.)*Vector2(r,.23*r)).round())
				draw_polyline(pts,Color(1.,.96,.66,ripple),1.)
	for i in stock.items.size():
		if stock.items[i]:
			var x := 191+i*56
			var y := 196+roundi(3*sin(clock*2.+i))
			var ink := Color("211d35")
			var tint := Color.from_hsv(fposmod(i*.35+.49,1.),.6,1.)
			_oval(Vector2(x,224),Vector2(13,3),Color(tint,.4))
			draw_rect(Rect2(x-4,y-12,8,10),ink)
			draw_rect(Rect2(x-3,y-12,6,3),Color("d49150"))
			draw_rect(Rect2(x-2,y-9,4,8),Color("beded9"))
			draw_circle(Vector2(x,y),9,ink)
			draw_circle(Vector2(x,y),7,tint.darkened(.4))
			draw_circle(Vector2(x,y-1),6,tint)
			draw_rect(Rect2(x-4,y-4,2,4),Color.WHITE)


func _fire() -> void:
	var center := Vector2(248,214)
	for i in 22:
		_oval(center,Vector2(135-i*5,61-i*2),Color(1.,.42,.12,.022))
	_oval(center,Vector2(43,10),Color("210f29"))
	for i in 15:
		var p := center+Vector2.from_angle(TAU*i/15.)*Vector2(40,10)
		_oval(p,Vector2(9,5),Color("4c3041"))
		_oval(p-Vector2(0,2),Vector2(8,4),Color("957369"))
	for i in 24:
		var h := int(fposmod(i*31.+clock*33.,79.))
		draw_rect(Rect2(240+(i*7)%22+round(7*sin(i+clock*2.)),209-h,1,2),Color("ffdb6d"))
	for i in 28:
		var dx := i*2-27
		var height := maxi(2,roundi((32.-absf(dx))*(1.18+.38*sin(i*.53+clock*8.))))
		for j in height:
			var c := Color("ff5c33") if j>height*.7 else Color("ffad45")
			if j<height*.35:
				c=Color("fff0a2")
			draw_rect(Rect2(248+dx+roundi(sin(clock*5.+j*.14)*j*.13),215-j,2,1),c)
