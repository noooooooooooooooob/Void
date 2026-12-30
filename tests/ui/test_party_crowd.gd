extends GutTest
# 장면 속에 모여 선 파티 (방·정화·상점 화면): 사람 수마다 서는 자리가 다르고, 발밑에 HP 가 붙는다.

const CROWD := preload("res://Scenes/ui/party_crowd/party_crowd.tscn")

func _units(n: int) -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for i in n:
		out.append(BattleUnit.new(load("res://entities/units/%s/%s.tres" % [["hongyeon", "serian", "protagonist", "bram_welburn"][i], ["hongyeon", "serian", "protagonist", "bram_welburn"][i]]), BattleTypes.Side.ALLY, Vector2i(0, i)))
	return out

func _crowd(n: int) -> PartyCrowd:
	var c: PartyCrowd = CROWD.instantiate()
	add_child_autofree(c)
	c.set_party(_units(n))
	return c


func test_one_to_four_people_stand_on_their_spots():
	for n in [1, 2, 3, 4]:
		var c := _crowd(n)
		assert_eq(c.people().size(), n)
		var spots: Array = c.get_node("%Spots").get_child(n - 1).get_children().map(func(s): return s.global_position)
		assert_eq(c.people().map(func(p): return p.global_position), spots, "%d명" % n)

func test_nobody():
	assert_eq(_crowd(0).people().size(), 0)

# 도트 하나가 배경과 같은 크기(3px)로 보인다: 64 도트 캐릭터는 192px
func test_figures_are_drawn_dot_for_dot():
	for p: PartyFigure in _crowd(4).people():
		var s: AnimatedSprite2D = p.get_node("%Sprite")
		var tex := s.sprite_frames.get_frame_texture(&"idle", 0)
		assert_almost_eq(tex.get_height() * s.scale.y, 192.0, 0.01, p.unit.data.loc_name())
		assert_eq(s.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
		assert_almost_eq((s.offset.y + tex.get_height() * 0.5) * s.scale.y, 0.0, 0.01, "발이 원점에")
		assert_true(s.is_playing())

func test_hp_follows_the_unit():
	var c := _crowd(2)
	var p: PartyFigure = c.people()[0]
	var tag: HpTag = p.get_node("%Tag")
	assert_eq(tag.get_node("%Number").text, str(p.unit.hp))
	p.unit.hp -= 20
	c.refresh()
	assert_eq(tag.get_node("%Number").text, str(p.unit.hp))

func test_preview_each_member():
	var c := _crowd(2)
	c.preview(func(u: BattleUnit) -> int: return u.hp - 5)
	for p: PartyFigure in c.people():
		assert_eq(p.get_node("%Tag").get_node("%AfterNumber").text, str(p.unit.hp - 5))
	c.clear_preview()
	for p: PartyFigure in c.people():
		assert_false(p.get_node("%Tag").get_node("%After").visible)

func test_hp_can_be_hidden():
	var c: PartyCrowd = CROWD.instantiate()
	c.show_hp = false
	add_child_autofree(c)
	c.set_party(_units(2))
	for p: PartyFigure in c.people():
		assert_false(p.get_node("%Tag").visible)

# 앞에 선 사람(아래쪽)이 뒤에 선 사람을 가린다
func test_nearer_people_are_drawn_in_front():
	var c := _crowd(3)
	assert_true(c.people()[0].get_parent().y_sort_enabled)
