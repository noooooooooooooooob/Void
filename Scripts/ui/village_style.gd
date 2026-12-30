extends "res://Scripts/ui/garden_style.gd"
## 첫 원정 전용 그림: 신사 정원의 칸 무늬에 일행과 적의 그림을 더한다.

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
