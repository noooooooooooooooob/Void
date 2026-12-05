# 홍연 혈안 패시브 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 홍연의 혈안 패시브(본능 코인 → 레벨 0~4, 레벨별 효과, 툴팁 강조)를 범용 부품 + `.tres` 데이터로 만든다.

**Architecture:** 혈안 = 수치(코인)를 쓰는 PASSIVE 상태 하나 + `StatusInstance.level`. 코인은 상태 트리거(새 필터 2개 + 조건부 효과), 레벨업은 새 `LevelUpEffect`(단계 표 `LevelStep`), 레벨 효과는 숨은 상태 5개. 툴팁은 단계 줄 전부를 보이고 지금 단계만 노란색.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-05-hongyeon-blood-eye-design.md`

## Global Constraints

- 게임 스크립트는 `Scripts/<기능>/`, 테스트는 `tests/<기능>/`, 데이터 `.tres` 는 `statuses/data/`.
- 모든 스크립트(테스트 제외)에 한국어 `##` 주석: 클래스 맨 위, `@export`·공개 함수 위, 기획 규칙 한 줄.
- enum 새 값은 맨 뒤에만 붙인다 (.tres 에 숫자로 저장됨). 이번 계획은 enum 을 바꾸지 않는다.
- **테스트는 복사본에서만**: `bash C:/Users/User/AppData/Local/Temp/claude/s/216914325355/scratchpad/run_tests.sh -gtest=res://tests/<경로>.gd` (인자 없으면 전체). 같은 프로젝트로 Godot 을 헤드리스 실행하지 않는다 (에디터가 켜져 있을 수 있음).
- 에디터가 켜져 있으면 바깥에서 `res://` 의 `.tscn`/`.tres` 를 쓰지 않는다. 씬은 Godot AI MCP 로, 스크립트 리소스 `.tres` 는 **에디터를 끈 상태에서** 헤드리스 `--editor` + `_process` 3번째 프레임 저장 (Task 6). 에디터 상태는 `tasklist | grep -i godot_v` 로 확인, 켜져 있으면 사용자에게 꺼 달라고 요청.
- 전체 테스트 기준선: `test_looping_perform_still_finishes` 는 이 작업 전부터 실패 (무시). `entities/units/hongyeon.tres` 는 지금 테스트용 덱(홍연 카드 10장)이라 덱 테스트 2개가 실패 — Task 6 에서 시작 덱으로 되돌린다.

## Review Focus

- 방어도에 피해가 다 막힘 → 코인 0 (Task 6 `test_fully_blocked_hit_gives_no_coin`).
- 불굴로 HP 1 에서 버팀 → `hp_damage` = 실제로 줄어든 HP (Task 1 `test_hp_damage_with_undying`).
- 한꺼번에 코인이 많이 쌓임(예: 12) → 한 차례 1레벨, 나머지 이월 (Task 3 `test_one_level_per_call_and_carry_over`).
- 레벨 4 가 된 그 DRAW_PHASE 에는 HP 5% 를 안 잃고 다음 차례부터 (Task 6 `test_hyeoran_hp_loss_starts_next_turn`).
- 같은 유닛으로 두 번째 전투 → 레벨 0·코인 0·미몽 다시, 숨은 상태 남지 않음 (Task 6 `test_second_battle_resets_blood_eye`).

---

### Task 1: 피해 이벤트의 HP 피해량 + 트리거 필터 2개

**Files:**
- Modify: `Scripts/battle/battle_event.gd` (필드 추가)
- Modify: `Scripts/battle/battle.gd` — `apply_damage` (4. 이벤트 단계), `_on_trigger` (필터 확인부)
- Modify: `Scripts/statuses/status_trigger.gd`
- Test: `tests/battle/test_status_triggers.gd`

**Interfaces:**
- Produces: `BattleEvent.hp_damage: int` (피해 이벤트에서 실제로 줄어든 HP, 그 외 0). `StatusTrigger.only_hp_damage: bool = false`, `StatusTrigger.only_card_source: bool = false`.

- [ ] **Step 1: 실패하는 테스트** (`test_status_triggers.gd` 끝에, 기존 `_trigger`·`Fixture` 사용)

