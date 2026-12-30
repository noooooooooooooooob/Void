extends GutTest
## 새 UI(먹과 양피지)의 글자와 그림이 픽셀 그대로 보이는지.
## 글자는 1/3 크기로 만든 픽셀을 3배로 그리므로, Texture Filter 가 Nearest 가 아니면 뭉개진다.
## CanvasLayer 아래의 노드는 부모의 설정을 물려받지 않으므로 그 층의 맨 위 노드에 따로 켜야 한다.

## 새 UI 로 만든 씬들. 화면을 새로 만들면 여기에 더한다
var SCENES: Array[PackedScene] = [
	preload("res://Scenes/ui/battle_screen/battle_screen.tscn"),
	preload("res://Scenes/ui/battle_screen/unit_status_row.tscn"),
	preload("res://Scenes/ui/battle_screen/unit_status_row_enemy.tscn"),
	preload("res://Scenes/ui/battle_screen/status_column.tscn"),
	preload("res://Scenes/ui/battle_screen/bag_panel.tscn"),
	preload("res://Scenes/ui/battle_screen/sp_flames.tscn"),
	preload("res://Scenes/ui/battle_screen/pile_button.tscn"),
	preload("res://Scenes/ui/battle_screen/pile_view.tscn"),
	preload("res://Scenes/ui/battle_screen/enemy_card.tscn"),
	preload("res://Scenes/ui/battle_screen/enemy_chip.tscn"),
	preload("res://Scenes/ui/info_tip/info_tip.tscn"),
	preload("res://Scenes/ui/info_tip/info_tip_line.tscn"),
	preload("res://Scenes/ui/card_view/card_view.tscn"),
	preload("res://Scenes/ui/card_view/card_chip.tscn"),
	preload("res://Scenes/ui/card_view/card_picture.tscn"),
	preload("res://Scenes/ui/card_view/card_tip.tscn"),
	preload("res://Scenes/ui/card_gallery/card_gallery.tscn"),
	preload("res://Scenes/ui/battle_screen/instinct_card.tscn"),
	preload("res://Scenes/ui/battle_screen/instinct_pick.tscn"),
	preload("res://Scenes/ui/battle_screen/woken_instinct.tscn"),
	preload("res://Scenes/ui/battle_screen/reward_panel.tscn"),
	preload("res://Scenes/ui/battle_screen/reward_row.tscn"),
	preload("res://Scenes/ui/battle_screen/reward_card.tscn"),
	preload("res://Scenes/ui/battle_screen/swap_choice.tscn"),
	preload("res://Scenes/ui/battle_screen/bag_strip.tscn"),
	preload("res://Scenes/ui/hp_tag/hp_tag.tscn"),
	preload("res://Scenes/ui/flight/flight.tscn"),
	preload("res://Scenes/ui/card_view/mini_card.tscn"),
	preload("res://Scenes/ui/title_screen/title_screen.tscn"),
	preload("res://Scenes/ui/title_screen/main_menu_item.tscn"),
	preload("res://Scenes/ui/settings_panel/settings_panel.tscn"),
	preload("res://Scenes/ui/settings_panel/settings_row.tscn"),
	preload("res://Scenes/ui/settings_panel/step_pick.tscn"),
	preload("res://Scenes/ui/settings_panel/level_bar.tscn"),
	preload("res://Scenes/ui/office_screen/office_screen.tscn"),
	preload("res://Scenes/ui/office_screen/office_room.tscn"),
	preload("res://Scenes/ui/office_screen/office_panel.tscn"),
	preload("res://Scenes/ui/office_screen/requests_board.tscn"),
	preload("res://Scenes/ui/office_screen/request_card.tscn"),
	preload("res://Scenes/ui/office_screen/goal_row.tscn"),
	preload("res://Scenes/ui/office_screen/void_map.tscn"),
	preload("res://Scenes/ui/office_screen/map_place.tscn"),
	preload("res://Scenes/ui/office_screen/roster.tscn"),
	preload("res://Scenes/ui/office_screen/roster_photo.tscn"),
	preload("res://Scenes/ui/office_screen/person_sheet.tscn"),
	preload("res://Scenes/ui/office_screen/grade_ladder.tscn"),
	preload("res://Scenes/ui/office_screen/stat_row.tscn"),
	preload("res://Scenes/ui/office_screen/passive_tag.tscn"),
	preload("res://Scenes/ui/office_screen/equip_slot.tscn"),
	preload("res://Scenes/ui/office_screen/deck_view.tscn"),
	preload("res://Scenes/ui/office_screen/deck_section.tscn"),
	preload("res://Scenes/ui/office_screen/deck_card.tscn"),
	preload("res://Scenes/ui/office_screen/locked_card.tscn"),
	preload("res://Scenes/ui/office_screen/journal.tscn"),
	preload("res://Scenes/ui/office_screen/journal_photo.tscn"),
	preload("res://Scenes/ui/office_screen/page_strip.tscn"),
	preload("res://Scenes/ui/stamp/stamp.tscn"),
	preload("res://Scenes/ui/stamp/stamp_big.tscn"),
	preload("res://Scenes/ui/stamp/stamp_round.tscn"),
	preload("res://Scenes/ui/stamp/stamp_grade.tscn"),
	preload("res://Scenes/ui/photo_print/photo_print.tscn"),
	preload("res://Scenes/ui/room_screen/house_room.tscn"),
	preload("res://Scenes/ui/room_screen/loot_room.tscn"),
	preload("res://Scenes/ui/room_screen/rest_room.tscn"),
	preload("res://Scenes/ui/room_screen/clear_screen.tscn"),
	preload("res://Scenes/ui/room_screen/room_choice.tscn"),
	preload("res://Scenes/ui/speech_bubble/speech_bubble.tscn"),
	preload("res://Scenes/ui/cutscene_controls/cutscene_controls.tscn"),
	preload("res://Scenes/ui/cutscene_controls/cutscene_frame.tscn"),
	preload("res://Scenes/ui/cutscene_controls/cutscene_log_row.tscn"),
	preload("res://Scenes/ui/shop_screen/shop_screen.tscn"),
	preload("res://Scenes/ui/shop_screen/deck_pick.tscn"),
	preload("res://Scenes/ui/shop_screen/upgrade_pick.tscn"),
	preload("res://Scenes/ui/shop_screen/shop_card.tscn"),
	preload("res://Scenes/ui/shop_screen/shop_thing.tscn"),
	preload("res://Scenes/ui/shop_screen/deck_pick_card.tscn"),
	preload("res://Scenes/ui/shop_screen/upgrade_offer.tscn"),
	preload("res://Scenes/ui/shop_screen/price_tag.tscn"),
	preload("res://Scenes/ui/party_crowd/party_crowd.tscn"),
	preload("res://Scenes/ui/party_crowd/party_figure.tscn"),
	preload("res://Scenes/ui/weather_row/weather_row.tscn"),
]
## 아직 옛 모습이라 나중 작업에서 바꿀 부분 (그 노드와 아래는 보지 않는다)
const OLD_PARTS := ["Log"]
## 도트가 아닌 일러스트라 부드럽게 그리는 그림
const ILLUSTRATIONS := ["PortraitArt", "Bust"]


