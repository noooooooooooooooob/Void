# 버프 상태 구현 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 노션 버프 상태 DB 의 상태 20개(탈진·혈안 제외)를 전투 규칙과 `statuses/data/*.tres` 로 넣는다.

**Architecture:** 진짜 스탯(치명·속도·이동·SP)은 기존 `StatModifier`(+ 새 `ModKind.SET`), 스탯이 아닌 배율(받는/주는 피해, 받는 회복, 얻는 방어도, 드로우, 흡혈)과 규칙(불굴·면역·은신·봉인)은 `StatusData` 새 칸을 `Battle` 이 읽는다. 지속 시간 감소·재생·반격·낮잠·출혈 반감·피의 갈망은 기존 트리거 + 늘린 효과 부품으로 데이터에 둔다.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1

**Spec:** `docs/superpowers/specs/2026-12-02-buff-statuses-design.md`

## Global Constraints

- 열거형 값은 **맨 뒤에** 붙인다 (.tres 에 숫자로 저장됨): `ModKind.SET`, `Target.EVENT_ACTOR`.
- 모든 비테스트 스크립트에 한국어 `##` 주석 (클래스·`@export`·공개 함수). 규칙이 사용자 결정이면 "(사용자 결정 2026-12-02)".
- 최종 수치는 **곱한 뒤 마지막에 내림, 최소 1** (피해·회복·방어도 배율 모두).
- 피해 배율 = `(1 + 행위자 damage_dealt_percent 합/100) × (1 + 받는 유닛 damage_taken_percent 합/100)`. 행위자가 없으면 앞 항 = 1.
- 상태로 생긴 효과는 행위자 없음 (기존 규칙). 예외: `DamageEffect.act_as_owner`(반격).
- 테스트는 **프로젝트 복사본**에서: `robocopy . <scratchpad>/Void_test /MIR /XD .godot .git` → 복사본 `project.godot` 에서 `godot_ai` 플러그인과 autoload `_mcp_game_helper` 줄 제거 → `Godot_v4.7.2-stable_win64_console.exe --headless --path <copy> --log-file <scratchpad>/import.log --import` → `... --headless --path <copy> --log-file <scratchpad>/gut.log -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit` (한 파일만: `-gtest=res://tests/battle/<file>.gd`). 통과 기준 `All tests passed!`.
- 에디터가 켜져 있으면 실제 프로젝트의 `res://` 에 `.tres` 를 쓰지 않는다. Task 7 은 **에디터를 끈 뒤** 실행 (사용자에게 요청).
- 커밋 메시지 끝: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. 브랜치는 `main` 에서 새로 `feat/buff-statuses`.

## Review Focus

1. 피의 갈망이 자기가 붙인 광폭의 STATUS_APPLIED 를 다시 들어도 반복되지 않아야 한다 (광폭 1개, 연쇄 경고 없음) → Task 6 `test_blood_lust_does_not_loop`.
2. 대신 맞기로 피해가 넘어가면 불굴·받는 피해 배율은 **대신 맞은 유닛** 것을 쓴다 → Task 3 `test_undying_and_vulnerable_use_guard`.
3. 한 편이 모두 은신이면 평소처럼 원거리 대상이 되고, 도발과 은신이 같이 있으면 도발이 이긴다 → Task 4 `test_all_stealthed_still_targetable`, `test_taunt_beats_stealth`.
4. 반격으로 공격자가 죽어도 광역 근접 카드 사용이 끝까지 진행되고 죽은 유닛에게 다음 반격·효과가 가지 않는다 → Task 5 `test_counter_kills_attacker_mid_card`.
5. 면역 1 은 디버프 하나만 막고 다음 디버프는 걸린다 (버프는 안 막음) → Task 3 `test_immune_blocks_one_debuff_only`.

---

### Task 1: 타입·칸·스탯 보정 (`SET`, 속도 최소 1, 상태 합계 도우미)

**Files:**
- Modify: `Scripts/battle/battle_types.gd` (ModKind, Target)
- Modify: `Scripts/statuses/status_data.gd` (새 칸)
- Modify: `Scripts/statuses/stat_modifier.gd` (주석: SET)
- Modify: `Scripts/battle/battle_unit.gd` (`_modified`, `modified_speed`, 새 도우미)
- Test: `tests/battle/test_battle_unit.gd`

