class_name CardChange
extends RefCounted
## 강화하면 무엇이 달라지는지 짧은 줄로 적는다: "피해 60% ▸ 50%" · "출혈 3 ▸ 5" · "맞는 칸 1 ▸ 3".
## 카드 강화 화면(UpgradePick)이 후보 카드 밑에 보인다. 숫자는 카드에 크게 적히는 것(CardNumbers)과 같다.

## 한 카드에 적는 가장 많은 줄 수
const MOST := 2
## 숫자 종류마다의 이름 (번역 키). 상태는 상태의 이름을 쓴다
const NAMES := {
	CardNumbers.Kind.DAMAGE: "UI_CHANGE_DAMAGE",
	CardNumbers.Kind.BLOCK: "UI_CHANGE_BLOCK",
	CardNumbers.Kind.HEAL: "UI_CHANGE_HEAL",
	CardNumbers.Kind.LOSE_HP: "UI_CHANGE_LOSE_HP",
	CardNumbers.Kind.SP: "UI_CHANGE_GAIN_SP",
	CardNumbers.Kind.LEVEL: "UI_CHANGE_LEVEL",
	CardNumbers.Kind.DRAW: "UI_CHANGE_DRAW",
}


## before 가 after 로 바뀔 때 달라지는 것들. 숫자가 모두 같고 설명만 다르면 그렇다고 적는다
static func lines(before: CardData, after: CardData) -> PackedStringArray:
	var out := PackedStringArray()
	# 1. 크게 적히는 숫자
	var was := _numbers(before)
	var now := _numbers(after)
	var what := was.keys()
	what.append_array(now.keys().filter(func(k): return not was.has(k)))
	for key in what:
		_add(out, _name_of(key), was.get(key, "0"), now.get(key, "0"))
	# 2. 비용과 범위
	_add(out, TranslationServer.translate("UI_CHANGE_COST"), str(maxi(before.sp, 0)), str(maxi(after.sp, 0)))
	_add(out, TranslationServer.translate("UI_CHANGE_CELLS"), str(maxi(before.area.size(), 1)), str(maxi(after.area.size(), 1)))
	# 3. 숫자로는 안 보이는 차이
	if out.is_empty() and before.loc_description() != after.loc_description():
		out.append(TranslationServer.translate("UI_CHANGE_TEXT"))
	return out.slice(0, MOST)


# 종류(상태는 상태마다) → 적힌 글. 같은 종류가 여럿이면 이어 적는다
static func _numbers(card: CardData) -> Dictionary:
	var out := {}
	for item in CardNumbers.of_card(card).items:
		var key: Variant = item.status if item.kind == CardNumbers.Kind.STATUS else item.kind
		var text := item.label().trim_prefix("+").trim_prefix("-")
		if text == "":
			text = "1"  # 수치가 없는 상태 (기호만)
		out[key] = "%s+%s" % [out[key], text] if out.has(key) else text
	return out


static func _name_of(key: Variant) -> String:
	return key.loc_name() if key is StatusData else str(TranslationServer.translate(NAMES[key]))


static func _add(out: PackedStringArray, what: String, from: String, to: String) -> void:
	if from != to:
		out.append(str(TranslationServer.translate("UI_CHANGE_LINE")).format({"what": what, "from": from, "to": to}))
