extends GutTest
# 화면 글자 표(i18n/ui.csv) 검사 — Task 6~8 이 화면을 키로 바꿀 때마다 계속 통과해야 한다.
#
# DONE_FILES 에 파일을 더하는 법: 화면 스크립트를 키(tr("UI_…"))로 다 바꿨으면 그 .gd 경로
# (예: "res://Scripts/ui/title_screen.gd")를 아래 배열에 한 줄 추가한다. 그러면
# test_no_hangul_in_player_text 가 그 파일에서 주석·로그 줄이 아닌 한글 따옴표 글자를 실패로 본다.

const UI_CSV := "res://i18n/ui.csv"
const KEY_PATTERN := "UI_[A-Z0-9_]+"
## 키로 다 바꾼 화면 스크립트 (처음엔 비어 있음)
const DONE_FILES: Array[String] = []

# ui.csv 읽기 → {키: {"ko": .., "en": ..}}
func _load_table() -> Dictionary:
	var rows := {}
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
		rows[row[0].strip_edges()] = d
	return rows

func _files(dir_path: String, ext: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for f in dir.get_files():
		if f.get_extension() == ext:
			out.append(dir_path.path_join(f))
	for sub in dir.get_directories():
		out.append_array(_files(dir_path.path_join(sub), ext))
	return out

func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_as_text() if f else ""

# 스크립트에서 tr("UI_…") / tr(&"UI_…") 키 모으기 → {키: 출처}
func _script_keys() -> Dictionary:
	var re := RegEx.new()
	re.compile("\\btr\\(\\s*&?\"(" + KEY_PATTERN + ")\"")
	var found := {}
	for p in _files("res://Scripts", "gd"):
		for m in re.search_all(_read(p)):
			found[m.get_string(1)] = p
	return found

# 씬에서 text/tooltip_text/placeholder_text = "UI_…" 키 모으기
func _scene_keys() -> Dictionary:
	var re := RegEx.new()
	re.compile("(?m)^(?:text|tooltip_text|placeholder_text)\\s*=\\s*\"(" + KEY_PATTERN + ")\"")
	var found := {}
	for p in _files("res://Scenes", "tscn"):
		for m in re.search_all(_read(p)):
			found[m.get_string(1)] = p
	return found

func test_all_used_keys_exist():
	var table := _load_table()
	var used := _script_keys()
	used.merge(_scene_keys())
	assert_gt(table.size(), 0, "ui.csv 가 비어 있음")
	for k in used:
		assert_true(table.has(k), "%s 가 ui.csv 에 없음 (%s)" % [k, used[k]])

func test_ko_never_blank():
	var table := _load_table()
	assert_gt(table.size(), 0, "ui.csv 가 비어 있음")
	for k in table:
		assert_ne(str(table[k].get("ko", "")).strip_edges(), "", "%s 의 ko 가 비어 있음" % k)

# 자리 표시자 종류별 개수: %d %s %.2f 류, {이름}
func _placeholders(text: String) -> Dictionary:
	var counts := {}
	var re := RegEx.new()
	re.compile("%[-+ 0#]*\\d*(?:\\.\\d+)?[dsfxXc]|\\{[^{}]+\\}")
	for m in re.search_all(text.replace("%%", "")):
		var t := m.get_string()
		counts[t] = int(counts.get(t, 0)) + 1
	return counts

func test_placeholders_match():
	var table := _load_table()
	for k in table:
		var en := str(table[k].get("en", ""))
		if en.strip_edges() == "":
			continue
		var ko := str(table[k].get("ko", ""))
		assert_eq(_placeholders(en), _placeholders(ko), "%s: ko/en 자리 표시자가 다름" % k)

func test_placeholder_counter():
	assert_eq(_placeholders("%d명 %s %.1f {name} {name} 100%%"), {"%d": 1, "%s": 1, "%.1f": 1, "{name}": 2})

# 따옴표 안 한글이 있는 줄인지 (주석·로그·assert 줄은 제외)
func _is_player_hangul(line: String) -> bool:
	var t := line.strip_edges()
	if t.begins_with("#"):
		return false
	for skip in ["push_warning(", "push_error(", "print(", "printerr(", "assert("]:
		if t.contains(skip):
			return false
	# 줄 끝 주석 제거(문자열 안 # 은 드물어 단순 처리 대신 따옴표 밖 # 만 자름)
	var in_q := ""
	var cut := t.length()
	for i in t.length():
		var c := t[i]
		if in_q != "":
			if c == "\\":
				continue
			if c == in_q:
				in_q = ""
		elif c == "\"" or c == "'":
			in_q = c
		elif c == "#":
			cut = i
			break
	t = t.substr(0, cut)
	var re := RegEx.new()
	re.compile("\"[^\"]*[\\x{AC00}-\\x{D7A3}][^\"]*\"|'[^']*[\\x{AC00}-\\x{D7A3}][^']*'")
	return re.search(t) != null

func test_hangul_detector():
	assert_true(_is_player_hangul('label.text = "시작"'))
	assert_false(_is_player_hangul('## 시작 버튼 "글"'))
	assert_false(_is_player_hangul('push_warning("실패")'))
	assert_false(_is_player_hangul('var x = 1 # "한글"'))
	assert_false(_is_player_hangul('label.text = tr("UI_A")'))

func test_no_hangul_in_player_text():
	for p in DONE_FILES:
		var n := 0
		for line in _read(p).split("\n"):
			n += 1
			if _is_player_hangul(line):
				fail_test("%s:%d 화면 글자가 한글로 박혀 있음 — %s" % [p, n, line.strip_edges()])
	pass_test("DONE_FILES %d 개 검사" % DONE_FILES.size())