**Interfaces:**
- Produces:
  - `BattleTypes.ModKind.SET` (PERCENT, FLAT 뒤), `BattleTypes.Target.EVENT_ACTOR` (ALL_ENEMIES 뒤)
  - `StatusData` 새 `@export` (그룹 "전투 규칙"): `damage_taken_percent: float = 0`, `damage_dealt_percent: float = 0`, `heal_received_percent: float = 0`, `block_gained_percent: float = 0`, `draw_change: int = 0`, `lifesteal_percent: float = 0`, `prevents_death: bool = false`, `blocks_debuffs: bool = false`, `stealth: bool = false`, `sealed_category: String = ""` (`@export_enum("", "attack", "skill", "special")`)
  - `BattleUnit.status_sum(field: StringName) -> float` — 붙은 상태들의 그 칸 합
  - `BattleUnit.first_status_with(field: StringName) -> StatusInstance` — 그 bool 칸이 true 인 첫 상태, 없으면 null
  - `BattleUnit.has_seal(category: String) -> bool`, `BattleUnit.is_stealthed() -> bool`

- [ ] **Step 1: 실패 테스트** (`tests/battle/test_battle_unit.gd` 에 추가)

```gdscript
func test_set_modifier_fixes_final_value_lowest_wins():
	var u := Fixture.unit(BattleTypes.Side.ALLY, Vector2i.ZERO, {"move": 2})
	var s := Fixture.status("root", false)
	s.modifiers.assign([Fixture.modifier(BattleTypes.Stat.MOVE, BattleTypes.ModKind.FLAT, 3),
		Fixture.modifier(BattleTypes.Stat.MOVE, BattleTypes.ModKind.SET, 1),
		Fixture.modifier(BattleTypes.Stat.MOVE, BattleTypes.ModKind.SET, 0)])
	u.add_status(s, 0, u)
	assert_eq(u.get_stat(BattleTypes.Stat.MOVE), 0)

func test_speed_never_below_one():
	var u := Fixture.unit(BattleTypes.Side.ALLY, Vector2i.ZERO)
	var s := Fixture.status("slow")
	s.modifiers.assign([Fixture.modifier(BattleTypes.Stat.SPEED, BattleTypes.ModKind.FLAT, -2)])
	u.add_status(s, 1, u)
	assert_eq(u.modified_speed(2), 1)
	assert_eq(u.modified_speed(5), 3)

func test_status_sum_and_flags():
	var u := Fixture.unit(BattleTypes.Side.ALLY, Vector2i.ZERO)
	var v := Fixture.status("vulnerable"); v.damage_taken_percent = 25
	var p := Fixture.status("protect"); p.damage_taken_percent = -25; p.stealth = true
	var seal := Fixture.status("seal_skill"); seal.sealed_category = "skill"
	for s in [v, p, seal]:
		u.add_status(s, 1, u)
	assert_eq(u.status_sum(&"damage_taken_percent"), 0.0)
	assert_true(u.is_stealthed())
	assert_true(u.has_seal("skill"))
	assert_false(u.has_seal("attack"))
	assert_null(u.first_status_with(&"prevents_death"))
```

- [ ] **Step 2: 복사본에서 `-gtest=res://tests/battle/test_battle_unit.gd` → FAIL** (`SET`·`damage_taken_percent` 없음)

- [ ] **Step 3: 구현**
  - `_modified`: SET 보정을 따로 모아, 있으면 계산 결과 대신 그중 **가장 작은 값**(`floori`)을 돌려준다. 장비 `stats` 의 SET 도 같은 규칙.
  - `modified_speed`: `maxi(1, _modified(SPEED, rolled))` (스펙 "내가 정한 것" 4).
  - 도우미 4개는 `statuses` 를 돈다 (`inst.data.get(field)`).

- [ ] **Step 4: 같은 테스트 + `test_turn_order.gd` → PASS** (속도 최소 1 로 기존 테스트가 깨지면 그 테스트의 기대값이 0 이하 속도에 의존하는지 확인하고 보고)

- [ ] **Step 5: 커밋** `feat: status rule fields, SET stat modifier, speed floor of 1`

---

### Task 2: 피해·회복·방어도 배율과 흡혈

**Files:**
- Modify: `Scripts/battle/battle.gd` (`apply_damage`, `heal`, `add_block`)
- Test: `tests/battle/test_battle_damage.gd`

**Interfaces:**
- Consumes: `status_sum` (Task 1)
- Produces: 동작만 (시그니처 그대로). `apply_damage` 순서: 대신 맞기 → **피해 배율** → (Task 3 불굴 자리) → 방어도 → HP → 스태미너 → 이벤트 → 사망 → **흡혈**