```gdscript
func test_hp_damage_on_damage_events():
	b.block = 3
	var seen := []
	battle.events.subscribe(Ev.DAMAGE_TAKEN, func(e): seen.append([e.amount, e.hp_damage]))
	battle.apply_damage(a, b, 10)
	assert_eq(seen, [[10, 7]])

func test_hp_damage_with_undying():
	var st := Fixture.status("undying")
	st.prevents_death = true
	b.add_status(st, 1, b)
	b.hp = 5
	var seen := []
	battle.events.subscribe(Ev.DAMAGE_TAKEN, func(e): seen.append(e.hp_damage))
	battle.apply_damage(a, b, 50)
	assert_eq(seen, [4])

func test_only_hp_damage_filter_skips_fully_blocked():
	var st := Fixture.status("count")
	var m := ModifyStacksEffect.new(); m.status_id = "count"; m.delta = 1; m.target = T.OWNER
	var t := _trigger(Ev.DAMAGE_TAKEN, F.OWNER_IS_TARGET, [m]); t.only_hp_damage = true
	st.triggers.assign([t])
	battle.apply_status(b, st, 1, b)
	b.block = 100
	battle.apply_damage(a, b, 10)
	assert_eq(b.stacks_of("count"), 1)
	b.block = 0
	battle.apply_damage(a, b, 10)
	assert_eq(b.stacks_of("count"), 2)

func test_only_card_source_filter():
	var st := Fixture.status("count")
	var m := ModifyStacksEffect.new(); m.status_id = "count"; m.delta = 1; m.target = T.OWNER
	var t := _trigger(Ev.DAMAGE_DEALT, F.OWNER_IS_ACTOR, [m]); t.only_card_source = true
	st.triggers.assign([t])
	battle.apply_status(a, st, 1, a)
	battle.apply_damage(a, b, 5, Fixture.status("counter"))
	assert_eq(a.stacks_of("count"), 1)
	battle.apply_damage(a, b, 5, CardData.new())
	assert_eq(a.stacks_of("count"), 2)
```
(구독 API 이름이 `subscribe` 가 아니면 `BattleEvents` 의 실제 이름을 쓴다.)

- [ ] **Step 2: 실패 확인** — `run_tests.sh -gtest=res://tests/battle/test_status_triggers.gd` → 새 4개 FAIL (`hp_damage` 없음).

- [ ] **Step 3: 구현**
  - `BattleEvent.hp_damage: int = 0` (+ `##` 주석).
  - `apply_damage`: 불굴 처리 전후 `target.hp` 차이로 실제 HP 감소량을 구해 `dealt`·`taken` 두 이벤트에 넣는다.
  - `_on_trigger`: 기존 필터 확인 뒤에 `only_hp_damage and e.hp_damage <= 0 → return`, `only_card_source and not (e.source is CardData) → return`.
  - `StatusTrigger` 칸 두 개 + 주석 (예: 혈안 코인).

- [ ] **Step 4: 통과 확인** — 같은 명령, 전부 PASS.

- [ ] **Step 5: Commit** — `feat: hp damage on damage events, trigger hp/card filters`

---

### Task 2: 상태 인스턴스 레벨 + 조건 부품

**Files:**
- Modify: `Scripts/battle/status_instance.gd`
- Modify: `Scripts/cards/conditions/has_status_condition.gd`
- Create: `Scripts/cards/conditions/level_below_condition.gd`
- Test: `tests/cards/test_effects.gd`

**Interfaces:**
- Produces: `StatusInstance.level: int = 0`, `StatusInstance.highlighted_note: int = -1` (notes 중 강조할 줄 번호, −1 = 없음).
  `HasStatusCondition.of: BattleTypes.Who = ACTOR`.
  `class_name LevelBelowCondition extends CardCondition` — `@export status_id: String`, `@export below: int = 1`, `@export of: BattleTypes.Who = OWNER`; `check(ctx)` = `ctx.who(of)` 의 그 상태가 있고 `level < below`. 상태가 없으면 false.

