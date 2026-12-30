extends GutTest
# 화면 글자 표(i18n/ui.csv) 검사 — Task 6~8 이 화면을 키로 바꿀 때마다 계속 통과해야 한다.
#
# 한글 하드코딩 검사 범위: Scripts/ui 의 .gd 와 Scenes/ui 의 .tscn 은 (하위 폴더 포함) 기본으로 전부 검사한다.
# 검사에서 빼려면 EXEMPT_FILES / EXEMPT_SCENES 에 경로와 이유를 한 줄로 적는다.
# 그 밖 폴더(Scripts/requests, items, instincts, stage, shop …)는 DONE_FILES / DONE_SCENES 에 올린 것만 검사한다.
# 일부러 남기는 줄은 그 줄 끝에 `# i18n-ignore` 를 단다(.gd 만).

const UI_CSV := "res://i18n/ui.csv"
## 키 글자 하나(따옴표로 감싼 리터럴 전체가 이 모양이어야 함 — "UI_SORT_" + id 같은 접두어는 안 걸림)
const KEY_LITERAL := "\"(UI_[A-Z0-9]+(?:_[A-Z0-9]+)*)\""
## csv 에 적을 수 있는 키 모양
const KEY_FORMAT := "^UI_[A-Z0-9]+(_[A-Z0-9]+)+$"
## 키 리터럴을 찾지 않는 최상위 폴더
## 기본 검사 폴더 (재귀)
const GUARD_SCRIPT_DIR := "res://Scripts/ui"
const GUARD_SCENE_DIR := "res://Scenes/ui"
## 기본 검사에서 빼는 스크립트 {경로: 이유}
const EXEMPT_FILES := {}
## 기본 검사에서 빼는 씬 {경로: 이유}
const EXEMPT_SCENES := {}
const SKIP_DIRS := ["addons", "tests", "docs", "i18n", "Art", "Art_src"]
## 기본 검사 폴더 밖에서 키로 다 바꾼 스크립트
const DONE_FILES: Array[String] = [
	"res://Scripts/ui/main_menu_item.gd", "res://Scripts/ui/office_panel.gd",
	"res://Scripts/ui/title_screen.gd", "res://Scripts/ui/settings_panel.gd", "res://Scripts/ui/office_screen.gd",
	"res://Scripts/ui/request_card.gd", "res://Scripts/ui/requests_board.gd", "res://Scripts/ui/void_map.gd",
	"res://Scripts/requests/request_data.gd",
	"res://Scripts/ui/stage_map.gd", "res://Scripts/ui/stage_node_view.gd", "res://Scripts/ui/shop_screen.gd",
	"res://Scripts/ui/look_button.gd", "res://Scripts/ui/shop_card.gd", "res://Scripts/ui/shop_thing.gd",
	"res://Scripts/ui/price_tag.gd", "res://Scripts/ui/deck_pick.gd", "res://Scripts/ui/pile_view.gd", "res://Scripts/ui/deck_pick_card.gd",
	"res://Scripts/ui/upgrade_pick.gd", "res://Scripts/ui/upgrade_offer.gd", "res://Scripts/cards/card_change.gd",
	"res://Scripts/ui/room_screen.gd", "res://Scripts/ui/card_gallery.gd", "res://Scripts/ui/card_view.gd",
	"res://Scripts/ui/bag_panel.gd", "res://Scripts/ui/item_slot.gd",
	"res://Scripts/items/consumable_line.gd", "res://Scripts/stage/stage_run.gd", "res://Scripts/shop/shop_data.gd",
	"res://Scripts/ui/battle_screen.gd", "res://Scripts/ui/unit_status_row.gd", "res://Scripts/ui/instinct_card.gd",
	"res://Scripts/instincts/instinct_data.gd",
]
## 기본 검사 폴더 밖에서 키로 다 바꾼 씬
const DONE_SCENES: Array[String] = [
	"res://Scenes/ui/title_screen/title_screen.tscn", "res://Scenes/ui/title_screen/main_menu_item.tscn",
	"res://Scenes/ui/settings_panel/settings_panel.tscn", "res://Scenes/ui/office_screen/office_screen.tscn",
	"res://Scenes/ui/office_screen/office_panel.tscn",
	"res://Scenes/ui/office_screen/requests_board.tscn", "res://Scenes/ui/office_screen/request_card.tscn",
	"res://Scenes/ui/office_screen/void_map.tscn",
	"res://Scenes/ui/office_screen/office_room.tscn", "res://Scenes/ui/stage_map/stage_map.tscn", "res://Scenes/ui/stage_map/stage_node_view.tscn",
	"res://Scenes/ui/shop_screen/shop_screen.tscn", "res://Scenes/ui/shop_screen/shop_card.tscn",
	"res://Scenes/ui/shop_screen/shop_thing.tscn", "res://Scenes/ui/shop_screen/price_tag.tscn",
	"res://Scenes/ui/shop_screen/deck_pick.tscn", "res://Scenes/ui/battle_screen/pile_view.tscn", "res://Scenes/ui/shop_screen/deck_pick_card.tscn",
	"res://Scenes/ui/shop_screen/upgrade_pick.tscn", "res://Scenes/ui/shop_screen/upgrade_offer.tscn",
	"res://Scenes/ui/room_screen/room_screen.tscn",
	"res://Scenes/ui/card_gallery/card_gallery.tscn", "res://Scenes/ui/card_view/card_view.tscn",
	"res://Scenes/ui/battle_screen/bag_panel.tscn", "res://Scenes/ui/battle_screen/item_slot.tscn",
	"res://Scenes/ui/battle_screen/battle_screen.tscn", "res://Scenes/ui/battle_screen/status_icon.tscn",
	"res://Scenes/ui/battle_screen/status_tooltip.tscn", "res://Scenes/ui/battle_screen/turn_portrait.tscn",
	"res://Scenes/ui/battle_screen/unit_status_row.tscn",
]