- [ ] **Step 1: 실패 테스트** — 기존 파일의 a(아군 공격 100)·b(적) 준비를 그대로 쓰고, 상태는 `Fixture.status` 에 칸만 채워 `battle.apply_status` 로 건다.

```gdscript
func test_vulnerable_and_protect_on_received_damage():  # +25 → 125, 둘 다 → 100
func test_weak_attacker_times_vulnerable_target():      # 약화 −25 × 취약 +25, 100 → 93
func test_status_damage_ignores_dealt_but_uses_taken(): # actor null 4 피해, 행위자 쪽 약화 무시, 대상 보호 −25 → 3
func test_damage_multiplier_minimum_one():              # 받는 피해 −100, 10 → 1
func test_heal_cut_halves_and_keeps_minimum_one():      # 치유 감소 −50: 회복 10 → 5, 회복 1 → 1
func test_crack_halves_block():                         # 균열 −50: 방어도 7 → 3
func test_lifesteal_heals_actor_after_damage():         # 흡혈 10: a hp 50/100, 100 피해 → a hp 60. 상태 피해(actor null)는 흡혈 없음
```

- [ ] **Step 2: FAIL 확인**
- [ ] **Step 3: 구현** — 배율은 `maxi(1, floori(amount × …))`. 흡혈량 = `floori(최종 피해 amount × lifesteal 합 / 100)`, 0 이면 안 함, 행위자가 살아 있을 때만, `heal(actor, v, <흡혈 상태 데이터>)` (출처는 `first`로 lifesteal>0 인 상태). 회복·방어도 배율도 `heal`·`add_block` 안에서 같은 꼴.
- [ ] **Step 4: `test_battle_damage.gd`, `test_items.gd`, `test_status_triggers.gd` → PASS**
- [ ] **Step 5: 커밋** `feat: damage, heal and block multipliers from statuses; lifesteal`

---

### Task 3: 불굴·면역

**Files:**
- Modify: `Scripts/battle/battle.gd` (`apply_damage`, `lose_hp`, `apply_status`)
- Test: `tests/battle/test_battle_damage.gd`

**Interfaces:**
- Consumes: `first_status_with` (Task 1), `change_stacks`
- Produces: `apply_status` 가 면역에 막히면 **null 반환, STATUS_APPLIED 없음** (호출부는 반환값을 안 씀)

- [ ] **Step 1: 실패 테스트**

```gdscript
func test_undying_keeps_one_hp_and_spends_a_stack():   # 불굴 2, hp 10 에 50 피해 → hp 1, 불굴 1, alive, DAMAGE_TAKEN 은 발행
func test_undying_also_stops_lose_hp():                 # lose_hp(…, 999) → hp 1 (사용자 결정)
func test_undying_runs_out():                           # 불굴 1: 두 번째 치명 피해에 사망, 불굴 상태 없음
func test_undying_and_vulnerable_use_guard():           # 대신 맞기 브람(취약 +25, 불굴 1, hp 10) ← 100 피해: 브람 hp 1, 원래 대상 hp 그대로
func test_immune_blocks_one_debuff_only():              # 면역 1: 디버프 A 막힘(STATUS_APPLIED 0건, 면역 사라짐) → 디버프 B 걸림; 버프는 처음부터 안 막힘
func test_immune_blocks_stack_increase():               # 출혈 3 이 있는데 출혈 2 추가 → 3 유지, 면역 −1
```

- [ ] **Step 2: FAIL 확인**
- [ ] **Step 3: 구현** — 불굴 판정은 방어도 뒤 `target.hp - (amount - blocked) <= 0` 일 때 HP 를 1 로 두고 `change_stacks(target, id, -1)`. `lose_hp` 도 같은 판정 (lost = hp - 1). 면역: `status.tag == DEBUFF` 일 때만.
- [ ] **Step 4: 전체 `tests/battle` → PASS**
- [ ] **Step 5: 커밋** `feat: undying and debuff immunity`

---

### Task 4: 은신·봉인·방해

**Files:**
- Modify: `Scripts/battle/battle.gd` (새 `ranged_candidates`, `begin_turn` 드로우)
- Modify: `Scripts/battle/battle_card_play.gd` (`can_play`, `_origin_error`)
- Modify: `Scripts/battle/enemy_ai.gd` (`pick_ranged_target`)
- Test: `tests/battle/test_battle_grid.gd`, `tests/battle/test_enemy_ai.gd`, `tests/battle/test_turn_flow.gd`

