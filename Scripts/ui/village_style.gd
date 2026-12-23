extends "res://Scripts/ui/garden_style.gd"
## 신사 정원에서 만든 전투 UI를 공유하고 첫 원정 그림과 카드만 추가한다.

func setup(screen: Control) -> void:
	super.setup(screen)
	_frames.merge(CrewArt.CREW_FRAMES, true)
	for key in CrewArt.ENEMY_SHEETS:
		_frames[key] = CrewArt.frames(key)


func _key(u: BattleUnit) -> String:
	return u.data.get_meta("skin",super._key(u))


func configure_token(token: UnitToken,u: BattleUnit) -> void:
	super.configure_token(token,u)
	if u.data.is_boss:
		token.stage_frame_size = 256.0


func configure_card(v: CardView) -> void:
	super.configure_card(v)
	v.art_rect.texture = _art(v.card)


func _art(c: CardData) -> Texture2D:
	match c.id:
		"hb_skill_0": return POUNCE
		"hb_skill_1": return CUT
		"hb_skill_2": return BOLT
		"hb_skill_3": return MAGIC
	return super._art(c)
