extends Node
## 신사 정원 전용 전투 그림과 UI. 입력, 번역, 툴팁과 상태 갱신은 기존 전투 화면이 맡는다.

const INK := Color("161321ed")
const TRIM := Color("95724e")
const GOLD := Color("f4ca85")
const PAPER := Color("fff0d3")
const JADE := Color("72d5c1")
const RED := Color("ff836e")
const TILE := preload("res://Art/shrine_garden/inlay.png")
const SHEETS := {
	"serian": preload("res://Art/shrine_garden/serian.png"),
	"cracked_komainu": preload("res://Art/shrine_garden/cracked_komainu.png"),
	"vengeful_miko": preload("res://Art/shrine_garden/vengeful_miko.png"),
	"paper_lantern": preload("res://Art/shrine_garden/paper_lantern.png"),
}
const GUARD := preload("res://Art/shrine_garden/card_guard.png")
const CLAW := preload("res://Art/shrine_garden/card_claw.png")
const POUNCE := preload("res://Art/shrine_garden/card_pounce.png")
const CUT := preload("res://Art/shrine_garden/card_cut.png")
const BOLT := preload("res://Art/shrine_garden/card_bolt.png")
const MAGIC := preload("res://Art/shrine_garden/card_magic.png")
var _frames := {}


## 배경을 붙일 때 한 번 호출한다. 1920×1080 기준 화면에 정원의 격자와 전투 UI를 맞춘다.
func setup(screen: Control) -> void:
	for board in get_parent().get_children():
		if board is BattleBoard:
			for tile in board.get_children():
				if tile is GridCell:
					tile.cell_texture = TILE
					tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					tile.fill_color = Color(1, 1, 1, .83)
	for key in SHEETS:
		_frames[key] = _sheet_frames(SHEETS[key])
	var ui := screen.get_node("UiLayer")
	screen.hand_sink = 130.0
	# 화면 위아래에만 어두운 바탕을 깔아 무드가 바뀌어도 글씨를 읽을 수 있게 한다.
	var veil := TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.width = 1
	ramp.height = 360
	ramp.fill_to = Vector2.DOWN
	ramp.gradient = Gradient.new()
	ramp.gradient.offsets = PackedFloat32Array([0, .19, .69, .85, 1.])
	ramp.gradient.colors = PackedColorArray([Color("0e0918ac"), Color("120f1d00"), Color("120f1d00"), Color("120d1dd3"), Color("0e0b17")])
	veil.texture = ramp
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(veil)
	ui.move_child(veil, 0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 상단은 차례와 유닛 상태, 하단은 로그, 손패와 행동 버튼을 위한 자리다.
	_button(screen.get_node("%BackButton"))
	var round_label: Label = ui.get_node("RoundLabel")
	_rect(round_label, 194, 24, 144, 44)
	_label(round_label, 18, GOLD)
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	round_label.add_theme_stylebox_override("normal", _box(INK, TRIM))
	_rect(ui.get_node("TurnQueue"), 560, 19, 800, 68)
	ui.get_node("TurnQueue").add_theme_constant_override("separation", 14)
	var banner: Label = ui.get_node("TurnBanner")
	_rect(banner, 800, 97, 320, 38)
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label(banner, 18, PAPER)
	banner.add_theme_stylebox_override("normal", _box(INK, TRIM))
	_rect(ui.get_node("AllyPanel"), 24, 92, 310, 300)
	_rect(ui.get_node("EnemyPanel"), 1586, 24, 310, 355)
	var log_text: Label = ui.get_node("Log")
	_rect(log_text, 30, 618, 265, 224)
	log_text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label(log_text, 15, PAPER)
	log_text.add_theme_constant_override("outline_size", 5)
	log_text.add_theme_color_override("font_outline_color", Color("100d18d0"))
	_rect(ui.get_node("BottomLeft"), 48, 901, 200, 140)
	_label(ui.get_node("BottomLeft/SpLabel"), 28, JADE)
	_label(ui.get_node("BottomLeft/MoveLabel"), 19, PAPER)
	_rect(ui.get_node("BottomRight"), 1640, 850, 248, 214)
	var actions := ui.get_node("BottomRight")
	actions.add_theme_constant_override("separation", 7)
	_label(actions.get_node("ExileLabel"), 16, GOLD)
	_button(actions.get_node("BagButton"))
	_button(actions.get_node("MoveButton"))
	_button(actions.get_node("EndTurnButton"), true)
	_pile(ui.get_node("DeckPile"), "DeckLabel", 257)
	_pile(ui.get_node("DiscardPile"), "DiscardLabel", 1514)


func _pile(pile: Control, title: String, x: int) -> void:
	_rect(pile, x, 926, 94, 133)
	for item in pile.get_children():
		if item is Panel:
			item.size = Vector2(77, 99)
			item.add_theme_stylebox_override("panel", _box(Color("241c2d"), TRIM, 2))
			_label(item.get_node("Mark"), 22, GOLD)
	var label: Label = pile.get_node(title)
	_label(label, 16, PAPER)
	_rect(label, -18, 108, 120, 25)


func _button(button: Button, primary := false) -> void:
	var base := Color("943a36") if primary else INK
	button.add_theme_stylebox_override("normal", _box(base, GOLD if primary else TRIM, 2))
	button.add_theme_stylebox_override("hover", _box(base.lightened(.14), GOLD, 2))
	button.add_theme_stylebox_override("pressed", _box(Color("5a2c33"), GOLD, 2))
	button.add_theme_stylebox_override("disabled", _box(INK, Color("524150")))
	button.add_theme_font_size_override("font_size", 22 if primary else 17)
	for prop in ["font_color", "font_pressed_color", "font_hover_color"]:
		button.add_theme_color_override(prop, PAPER)
	button.add_theme_color_override("font_disabled_color", Color("a29596"))


func _rect(c: Control, x: float, y: float, w: float, h: float) -> void:
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)


