extends GutHookScript
## 테스트 시작 전에 한 번 도는 GUT 훅 (.gutconfig.json 의 pre_run_script).
## GameSettings 가 user://settings.cfg 에 저장된 언어(예: 게임에서 English 로 바꿔 둔 값)를
## 적용하므로, 테스트는 늘 기본 언어 ko·가짜 글 끔 상태에서 시작하게 맞춘다.


func run() -> void:
	TranslationServer.set_locale("ko")
	Loc.pseudo = false