- [ ] **Step 1: 실패하는 테스트** (`test_effects.gd` 의 기존 전투·유닛 준비 방식 사용)

```gdscript
func test_has_status_condition_can_check_owner():
	var c := HasStatusCondition.new(); c.status_id = "frenzy"; c.of = BattleTypes.Who.OWNER
	var ctx := EffectContext.new(); ctx.owner = a
	assert_false(c.check(ctx))
	a.add_status(Fixture.status("frenzy", false), 0, a)
	assert_true(c.check(ctx))

func test_level_below_condition():
	var c := LevelBelowCondition.new(); c.status_id = "eye"; c.below = 4
	var ctx := EffectContext.new(); ctx.owner = a
	assert_false(c.check(ctx))  # 상태 없음
	var inst := a.add_status(Fixture.status("eye"), 0, a)
	inst.level = 3
	assert_true(c.check(ctx))
	inst.level = 4
	assert_false(c.check(ctx))
```
(`a` 가 없으면 `Fixture.unit(...)` 으로. `HasStatusCondition` 은 수치 안 쓰는 상태에도 `stacks_of >= min_stacks` 를 보므로, 수치 없는 상태 확인은 `min_stacks = 0` 이 아니라 **상태가 있는지**로 판단하도록 바꿔야 하면 바꾼다 — 기존 광포한 할퀴기 테스트가 계속 통과해야 함.)

- [ ] **Step 2: 실패 확인** — `-gtest=res://tests/cards/test_effects.gd` → 새 2개 FAIL.
- [ ] **Step 3: 구현** — 위 Interfaces 대로. `HasStatusCondition.check` 는 `ctx.who(of)` 를 본다 (null 이면 false).
- [ ] **Step 4: 통과 확인** — `test_effects.gd` 와 `tests/data/test_hongyeon_cards.gd` 둘 다 PASS (광포한 할퀴기 회귀 확인).
- [ ] **Step 5: Commit** — `feat: status level, owner-aware status condition, level-below condition`

---

### Task 3: LevelUpEffect + LevelStep

**Files:**
- Create: `Scripts/cards/effects/level_step.gd`, `Scripts/cards/effects/level_up_effect.gd`
- Test: `tests/cards/test_level_up_effect.gd` (새 파일)

**Interfaces:**
- Consumes: `StatusInstance.level`, `StatusInstance.highlighted_note`, `Battle.apply_status`, `Battle.remove_status`, `Battle.change_stacks`.
- Produces:
  - `class_name LevelStep extends Resource` — `@export line: String`, `@export coins_needed: int`, `@export apply: Array[StatusData]`, `@export remove_ids: Array[String]`.
  - `class_name LevelUpEffect extends CardEffect` — `@export status_id: String`, `@export start: bool = false`, `@export steps: Array[LevelStep]`. 대상은 `ctx.owner` (트리거 전용).
  - 동작: start → `level = 0`, steps[0].apply 걸기(applier = 주인), `notes` = 모든 step 의 `line`, `highlighted_note = 0`. 아니면 `steps[level+1]` 이 있고 코인(그 상태 수치) ≥ `coins_needed` 일 때 `change_stacks(-needed)` → `level += 1` → `remove_ids` 떼기 → `apply` 걸기 → `highlighted_note = level`. 한 번에 1레벨.
  - 주의: 코인 상태는 PASSIVE 라 수치 0 이 되어도 사라지지 않는다 (기존 규칙).

- [ ] **Step 1: 실패하는 테스트**