**Interfaces:**
- Consumes: `is_stealthed`, `has_seal`, `status_sum` (Task 1)
- Produces:
  - `Battle.ranged_candidates(side: int) -> Array[BattleUnit]` — 그 편에서 원거리로 고를 수 있는 유닛: 도발한 유닛이 있으면 그들(은신 무시) / 아니면 은신 아닌 살아 있는 유닛 / 그것도 비면 살아 있는 전원
  - `can_play` 새 이유 `"sealed"` (손패 검사 바로 뒤, 카드 `category` 기준 — 대체 카드면 대체 카드의 분류)

- [ ] **Step 1: 실패 테스트**

```gdscript
# test_battle_grid.gd
func test_stealthed_enemy_not_a_ranged_origin():        # 적 둘 중 하나 은신 → can_play(ranged, 은신 적) == "origin", 다른 적 == ""
func test_all_stealthed_still_targetable():             # 적 전원 은신 → 아무나 ""
func test_taunt_beats_stealth():                        # 도발+은신 유닛만 ranged_candidates 에
func test_stealth_does_not_stop_melee():                # 같은 행 맨 앞 은신 적 → melee_target 이 그 적
func test_sealed_category_blocks_card():                # 봉인(skill) → skill 카드 "sealed", attack 카드 ""
# test_enemy_ai.gd
func test_enemy_ranged_skips_stealthed_hero():          # 아군 둘 중 하나 은신, 여러 시드에서 항상 다른 쪽
# test_turn_flow.gd
func test_hinder_reduces_ally_draw():                   # 방해 1, draw_count 5 → 손패 4
func test_hinder_does_nothing_to_enemy():               # 적에게 방해 → 1장 (사용자 결정)
```

- [ ] **Step 2: FAIL 확인**
- [ ] **Step 3: 구현** — `_origin_error` ranged: `battle.ranged_candidates(origin.side).has(origin)`. `pick_ranged_target`: `foes = battle.ranged_candidates(...)` 로 기존 도발 분기 대체. 드로우: 아군만 `maxi(0, draw_count + int(status_sum(&"draw_change")))`.
- [ ] **Step 4: 전체 `tests/battle` → PASS**
- [ ] **Step 5: 커밋** `feat: stealth, seal and hinder rules`

---

### Task 5: 반격 부품 (EVENT_ACTOR, act_as_owner, 근접 출처 필터)

**Files:**
- Modify: `Scripts/cards/card_effect.gd` (`resolve_targets`)
- Modify: `Scripts/cards/effects/damage_effect.gd`
- Modify: `Scripts/statuses/status_trigger.gd`, `Scripts/battle/battle.gd` (`_on_trigger`)
- Test: `tests/battle/test_status_triggers.gd`

**Interfaces:**
- Produces:
  - `Target.EVENT_ACTOR` → `[ctx.event.actor]` (이벤트 없거나 행위자 null 이면 빈 목록)
  - `DamageEffect.act_as_owner: bool = false` — true 면 행위자 = `ctx.owner` (치명·스태미너·주는 피해 배율·흡혈 적용, 수치도 주인 스탯)
  - `StatusTrigger.source_attack_type: String = ""` — 비어 있지 않으면 `e.source is CardData and e.source.attack_type == 이 값` 일 때만

- [ ] **Step 1: 실패 테스트** — 반격 상태를 코드로 만든다: 트리거 DAMAGE_TAKEN / OWNER_IS_TARGET / source_attack_type "melee" / DamageEffect(percent 50, target EVENT_ACTOR, act_as_owner).

```gdscript
func test_counter_hits_melee_attacker_with_half_attack():  # b(반격, 공격 40) 를 a 가 근접 카드로 때림 → a 가 20 피해, DAMAGE_DEALT.actor == b
func test_counter_ignores_ranged_and_status_damage():      # 원거리 카드·출혈 피해엔 반격 없음
func test_counter_does_not_counter_a_counter():            # 둘 다 반격 → 한 번 오가고 끝
func test_counter_kills_attacker_mid_card():               # 광역 근접 카드로 반격 상태 적 둘을 침, 첫 반격에 a 사망 → 에러 없이 끝, 두 번째 반격 없음
```

