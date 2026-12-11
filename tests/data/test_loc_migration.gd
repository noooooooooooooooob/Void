extends GutTest
## 옛 글 칸 → 언어별 묶음 칸 옮겨 담기(migrate_loc.gd) 확인.

const Migrate := preload("res://addons/card_importer/tools/migrate_loc.gd")


func test_migration_preserves_text() -> void:
	var card := CardData.new()
	card.name_ko = "타격"
	card.name_en = ""
	card.description_ko = "피해 6"
	card.description_en = "Deal 6"
	assert_true(Migrate.migrate(card))
	assert_eq(card.name_loc, {"ko": "타격"}, "빈 en 은 키 없음")
	assert_eq(card.description_loc, {"ko": "피해 6", "en": "Deal 6"})

	var req := RequestData.new()
	req.title = "제목"
	req.client_ko = "의뢰인A"
	req.client_en = "ClientA"
	req.quote = "말"
	req.rank = "3급"
	req.region = "남부"
	req.enemies = "적"
	req.reward_text = "보상"
	req.unlock_hint = "힌트"
	req.objectives = PackedStringArray(["하나", "둘"])
	assert_true(Migrate.migrate(req))
	assert_eq(req.title_loc, {"ko": "제목"})
	assert_eq(req.client_loc, {"ko": "의뢰인A", "en": "ClientA"})
	assert_eq(req.quote_loc, {"ko": "말"})
	assert_eq(req.rank_loc, {"ko": "3급"})
	assert_eq(req.region_loc, {"ko": "남부"})
	assert_eq(req.enemies_loc, {"ko": "적"})
	assert_eq(req.reward_text_loc, {"ko": "보상"})
	assert_eq(req.unlock_hint_loc, {"ko": "힌트"})
	assert_eq(req.objectives_loc.size(), 2)
	assert_eq(req.objectives_loc[1], {"ko": "둘"})

	var st := StatusData.new()
	st.display_name = "출혈"
	st.description = "피가 난다"
	assert_true(Migrate.migrate(st))
	assert_eq(st.name_loc, {"ko": "출혈"})
	assert_eq(st.description_loc, {"ko": "피가 난다"})

	var eq := EquipmentData.new()
	eq.display_name = "검"
	eq.name_en = "Sword"
	assert_true(Migrate.migrate(eq))
	assert_eq(eq.name_loc, {"ko": "검", "en": "Sword"})

	var step := LevelStep.new()
	step.line = "반개 — 공격 +10%"
	assert_true(Migrate.migrate(step))
	assert_eq(step.line_loc, {"ko": "반개 — 공격 +10%"})
	assert_eq(Migrate.mismatches(step).size(), 0)


func test_migrate_twice_is_noop() -> void:
	var card := CardData.new()
	card.name_ko = "타격"
	card.description_en = "Deal"
	var req := RequestData.new()
	req.title = "제목"
	req.objectives = PackedStringArray(["하나"])
	assert_true(Migrate.migrate(card))
	assert_true(Migrate.migrate(req))
	assert_false(Migrate.migrate(card))
	assert_false(Migrate.migrate(req))
	assert_eq(req.objectives_loc.size(), 1)
	# 빈 칸은 아무것도 안 만든다
	assert_false(Migrate.migrate(CardData.new()))


func test_embedded_level_step_found() -> void:
	var step := LevelStep.new()
	step.line = "줄"
	var out: Array[Resource] = []
	Migrate._collect([step], out)
	assert_eq(out.size(), 1)
