extends GutTest
## 스크립트에서 쓰면 안 되는 모양을 찾는다.

const FOLDERS := ["res://Scripts", "res://addons/card_importer", "res://addons/performance_stage_view", "res://addons/board_shape_editor"]


# 익명 함수를 call_deferred 하면, 그 사이에 노드가 지워졌을 때 Godot 이 꺼진다
# (익명 함수는 자기 노드를 id 가 아니라 주소로 붙잡는다, 4.7.2 에서 확인). 이름 있는 함수를 쓴다
func test_no_anonymous_function_is_deferred():
	var one_line := RegEx.create_from_string("func\\s*\\(.*\\)\\s*\\.call_deferred\\(")
	var last_line := RegEx.create_from_string("^\\s*\\)\\s*\\.call_deferred\\(")
	var bad: Array[String] = []
	var checked := 0
	for folder in FOLDERS:
		for path in _scripts(folder):
			checked += 1
			var lines := FileAccess.get_file_as_string(path).split("\n")
			for i in lines.size():
				if one_line.search(lines[i]) or last_line.search(lines[i]):
					bad.append("%s:%d" % [path, i + 1])
	assert_gt(checked, 100)
	assert_eq(bad, [])


func _scripts(folder: String) -> Array[String]:
	var found: Array[String] = []
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".gd"):
			found.append(folder.path_join(name))
	for name in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder.path_join(name)))
	return found
