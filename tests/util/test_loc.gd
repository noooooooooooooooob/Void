extends GutTest

var _saved_locale := ""


func before_each() -> void:
	_saved_locale = TranslationServer.get_locale()
	Loc.pseudo = false


func after_each() -> void:
	TranslationServer.set_locale(_saved_locale)
	Loc.pseudo = false


func test_pick_current_locale() -> void:
	TranslationServer.set_locale("en")
	assert_eq(Loc.pick({"ko": "방어", "en": "Defend"}), "Defend")


func test_pick_region_locale() -> void:
	TranslationServer.set_locale("en_US")
	assert_eq(Loc.pick({"ko": "방어", "en": "Defend"}), "Defend")


func test_pick_falls_back_to_ko() -> void:
	TranslationServer.set_locale("en")
	assert_eq(Loc.pick({"ko": "방어"}), "방어")


func test_pick_blank_counts_as_missing() -> void:
	TranslationServer.set_locale("en")
	assert_eq(Loc.pick({"ko": "방어", "en": ""}), "방어")


func test_pick_empty() -> void:
	TranslationServer.set_locale("en")
	assert_eq(Loc.pick({}), "")


func test_make_skips_blank() -> void:
	assert_eq(Loc.make("방어"), {"ko": "방어"})
	assert_eq(Loc.make("방어", "Defend"), {"ko": "방어", "en": "Defend"})
	assert_eq(Loc.make("", "Defend"), {"en": "Defend"})


func test_pick_list() -> void:
	TranslationServer.set_locale("en")
	var out := Loc.pick_list([{"ko": "가", "en": "A"}, {"ko": "나"}])
	assert_eq(out, PackedStringArray(["A", "나"]))


func test_pseudo_fills_missing() -> void:
	TranslationServer.set_locale("en")
	Loc.pseudo = true
	var s := Loc.pick({"ko": "방어"})
	assert_true(s.begins_with("⟦"))
	assert_true(s.ends_with("⟧"))
	assert_gte(s.length(), 4)
	assert_eq(Loc.pick({"ko": "방어", "en": "Defend"}), "Defend")


func test_pseudo_off_in_ko() -> void:
	TranslationServer.set_locale("ko")
	Loc.pseudo = true
	assert_eq(Loc.pick({"ko": "방어"}), "방어")


func test_pick_null_counts_as_missing() -> void:
	TranslationServer.set_locale("en")
	assert_eq(Loc.pick({"ko": "방어", "en": null}), "방어")
	assert_eq(Loc.pick({"ko": null, "en": null}), "")


func test_pick_ko_region_locale() -> void:
	TranslationServer.set_locale("ko_KR")
	assert_eq(Loc.pick({"ko": "방어", "en": "Defend"}), "방어")


func test_pick_list_skips_non_dictionary() -> void:
	TranslationServer.set_locale("en")
	assert_eq(Loc.pick_list([{"en": "A"}, "oops", null]), PackedStringArray(["A", "", ""]))


func test_pick_string_name_value() -> void:
	TranslationServer.set_locale("en")
	assert_eq(Loc.pick({"ko": &"방어"}), "방어")
