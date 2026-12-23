class_name ExpeditionUI
extends RefCounted
## 원정 화면에서 공유하는 잉크색 바탕, 황동 테두리와 피드백 음.
const GOLD := Color("f1c584")
const PAPER := Color("fff0d4")
const DIM := Color("c1b6c6")
const JADE := Color("77dfc7")
const RED := Color("ff8975")
const INK := Color("141321f2")
const RIM := Color("866245")

static func box(fill := INK, edge := RIM, width := 1) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = edge
	b.set_border_width_all(width)
	b.set_corner_radius_all(4)
	b.anti_aliasing = false
	return b


static func place(parent: Node, c: Control, r: Rect2) -> void:
	parent.add_child(c)
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


static func panel(parent: Node,r: Rect2,fill := INK,edge := RIM) -> Panel:
	var p := Panel.new()
	place(parent,p,r)
	p.add_theme_stylebox_override("panel",box(fill,edge))
	return p


static func label(parent: Node, text: String, r: Rect2, px := 20, col := PAPER, center := false) -> Label:
	var l := Label.new()
	place(parent,l,r)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",col)
	l.add_theme_color_override("font_outline_color",Color("100e19c0"))
	l.add_theme_constant_override("outline_size",4)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text = text
	return l


static func button(parent: Node,text: String,r: Rect2,action: Callable,accent := GOLD,px := 19) -> Button:
	var b := Button.new()
	place(parent,b,r)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text = text
	b.add_theme_font_size_override("font_size",px)
	b.add_theme_stylebox_override("normal",box(Color("211a2bfa"),accent.darkened(.34),2))
	b.add_theme_stylebox_override("hover",box(Color("433041"),accent,2))
	b.add_theme_stylebox_override("pressed",box(Color("6b3d44"),accent,2))
	b.add_theme_stylebox_override("disabled",box(Color("1a1823"),Color("3a3342")))
	b.add_theme_color_override("font_color",accent)
	b.add_theme_color_override("font_hover_color",PAPER)
	b.pressed.connect(action)
	return b


## 수도와 근교의 축척이 다르다. 640×360 안의 360×360 도판만 표시한다.
static func chart(outskirts := false) -> AtlasTexture:
	var plate := AtlasTexture.new()
	plate.atlas = load("res://Art/expedition/outskirts.png" if outskirts else "res://Art/expedition/decapolis.png")
	plate.region = Rect2(140,0,360,360)
	plate.filter_clip = true
	return plate


static func picture(parent: Node,tex: Texture2D,r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.texture = tex
	place(parent,t,r)
	return t


## 짧은 종소리를 PCM으로 만든다. 장면을 떠나면 함께 없어진다.
static func tone(parent: Node, hz: float, duration := .22) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var bytes := PackedByteArray()
	var count := int(duration*stream.mix_rate)
	bytes.resize(count*2)
	for i in count:
		var t := float(i)/stream.mix_rate
		var a := t*TAU*hz
		var env := minf(t*170.,1.)*pow(1.-t/duration,3.)
		bytes.encode_s16(i*2,roundi((sin(a)+sin(a*2.01)*.28)*env*5400.))
	stream.data = bytes
	var player := AudioStreamPlayer.new()
	parent.add_child(player)
	player.stream = stream
	player.finished.connect(player.queue_free)
	player.play()