- [ ] **Step 2: FAIL 확인**
- [ ] **Step 3: 구현** — `act_as_owner` 일 때 `apply` 에서 쓰는 행위자를 바꾸고 `ctx.applier` 는 넘기지 않는다.
- [ ] **Step 4: 전체 `tests` → PASS**
- [ ] **Step 5: 커밋** `feat: counter attack parts (event actor target, owner-as-actor damage, melee source filter)`

---

### Task 6: 회복·반감·HP 문턱 부품 (재생·낮잠·출혈 반감·피의 갈망)

**Files:**
- Modify: `Scripts/cards/effects/heal_effect.gd`, `Scripts/cards/effects/modify_stacks_effect.gd`
- Create: `Scripts/cards/effects/hp_threshold_status_effect.gd`
- Test: `tests/battle/test_status_triggers.gd`

**Interfaces:**
- Produces:
  - `HealEffect`: `use_flat: bool = false`, `flat: int = 0`, `max_hp_percent: float = 0.0`. 우선순위 max_hp_percent > 0 (대상마다 그 대상 최대 HP × % × 배율) → use_flat (flat × 배율) → 공격 × percent (기존). 내림, 최소 1.
  - `ModifyStacksEffect.halve: bool = false` — true 면 `delta` 무시하고 대상 수치를 `floori(수치 / 2)` 로 (`change_stacks` 로 차이만큼)
  - `class_name HpThresholdStatusEffect extends CardEffect`: `status: StatusData`, `hp_percent: float = 40.0`. 주인(`ctx.owner`) HP ≤ 최대 HP × hp_percent/100 이면 status 가 없을 때만 `apply_status(owner, status, 1, owner)`, 넘으면 있을 때만 `remove_status`.

- [ ] **Step 1: 실패 테스트** (상태는 코드로 조립 — Task 7 의 .tres 와 같은 구성)

```gdscript
func test_bleed_halves_after_tick():                    # 출혈 5 → 피해 5, 수치 2; 출혈 1 → 피해 1, 사라짐
func test_regen_heals_stacks_then_decays():             # 재생 3, hp 50 → TURN_START 후 hp 53, 재생 2
func test_nap_heals_ten_percent_at_battle_end():        # 최대 HP 100, hp 50, 적 전멸 → hp 60
func test_blood_lust_toggles_frenzy_at_forty_percent(): # hp 41→40 피해 → 광폭 붙음, 회복으로 41 → 광폭 떨어짐
func test_blood_lust_does_not_loop():                   # 광폭 1개, STATUS_APPLIED(광폭) 1건, push_warning 없음
func test_frenzy_boosts_damage_and_lifesteals():        # 광폭(주는 +20, 흡혈 10), 공격 100 카드 → 120 피해, 자기 회복 12
func test_duration_counts_down_on_its_phase():          # 감소 트리거 TURN_START·STANDBY_PHASE·TURN_END 각 1개 상태 → 해당 페이즈에서만 −1
func test_focus_applied_mid_turn_gives_sp_next_turn():  # 차례 중 집중 1(SP +1, STANDBY 감소) → 다음 차례 SP 최대+1, 그 뒤 사라짐
```

- [ ] **Step 2: FAIL 확인**
- [ ] **Step 3: 구현** (피의 갈망 트리거 = BATTLE_START·DAMAGE_TAKEN·HEALED·HP_LOST·STATUS_APPLIED·STATUS_REMOVED, 필터 ANY, 효과 HpThresholdStatusEffect)
- [ ] **Step 4: 전체 `tests` → PASS**
- [ ] **Step 5: 커밋** `feat: flat/max-hp heal, halve stacks, hp threshold status effect`

---

### Task 7: 상태 데이터 .tres 만들기 (에디터 끈 상태)

**Files:**
- Create: `statuses/data/<id>.tres` × 21 — frenzy, nap, keen, undying, immune, regen, counter, focus, stealth, protect, haste, root, heal_cut, hinder, drained, crack, slow, vulnerable, seal_attack, seal_skill, seal_special, weak (파일 이름 = id)
- Modify: `statuses/data/blood.tres` (트리거에 반감 효과 추가, 설명 "드로우 턴에 수치만큼 대미지 후 반으로 감소"), `statuses/data/blood_lust.tres` (보정 제거, 위 트리거, 설명 = 노션 문구에서 본능 코인 부분 뺀 것) — **uid 유지**
- Create (커밋 안 함): `<scratchpad>/build_buff_statuses.gd` (`extends SceneTree`, 만들고 `ResourceSaver.save` 후 `quit()`)
- Test: `tests/data/test_buff_status_data.gd` (새), `tests/data/test_sample_data.gd` (피의 갈망 ATK 테스트를 광폭 테스트로 교체)

