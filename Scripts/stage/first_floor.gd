class_name FirstFloor
extends RefCounted
## 홀트와 브랜트의 첫 원정. 공용 맵 이동·등불·정화 규칙에 폐촌의 길과 전투 구성을 연결한다.
const K := StageNode.Kind
const MAP := "res://Scenes/expedition/village.tscn"
const STORY := "res://Scenes/expedition/story.tscn"
const CODE := "HB-01"
const POTION := preload("res://items/consumables/HP 포션.tres")
const SHOT := preload("res://cards/data/common/사격.tres")
const STRIKE := preload("res://cards/data/common/타격.tres")
const GUARD := preload("res://cards/data/common/방어.tres")
const HOUND := preload("res://entities/units/enemies/void_mirror/void_hound.tres")
const WATCHER := preload("res://entities/units/enemies/void_mirror/rift_watcher.tres")
const CREW := [
	preload("res://entities/units/protagonist.tres"), preload("res://entities/units/kasper_holt.tres"),
	preload("res://entities/units/wes_brandt.tres"), preload("res://entities/units/ines_halver.tres")]
const FORMATION := [Vector2i(3,1), Vector2i(3,0), Vector2i(1,1), Vector2i(3,2)]
const NAMES := [["주인공","Recruit"],["캐스퍼 홀트","Casper Holt"],["웨스 브랜트","Wes Brandt"],["이네스 할버","Ines Halver"]]
const KEYS := ["protagonist","kasper_holt","wes_brandt","ines_halver"]
# 드라이브 시안의 남문과 종탑, 세 결정을 기준으로 연못과 야영지를 잇는다.
const SITES := [
	[835,877,K.START,"south"],[835,748,K.BATTLE,"south"],[568,635,K.EVENT,"west"],
	[843,596,K.LOOT,"south"],[1090,631,K.SHOP,"east"],[411,494,K.CRYSTAL,"west"],
	[627,401,K.REST,"west"],[859,411,K.BOSS,"core"],[1097,409,K.ELITE,"east"],
	[1298,504,K.CRYSTAL,"east"],[440,262,K.LOOT,"west"],[674,214,K.BATTLE,"north"],
	[1032,211,K.CRYSTAL,"north"],[1264,276,K.REST,"east"],[868,112,K.SHOP,"north"]]
const ROADS := [[0,1],[1,2],[1,3],[1,4],[2,5],[2,6],[2,3],[3,4],[3,6],[3,8],[4,8],[4,9],[5,6],[5,10],[6,7],[6,11],[7,8],[8,9],[8,12],[9,13],[10,11],[11,14],[12,14],[12,13],[12,7]]
var tutorial := false
var fights := 0
var dodges := 0
var spent := 0
var upgraded := 0
var moves := 0
var battles := {}
var seed_value := 1
var shop: Shop



## 이동 결과를 구독해서 카드에 의한 이동도 전투 기록에 남긴다.
func count_move(event: BattleEvent) -> void:
	if event.actor and event.actor.side == BattleTypes.Side.ALLY:
		moves += 1


## 지도 핀과 수락 상태가 공유하는 의뢰. 사무소의 일반 의뢰 목록과 별도로 시작한다.
static func contract() -> RequestData:
	var r := RequestData.new()
	r.code = CODE
	r.kind = RequestData.Kind.MAIN
	r.title_loc = {"ko":"첫 원정 · 폐촌", "en":"First expedition"}
	r.client_loc = {"ko":"홀트와 브랜트", "en":"Holt & Brandt"}
	r.region_loc = {"ko":"폐촌 · 잿빛 종탑", "en":"Deserted village · Ashen belfry"}
	r.rank_loc = {"ko":"첫 원정  /  4인", "en":"First expedition  /  4 crew"}
	r.enemies_loc = {"ko":"공허 사냥개 · 균열의 감시자", "en":"Void hounds · Rift watcher"}
	r.reward_text_loc = {"ko":"결정 정화 · 공허핵 회수", "en":"Purify a crystal and retrieve the core"}
	r.map_position = Vector2(.58,.32)
	r.background = load("res://Scenes/backgrounds/village_square.tscn")
	return r


## 원본 유닛과 덱은 건드리지 않는다. 속도와 장비별 전용 카드는 이번 의뢰에서만 쓴다.
func begin(team: Array[BattleUnit], seed_in: int) -> StageProgress:
	seed_value = seed_in if seed_in != 0 else randi_range(1, 999999)
	team.clear()
	for i in CREW.size():
		var data := CREW[i].duplicate() as UnitData
		data.set_meta("skin",KEYS[i])
		data.name_loc = {"ko":NAMES[i][0],"en":NAMES[i][1]}
		data.speed_min = 6 if i == 0 else 3
		data.speed_max = 8 if i == 0 else 5
		data.aggro = 20 if i == 0 else 4
		data.move = 2
		data.attack = [10,13,11,10][i]
		data.max_hp = [74,96,72,78][i]
		data.deck = data.deck.duplicate()
		data.deck.append(special(i))
		team.append(BattleUnit.new(data, BattleTypes.Side.ALLY, FORMATION[i]))
	var nodes: Array[StageNode] = []
	for site in SITES:
		var n := StageNode.new(site[2],Vector2i(site[0],site[1]))
		n.zone = site[3]
		n.gives_lamp = nodes.size() == 10
		nodes.append(n)
	for edge in ROADS:
		nodes[edge[0]].links.append(edge[1])
		nodes[edge[1]].links.append(edge[0])
	var progress := StageProgress.new(nodes, 8)
	progress.charted = true
	progress.step(1)
	progress.enter()
	return progress


