extends GutTest
# KoOnlyLabel: 한국어일 때만 보이고, 언어가 바뀌면 따라 바뀐다

var _old := ""

func before_each():
	_old = TranslationServer.get_locale()

func after_each():
	TranslationServer.set_locale(_old)

func test_visible_only_in_korean():
	TranslationServer.set_locale("ko")
	var l := KoOnlyLabel.new()
	add_child_autofree(l)
	assert_true(l.visible)
	TranslationServer.set_locale("en")
	l.notification(NOTIFICATION_TRANSLATION_CHANGED)
	assert_false(l.visible)
	TranslationServer.set_locale("ko")
	l.notification(NOTIFICATION_TRANSLATION_CHANGED)
	assert_true(l.visible)

func test_hidden_on_ready_in_english():
	TranslationServer.set_locale("en")
	var l := KoOnlyLabel.new()
	add_child_autofree(l)
	assert_false(l.visible)
