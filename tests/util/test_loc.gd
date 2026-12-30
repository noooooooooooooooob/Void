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


# --- 조사 (2026-12-30): 글에 "을(를)" 처럼 적어 두면 앞 글자의 받침에 맞춰 하나만 남긴다 ---

func test_josa_follows_final_consonant() -> void:
	assert_eq(Loc.josa("폭탄을(를) 버리고 쉴드를(을) 받는다"), "폭탄을 버리고 쉴드를(을) 받는다")   # 정해진 꼴만 바꾼다
	assert_eq(Loc.josa("폭탄을(를) 버리고 HP 포션을(를) 받는다"), "폭탄을 버리고 HP 포션을 받는다")
	assert_eq(Loc.josa("산 신사을(를) 덮었다"), "산 신사를 덮었다")
	assert_eq(Loc.josa("홍연이(가) 브람이(가)"), "홍연이 브람이")
	assert_eq(Loc.josa("세리아이(가) 고성은(는) 광산과(와)"), "세리아가 고성은 광산과")


func test_josa_ro_after_rieul() -> void:
	assert_eq(Loc.josa("마을으로(로) 항구으로(로) 산으로(로)"), "마을로 항구로 산으로")


func test_josa_after_digits_and_latin_letters() -> void:
	# 숫자는 읽는 소리대로: 3(삼) 받침 있음, 2(이) 없음. 영어 글자는 L M N R 만 받침 있음
	assert_eq(Loc.josa("3을(를) 2을(를) 1으로(로)"), "3을 2를 1로")
	assert_eq(Loc.josa("SP을(를) ATM을(를)"), "SP를 ATM을")


func test_josa_skips_closing_marks_and_leaves_other_text() -> void:
	assert_eq(Loc.josa("\"폭탄\"을(를) [쉴드]을(를)"), "\"폭탄\"을 [쉴드]를")
	assert_eq(Loc.josa("Discard Bomb"), "Discard Bomb")
	assert_eq(Loc.josa("을(를)"), "을(를)", "앞에 글자가 없으면 그대로")