## 팀원의 고유 강화 카드. 효과와 수치는 카드 설명과 같은 한 곳에서 만든다.
static func special(i: int) -> CardData:
	var names := [["돌파","Breakthrough"],["사브르 일격","Sabre cut"],["관통 볼트","Piercing bolt"],["건틀릿 충격","Gauntlet shock"]]
	var ranged := i == 0 or i == 2
	var card := (SHOT if ranged else STRIKE).duplicate() as CardData
	card.id = "hb_skill_%d" % i
	card.name_loc = {"ko":names[i][0],"en":names[i][1]}
	var dmg := DamageEffect.new()
	dmg.percent = 160 if ranged else 190
	card.effects = [dmg]
	card.description_loc = {"ko":"공격력 %d%%" % dmg.percent,"en":"%d%% ATK" % dmg.percent}
	return card


## 일반·정예·결정·핵 전투에 서로 다른 적과 행동 횟수, 보상을 준다.
func encounter(p: StageProgress) -> BattleData:
	if battles.has(p.at):
		return battles[p.at]
	var b := BattleData.new()
	var kind := p.current().kind
	var opening := p.at == 1
	b.shard_reward = 55 if opening else (100 if kind == K.BOSS else 45)
	match kind:
		K.BOSS:
			_enemy(b,Vector2i(2,1),235,19,3,true)
			for row in [0,2]:
				_enemy(b,Vector2i(3,row),46,13,1)
		K.CRYSTAL:
			var row: int = {"west":0,"north":1,"east":2}[p.current().zone]
			_enemy(b,Vector2i(3,row),104,14,2)
			_enemy(b,Vector2i(2,(row+1)%3),59,12,1)
		K.ELITE:
			for row in 3:
				_enemy(b,Vector2i(3,row),62,16,1)
		_:
			_enemy(b,Vector2i(3,1),62,12,1)
			_enemy(b,Vector2i(2,0 if opening else 2),42 if opening else 68,11,1)
	battles[p.at] = b
	return b


func _enemy(b: BattleData, pos: Vector2i, health: int, power: int, actions: int, boss := false) -> void:
	var unit := (WATCHER if boss else HOUND).duplicate() as UnitData
	unit.set_meta("skin","rift_watcher" if boss else "void_hound")
	unit.name_loc = {"ko":"균열의 감시자" if boss else "공허 사냥개","en":"Rift watcher" if boss else "Void hound"}
	unit.max_hp = health
	unit.speed_min = 1
	unit.speed_max = 2
	unit.actions_per_round = actions
	unit.attack = power
	unit.is_boss = boss
	unit.deck = [SHOT, SHOT, SHOT]
	if boss:
		unit.deck.append_array([SHOT, GUARD, SHOT])
		var heavy := SHOT.duplicate() as CardData
		var dmg := DamageEffect.new()
		dmg.percent = 175
		heavy.effects = [dmg]
		heavy.name_loc = {"ko":"심연의 눈","en":"Abyssal eye"}
		heavy.description_loc = {"ko":"공격력 175%","en":"175% ATK"}
		unit.deck[3] = heavy
		unit.deck[5] = heavy
	var slot := BattleSlot.new()
	slot.unit = unit
	slot.cell = pos
	b.enemies.append(slot)


## 회복 대신 선택한 카드 한 장만 강화한다. 같은 카드의 다른 사본에는 영향을 주지 않는다.
func temper(u: BattleUnit, index: int) -> bool:
	if index < 0 or index >= u.run_deck.size() or not u.alive:
		return false
	var src := u.run_deck[index]
	if src.sp < 1 or src.has_meta("tempered"):
		return false
	var improved := src.duplicate() as CardData
	improved.sp -= 1
	improved.set_meta("tempered",true)
	improved.name_loc = src.name_loc.duplicate()
	for locale in improved.name_loc:
		improved.name_loc[locale] += " +"
	u.run_deck[index] = improved
	upgraded += 1
	return true


## 쓰러뜨린 수호자 수와 무관하게 정화를 마친 결정만 센다.
func seals(p: StageProgress) -> int:
	var total := 0
	for zone in ["west","east","north"]:
		total += int(p.is_purified(zone))
	return total