func _label(label: Label, px: int, tint: Color) -> void:
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", tint)


func _box(base: Color, border: Color, width := 1) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = base
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(3)
	b.anti_aliasing = false
	return b


func _sheet_frames(sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	# 적은 6칸, 세리안은 타격 준비와 내려치기가 나뉜 7칸 한 줄 시트다.
	var anims := {&"idle":[0, 1, 2, 3], &"attack":[1, 4, 0], &"hit":[5, 1]}
	if sheet == SHEETS.serian:
		anims[&"attack"] = [5, 6, 6, 0]
		anims[&"hit"] = [4, 1]
	for anim in anims:
		frames.add_animation(anim)
		frames.set_animation_loop(anim, anim == &"idle")
		frames.set_animation_speed(anim, 4.0 if anim == &"idle" else 7.0)
		for x in anims[anim]:
			var tex := AtlasTexture.new()
			tex.atlas = sheet
			tex.region = Rect2(64*x, 0, 64, 64)
			frames.add_frame(anim, tex, .38 if anim == &"idle" and x == 3 else 1.)
	return frames


func _key(u: BattleUnit) -> String:
	return u.data.resource_path.get_file().get_basename()


## 유닛을 넣기 전에 그림을 지정한다. 공용 유닛 데이터와 홍연의 기존 그림은 유지한다.
func configure_token(token: UnitToken, u: BattleUnit) -> void:
	var key := _key(u)
	token.stage_frames = _frames.get(key)
	if token.stage_frames or key == "hongyeon":
		# 홍연은 64px 원본이 128px로 두 배 저장돼 있어 화면에서의 너비로 통일한다.
		token.stage_frame_size = 192.0


func _portrait(u: BattleUnit, size_px: int) -> Control:
	var mask := Panel.new()
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.clip_contents = true
	mask.size = Vector2.ONE*size_px
	var accent := JADE if u.side == BattleTypes.Side.ALLY else RED
	mask.add_theme_stylebox_override("panel", _box(INK.lerp(accent, .16), accent.darkened(.27)))
	var frames: SpriteFrames = _frames.get(_key(u), u.data.battle_frames)
	if frames and frames.has_animation("idle"):
		var face := TextureRect.new()
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		face.texture = frames.get_frame_texture("idle", 0)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.size = Vector2.ONE*size_px*2
		face.position = Vector2(-.5, -.22)*size_px
		if _key(u) == "serian":
			face.position.x -= size_px * .04
		if _key(u) == "paper_lantern":
			face.position.y = -.46 * size_px
		mask.add_child(face)
	return mask


## 유닛 상태 줄의 초상화와 수치가 원래 상태 표시와 함께 갱신되게 한다.
func configure_row(row: UnitStatusRow) -> void:
	var ally := row.unit.side == BattleTypes.Side.ALLY
	var accent := JADE if ally else RED
	var plate := _box(INK, Color("695043"))
	plate.border_width_left = 3
	plate.content_margin_left = 76
	plate.content_margin_top = 6
	plate.content_margin_right = 12
	plate.content_margin_bottom = 6
	row.add_theme_stylebox_override("panel", plate)
	var face := _portrait(row.unit, 54)
	face.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	# 상태 아이콘이 여러 줄이 되어도 얼굴은 이름 왼쪽에 고정한다.
	var title: Label = row.get_node("%Name")
	title.add_child(face)
	_rect(face, -64, 6, 54, 54)
	var box := row.get_node("Box")
	box.add_theme_constant_override("separation", 2)
	_label(title, 17, PAPER)
	var bar: ProgressBar = row.get_node("%HpBar")
	bar.custom_minimum_size.y = 7
	bar.add_theme_stylebox_override("background", _box(Color("433044"), INK, 0))
	bar.add_theme_stylebox_override("fill", _box(accent, INK, 0))
	var stats := row.get_node("Box/Line")
	var hp: Label = row.get_node("%Hp")
	hp.reparent(stats)
	stats.move_child(hp, 0)
	stats.add_theme_constant_override("separation", 10)
	_label(hp, 14, accent)
	_label(row.get_node("%Block"), 13, PAPER)
	_label(row.get_node("%Stamina"), 13, GOLD)


## 차례 표시에는 같은 그림의 얼굴과 원래 속도 값을 보여 준다.
func configure_portrait(p: TurnPortrait, u: BattleUnit) -> void:
	p.custom_minimum_size = Vector2(68, 68)
	p.get_node("Box").visible = false
	p.get_node("Body").color = INK
	p.get_node("CurrentMark").color = GOLD
	var face := _portrait(u, 66)
	p.add_child(face)
	face.position = Vector2.ONE
	var speed: Label = p.get_node("%Speed")
	speed.reparent(p, false)
	_rect(speed, 45, 44, 26, 26)
	speed.add_theme_stylebox_override("normal", _box(INK, TRIM))
	_label(speed, 16, GOLD)
	p.tooltip_text = u.data.loc_name()
	p.mouse_filter = Control.MOUSE_FILTER_PASS


func _art(c: CardData) -> Texture2D:
	if c.id.begins_with("hy2-scratch"):
		return CLAW
	if c.id.begins_with("hy2-pounce"):
		return POUNCE
	if c.category == "skill":
		return GUARD
	if c.attack_type == "ranged":
		return BOLT
	return CUT if c.category == "attack" else MAGIC


## 손패를 갱신할 때 기존 카드 그림을 우선하고 빈 카드에는 종류에 맞는 그림을 쓴다.
func configure_card(v: CardView) -> void:
	var c := v.card
	var tint := JADE if c.category == "skill" else RED
	if c.category == "special":
		tint = Color("c2a4ee")
	var plate := _box(Color("221a2a"), GOLD if CardView.is_upgraded(c) else TRIM, 2)
	plate.content_margin_left = 10
	plate.content_margin_right = 10
	plate.content_margin_top = 8
	plate.content_margin_bottom = 10
	plate.shadow_size = 5
	plate.shadow_color = Color("100b16b0")
	v.add_theme_stylebox_override("panel", plate)
	var col := v.get_node("Column")
	col.add_theme_constant_override("separation", 5)
	_label(v.name_label, 19, PAPER)
	_label(v.description_label, 14, Color("ecdfcc"))
	_label(v.keywords_label, 14, GOLD)
	_label(v.amount_label, 34, PAPER)
	v.amount_label.add_theme_constant_override("outline_size", 6)
	v.amount_label.add_theme_color_override("font_outline_color", Color("160f1e"))
	v.amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.amount_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	v.amount_label.offset_right = -9
	v.amount_label.offset_bottom = -6
	var art_box := col.get_node("ArtBox")
	art_box.custom_minimum_size.y = 96
	var frame: Panel = art_box.get_node("ArtFrame")
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", _box(INK, tint))
	if not v.art_rect.texture:
		v.art_rect.texture = _art(c)
	v.art_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sp: Panel = art_box.get_node("SpCircle")
	_rect(sp, -4, -36, 30, 30)
	sp.add_theme_stylebox_override("panel", _box(INK, tint, 2))
	_label(v.sp_label, 18, tint)
	var side: Control = art_box.get_node("Side")
	side.offset_top = 1
	side.offset_right = -3
	side.offset_left = -30
	var area := side.get_node("AreaFrame")
	area.add_theme_stylebox_override("panel", _box(INK, TRIM))
	for cell in v.get_node("%AreaGrid").get_children():
		cell.color = Color("53455a") if cell.color == CardView.CELL_OFF else tint
	v.attack_badge.add_theme_stylebox_override("normal", _box(INK, TRIM))
	_label(v.attack_badge, 12, GOLD)
