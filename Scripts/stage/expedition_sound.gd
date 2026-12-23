extends Node
## 의뢰 화면이 바뀌어도 한 곡을 이어 듣는다. 음악과 효과음은 따로 저장한다.
const PREFS := "user://audio.cfg"
const MUSIC := {
	"frontier": preload("res://Audio/expedition/frontier.mp3"),
	"pyre": preload("res://Audio/expedition/pyre.mp3"),
	"defiant": preload("res://Audio/expedition/defiant.mp3")
}
const FX := {
	"slash": preload("res://Audio/expedition/slash.ogg"),
	"rush": preload("res://Audio/expedition/rush.ogg"),
	"impact": preload("res://Audio/expedition/impact.ogg"),
	"guard": preload("res://Audio/expedition/guard.ogg"),
	"shock": preload("res://Audio/expedition/shock.ogg"),
	"string": preload("res://Audio/expedition/string.ogg"),
	"glass": preload("res://Audio/expedition/glass.ogg"),
	"droplet": preload("res://Audio/expedition/droplet.ogg"),
	"bell": preload("res://Audio/expedition/bell.ogg"),
	"step": preload("res://Audio/expedition/step.ogg"),
	"click": preload("res://Audio/expedition/click.ogg"),
	"omen": preload("res://Audio/expedition/omen.ogg"),
	"chime": preload("res://Audio/expedition/chime.ogg")
}
# 원본마다 녹음 음량과 도입부의 무음 길이가 다르다. 첫 진입만 도입부를 조금 건너뛴다.
const GAINS := {"frontier":0.0, "pyre":-12.5, "defiant":-15.0}
const STARTS := {"frontier":2.4, "pyre":1.6, "defiant":0.0}
const POOL := 10
var music := 0.72
var effects := 0.82
var track := ""
var _voices: Array[AudioStreamPlayer] = []
var _beds := {}
var _positions := {}
var _ramps := {}
var _last := {}
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	if cfg.load(PREFS) == OK:
		music = clampf(cfg.get_value("mix","music",music),0.,1.)
		effects = clampf(cfg.get_value("mix","effects",effects),0.,1.)
	for id in MUSIC:
		var player := AudioStreamPlayer.new()
		add_child(player)
		var stream: AudioStreamMP3 = MUSIC[id]
		stream.loop = true
		player.stream = stream
		player.set_meta("gain",0.)
		_beds[id] = player
	for i in POOL:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	get_tree().scene_changed.connect(_scene)


func _scene() -> void:
	var scene := get_tree().current_scene
	if not scene:
		return
	if "battle_data" in scene and scene.battle_data is BattleData:
		var boss := false
		for slot in scene.battle_data.enemies:
			if slot and slot.unit and slot.unit.is_boss:
				boss = true
		cue("defiant" if boss else "pyre")
	elif scene.scene_file_path.contains("/office_screen/") or scene.scene_file_path.contains("/expedition/") or scene.scene_file_path.contains("/cutscenes/"):
		cue("frontier")
	else:
		cue("")


func set_level(which: String, value: float) -> void:
	if which == "music":
		music = clampf(value,0.,1.)
		for id in _beds:
			_gain(_beds[id].get_meta("gain"),id)
	else:
		effects = clampf(value,0.,1.)
		for v in _voices:
			if v.playing:
				v.volume_linear = v.get_meta("base",1.) * effects
	if DisplayServer.get_name() != "headless":
		var cfg := ConfigFile.new()
		cfg.set_value("mix","music",music)
		cfg.set_value("mix","effects",effects)
		cfg.save(PREFS)


func _gain(weight: float, id: String) -> void:
	var p: AudioStreamPlayer = _beds[id]
	p.set_meta("gain",weight)
	p.volume_linear = weight * music * db_to_linear(GAINS[id])


func cue(id: String) -> void:
	if track == id or _beds.is_empty():
		return
	track = id
	for key in _beds:
		var p: AudioStreamPlayer = _beds[key]
		if _ramps.has(key) and _ramps[key].is_valid():
			_ramps[key].kill()
		if key != id and not p.playing:
			continue
		if not p.playing:
			_gain(0.,key)
			p.play(_positions.get(key,STARTS[key]))
		var tw := create_tween()
		_ramps[key] = tw
		tw.tween_method(_gain.bind(key), float(p.get_meta("gain")), 1.0 if key == id else 0.0, 1.05).set_trans(Tween.TRANS_SINE)
		if key != id:
			tw.tween_callback(_pause_track.bind(key))


func _pause_track(key: String) -> void:
	var p: AudioStreamPlayer = _beds[key]
	_positions[key] = p.get_playback_position() if key != "defiant" else 0.
	p.stop()


func play(id: String, db := -12., pitch := 1.) -> void:
	if _voices.is_empty() or effects == 0.0 or not FX.has(id):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id,-1000)) < 52:
		return
	_last[id] = now
	var v := _voices[_next]
	_next = (_next + 1) % POOL
	v.stop()
	v.stream = FX[id]
	v.set_meta("base",db_to_linear(db))
	v.volume_linear = db_to_linear(db)*effects
	v.pitch_scale = pitch
	v.play()