func test_text_and_pictures_are_drawn_pixel_by_pixel():
	for scene in SCENES:
		var root: Node = scene.instantiate()
		var bad: Array[String] = []
		_check(root, root, bad)
		assert_eq(bad, [] as Array[String], "%s: Texture Filter 가 Nearest 가 아닌 글자·그림" % scene.resource_path.get_file())
		root.free()


## 한글은 그냥 두면 낱말 가운데서도 줄이 바뀐다. 글 노드의 Language 를 이 값으로 두면 띄어쓰기에서만 바뀐다
func test_long_text_breaks_between_words():
	for scene in SCENES:
		var root: Node = scene.instantiate()
		var bad := []
		for node: Node in root.find_children("*", "Label", true, false) + root.find_children("*", "RichTextLabel", true, false):
			var old := OLD_PARTS.any(func(part): return str(root.get_path_to(node)).split("/").has(part))
			if not old and (node is RichTextLabel or node.autowrap_mode != TextServer.AUTOWRAP_OFF) and node.language != "ko@lw=phrase":
				bad.append(str(root.get_path_to(node)))
		assert_eq(bad, [], "%s: Language 가 ko@lw=phrase 가 아닌 여러 줄 글" % scene.resource_path.get_file())
		root.free()


func _check(node: Node, root: Node, bad: Array[String]) -> void:
	if node.name in OLD_PARTS or node.name in ILLUSTRATIONS:
		return
	# 도장 안쪽은 곱게 그리고 셰이더가 도트로 찍는다 (test_stamp.gd)
	if node is Stamp:
		return
	if (node is Label or node is Button or node is RichTextLabel or node is TextureRect or node is NinePatchRect) and _filter(node) != CanvasItem.TEXTURE_FILTER_NEAREST:
		bad.append(str(root.get_path_to(node)))
	for child in node.get_children():
		_check(child, root, bad)


## 실제로 쓰일 필터: 물려받기면 부모 CanvasItem 을 따라 올라간다 (CanvasLayer 에서 끊긴다)
func _filter(node: Node) -> int:
	var at := node
	while at is CanvasItem:
		if at.texture_filter != CanvasItem.TEXTURE_FILTER_PARENT_NODE:
			return at.texture_filter
		at = at.get_parent()
	return CanvasItem.TEXTURE_FILTER_LINEAR