**Interfaces:**
- Consumes: Task 1~6 의 칸·부품
- 각 상태 값 (display_name·description 은 노션 문구, tag 는 노션 태그):

| id | 이름 | uses_stacks | 내용 | 감소 트리거 (OWNER_IS_ACTOR, ModifyStacks −1, target OWNER) |
|---|---|---|---|---|
| frenzy | 광폭 | false | damage_dealt +20, lifesteal 10 | 없음 |
| nap | 낮잠 (패시브) | false | BATTLE_END/ANY → Heal max_hp_percent 10, OWNER | 없음 |
| keen | 예리함 | true | CRIT_RATE FLAT +20 | TURN_END |
| undying | 불굴 | true | prevents_death | 없음 |
| immune | 면역 | true | blocks_debuffs | 없음 |
| regen | 재생 | true | TURN_START → Heal use_flat 1 × StackCount(regen), OWNER → −1 | (같은 트리거) |
| counter | 반격 | true | Task 5 트리거 | TURN_START |
| focus / drained | 집중 / 쇠약 | true | SP FLAT +1 / −1 | STANDBY_PHASE |
| hinder | 방해 | true | draw_change −1 | STANDBY_PHASE |
| stealth | 은신 | true | stealth, AGGRO SET 0 | TURN_START |
| protect / vulnerable | 보호 / 취약 | true | damage_taken −25 / +25 | TURN_START |
| heal_cut | 치유 감소 | true | heal_received −50 | TURN_START |
| crack | 균열 | true | block_gained −50 | TURN_START |
| haste / slow | 가속 / 둔화 | true | SPEED FLAT +2 / −2 | TURN_END |
| root | 속박 | true | MOVE SET 0, SPEED SET 1 | TURN_END |
| weak | 약화 | true | damage_dealt −25 | TURN_END |
| seal_attack / seal_skill / seal_special | 봉인(공격/스킬/특수) | true | sealed_category | TURN_END |

- [ ] **Step 1: 실패 테스트** `tests/data/test_buff_status_data.gd` — 표를 배열로 두고 id 로 찾아(`_status_by_id` 방식) 태그·핵심 칸·감소 트리거 이벤트를 확인. 추가로 `blood.tres` 트리거 효과 2개(피해, halve), `blood_lust.tres` modifiers 비어 있음 + HpThresholdStatusEffect 의 status.id == "frenzy". `test_sample_data.gd` 의 `test_hongyeon_attack_with_sword_and_blood_lust` → 홍연 HP 40% 이하 전투에서 광폭이 붙는지로 교체.
- [ ] **Step 2: 복사본에서 FAIL 확인**
- [ ] **Step 3: 사용자에게 에디터를 꺼 달라고 요청**, 확인 후 실제 프로젝트에서 `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s <scratchpad>/build_buff_statuses.gd` (절대 경로가 안 되면 스크립트를 프로젝트 루트에 잠시 복사해 실행 후 삭제). blood·blood_lust 는 `load` → 고쳐서 같은 경로에 저장.
- [ ] **Step 4: `git diff statuses/data/blood*.tres` 로 맨 위 `uid` 가 그대로인지 확인**, 새 파일 첫 줄에 `uid=` 있는지 확인
- [ ] **Step 5: 복사본 다시 만들어 전체 `tests` → `All tests passed!`**
- [ ] **Step 6: 커밋** `feat: buff status data (.tres) per Notion; bleed halves; blood lust toggles frenzy`

---

### Task 8: 문서·노션

**Files:**
- Modify: `CLAUDE.md` ("확정된 게임 규칙" 에 `### 상태 (2026-12-02)` — 지속 시간 = 주인 차례 수·감소 페이즈 표, 피해 배율 공식, 불굴·면역·은신·봉인·방해 규칙 한 줄씩, 설계 경로)
- Modify: `docs/progress.md` (표에 한 줄)

- [ ] **Step 1: 두 문서 갱신**
- [ ] **Step 2: 사용자에게 노션 버프 상태 DB 설명에 감소 페이즈·확정 규칙을 넣을지 묻고, 승인 시 반영**
- [ ] **Step 3: 커밋** `docs: buff status rules and progress`
