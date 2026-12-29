extends "res://Scripts/ui/garden_style.gd"
## 첫 원정 전용 그림: 신사 정원의 칸 무늬·카드 그림에 일행과 적의 그림, 원정 기술 카드의 그림을 더한다.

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


## 첫 원정의 카드는 자기 그림이 있어도 원정 그림으로 통일한다
func card_picture(c: CardData, _own: Texture2D) -> Texture2D:
	return _art(c)


func _art(c: CardData) -> Texture2D:
	match c.id:
		"hb_skill_0": return POUNCE
		"hb_skill_1": return CUT
		"hb_skill_2": return BOLT
		"hb_skill_3": return MAGIC
	return super._art(c)
