extends GutTest
## 데이터 리소스의 언어별 글 칸(`*_loc`)과 `loc_*()` 함수 확인.

var _saved_locale := ""


func before_each() -> void:
	_saved_locale = TranslationServer.get_locale()
	Loc.pseudo = false


func after_each() -> void:
	TranslationServer.set_locale(_saved_locale)
	Loc.pseudo = false


## 같은 값을 ko·en 두 언어로 확인하는 도우미
func _check(getter: Callable, ko: String, en: String) -> void:
	TranslationServer.set_locale("ko")
	assert_eq(getter.call(), ko)
	TranslationServer.set_locale("en")
	assert_eq(getter.call(), en)


func test_card_loc() -> void:
	var r := CardData.new()
	r.name_loc = {"ko": "타격", "en": "Strike"}
	r.description_loc = {"ko": "피해", "en": "Damage"}
	_check(r.loc_name, "타격", "Strike")
	_check(r.loc_description, "피해", "Damage")


func test_keyword_loc() -> void:
	var r := KeywordData.new()
	r.name_loc = {"ko": "출혈", "en": "Bleed"}
	r.description_loc = {"ko": "설명", "en": "Desc"}
	_check(r.loc_name, "출혈", "Bleed")
	_check(r.loc_description, "설명", "Desc")


func test_equipment_loc() -> void:
	var r := EquipmentData.new()
	r.name_loc = {"ko": "검", "en": "Sword"}
	r.description_loc = {"ko": "날카롭다", "en": "Sharp"}
	_check(r.loc_name, "검", "Sword")
	_check(r.loc_description, "날카롭다", "Sharp")


func test_consumable_loc() -> void:
	var r := ConsumableData.new()
	r.name_loc = {"ko": "물약", "en": "Potion"}
	r.description_loc = {"ko": "회복", "en": "Heal"}
	_check(r.loc_name, "물약", "Potion")
	_check(r.loc_description, "회복", "Heal")


func test_status_loc() -> void:
	var r := StatusData.new()
	r.name_loc = {"ko": "집중", "en": "Focus"}
	r.description_loc = {"ko": "SP", "en": "SP up"}
	_check(r.loc_name, "집중", "Focus")
	_check(r.loc_description, "SP", "SP up")


func test_instinct_loc() -> void:
	var r := InstinctData.new()
	r.name_loc = {"ko": "송곳니", "en": "Fang"}
	r.description_loc = {"ko": "물기", "en": "Bite"}
	_check(r.loc_name, "송곳니", "Fang")
	_check(r.loc_description, "물기", "Bite")


func test_unit_loc_name() -> void:
	var r := UnitData.new()
	r.name_loc = {"ko": "홍연", "en": "Hongyeon"}
	_check(r.loc_name, "홍연", "Hongyeon")


func test_level_step_loc_line() -> void:
	var r := LevelStep.new()
	r.line_loc = {"ko": "반개 — 공격 +10%", "en": "Half-open — ATK +10%"}
	_check(r.loc_line, "반개 — 공격 +10%", "Half-open — ATK +10%")


func test_request_loc_fields() -> void:
	var r := RequestData.new()
	r.title_loc = {"ko": "하수도", "en": "Sewer"}
	r.client_loc = {"ko": "감독관", "en": "Overseer"}
	r.quote_loc = {"ko": "도와줘", "en": "Help"}
	r.rank_loc = {"ko": "3급", "en": "Rank 3"}
	r.region_loc = {"ko": "남부", "en": "South"}
	r.enemies_loc = {"ko": "괴한", "en": "Thug"}
	r.reward_text_loc = {"ko": "자금", "en": "Funds"}
	_check(r.loc_title, "하수도", "Sewer")
	_check(r.loc_client, "감독관", "Overseer")
	_check(r.loc_quote, "도와줘", "Help")
	_check(r.loc_rank, "3급", "Rank 3")
	_check(r.loc_region, "남부", "South")
	_check(r.loc_enemies, "괴한", "Thug")
	_check(r.loc_reward_text, "자금", "Funds")
	r.unlock_hint_loc = {"ko": "3장 완료 후 해금", "en": "Unlocks after Ch. 3"}
	_check(r.loc_unlock_hint, "3장 완료 후 해금", "Unlocks after Ch. 3")


func test_request_loc_objectives() -> void:
	var r := RequestData.new()
	var items: Array[Dictionary] = [{"ko": "처치", "en": "Defeat"}, {"ko": "생존"}]
	r.objectives_loc = items
	TranslationServer.set_locale("ko")
	assert_eq(r.loc_objectives(), PackedStringArray(["처치", "생존"]))
	TranslationServer.set_locale("en")
	assert_eq(r.loc_objectives(), PackedStringArray(["Defeat", "생존"]))
