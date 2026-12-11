extends GutTest
# 대사 표(CSV) 읽기: 머리글로 열 찾기, 따옴표 안 쉼표·줄바꿈, 빈 칸 판정, 번역 등록.

const CSV := "keys,_speaker,_expression,_memo,ko,en\nS01_001,kid_a,,,안녕,Hi\nS01_002,hero,smile,,\"그래, \"\"좋아\"\"\n둘째 줄\",\nS01_003,hero,,,,\n"
const TMP := "user://test_dialogue.csv"

# 테스트용 CSV 는 res:// 에 두면 번역으로 가져와지므로 user:// 에 쓴다
func _table(text: String) -> DialogueTable:
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	return DialogueTable.load_csv(TMP)

func after_each() -> void:
	if FileAccess.file_exists(TMP):
		DirAccess.remove_absolute(TMP)

func test_reads_speaker_and_expression() -> void:
	var t := _table(CSV)
	assert_eq(t.speaker_of("S01_001"), "kid_a")
	assert_eq(t.expression_of("S01_002"), "smile")

func test_quoted_comma_and_newline() -> void:
	var t := _table(CSV)
	assert_true(t.has_line("S01_003"))
	assert_eq(t.cell_of("S01_002", "ko"), "그래, \"좋아\"\n둘째 줄")
	assert_false(t.has_line("둘째 줄\""))

func test_is_blank() -> void:
	var t := _table(CSV)
	assert_false(t.is_blank("S01_001", "en"))
	assert_true(t.is_blank("S01_002", "en_US"))
	assert_true(t.is_blank("S01_003", "ko"))

func test_column_order_free() -> void:
	var t := _table("ko,keys,_speaker\n가,K1,hero\n")
	assert_eq(t.speaker_of("K1"), "hero")

func test_missing_file_is_empty() -> void:
	var t := DialogueTable.load_csv("user://nope.csv")
	assert_false(t.has_line("S01_001"))

func test_missing_key_is_empty_strings() -> void:
	var t := _table(CSV)
	assert_eq(t.speaker_of("none"), "")
	assert_eq(t.expression_of("none"), "")

func test_names_translation() -> void:
	var old := TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	assert_eq(tr("NAME_HERO"), "Hero")
	TranslationServer.set_locale("ja")
	assert_eq(tr("NAME_HERO"), "주인공")
	TranslationServer.set_locale(old)

func test_bom_with_keys_not_first_column() -> void:
	var t := _table("\ufeffko,keys,_speaker\n가,K1,hero\n")
	assert_true(t.has_line("K1"))
	assert_eq(t.speaker_of("K1"), "hero")

func test_duplicate_key_later_row_wins() -> void:
	var t := _table("keys,ko\nK1,첫째\nK1,둘째\n")
	assert_eq(t.cell_of("K1", "ko"), "둘째")
