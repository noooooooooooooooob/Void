class_name Toast
extends PanelContainer
## 위쪽 가운데에 잠깐 뜨는 한 줄 알림 (`Scenes/ui/toast/toast.tscn`). "혈안 4단계가 되면 쓸 수 있습니다" 같은 짧은 까닭을 알린다.
## 화면에 놓고 say("…") 를 부른다. 나타나고 사라지는 움직임과 시간은 씬의 AnimationPlayer (say) 에서 고친다.


func _ready() -> void:
	hide()


## text 를 띄운다. 이미 떠 있으면 새 글로 바꾸고 처음부터 다시 잰다
func say(text: String) -> void:
	%Text.text = text
	reset_size()
	show()
	%AnimationPlayer.stop()
	%AnimationPlayer.play(&"say")
