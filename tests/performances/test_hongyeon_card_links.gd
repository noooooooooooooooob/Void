extends GutTest
# 홍연 카드 ↔ 연출 연결 (2026-12-27): 본능의 발톱 계열 = 연타(12-28), 핏빛 표식 계열 = 표식, 하품 계열 = 하품, 사혈 계열 = 심장 움켜쥠(12-28). 강화 카드도 모두 같다, 광기의 문턱 계열 = 각성(12-28)

const DIR := "res://cards/data/홍연/"
const LINKS := {
	"본능의 발톱": "res://Scenes/performances/hongyeon/hongyeon_claws.tscn",
	"핏빛 표식": "res://Scenes/performances/hongyeon/hongyeon_mark.tscn",
	"사혈": "res://Scenes/performances/hongyeon/hongyeon_bloodlet.tscn",
	"광란": "res://Scenes/performances/hongyeon/hongyeon_frenzy.tscn",
	"하품": "res://Scenes/performances/hongyeon/hongyeon_yawn.tscn",
	"광기의 문턱": "res://Scenes/performances/hongyeon/hongyeon_awaken.tscn",
}


func test_cards_and_upgrades_use_their_performance():
	for n in LINKS:
		var c: CardData = load(DIR + n + ".tres")
		assert_eq(c.upgrades.size(), 3, n)
		for k: CardData in [c] + Array(c.upgrades):
			assert_not_null(k.performance, k.loc_name())
			if k.performance:
				assert_eq(k.performance.resource_path, LINKS[n], k.loc_name())
