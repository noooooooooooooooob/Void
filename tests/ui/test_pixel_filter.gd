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
	preload("res://Scenes/ui/info_tip/info_tip.tscn"),
]
## 아직 옛 모습이라 나중 작업에서 바꿀 부분 (그 노드와 아래는 보지 않는다)
const OLD_PARTS := ["Hand", "IntentCard", "ResultOverlay", "CardPick", "InstinctPick", "SettingsPanel", "Log"]


func test_text_and_pictures_are_drawn_pixel_by_pixel():
	for scene in SCENES:
		var root: Node = scene.instantiate()
		var bad: Array[String] = []
		_check(root, root, bad)
		assert_eq(bad, [] as Array[String], "%s: Texture Filter 가 Nearest 가 아닌 글자·그림" % scene.resource_path.get_file())
		root.free()


func _check(node: Node, root: Node, bad: Array[String]) -> void:
	if node.name in OLD_PARTS:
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
