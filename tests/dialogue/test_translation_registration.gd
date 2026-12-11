extends GutTest
# 대사 CSV 의 언어 칸에 내용이 있으면 그 .translation 이 프로젝트 설정에 등록돼 있어야 한다
# (안 하면 영어가 조용히 한국어로 떨어짐). dialogue/ 와 i18n/ 두 폴더를 본다
const DIRS := ["res://dialogue", "res://i18n"]

func _registered() -> PackedStringArray:
	return ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray())

func test_filled_locale_columns_are_registered():
	var registered := _registered()
	for d in DIRS:
		_check_dir(d, registered)

func _check_dir(d: String, registered: PackedStringArray) -> void:
	var dir := DirAccess.open(d)
	assert_not_null(dir, d)
	if dir == null:
		return
	for f in dir.get_files():
		if f.get_extension() != "csv":
			continue
		var name := f.get_basename()
		var file := FileAccess.open(d + "/" + f, FileAccess.READ)
		var header := file.get_csv_line()
		var filled := {}
		while not file.eof_reached():
			var row := file.get_csv_line()
			for i in range(1, mini(header.size(), row.size())):
				if row[i].strip_edges() != "":
					filled[i] = true
		for i in header.size():
			var col := header[i].strip_edges()
			if i == 0 or col == "keys" or col == "" or col.begins_with("_") or not filled.has(i):
				continue
			var path := "%s/%s.%s.translation" % [d, name, col]
			assert_true(registered.has(path), "%s 의 %s 칸에 내용이 있는데 %s 가 번역으로 등록 안 됨" % [f, col, path])