```gdscript
extends GutTest
const A := BattleTypes.Side.ALLY
const E := BattleTypes.Side.ENEMY
var a: BattleUnit
var battle: Battle
var eye: StatusData
var effect: LevelUpEffect

func _step(line: String, coins: int, apply: Array, remove: Array = []) -> LevelStep:
	var s := LevelStep.new(); s.line = line; s.coins_needed = coins
	s.apply.assign(apply); s.remove_ids.assign(remove)
	return s

func before_each():
	a = Fixture.unit(A, Vector2i(3, 0))
	var units: Array[BattleUnit] = [a, Fixture.unit(E, Vector2i(3, 0))]
	battle = Battle.new(units, 1)
	battle.start_battle()
	eye = Fixture.status("eye"); eye.tag = BattleTypes.StatusTag.PASSIVE
	var s0 := Fixture.status("s0", false); var s1 := Fixture.status("s1", false); var s2 := Fixture.status("s2", false)
	effect = LevelUpEffect.new(); effect.status_id = "eye"
	effect.steps.assign([_step("L0", 0, [s0]), _step("L1", 3, [s1], ["s0"]), _step("L2", 4, [s2])])
	battle.apply_status(a, eye, 0, a)

func _run(start := false):
	effect.start = start
	var ctx := EffectContext.new(); ctx.battle = battle; ctx.owner = a
	effect.apply(ctx)

func test_start_applies_step0_and_notes():
	_run(true)
	var inst := a.get_status("eye")
	assert_eq(inst.level, 0)
	assert_not_null(a.get_status("s0"))
	assert_eq(Array(inst.notes), ["L0", "L1", "L2"])
	assert_eq(inst.highlighted_note, 0)

func test_not_enough_coins_no_level():
	_run(true); battle.change_stacks(a, "eye", 2); _run()
	assert_eq(a.get_status("eye").level, 0)

func test_level_up_swaps_statuses_and_spends_coins():
	_run(true); battle.change_stacks(a, "eye", 3); _run()
	var inst := a.get_status("eye")
	assert_eq([inst.level, inst.stacks, inst.highlighted_note], [1, 0, 1])
	assert_null(a.get_status("s0"))
	assert_not_null(a.get_status("s1"))
	assert_not_null(a.get_status("eye"))  # 수치 0 이어도 남음 (PASSIVE)

func test_one_level_per_call_and_carry_over():
	_run(true); battle.change_stacks(a, "eye", 12); _run()
	assert_eq([a.get_status("eye").level, a.stacks_of("eye")], [1, 9])
	_run()
	assert_eq([a.get_status("eye").level, a.stacks_of("eye")], [2, 5])
	_run()  # 마지막 단계 뒤에는 그대로
	assert_eq([a.get_status("eye").level, a.stacks_of("eye")], [2, 5])
```

- [ ] **Step 2: 실패 확인** — `-gtest=res://tests/cards/test_level_up_effect.gd` → 파싱 실패/FAIL.
- [ ] **Step 3: 구현** — 위 Interfaces 대로, 클래스·칸 주석 (예: 혈안 steps).
- [ ] **Step 4: 통과 확인**.
- [ ] **Step 5: Commit** — `feat: level-up effect with level steps`

---

### Task 4: LoseHpEffect + 대상 상태별 주는 피해 %

**Files:**
- Create: `Scripts/cards/effects/lose_hp_effect.gd`
- Modify: `Scripts/statuses/status_data.gd` ("전투 규칙" 그룹에 칸 2개), `Scripts/battle/battle.gd` — `damage_after_modifiers`
- Test: `tests/cards/test_effects.gd`, `tests/battle/test_battle_damage.gd`

**Interfaces:**
- Produces: `class_name LoseHpEffect extends CardEffect` — `@export max_hp_percent: float = 5.0`; 대상마다 `floori(최대 HP × % / 100)`, 최소 1, `ctx.battle.lose_hp(t, n, ctx.source)`.
  `StatusData.bonus_vs_status_id: String = ""`, `StatusData.bonus_vs_status_percent: float = 0.0`.

- [ ] **Step 1: 실패하는 테스트**

```gdscript
# test_effects.gd
func test_lose_hp_effect_percent_of_max():
	# 최대 HP 100 유닛, 5% → 95, HP_LOST 이벤트, 방어도 그대로
	...assert_eq(u.hp, 95); assert_eq(u.block, 10)

func test_lose_hp_effect_min_one():
	# 최대 HP 10, 5% → 0.5 → 최소 1 → 9

# test_battle_damage.gd
func test_bonus_vs_status_only_when_target_has_it():
	var st := Fixture.status("chung", false)
	st.bonus_vs_status_id = "bleed"; st.bonus_vs_status_percent = 20
	a.add_status(st, 0, a)
	assert_eq(battle.damage_after_modifiers(a, b, 100), 100)
	b.add_status(Fixture.status("bleed"), 3, a)
	assert_eq(battle.damage_after_modifiers(a, b, 100), 120)
	assert_eq(battle.damage_after_modifiers(null, b, 100), 100)  # 상태 피해엔 없음
```
(`...` 부분은 그 파일의 유닛 준비 방식대로, 단언값은 위에 적힌 값.)

