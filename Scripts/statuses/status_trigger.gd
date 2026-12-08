@tool
class_name StatusTrigger
extends Resource
## 상태가 "언제 무엇을 할지" 하나. StatusData.triggers 에 넣는다.
## 상태가 붙으면 event 에 구독하고, 이벤트가 filter 조건에 맞으면 effects 를 차례로 실행한다.
## (설계 문서 4.5)
##
## 예) 출혈: event DRAW_PHASE, filter OWNER_IS_ACTOR(주인의 드로우 페이즈) → 수치만큼 고정 피해
##     핏방울: event DAMAGE_TAKEN, filter TARGET_IS_ENEMY_OF_OWNER, source_status_id "bleed"
##             (적이 받은 출혈 피해만, 누가 걸었든) → 핏방울 + 피해량
## 주의: 상태로 생긴 피해(출혈 등)는 행위자가 없다. 그래서 OWNER_IS_ACTOR 필터로는 상태 피해에 반응할 수 없다.

## 반응할 이벤트 (BattleTypes.Event)
@export var event: BattleTypes.Event = BattleTypes.Event.TURN_END
## 이벤트와 상태 주인의 관계 조건 (BattleTypes.Filter)
## ANY 항상 / OWNER_IS_ACTOR 주인이 이벤트를 일으켰을 때 / OWNER_IS_TARGET 주인이 이벤트를 받았을 때
@export var filter: BattleTypes.Filter = BattleTypes.Filter.ANY
## 비어 있지 않으면, 이벤트의 출처가 이 id 의 상태일 때만 반응한다. (예: "bleed" → 출혈 피해에만)
@export var source_status_id: String = ""
## 비어 있지 않으면, 이벤트의 출처가 이 공격 종류(melee / ranged / ally / self)의 카드일 때만 반응한다.
## 예) 반격: "melee" → 근접 카드 피해에만 (원거리 카드·상태 피해·반격 피해에는 안 함)
@export var source_attack_type: String = ""
## 비어 있지 않으면, 이벤트의 출처가 이 분류(category: attack 공격 / skill 스킬 / special 특수)의 카드일 때만 반응한다.
## 예) 송곳니: "attack" → 공격 카드 피해에만, 야행: 공격 카드를 쓴 뒤 (홍연 3단계 2026-12-05)
@export var source_category: String = ""
## true 면 HP 가 실제로 줄어든 피해 이벤트(BattleEvent.hp_damage > 0)에만 반응한다. 방어도에 다 막힌 피해는 무시.
## 예) 혈안: "HP 피해를 줌/받음" 마다 본능 코인 +1 (홍연 2단계 2026-12-05)
@export var only_hp_damage: bool = false
## true 면 이벤트의 출처가 카드(CardData)일 때만 반응한다 (반격·상태 피해·아이템 제외).
## 예) 혈안: "홍연의 카드가 HP 피해를 줌" 코인
@export var only_card_source: bool = false
## true 면 이벤트에 행위자가 있을 때만 반응한다 (카드·반격 피해. 상태 피해·아이템은 제외).
## 예) 표식: 출혈 — "누구에게든 맞을 때마다", 출혈 피해로는 발동하지 않음 (출혈 → 표식 → 출혈 고리 방지, 홍연 4단계)
@export var only_with_actor: bool = false
## true 면 이 트리거는 StatusData.max_triggers_per_round 제한을 받지 않고 횟수도 세지 않는다.
## 예) 표식: 출혈의 라운드 끝 제거 — 3번 다 발동한 라운드에도 표식이 사라져야 한다 (최종 검토 2026-12-08)
@export var exempt_from_round_limit: bool = false
## 조건이 맞을 때 실행할 효과들. 카드와 같은 효과 부품을 쓴다.
@export var effects: Array[CardEffect] = []
