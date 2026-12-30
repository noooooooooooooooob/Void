extends GutTest
# 화면 씬을 에디터에서 열었을 때도 게임과 같은 크기인지: 창을 꽉 채우는 루트에 크기가 더 붙어 있으면
# 씬만 따로 열거나(F6) 다른 곳에 넣었을 때 두 배로 커져 자리가 모두 밀린다.

const DIR := "res://Scenes/ui"

func _scenes(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scenes(dir.path_join(d)))
	return out

# 루트 노드에 적힌 "이름 = 숫자" 값들
func _root_values(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var from := text.find("\n[node ")
	var to := text.find("\n[", from + 1)
	var out := {}
	for line in text.substr(from, to - from if to > 0 else -1).split("\n"):
		var pair := line.split(" = ")
		if pair.size() == 2 and pair[1].is_valid_float():
			out[pair[0]] = pair[1].to_float()
	return out


func test_full_window_scenes_have_no_extra_size():
	var scenes := _scenes(DIR)
	assert_gt(scenes.size(), 50)
	var bad := PackedStringArray()
	for path in scenes:
		var v := _root_values(path)
		for side in [["left", "right"], ["top", "bottom"]]:
			if v.get("anchor_" + side[0], 0.0) == 0.0 and v.get("anchor_" + side[1], 0.0) == 1.0 and v.get("offset_" + side[1], 0.0) > 0.0:
				bad.append(path)
	assert_eq(bad, PackedStringArray())
