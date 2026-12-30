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
const HOUND := preload("res://entities/units/enemies/void_mirror/void_hound/void_hound.tres")
const WATCHER := preload("res://entities/units/enemies/void_mirror/rift_watcher/rift_watcher.tres")
const CREW := [
	preload("res://entities/units/protagonist/protagonist.tres"), preload("res://entities/units/kasper_holt/kasper_holt.tres"),
	preload("res://entities/units/wes_brandt/wes_brandt.tres"), preload("res://entities/units/ines_halver/ines_halver.tres")]
const FORMATION := [Vector2i(3,1), Vector2i(3,0), Vector2i(1,1), Vector2i(3,2)]
const NAMES := [["주인공","Recruit"],["캐스퍼 홀트","Casper Holt"],["웨스 브랜트","Wes Brandt"],["이네스 할버","Ines Halver"]]
const KEYS := ["protagonist","kasper_holt","wes_brandt","ines_halver"]
# 남문에서 시작해 서쪽의 회복, 동쪽의 장비, 북쪽의 침묵 해제 중 고른다.
# 수치는 1488×837 탐사 패널 안의 중심점이다. 길은 비어 있는 곳을 가로지른다.
const SITES := [
	[744,747,K.START,"south"], [744,578,K.BATTLE,"south"],
	[333,585,K.EVENT,"west"], [1010,420,K.LOOT,"east"], [1155,585,K.SHOP,"east"],
	[154,415,K.CRYSTAL,"west"], [478,420,K.REST,"west"], [744,380,K.BOSS,"core"],
	[1334,226,K.ELITE,"east"], [1334,415,K.CRYSTAL,"east"], [332,75,K.EVENT,"north"],
	[154,226,K.BATTLE,"west"], [744,92,K.CRYSTAL,"north"], [992,228,K.REST,"north"],
	[1156,75,K.SHOP,"north"], [496,228,K.EVENT,"north"]]
const ROADS := [
	[0,1],[1,2],[1,4],[1,3],
	[2,5],[2,6],[5,6],[5,11],[6,15],[6,7],[11,10],[11,15],[10,12],[15,12],
	[4,9],[4,3],[9,3],[9,8],[3,8],[3,7],[3,13],[8,14],[8,13],[14,12],[13,12],
	[12,7]]
const LAMP := 7
const RECOVER_LIGHT := 1
const VIGIL := 10
const FORGE := 15
const VIGIL_COST := 35
const FORGE_COST := 2
const SHIELD := preload("res://items/consumables/쉴드 포션.tres")
var charm := ""
var escapes := 0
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
	r.outskirts = true
	r.map_position = Vector2(.505,.245)
	r.background = load("res://Scenes/backgrounds/village_square.tscn")
	r.photo = load("res://Art/ui/ink/requests/village.png")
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
		data.speed_max = 8 if i == 0 else 4
		data.aggro = 20 if i == 0 else 4
		data.move = 2
		data.attack = [10,13,11,10][i]
		data.max_hp = [74,96,72,78][i]
		# 무효과인 공용 연습 카드를 빼고 주특기 두 장으로 시작한다.
		data.deck = [STRIKE, SHOT, GUARD, STRIKE if i in [1,3] else SHOT, GUARD, SHOT, special(i), special(i)]
		team.append(BattleUnit.new(data, BattleTypes.Side.ALLY, FORMATION[i]))
	var nodes: Array[StageNode] = []
	for site in SITES:
		var n := StageNode.new(site[2],Vector2i(site[0],site[1]))
		n.zone = site[3]
		nodes.append(n)
	for edge in ROADS:
		nodes[edge[0]].links.append(edge[1])
		nodes[edge[1]].links.append(edge[0])
	var progress := StageProgress.new(nodes, LAMP)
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
	var dmg := BelfryRules.Technique.new()
	dmg.percent = [150,155,150,145][i]
	card.effects = [dmg]
	var text: Array = [
		["이동 후 1장 뽑기","Draw 1 if you moved."],
		["아군 전체 방어도 +5","All allies gain 5 block."],
		["방어도 제거 후 공격","Strip block first."],
		["다른 적 모두에게 7 피해","Hit other foes for 7."]
	][i]
	card.description_loc = {"ko":"공격력 %d%% · %s" % [dmg.percent,text[0]],"en":"%d%% ATK · %s" % [dmg.percent,text[1]]}
	return card


## 일반·정예·결정·핵 전투에 서로 다른 적과 행동 횟수, 보상을 준다.
func encounter(p: StageProgress) -> BattleData:
	return encounter_at(p.at,p)


