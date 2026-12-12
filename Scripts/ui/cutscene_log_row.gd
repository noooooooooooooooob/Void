class_name CutsceneLogRow
extends VBoxContainer
## 컷신 기록 창의 대사 한 줄 (말한 사람 이름 + 대사). 기록 창(CutsceneControls)이 지난 대사 수만큼 복제해 쓴다.

@onready var _name: Label = %SpeakerName
@onready var _text: Label = %LineText

## 이름과 대사를 채운다. 트리에 들어간 뒤에 부른다.
func set_line(speaker_name: String, text: String) -> void:
	_name.text = speaker_name
	_text.text = text