- [ ] **Step 2: 실패 확인**.
- [ ] **Step 3: 구현** — `damage_after_modifiers`: 행위자가 있으면 행위자 상태 중 `bonus_vs_status_id` 가 비어 있지 않고 `target.get_status(id)` 가 있는 것의 % 를 `dealt` 에 더한다.
- [ ] **Step 4: 통과 확인** (두 파일).
- [ ] **Step 5: Commit** — `feat: lose-hp effect, damage bonus vs target status`

---

### Task 5: 숨은 상태 + 툴팁 강조 줄

**Files:**
- Modify: `Scripts/statuses/status_data.gd` ("표시" 그룹 `hidden`), `Scripts/ui/unit_status_row.gd` (`_render` 의 `shown`), `Scripts/ui/status_icon.gd` (`_make_custom_tooltip`), `Scripts/ui/status_tooltip.gd`
- Modify (MCP, 에디터 안): `Scenes/ui/battle_screen/status_tooltip.tscn` — `Notes` Label 을 같은 이름·unique 의 **RichTextLabel** 로 교체 (`bbcode_enabled = true`, `fit_content = true`, `autowrap_mode = 3`, 최소 너비 200, 글자 12, 기본 글자색 기존 Notes 색 그대로)
- Test: `tests/ui/test_battle_parts.gd`

**Interfaces:**
- Produces: `StatusData.hidden: bool = false`. 툴팁 루트 스크립트 `@export var highlight_color: Color = Color(0.85, 0.62, 0.0)` (흰 배경에서 읽히는 진한 금색).
  툴팁 Notes: 줄마다 `\n` 으로 잇고, `highlighted_note` 번째 줄만 `[color=#...]…[/color]`. 줄 글자 안의 `[` 는 `[lb]` 로 바꿔 BBCode 로 안 읽히게.

- [ ] **Step 1: 실패하는 테스트**

```gdscript
func test_status_row_skips_hidden_status():
	var r: UnitStatusRow = _scene("res://Scenes/ui/battle_screen/unit_status_row.tscn")
	var u := _unit()
	var st := Fixture.status("mimong", false); st.hidden = true
	u.add_status(st, 0, u)
	u.add_status(Fixture.status("bleed"), 2, u)
	r.set_unit(u)
	assert_eq(r.get_node("%StatusIcons").get_child_count(), 1)

func test_tooltip_highlights_current_note():
	var icon: StatusIcon = _scene("res://Scenes/ui/battle_screen/status_icon.tscn")
	var u := _unit()
	var st := Fixture.status("eye"); st.tag = BattleTypes.StatusTag.PASSIVE
	var inst := u.add_status(st, 2, u)
	inst.notes = PackedStringArray(["미몽 — a", "반개 — b"])
	inst.highlighted_note = 1
	icon.set_status(st, 2, u)
	var tip: Control = icon._make_custom_tooltip("")
	add_child_autofree(tip)
	var text: String = tip.get_node("%Notes").text
	assert_string_contains(text, "미몽 — a")
	assert_string_contains(text, "[color=")
	assert_true(text.find("[color=") < text.find("반개 — b"))
	assert_true(text.find("[color=") > text.find("미몽 — a"))
```

- [ ] **Step 2: 실패 확인** — `-gtest=res://tests/ui/test_battle_parts.gd`.
- [ ] **Step 3: 씬 교체** — Godot AI MCP 로 `status_tooltip.tscn` 의 `Box/Notes` 를 RichTextLabel 로 (에디터 undo 안에서, 저장). 에디터가 꺼져 있으면 에디터를 켜 달라고 하거나 헤드리스 `--editor` 로 원래 PackedScene 에 pack (메모리 `void-headless-scene-save`).
- [ ] **Step 4: 코드** — `hidden` 칸, `_render` 의 `shown` 에서 `hidden` 제외 (패시브는 수치 0 이어도 보이는 기존 규칙 유지), 툴팁 Notes 를 BBCode 로.
- [ ] **Step 5: 통과 확인**.
- [ ] **Step 6: Commit** — `feat: hidden statuses, tooltip highlights current level line`