var _duplicates: PackedStringArray = []

# ui.csv 읽기 → {키: {"ko": .., "en": ..}}, 겹친 키는 _duplicates 에
func _load_table() -> Dictionary:
	var rows := {}
	_duplicates = PackedStringArray()
	var file := FileAccess.open(UI_CSV, FileAccess.READ)
	if file == null:
		return rows
	var header := file.get_csv_line()
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() < 2 or row[0].strip_edges() == "":
			continue
		var d := {}
		for i in range(1, mini(header.size(), row.size())):
			d[header[i].strip_edges()] = row[i]
		var key := row[0].strip_edges()
		if rows.has(key):
			_duplicates.append(key)
		rows[key] = d
	return rows

# 폴더 아래 지정한 확장자 파일 전부 (재귀)
func _files(dir_path: String, exts: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for f in dir.get_files():
		if exts.has(f.get_extension()):
			out.append(dir_path.path_join(f))
	for sub in dir.get_directories():
		out.append_array(_files(dir_path.path_join(sub), exts))
	return out

func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_as_text() if f else ""

# 프로젝트(res://) 전체의 .gd/.tscn/.tres 에서 키 리터럴 모으기 → {키: 출처}
func _used_keys() -> Dictionary:
	var re := RegEx.new()
	re.compile(KEY_LITERAL)
	var found := {}
	var root := DirAccess.open("res://")
	for d in root.get_directories():
		if d.begins_with(".") or SKIP_DIRS.has(d):
			continue
		for p in _files("res://" + d, ["gd", "tscn", "tres"]):
			for m in re.search_all(_read(p)):
				found[m.get_string(1)] = p
	return found

# 키 리터럴을 가진 씬 노드에 auto_translate_mode = 2(끔)가 있으면 그 노드 이름들
func _autotranslate_off(text: String) -> PackedStringArray:
	var re := RegEx.new()
	re.compile(KEY_LITERAL)
	var bad := PackedStringArray()
	for block in text.split("\n[node "):
		if re.search(block) != null and block.contains("auto_translate_mode = 2"):
			bad.append(block.get_slice("\n", 0))
	return bad

func test_all_used_keys_exist():
	var table := _load_table()
	var used := _used_keys()
	assert_gt(table.size(), 0, "ui.csv 가 비어 있음")
	for k in used:
		assert_true(table.has(k), "%s 가 ui.csv 에 없음 (%s)" % [k, used[k]])

func test_keys_well_formed_and_unique():
	var table := _load_table()
	var re := RegEx.new()
	re.compile(KEY_FORMAT)
	for k in table:
		assert_not_null(re.search(k), "키 모양이 UI_<영역>_<이름> 이 아님: %s" % k)
	assert_eq(_duplicates, PackedStringArray(), "ui.csv 에 겹친 키가 있음")

func test_ko_never_blank():
	var table := _load_table()
	for k in table:
		assert_ne(str(table[k].get("ko", "")).strip_edges(), "", "%s 의 ko 가 비어 있음" % k)

func test_scenes_keep_auto_translate():
	for p in _files("res://Scenes", ["tscn"]):
		var bad := _autotranslate_off(_read(p))
		assert_eq(bad, PackedStringArray(), "%s: 키 글자가 있는 노드에 auto_translate_mode = 2 (번역 꺼짐)" % p)

# 자리 표시자 종류별 개수: %d %s %.2f 류(공백 플래그 없음 — "50% done" 은 아님), {이름}
func _placeholders(text: String) -> Dictionary:
	var counts := {}
	var re := RegEx.new()
	re.compile("%[-+0#]*\\d*(?:\\.\\d+)?[dsfxXc]|\\{[^{}]+\\}")
	for m in re.search_all(text.replace("%%", "")):
		var t := m.get_string()
		counts[t] = int(counts.get(t, 0)) + 1
	return counts

func _percent_count(text: String) -> int:
	var n := 0
	var ph := _placeholders(text)
	for k in ph:
		if k.begins_with("%"):
			n += int(ph[k])
	return n

func test_placeholders_match():
	var table := _load_table()
	for k in table:
		var ko := str(table[k].get("ko", ""))
		var en := str(table[k].get("en", ""))
		# 어순이 언어마다 달라 % 는 한 줄에 하나만, 둘 이상이면 {이름} 을 쓴다
		assert_lt(_percent_count(ko), 2, "%s: ko 에 %% 자리 표시자가 둘 이상 — {이름} 을 쓸 것" % k)
		assert_lt(_percent_count(en), 2, "%s: en 에 %% 자리 표시자가 둘 이상 — {이름} 을 쓸 것" % k)
		if en.strip_edges() == "":
			continue
		assert_eq(_placeholders(en), _placeholders(ko), "%s: ko/en 자리 표시자가 다름" % k)

func test_placeholder_counter():
	assert_eq(_placeholders("%d명 %s %.1f {name} {name} 100%%"), {"%d": 1, "%s": 1, "%.1f": 1, "{name}": 2})
	assert_eq(_placeholders("50% done, 3% 완료"), {})
	assert_eq(_percent_count("%d and %s"), 2)

# 따옴표 밖 # 주석을 자른 줄 (따옴표 안 \" 같은 이스케이프는 건너뜀)
func _strip_comment(t: String) -> String:
	var in_q := ""
	var i := 0
	while i < t.length():
		var c := t[i]
		if c == "\\":
			i += 2
			continue
		if in_q != "":
			if c == in_q:
				in_q = ""
		elif c == "\"" or c == "'":
			in_q = c
		elif c == "#":
			return t.substr(0, i)
		i += 1
	return t

# 따옴표 안 한글이 있는 줄인지 (주석·로그·assert·i18n-ignore 줄은 제외)
func _is_player_hangul(line: String) -> bool:
	if line.contains("# i18n-ignore"):
		return false
	var t := line.strip_edges()
	if t.begins_with("#"):
		return false
	var skip := RegEx.new()
	skip.compile("\\b(push_warning|push_error|print|printerr|assert)\\(")
	if skip.search(t) != null:
		return false
	t = _strip_comment(t)
	var re := RegEx.new()
	re.compile("\"(?:[^\"\\\\]|\\\\.)*[\\x{AC00}-\\x{D7A3}](?:[^\"\\\\]|\\\\.)*\"|'(?:[^'\\\\]|\\\\.)*[\\x{AC00}-\\x{D7A3}](?:[^'\\\\]|\\\\.)*'")
	return re.search(t) != null

func test_hangul_detector():
	assert_true(_is_player_hangul('label.text = "시작"'))
	assert_true(_is_player_hangul('label.text = "그는 \\"왕\\" 이다" # 끝'))
	assert_false(_is_player_hangul('## 시작 버튼 "글"'))
	assert_false(_is_player_hangul('push_warning("실패")'))
	assert_false(_is_player_hangul('assert(x, "실패")'))
	assert_true(_is_player_hangul('my_print("시작")'))
	assert_false(_is_player_hangul('var x = 1 # "한글"'))
	assert_false(_is_player_hangul('var x = "\\"" # "한글"'))
	assert_false(_is_player_hangul('x = "한글" # i18n-ignore'))
	assert_false(_is_player_hangul('label.text = tr("UI_A")'))

# .tscn 은 따옴표 안 한글이 있는 속성 줄([ 로 시작하는 헤더·; 주석 제외)
func _is_scene_hangul(line: String) -> bool:
	var t := line.strip_edges()
	if t.begins_with("[") or t.begins_with(";"):
		return false
	var re := RegEx.new()
	re.compile("\"(?:[^\"\\\\]|\\\\.)*[\\x{AC00}-\\x{D7A3}](?:[^\"\\\\]|\\\\.)*\"")
	return re.search(t) != null

# 씬 글에서 한글이 박힌 줄들. 노드마다 나눠 보고, 에디터 설명이 "예시" 로 시작하는 노드는 넘어간다
func _scene_hangul_lines(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for block in ("\n" + text).split("\n["):
		if block.contains('\neditor_description = "예시'):
			continue
		# 첫 줄은 [node …] 같은 머리줄이라 뺀다
		for line in block.split("\n").slice(1):
			if not line.begins_with("editor_description = ") and _is_scene_hangul(line):
				out.append(line.strip_edges())
	return out

func test_scene_detector():
	assert_true(_is_scene_hangul('text = "시작"'))
	assert_true(_is_scene_hangul('popup/item_0/text = "창"'))
	assert_false(_is_scene_hangul('[node name="한글" type="Label"]'))
	assert_false(_is_scene_hangul('text = "UI_A_B"'))

# 실행하면 스크립트가 바꾸는 예시 글은 에디터 설명을 "예시" 로 시작하게 적은 노드에만 한글로 둘 수 있다
func test_scene_sample_text():
	var plain := '[node name="A" type="Label"]\ntext = "시작"\n\n[node name="B" type="Label"]\ntext = "UI_A_B"\n'
	assert_eq(_scene_hangul_lines(plain), PackedStringArray(['text = "시작"']))
	var sample := '[node name="A" type="Label"]\neditor_description = "예시 글: 스크립트가 바꾼다"\ntext = "시작"\n\n[node name="B" type="Label"]\ntext = "끝"\n'
	assert_eq(_scene_hangul_lines(sample), PackedStringArray(['text = "끝"']), "다음 노드에는 이어지지 않는다")
	assert_eq(_scene_hangul_lines('[node name="A"]\neditor_description = "여기를 고친다"\n'), PackedStringArray(), "에디터 설명은 게임에 안 나온다")

func test_autotranslate_detector():
	var scene := '[node name="A" type="Label"]\ntext = "UI_A_B"\nauto_translate_mode = 2\n\n[node name="B" type="Label"]\ntext = "UI_A_B"\n'
	assert_eq(_autotranslate_off(scene), PackedStringArray(['[node name="A" type="Label"]']))
	assert_eq(_autotranslate_off('[node name="C"]\ntext = "Hi"\nauto_translate_mode = 2\n'), PackedStringArray())

func test_done_lists_exist():
	pass_test("DONE 목록 %d 개 확인" % (DONE_FILES.size() + DONE_SCENES.size()))
	for p in DONE_FILES + DONE_SCENES:
		assert_true(FileAccess.file_exists(p), "DONE 목록의 파일이 없음: %s" % p)

# 검사할 스크립트: 기본 폴더 전부 (EXEMPT 제외) + DONE_FILES
func _guarded_files() -> PackedStringArray:
	var out := PackedStringArray()
	for p in _files(GUARD_SCRIPT_DIR, ["gd"]):
		if not EXEMPT_FILES.has(p):
			out.append(p)
	for p in DONE_FILES:
		if not out.has(p):
			out.append(p)
	return out

# 검사할 씬: 기본 폴더 전부 (EXEMPT 제외) + DONE_SCENES
func _guarded_scenes() -> PackedStringArray:
	var out := PackedStringArray()
	for p in _files(GUARD_SCENE_DIR, ["tscn"]):
		if not EXEMPT_SCENES.has(p):
			out.append(p)
	for p in DONE_SCENES:
		if not out.has(p):
			out.append(p)
	return out

func test_exempt_lists_exist():
	for p in EXEMPT_FILES.keys() + EXEMPT_SCENES.keys():
		assert_true(FileAccess.file_exists(p), "EXEMPT 목록의 파일이 없음: %s" % p)
	pass_test("EXEMPT %d 개 확인" % (EXEMPT_FILES.size() + EXEMPT_SCENES.size()))

func test_no_hangul_in_player_text():
	var files := _guarded_files()
	for p in files:
		var n := 0
		for line in _read(p).split("\n"):
			n += 1
			if _is_player_hangul(line):
				fail_test("%s:%d 화면 글자가 한글로 박혀 있음 — %s" % [p, n, line.strip_edges()])
	pass_test("스크립트 %d 개 검사" % files.size())

func test_no_hangul_in_scenes():
	var scenes := _guarded_scenes()
	for p in scenes:
		for line in _scene_hangul_lines(_read(p)):
			fail_test("%s 씬에 글자가 한글로 박혀 있음 (키로 바꾸거나, 스크립트가 바꾸는 예시 글이면 에디터 설명을 '예시' 로 시작하게) — %s" % [p, line])
	pass_test("씬 %d 개 검사" % scenes.size())
