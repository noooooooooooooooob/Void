extends Control
## 1~3번 컷신에서 실제 전투로, 핵을 회수한 뒤에는 두 번째 균열로 이어 준다.
## 지문과 대사는 언어별 원문 순서대로 넘긴다. 편집 중인 6번은 병실 도입까지만 재생한다.
const UI = preload("res://Scripts/stage/expedition_ui.gd")
const LINES = preload("res://Scripts/stage/expedition_lines.gd")
const VILLAGE = preload("res://Art/expedition/village.png")
const SQUARE = preload("res://Art/expedition/square.png")
const GROUP = preload("res://Art/expedition/crew.png")
const TITLES := {
	"04A":["공허 앞에서","At the rift"],"04B":["폐촌","The deserted village"],
	"04C":["핵 회수","Retrieving the core"],"04D":["두 번째 균열","The second rift"],
	"05A":["암야","Midnight"],"05B":["성문 거리","The gate district"],
	"05C":["숲","The woods"],"05D":["균열","The rift"],"06":["생존","Survival"]}
var parts := ["04A","04B"]
var page := 0
var index := 0
var text: Dictionary
var english := false
var guide := false
var ending := false
var canvas: Control
var name_entry: LineEdit


func _ready() -> void:
	english = not TranslationServer.get_locale().begins_with("ko")
	text = LINES.EN if english else LINES.KO
	if StageRun.story_part == "after":
		parts = ["04C","04D","05A","05B","05C","05D","06"]
	else:
		StageRun.story_part = "arrival"
	_draw_page()


func _clear() -> void:
	if canvas:
		remove_child(canvas)
		canvas.queue_free()
	canvas = Control.new()
	UI.place(self,canvas,Rect2(0,0,1920,1080))


func _draw_page() -> void:
	_clear()
	var key: String = parts[page]
	var lines: Array = text[key]
	var row: Array = lines[index]
	var who: String = row[0]
	var line: String = row[1]
	var bg := SQUARE if key in ["04B","04C","05A","05B"] else VILLAGE
	var art := UI.picture(canvas,bg,Rect2(0,0,1920,1080))
	if key.begins_with("05"):
		art.modulate = Color(.29,.28,.51)
	if key == "06":
		art.modulate = Color(.16,.21,.32)
		UI.panel(canvas,Rect2(0,0,1920,1080),Color("c9dce59e"),Color.TRANSPARENT)
	UI.panel(canvas,Rect2(0,0,1920,104),Color("100f1be6"))
	UI.label(canvas,"H & B    /    "+tr("UI_HB_PROLOGUE"),Rect2(64,18,625,61),21,UI.GOLD)
	UI.label(canvas,key+"     ·     "+TITLES[key][int(english)],Rect2(610,18,700,61),25,UI.PAPER,true)
	UI.button(canvas,tr("UI_HB_SKIP"),Rect2(1590,24,268,52),skip)
	# 표시할 인물을 정한다. 숲에서 헤어진 동료나 사망한 인물을 뒤 장면에 남겨 두지 않는다.
	if key in ["04B","04C","05A","05B","05C","05D"]:
		for i in 4:
			var member: Array = FirstFloor.NAMES[i]
			var speaker: bool = who in member or (i==0 and who=="Protagonist")
			if key in ["05C","05D"] and not speaker and i!=0:
				continue
			if key == "05B" and index >= 12 and i==1:
				continue
			var actor := CrewArt.actor(canvas,FirstFloor.KEYS[i],Vector2(563+232*i,744),4.)
			actor.flip_h = i>1
			actor.modulate = Color.WHITE if speaker or who.is_empty() else Color(.62,.59,.71)
			if speaker:
				actor.position.y-=12
				create_tween().tween_property(actor,"position:y",744.,.18)
	if key=="05D" and index>=lines.size()-2:
		var flash := UI.panel(canvas,Rect2(0,104,1920,652),Color("aa61fa"),Color.TRANSPARENT)
		flash.modulate.a = 0.
		create_tween().tween_property(flash,"modulate:a",.75,1.1)
	var block := UI.panel(canvas,Rect2(84,756,1752,285),Color("100d1bf9"),UI.RIM)
	UI.label(block,who if not who.is_empty() else "◆",Rect2(48,9,900,56),25,UI.GOLD)
	var player_name: String = StageRun.recruit_name if not StageRun.recruit_name.is_empty() else FirstFloor.NAMES[0][int(english)]
	line = line.replace("(Player Name)",player_name).replace("(플레이어 이름)",player_name)
	var speech := UI.label(block,line,Rect2(48,62,1650,128),27,UI.PAPER)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.label(block,"%02d   /   %02d" % [index+1,lines.size()],Rect2(49,208,440,48),18,UI.DIM)
	UI.button(block,tr("UI_HB_PREV"),Rect2(1227,204,200,57),previous).disabled = index==0 and page==0
	UI.button(block,tr("UI_HB_NEXT"),Rect2(1448,204,254,57),advance,UI.JADE)


func previous() -> void:
	if ending or guide:
		return
	if index>0:
		index-=1
	elif page>0:
		page-=1
		index=text[parts[page]].size()-1
	_draw_page()


func advance() -> void:
	if guide:
		_begin()
		return
	if ending:
		return
	index+=1
	if index>=text[parts[page]].size():
		skip()
	else:
		_draw_page()


func skip() -> void:
	if ending or guide:
		return
	page+=1
	index=0
	if page<parts.size():
		_draw_page()
	elif StageRun.story_part == "arrival":
		_guide()
	else:
		ending = true
		StageRun.story_part = ""
		StageRun.report = ""
		get_tree().change_scene_to_file.call_deferred("res://Scenes/ui/title_screen/title_screen.tscn")


func _guide() -> void:
	guide = true
	_clear()
	UI.picture(canvas,GROUP,Rect2(0,0,1920,1080))
	var panel := UI.panel(canvas,Rect2(80,60,738,954),Color("110e1bef"))
	UI.label(panel,tr("UI_HB_PROLOGUE"),Rect2(44,22,630,86),38,UI.GOLD)
	for i in 3:
		var y := 120+192*i
		UI.label(panel,tr(["UI_HB_STEP1","UI_HB_STEP2","UI_HB_STEP3"][i]),Rect2(44,y,622,46),24,UI.JADE)
		var hint := UI.label(panel,tr(["UI_HB_INTRO","UI_HB_PLAY","UI_HB_PACK"][i]),Rect2(44,y+51,645,115),21)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_entry=LineEdit.new()
	UI.place(panel,name_entry,Rect2(45,717,646,64))
	name_entry.mouse_filter=Control.MOUSE_FILTER_STOP
	name_entry.max_length=15
	name_entry.placeholder_text=tr("UI_HB_NAME")
	name_entry.text=StageRun.recruit_name
	name_entry.text_submitted.connect(func(_s): _begin())
	UI.button(panel,tr("UI_HB_BEGIN"),Rect2(45,821,646,78),_begin,UI.GOLD,23)


func _begin() -> void:
	if ending:
		return
	ending = true
	StageRun.recruit_name = name_entry.text.strip_edges()
	var r := StageRun.first_request()
	StageRun.set_accepted(r,true)
	StageRun.start_request(r)
	if not StageRun.recruit_name.is_empty():
		var recruit: UnitData = StageRun.party[0].data
		recruit.name_loc = {"ko":StageRun.recruit_name,"en":StageRun.recruit_name}


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_right"):
		advance()
	elif event.is_action_pressed("ui_left"):
		previous()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not guide:
		advance()