---

### Task 6: 혈안 데이터 + 홍연 패시브

**Files:**
- Create: `statuses/data/blood_eye.tres`, `mimong.tres`, `bangae.tres`, `gaean.tres`, `chunghyeol.tres`, `hyeoran.tres`
- Modify: `entities/units/hongyeon.tres` — deck 을 커밋된 시작 덱으로 되돌리고(`git checkout entities/units/hongyeon.tres`) passives = [blood_lust, nap, blood_eye]
- Create: 생성 스크립트는 **scratchpad** 에 (`make_blood_eye.gd`, 프로젝트에 두지 않음)
- Test: `tests/data/test_blood_eye.gd` (새 파일, 실제 `.tres` 로드)

**Interfaces:**
- Consumes: Task 1~5 의 모든 칸·클래스.
- 데이터 값 (설계 문서 표 그대로):
  - `blood_eye`: id `blood_eye`, 이름 "혈안", PASSIVE, uses_stacks true. description = "본능 코인(수치)이 쌓이면 내 차례 시작에 레벨업 (3→4→5→6). 레벨은 전투마다 0 부터". 트리거:
    1. BATTLE_START·ANY → LevelUpEffect(status_id blood_eye, start true, steps)
    2. DRAW_PHASE·OWNER_IS_ACTOR → LevelUpEffect(같은 steps, start false)
    3. DAMAGE_DEALT·OWNER_IS_ACTOR·only_card_source·only_hp_damage → COIN
    4. DAMAGE_TAKEN·OWNER_IS_TARGET·only_hp_damage → COIN
    5. DAMAGE_TAKEN·OWNER_IS_APPLIER·source_status_id "bleed"·only_hp_damage → COIN
    - COIN = [Conditional([LevelBelow blood_eye < 4]) → ModifyStacks blood_eye +1 OWNER, Conditional([LevelBelow < 4, HasStatus frenzy of OWNER]) → ModifyStacks blood_eye +1 OWNER]
    - steps: ["미몽 — 차례 끝에 방어도(방어 50%), 이동 −1", 0, [mimong]], ["반개 — 공격 +10%", 3, [bangae], ["mimong"]], ["개안 — 이동 +1", 4, [gaean]], ["충혈 — 출혈 걸린 적에게 주는 피해 +20%", 5, [chunghyeol]], ["혈안 — 라운드마다 차례 +1, 내 차례 시작마다 최대 HP 5% 잃음", 6, [hyeoran]]
  - `mimong`: PASSIVE, uses_stacks false, hidden, MOVE FLAT −1, 트리거 TURN_END·OWNER_IS_ACTOR → BlockEffect(방어 50%, OWNER)
  - `bangae`: ATTACK PERCENT +10 / `gaean`: MOVE FLAT +1 / `chunghyeol`: bonus_vs_status bleed 20 / `hyeoran`: ACTIONS FLAT +1, 트리거 DRAW_PHASE·OWNER_IS_ACTOR → LoseHpEffect 5 OWNER. 전부 PASSIVE, uses_stacks false, hidden.

- [ ] **Step 1: 실패하는 테스트** (`test_hongyeon_cards.gd` 의 준비 방식: Fixture 유닛 + 실제 `.tres` 패시브)

