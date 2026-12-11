class_name KoOnlyLabel
extends Label
## 한국어일 때만 보이는 장식용 영문 라벨 (예: 로고 밑 "Void Purifier", 도장 밑 "U R G E N T").
## 영어 화면에서는 바로 위의 주 글과 같은 말이 겹쳐 보이므로 숨긴다. 글 자체는 번역하지 않는다.
## 언어가 바뀌면(타이틀 설정 창) 바로 다시 정한다.


func _ready() -> void:
	_apply()


## 언어가 바뀔 때마다 보임 여부를 다시 맞춘다
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_apply()


## 지금 언어가 ko 로 시작하면 보이고, 아니면 숨긴다
func _apply() -> void:
	visible = TranslationServer.get_locale().begins_with("ko")
