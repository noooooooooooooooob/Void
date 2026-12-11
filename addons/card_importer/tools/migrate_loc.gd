@tool
extends SceneTree
## 한 번짜리 옮겨 담기 스크립트 (2026-12-11 전체 현지화, Task 4 에서 지움).
## 옛 글 칸(name_ko·display_name·description 등)의 글을 새 언어별 묶음 칸(*_loc)에 복사하고,
## 데이터 .tres 를 Godot 이 직접 저장한 뒤 다시 읽어 옛 글과 새 글이 같은지 확인한다.
## 실행(에디터 끈 상태, 먼저 복사본): Godot --headless --editor --path . -s res://addons/card_importer/tools/migrate_loc.gd
## 옛 칸은 지우지 않는다 (Task 4 에서 지움). 이미 옮긴 칸은 건드리지 않으므로 여러 번 돌려도 같다.

## 옮기지 않고 훑을 폴더 (애드온·캐시)
const SKIP_DIRS := ["addons", ".godot", ".superpowers", "docs", "tests", ".git"]
## _process 몇 번째 프레임에 저장할지 (헤드리스로 .tres 를 저장할 땐 3번째 프레임 — uid 가 빠지지 않게)
const RUN_FRAME := 3

var _frame := 0


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < RUN_FRAME:
		return false
	var failed := run("res://")
	quit(1 if failed else 0)
	return true


## 프로젝트 전체를 옮기고 저장하고 검증한다. 하나라도 어긋나면 true(실패)를 돌려주고 멈춘다.
static func run(root: String) -> bool:
	var counts := {}  # 클래스 이름 → {files, fields}
	var steps := 0
	var files_touched := 0
	for path in _all_tres(root):
		var res := ResourceLoader.load(path)
		if res == null:
			continue
		var changed := {}  # 클래스 이름 → 채운 칸 수
		_migrate_deep(res, changed)
		if changed.is_empty():
			continue
		var n := 0
		for k in changed:
			n += changed[k]
			var c: Dictionary = counts.get(k, {"files": 0, "fields": 0})
			c["files"] += 1
			c["fields"] += changed[k]
			counts[k] = c
		steps += int(changed.get("LevelStep", 0))
		files_touched += 1
		print("MIGRATE ", path, " fields=", n, " ", changed)
		var err := ResourceSaver.save(res, path)
		if err != OK:
			print("FAIL save ", path, " err=", err)
			return true
		# 저장한 파일을 캐시 없이 다시 읽어 옛 글과 새 글이 같은지 비교한다
		var fresh := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		var bad := mismatches(fresh)
		if not bad.is_empty():
			print("FAIL mismatch ", path, " ", bad)
			return true
	print("SUMMARY files_touched=", files_touched, " per_class=", counts)
	print("DONE ok")
	return false


## 리소스 하나(자기 자신만, 하위 리소스는 안 봄)의 옛 칸을 새 칸으로 옮긴다. 옮긴 게 있으면 true.
static func migrate(res: Resource) -> bool:
	return _fill(res) > 0


## 옛 칸 → 새 칸 표를 읽어 [[새 칸, [옛 칸...]], ...] 로. 옛 칸 1개면 ko, 2개면 ko·en.
static func _table(res: Resource) -> Array:
	if res is CardData or res is KeywordData:
		return [["name_loc", ["name_ko", "name_en"]], ["description_loc", ["description_ko", "description_en"]]]
	if res is EquipmentData or res is ConsumableData:
		return [["name_loc", ["display_name", "name_en"]], ["description_loc", ["description_ko", "description_en"]]]
	if res is StatusData or res is InstinctData:
		return [["name_loc", ["display_name"]], ["description_loc", ["description"]]]
	if res is UnitData:
		return [["name_loc", ["display_name"]]]
	if res is LevelStep:
		return [["line_loc", ["line"]]]
	if res is RequestData:
		return [
			["title_loc", ["title"]], ["quote_loc", ["quote"]], ["rank_loc", ["rank"]],
			["region_loc", ["region"]], ["enemies_loc", ["enemies"]], ["reward_text_loc", ["reward_text"]],
			["unlock_hint_loc", ["unlock_hint"]], ["client_loc", ["client_ko", "client_en"]],
		]
	return []


