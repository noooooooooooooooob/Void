class_name UnitGhost
extends AnimatedSprite2D
## 덮치기로 고른 칸에 비쳐 보이는 유닛 (`battle_screen.tscn` 의 World/DashGhost). "여기에 서게 된다"를 보여 준다.
## 진하기는 씬의 Modulate 에서 고친다.


## 유닛 그림 like 와 같은 모습으로 feet(발밑의 화면 자리)에 선다
func stand(like: AnimatedSprite2D, feet: Vector2) -> void:
	sprite_frames = like.sprite_frames
	animation = like.animation
	frame = like.frame
	flip_h = like.flip_h
	offset = like.offset
	texture_filter = like.texture_filter
	global_scale = like.global_scale
	global_position = feet
	show()