```gdscript
# hy: 아군, passives 대신 battle 시작 전에 hy.data.passives = [load blood_eye], 적 foe(최대 HP 1000)
func test_starts_level0_with_mimong():           # level 0, 코인 0, mimong 있음, MOVE = 기본 −1
func test_card_hp_hit_gives_coin_per_hit():       # 2명 맞히는 카드 1장 → 코인 2
func test_fully_blocked_hit_gives_no_coin():      # foe.block 999 → 카드 피해 → 코인 0
func test_taking_hp_damage_gives_coin():          # foe → hy 피해 → +1
func test_own_bleed_tick_gives_coin():            # hy 가 건 출혈이 foe DRAW_PHASE 에 피해 → +1
func test_counter_damage_gives_no_card_coin():    # 반격 출처 피해 → 0
func test_frenzy_doubles_coin():                  # hy 에 frenzy → 카드 1타 → +2
func test_level_up_on_draw_phase():               # 코인 3 → hy 차례 진행(DRAW_PHASE) → level 1, 코인 0, mimong 없음, bangae 있음, ATTACK ×1.1
func test_no_coins_at_level4():                   # level 4 로 만든 뒤 카드 피해 → 코인 그대로
func test_hyeoran_hp_loss_starts_next_turn():     # level 3 + 코인 6 → 차례 시작: level 4, HP 그대로 → 다음 차례 시작: 최대 HP 5% 감소
func test_level4_actions_next_round():            # level 4 된 뒤 다음 라운드 turn_order 에 hy 가 2번
func test_chunghyeol_vs_bleeding_target():        # level 3 에서 출혈 걸린 적에게 피해 % +20 (bangae 포함 수치로 확인)
func test_second_battle_resets_blood_eye():       # 같은 BattleUnit 으로 새 Battle → level 0, 코인 0, mimong 있고 bangae 없음
func test_hongyeon_unit_passives():               # load hongyeon.tres → passives id = [blood_lust, nap, blood_eye], deck = 타격 2·방어 2·할퀴기
```
각 테스트의 단언은 주석에 적힌 값. 레벨을 바로 만들 땐 코인을 넣고 `LevelUpEffect` 가 붙은 DRAW_PHASE 를 반복하거나(`battle.begin_turn(hy)`) 테스트 도우미로 단계를 올린다.

- [ ] **Step 2: 실패 확인** — `-gtest=res://tests/data/test_blood_eye.gd` → `.tres` 없음으로 FAIL.
- [ ] **Step 3: 에디터 꺼짐 확인** — 켜져 있으면 사용자에게 요청하고 기다린다.
- [ ] **Step 4: 데이터 생성** — scratchpad 의 `make_blood_eye.gd` (SceneTree, `_process` 3번째 프레임에 `ResourceSaver.save`) 로 위 6개 `.tres` 와 `hongyeon.tres` passives 저장. 실행: `Godot_v4.7.2-stable_win64_console.exe --headless --editor --path C:/Users/User/Desktop/Godot/Void -s <scratchpad>/make_blood_eye.gd`. 저장 뒤 `git diff entities/units/hongyeon.tres` 에 uid 가 빠지지 않았는지, `git status` 에 다른 파일이 바뀌지 않았는지 확인.
- [ ] **Step 5: 통과 확인** — 새 테스트 파일 + 전체 (`run_tests.sh`). 기준선 실패 1개만 남아야 함.
- [ ] **Step 6: Commit** — `feat: Hongyeon blood-eye passive data` (`.tres` 6개 + `hongyeon.tres` + 테스트)

---

### Task 7: 문서

**Files:**
- Modify: `CLAUDE.md` — "확정된 게임 규칙"에 `### 홍연 2단계 — 혈안 (2026-12-05, 설계 docs/superpowers/specs/2026-12-05-hongyeon-blood-eye-design.md)` 단락: 코인 규칙(피해 한 번마다·HP 피해만·카드만·광폭 +1·레벨 4 면 멈춤·수치 = 코인), 레벨업(DRAW_PHASE·1레벨·이월), 레벨 효과 쌓임, 차례 +1 은 다음 라운드부터, 숨은 상태·툴팁 강조, 패시브는 수치 0 이어도 보임. 홍연 1단계 단락의 "혈안은 2단계" 류 문구 갱신.
- Modify: `docs/progress.md` — 표에 "홍연 2단계 혈안 (2026-12-05, `feat/hongyeon-cards-1`)" 행.

- [ ] **Step 1: 두 파일 갱신**
- [ ] **Step 2: Commit** — `docs: Hongyeon blood-eye rules and progress` (설계·계획 문서 포함)
