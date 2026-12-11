extends GutTest
# 화자 데이터: 그림 유무, 표정 대체 규칙, id 로 찾기.

func _tex() -> Texture2D:
	return ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))

func test_no_portraits_means_plain() -> void:
	var s := SpeakerData.new()
	assert_false(s.has_portrait())
	assert_null(s.portrait_for("smile"))

func test_portrait_falls_back_to_default() -> void:
	var a := _tex()
	var b := _tex()
	var s := SpeakerData.new()
	s.portraits = {"": a, "smile": b}
	assert_true(s.has_portrait())
	assert_eq(s.portrait_for("angry"), a)
	assert_eq(s.portrait_for("smile"), b)

func test_falls_back_to_any_when_no_default() -> void:
	var b := _tex()
	var s := SpeakerData.new()
	s.portraits = {"smile": b}
	assert_eq(s.portrait_for("angry"), b)

func test_find_by_id() -> void:
	assert_eq(SpeakerData.find(SpeakerData.DIR, "hero").name_key, "NAME_HERO")
	assert_null(SpeakerData.find(SpeakerData.DIR, "nobody"))
