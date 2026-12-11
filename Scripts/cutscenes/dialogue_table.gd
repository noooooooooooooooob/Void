class_name DialogueTable
extends RefCounted
## 대사 표(CSV) 읽기. 컷신 재생기가 키로 화자·표정을 찾고, 그 언어 칸이 비었는지 물을 때 쓴다.
## 머리글(첫 줄)로 열을 찾으므로 열 순서는 자유. `keys` 열이 키(없으면 첫 열).
## 화자는 `_speaker`, 표정은 `_expression` 열. 말 자체는 번역(.translation)이 맡는다.

## 키 -> {머리글 -> 칸 글자}
var _rows: Dictionary = {}
## 머리글 목록 (언어 열 존재 확인용)
var _headers: PackedStringArray = PackedStringArray()

## CSV 를 읽어 표를 만든다. 못 읽으면 경고를 남기고 빈 표를 돌려준다.
static func load_csv(path: String) -> DialogueTable:
	var table := DialogueTable.new()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_warning("대사 표를 못 읽음: %s" % path)
		return table
	# get_csv_line 이 따옴표 안 쉼표·줄바꿈을 한 칸으로 묶어 준다
	var header := f.get_csv_line()
	# 엑셀이 저장한 UTF-8 BOM 이 첫 머리글에 붙어 있으면 뗀다
	if header.size() > 0:
		header[0] = header[0].trim_prefix("\ufeff")
	table._headers = header
	var key_col := header.find("keys")
	if key_col < 0:
		key_col = 0  # keys 머리글이 없으면 첫 열이 키
	while not f.eof_reached():
		var cells := f.get_csv_line()
		if cells.size() <= key_col or cells[key_col] == "":
			continue  # 빈 줄·키 없는 줄
		if table._rows.has(cells[key_col]):
			push_warning("대사 표에 같은 키가 두 번 나옴 (뒤의 줄이 이김): %s" % cells[key_col])
		var row := {}
		for i in header.size():
			row[header[i]] = cells[i] if i < cells.size() else ""
		table._rows[cells[key_col]] = row
	return table

## 이 키의 줄이 표에 있는가.
func has_line(key: String) -> bool:
	return _rows.has(key)

## 화자 id (`_speaker` 칸). 없으면 "".
func speaker_of(key: String) -> String:
	return cell_of(key, "_speaker")

## 표정 id (`_expression` 칸). 없으면 "".
func expression_of(key: String) -> String:
	return cell_of(key, "_expression")

## 그 언어 칸이 없거나 비었는가. locale 은 "en_US" 처럼 와도 앞 2글자("en")로 열을 찾는다.
func is_blank(key: String, locale: String) -> bool:
	var col := locale
	if not _headers.has(col):
		col = locale.substr(0, 2)
	if not _headers.has(col):
		return true
	return cell_of(key, col) == ""

## 키 줄의 한 칸 글자 (열 이름은 머리글 그대로). 줄이나 열이 없으면 "".
func cell_of(key: String, column: String) -> String:
	if not _rows.has(key):
		return ""
	return _rows[key].get(column, "")
