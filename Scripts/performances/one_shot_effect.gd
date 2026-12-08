class_name OneShotEffect
extends AnimatedSprite2D
## 한 번 재생하고 스스로 지워지는 그림 이펙트 (2026-12-09). 피격 이펙트(BattleScreen.hit_effect·CardPerformance.hit_effect) 씬의 루트로 쓴다.
## 쓰는 법: 이 스크립트를 붙인 AnimatedSprite2D 씬을 만들고 SpriteFrames 의 지금 동작을 반복 끔으로 둔다.
## 전투 화면이 씬을 띄우면 처음 장부터 재생하고, 마지막 장이 끝나면 지워진다. 예) Scenes/performances/hit_spark.tscn


func _ready() -> void:
	animation_finished.connect(queue_free)
	frame = 0
	play()