## 옛 글로 만든 묶음 (빈 글은 키 없음)
static func _expected(res: Resource, olds: Array) -> Dictionary:
	var ko := str(res.get(olds[0]))
	var en := str(res.get(olds[1])) if olds.size() > 1 else ""
	return Loc.make(ko, en)


## 채운 칸 수를 돌려준다. 이미 들어 있는 언어 글은 덮어쓰지 않는다.
static func _fill(res: Resource) -> int:
	var count := 0
	for entry in _table(res):
		var target: Dictionary = res.get(entry[0])
		var want := _expected(res, entry[1])
		for key in want:
			if str(target.get(key, "")) == "":
				target[key] = want[key]
				count += 1
	if res is RequestData:
		# 목표 목록은 원소마다 묶음 하나
		var req := res as RequestData
		for i in req.objectives.size():
			while req.objectives_loc.size() <= i:
				req.objectives_loc.append({})
			var d: Dictionary = req.objectives_loc[i]
			if req.objectives[i] != "" and str(d.get("ko", "")) == "":
				d["ko"] = req.objectives[i]
				req.objectives_loc[i] = d
				count += 1
	return count


## 리소스와 그 안에 든 하위 리소스(파일 따로가 아닌 것)를 모두 옮긴다. changed 에 클래스별 채운 칸 수를 더한다.
static func _migrate_deep(res: Resource, changed: Dictionary, seen := {}) -> void:
	if seen.has(res):
		return
	seen[res] = true
	var n := _fill(res)
	if n > 0:
		var cname: String = res.get_script().get_global_name() if res.get_script() else res.get_class()
		changed[cname] = int(changed.get(cname, 0)) + n
	for sub in _embedded(res):
		_migrate_deep(sub, changed, seen)


## res 의 속성에 든 내장(하위) 리소스들. 따로 파일인 리소스(resource_path 가 파일)는 제외.
static func _embedded(res: Resource) -> Array[Resource]:
	var out: Array[Resource] = []
	for p in res.get_property_list():
		if not (p["usage"] & PROPERTY_USAGE_STORAGE):
			continue
		var v: Variant = res.get(p["name"])
		_collect(v, out)
	return out


static func _collect(v: Variant, out: Array[Resource]) -> void:
	if v is Resource:
		var r := v as Resource
		if r.resource_path == "" or r.resource_path.contains("::"):
			out.append(r)
	elif v is Array:
		for item in v:
			_collect(item, out)
	elif v is Dictionary:
		for item in v.values():
			_collect(item, out)


## 저장 뒤 다시 읽은 리소스(와 내장 리소스)에서 옛 글과 새 글이 다른 곳 목록. 비어 있으면 통과.
static func mismatches(res: Resource) -> Array[String]:
	var out: Array[String] = []
	_check_deep(res, out, {})
	return out


static func _check_deep(res: Resource, out: Array[String], seen: Dictionary) -> void:
	if seen.has(res):
		return
	seen[res] = true
	for entry in _table(res):
		var target: Dictionary = res.get(entry[0])
		var want := _expected(res, entry[1])
		for key in want:
			if str(target.get(key, "")) != want[key]:
				out.append("%s.%s[%s]" % [res.resource_path, entry[0], key])
	if res is RequestData:
		var req := res as RequestData
		for i in req.objectives.size():
			var ok := i < req.objectives_loc.size() and str(req.objectives_loc[i].get("ko", "")) == req.objectives[i]
			if req.objectives[i] != "" and not ok:
				out.append("%s.objectives_loc[%d]" % [res.resource_path, i])
	for sub in _embedded(res):
		_check_deep(sub, out, seen)


## root 아래 .tres 경로 전부 (SKIP_DIRS 제외)
static func _all_tres(root: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(root)
	if dir == null:
		return out
	for sub in dir.get_directories():
		if sub in SKIP_DIRS:
			continue
		out.append_array(_all_tres(root.path_join(sub)))
	for f in dir.get_files():
		if f.ends_with(".tres"):
			out.append(root.path_join(f))
	return out
