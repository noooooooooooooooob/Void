extends Node
## 신사 정원 전용 그림: 격자 칸 무늬, 이 배경에만 있는 유닛 그림, 그림이 없는 카드에 넣을 그림.
## 화면의 글자·버튼·유닛 줄 모양은 공용 테마(Scenes/ui/ink_theme.tres)와 전투 화면 씬이 맡는다. 여기서 덮어쓰지 않는다.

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
var _frames := {}  # 유닛 이름 → 이 배경에서만 쓰는 SpriteFrames


## 배경을 붙일 때 한 번 호출한다. 격자 칸의 무늬와 유닛 그림을 준비한다.
func setup(_screen: Control) -> void:
	for board in get_parent().get_children():
		if board is BattleBoard:
			for tile in board.get_children():
				if tile is GridCell:
					tile.cell_texture = TILE
					tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					tile.fill_color = Color(1, 1, 1, .83)
	for key in SHEETS:
		_frames[key] = _sheet_frames(SHEETS[key])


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


## 카드에 넣을 그림. 카드가 가진 그림(own)이 먼저, 없으면 종류에 맞는 그림
func card_picture(c: CardData, own: Texture2D) -> Texture2D:
	return own if own else _art(c)