## 첫 전리품은 한 번만 정한다. 이 의뢰에서 복제한 유닛에만 적용한다.
func choose_charm(team: Array[BattleUnit], key: String) -> bool:
	if charm != "" or fights < 1 or not key in BelfryRules.CHARMS:
		return false
	charm = key
	for u in team:
		u.data.set_meta("charm",key)
	return true


## 경로 선택 단계에서도 실제 전투와 같은 보상을 미리 읽을 수 있다.
func encounter_at(at: int,p: StageProgress) -> BattleData:
	if battles.has(at):
		return battles[at]
	var b := BattleData.new()
	var kind := p.nodes[at].kind
	var opening := at == 1
	b.shard_reward = 55 if opening else (100 if kind == K.BOSS else 45)
	if kind == K.ELITE:
		b.shard_reward = 80
	match kind:
		K.BOSS:
			_enemy(b,Vector2i(2,1),420,25,3,true,"watcher")
			for row in [0,2]:
				_enemy(b,Vector2i(3,row),75,19,1)
		K.CRYSTAL:
			var row: int = {"west":0,"north":1,"east":2}[p.nodes[at].zone]
			_enemy(b,Vector2i(3,row),190,20,2,false,["row","alternate","column"][row])
			_enemy(b,Vector2i(2,(row+1)%3),85,17,1)
		K.ELITE:
			for row in 3:
				_enemy(b,Vector2i(3,row),84,17,1,false,"column" if row == 1 else "")
		_:
			_enemy(b,Vector2i(3,1),72,12,1)
			if opening:
				# 주인공의 첫 행동 직후 바로 예고를 확인시킨다.
				b.enemies[0].unit.speed_min = 5
				b.enemies[0].unit.speed_max = 5
			_enemy(b,Vector2i(2,0 if opening else 2),42 if opening else 68,11,1)
	battles[at] = b
	return b


## 공용 사격을 칸 공격으로 바꾼 사본. 이 원정의 적만 쓰고 원본 카드는 그대로 둔다.
static func _tile_shot() -> CardData:
	var card := SHOT.duplicate() as CardData
	card.tile_strike = true
	return card


func _enemy(b: BattleData, pos: Vector2i, health: int, power: int, actions: int, boss := false, sweep := "") -> void:
	var unit := (WATCHER if boss else HOUND).duplicate() as UnitData
	unit.set_meta("skin","rift_watcher" if boss else "void_hound")
	unit.name_loc = {"ko":"균열의 감시자" if boss else "공허 사냥개","en":"Rift watcher" if boss else "Void hound"}
	unit.max_hp = health
	unit.speed_min = 1
	unit.speed_max = 2
	unit.actions_per_round = actions
	unit.attack = power
	unit.is_boss = boss
	var shot := _tile_shot()
	unit.deck = [shot, shot, shot]
	unit.set_meta("sweep",sweep)
	if sweep != "" and not boss:
		unit.name_loc = {"ko":"결정 파수꾼","en":"Crystal warden"}
	if boss:
		unit.deck.append_array([shot, shot, shot])
		var heavy := _tile_shot()
		var dmg := DamageEffect.new()
		dmg.percent = 135
		heavy.effects = [dmg]
		heavy.name_loc = {"ko":"심연의 눈","en":"Abyssal eye"}
		heavy.description_loc = {"ko":"공격력 135%","en":"135% ATK"}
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


## 예배당에서 가장 위급한 대원을 고른다. 전투 불능을 먼저 치료한다.
func patient(team: Array[BattleUnit]) -> BattleUnit:
	var ratio := 1.
	var target: BattleUnit
	for u in team:
		if not u.alive:
			return u
		var fraction := float(u.hp) / u.get_stat(BattleTypes.Stat.HP)
		if fraction < ratio:
			ratio = fraction
			target = u
	return target


## 공허 조각 35개로 한 명을 최대 체력의 50%만큼 치료한다. 쓰러진 대원도 복귀한다.
func mend(team: Array[BattleUnit], wallet: Wallet) -> bool:
	var u := patient(team)
	if not u or not wallet.pay(VIGIL_COST):
		return false
	spent += VIGIL_COST
	u.alive = true
	u.hp += ceili(u.get_stat(BattleTypes.Stat.HP)*.5)
	return true


## 대장간에서 카드를 확정할 때만 등불을 소모한다.
func forge(p: StageProgress, u: BattleUnit, index: int) -> bool:
	if p.at != FORGE or p.lamp < FORGE_COST or not temper(u,index):
		return false
	p.lamp -= FORGE_COST
	return true


## 쓰러뜨린 수호자 수와 무관하게 정화를 마친 결정만 센다.
func seals(p: StageProgress) -> int:
	var total := 0
	for zone in ["west","east","north"]:
		total += int(p.is_purified(zone))
	return total
