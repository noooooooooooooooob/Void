extends GutTest
## 먹과 양피지 테마: 글꼴·크기·버튼 상태·색이 한 벌로 맞는지

const THEME := preload("res://Scenes/ui/ink_theme.tres")
const SIZES := [24, 30, 36, 45, 48, 54, 78, 102, 198]
const LABELS := ["Small", "PlateTitle", "Strong", "Title45", "Title54", "Title78", "Title102", "Title198",
	"PaperSmall", "PaperText", "PaperStrong", "PaperTitle45", "PaperTitle54", "PaperTitle78", "Number", "PaperNumber", "WaxLabel"]
const BUTTONS := ["LampButton", "SmallButton", "QuietButton", "SegButton", "TagButton", "TagLampButton", "TagNearButton", "ClearButton", "SideButton"]
const BARS := ["AllyHpBar", "EnemyHpBar", "StaminaBar"]


func test_label_variations_use_the_agreed_sizes() -> void:
	assert_true(THEME.default_font_size in SIZES)
	for v in LABELS:
		assert_eq(THEME.get_type_variation_base(v), &"Label", v)
		assert_true(THEME.get_font_size("font_size", v) in SIZES, "%s %d" % [v, THEME.get_font_size("font_size", v)])
		assert_true(THEME.has_color("font_color", v), v)


func test_buttons_have_every_state() -> void:
	for v in ["Button"] + BUTTONS:
		if v != "Button":
			assert_eq(THEME.get_type_variation_base(v), &"Button", v)
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			assert_true(THEME.has_stylebox(s, v), "%s/%s" % [v, s])
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
			assert_true(THEME.has_color(c, v), "%s/%s" % [v, c])


func test_pressed_button_moves_its_text_down_with_the_block() -> void:
	var n := THEME.get_stylebox("normal", "Button")
	var p := THEME.get_stylebox("pressed", "Button")
	assert_eq(p.get_margin(SIDE_TOP) - n.get_margin(SIDE_TOP), 3.0)
	assert_eq(p.get_minimum_size().y, n.get_minimum_size().y, "눌러도 버튼 높이는 그대로")


# 큰 글자는 글꼴의 줄이 글자보다 훨씬 높다. 버튼용 글꼴은 그 여백을 줄여서 30도트짜리 버튼도 된다
func test_big_button_can_be_thirty_dots_high() -> void:
	for v in [&"", &"LampButton"]:
		var b := Button.new()
		b.theme_type_variation = v
		b.text = "닫기"
		add_child_autofree(b)
		assert_lte(b.get_combined_minimum_size().y, 90.0, v)


func test_bars_exist() -> void:
	for v in BARS:
		assert_eq(THEME.get_type_variation_base(v), &"ProgressBar", v)
		assert_true(THEME.has_stylebox("fill", v) and THEME.has_stylebox("background", v), v)


func test_fonts_are_pixel_fonts() -> void:
	for p in ["galmuri/galmuri7", "galmuri/galmuri9", "galmuri/galmuri11_bold", "hahmlet/hahmlet_variable"]:
		var f: FontFile = load("res://Art/fonts/%s.ttf" % p)
		assert_almost_eq(f.oversampling, 1.0 / 3.0, 0.001, p)
		assert_eq(f.antialiasing, TextServer.FONT_ANTIALIASING_NONE, p)
		assert_eq(f.subpixel_positioning, TextServer.SUBPIXEL_POSITIONING_DISABLED, p)
		assert_true(FileAccess.file_exists("res://Art/fonts/%s/OFL.txt" % p.get_slice("/", 0)), p)


func test_palette_matches_the_theme() -> void:
	assert_eq(THEME.get_color("font_color", "Label"), UiInk.WHITE)
	assert_eq(THEME.get_color("font_color", "Button"), UiInk.INK)
	assert_eq(THEME.get_color("font_color", "PaperText"), UiInk.PAPER_TEXT)
	assert_eq(THEME.get_color("font_pressed_color", "SegButton"), UiInk.INK)


func test_ink_shader_has_the_inspector_values() -> void:
	# 헤드리스에서는 엔진이 값 목록을 주지 않아서 글로 확인한다
	var code := (load("res://Scripts/ui/ink.gdshader") as Shader).code
	for n in ["ink_color", "margin", "hole", "hole_b", "spread", "big", "small", "grain", "side_weight", "top_shape", "bottom_shape"]:
		assert_not_null(RegEx.create_from_string("uniform \\w+ %s\\b" % n).search(code), n)


func test_ink_motion_is_a_global_shader_value() -> void:
	assert_eq(ProjectSettings.get_setting("shader_globals/ink_motion").type, "float")


func test_theme_is_the_project_theme() -> void:
	assert_eq(ProjectSettings.get_setting("gui/theme/custom"), ResourceUID.id_to_text(ResourceLoader.get_resource_uid("res://Scenes/ui/ink_theme.tres")))


func test_old_themes_do_not_pick_up_new_values() -> void:
	# 칸 지도·첫 원정처럼 옛 모습을 지키는 화면은 옛 테마를 쓴다. 옛 테마에 없는 항목은 프로젝트 테마(새 테마)로
	# 내려가므로, 새 테마가 기본 타입에 정한 항목은 옛 테마에도 있어야 한다
	var missing := []
	for path in ["res://Scenes/ui/void_theme.tres", "res://Scenes/ui/office_theme.tres"]:
		var old: Theme = load(path)
		for dt in Theme.DATA_TYPE_MAX:
			for type in THEME.get_theme_item_type_list(dt):
				if THEME.get_type_variation_base(type) != &"":
					continue
				for item in THEME.get_theme_item_list(dt, type):
					if not old.has_theme_item(dt, item, type):
						missing.append("%s %s/%s" % [path.get_file(), type, item])
	# 엔진 기본 테마에도 없던 둘은 옛 화면에서 쓰지 않는다
	missing = missing.filter(func(m): return not m.ends_with("TooltipLabel/line_spacing") and not m.ends_with("Button/hover_pressed"))
	assert_eq(missing, [])

## 이름표는 높이가 16도트(48px), 바라볼 때는 20도트(60px)다. 글이 길어져도 높이는 그대로
func test_tag_heights_are_whole_dots():
	for q in [["TagButton", 48.0], ["TagLampButton", 48.0], ["TagNearButton", 60.0]]:
		var b := Button.new()
		b.theme = THEME
		b.theme_type_variation = q[0]
		b.text = "의뢰 게시판"
		add_child_autofree(b)
		assert_eq(b.get_combined_minimum_size().y, q[1], q[0])


## 보드의 이름판, 딱지, 사진의 흰 테두리, 지도 이름표, 명부의 칸들은 PanelContainer 의 변형
func test_board_parts():
	for v in ["BoardPlate", "Badge", "PhotoPaper", "PhotoPaperSmall", "MapTag", "MapTagHover", "MapTagOn", "LadderStep", "LadderStepOn", "EquipBox", "EquipBoxWorn", "CountTag", "LampTag"]:
		assert_eq(THEME.get_type_variation_base(v), &"PanelContainer", v)
		assert_true(THEME.has_stylebox("panel", v), v)
