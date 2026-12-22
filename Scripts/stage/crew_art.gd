class_name CrewArt
extends RefCounted
## 사무소·지도·전투가 같은 64픽셀 그림을 쓴다. 그림의 발밑 가운데가 위치 기준이다.
const SHEETS := {
	"protagonist": preload("res://Art/expedition/hero.png"),
	"kasper_holt": preload("res://Art/expedition/holt.png"),
	"wes_brandt": preload("res://Art/expedition/wes.png"),
	"ines_halver": preload("res://Art/expedition/ines.png"),
	"void_hound": preload("res://Art/expedition/void_hound.png"),
	"rift_watcher": preload("res://Art/expedition/rift_watcher.png")
}

static func frames(key: String) -> SpriteFrames:
	var sheet: Texture2D = SHEETS[key]
	var f := SpriteFrames.new()
	f.remove_animation(&"default")
	var clips := {&"idle":[0,1,2,3],&"attack":[5,6,6,0],&"hit":[4,1]}
	if sheet.get_width() == 192:
		clips = {&"idle":[0],&"attack":[1,1,0],&"hit":[2,0]}
	for anim in clips:
		f.add_animation(anim)
		f.set_animation_loop(anim,anim == &"idle")
		f.set_animation_speed(anim,4 if anim == &"idle" else 8)
		for index in clips[anim]:
			var a := AtlasTexture.new()
			a.atlas = sheet
			a.region = Rect2(index*64,0,64,64)
			f.add_frame(anim,a)
	return f


static func actor(parent: Node,key: String,feet: Vector2,zoom := 3.0) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames(key)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = feet
	sprite.offset.y = -32
	sprite.scale = Vector2.ONE * zoom
	parent.add_child(sprite)
	sprite.play(&"idle")
	return sprite
