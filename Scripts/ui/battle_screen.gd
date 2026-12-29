class_name BattleScreen
extends Control
## 전투 화면 (시험판). battle_screen.tscn 의 스크립트. 씬을 열고 F6 → battle_data 로 전투 한 판을 직접 플레이한다.
## 설계: docs/superpowers/specs/2026-11-05-battle-screen-design.md, 화면의 모습은 docs/superpowers/specs/2026-12-30-ink-and-parchment-ui-design.md
##
## 역할 나눔:
## - 진행·규칙은 BattleSession / Battle 이 한다. 이 스크립트는 세션 상태를 그리고, 마우스 입력을 세션 호출로 바꾸기만 한다.
## - 노드 배치·스타일은 씬에서 편집한다. 여기서 만드는 노드는 데이터 개수만큼 복제하는 부품(칸, 유닛 박스, 유닛 줄, 손패 카드, 떠오르는 숫자)뿐이다.
## - 왼쪽 아래(ActivePanel) · 행동 순서(TurnOrderRow) · 발밑의 글(AimNotes) · 설명 쪽지(BattleTips) · 가장자리의 먹(BattleInk) · 첫 원정 안내(ExpeditionHints)는
##   각자의 스크립트가 그린다. 이 스크립트는 값만 넘긴다.
##
## 조작 (설계 4장):
## - 원거리·아군 카드: 카드를 누른 채 끌면 지금 차례인 유닛의 발밑에서 나온 화살이 마우스를 따라온다 → 대상 유닛 위에서 손을 떼면 사용.
## - 근접 카드: 화살이 자동 대상에 고정 → 대상 위에서 손을 떼면 사용.
## - 자신 카드: 손패 위로 끌어 올려 놓으면 사용.
## - 쓸 수 없는 곳에서 떼거나, 끌지 않고 그냥 클릭했다 떼면 카드가 손패로 돌아간다 (2026-11-15).
## - 우클릭 / ESC: 취소.
## - 이동 (2026-11-17, 설계 docs/superpowers/specs/2026-11-17-move-button-design.md):
##   이동 버튼을 눌러 이동 모드를 켜야 갈 수 있는 칸이 빛나고, 그 칸을 누르면 이동한 뒤 모드가 꺼진다.
## - 소비 아이템 (설계 docs/superpowers/specs/2026-11-17-consumable-items-design.md):
##   TAB 또는 가방 버튼으로 가방을 열고, 아이템 칸을 누른 채 끌어 아군 위에서 떼면 사용 (화살 대신 아이템 그림이 마우스를 따라온다).
##   그 밖에서 떼면(제자리 클릭도) 취소. 아군 차례의 카드 사용 페이즈에만 쓸 수 있고 비용은 없다.
## - 적 차례는 enemy_delay 초 간격으로 자동 진행. 그동안 입력은 무시한다.
##
## 카드 연출 (설계 docs/superpowers/specs/2026-11-14-card-performance-design.md):
## - 전투 계산은 즉시 끝나지만, 화면은 이벤트를 PerformanceRecorder 로 단계별로 모아 PerformanceQueue 에 넘긴다.
## - 연출 씬이 있는 카드는 연출이 끝날 때까지 결과(숫자·HP)를 미루고, 그동안 입력·적 행동·결과 창도 기다린다.
## - 연출 씬이 없는 카드·카드 밖 이벤트는 그 자리에서 바로 그린다 (예전과 같음).
##
## 의뢰 모드: 스테이지 지도에서 전투 노드로 들어오면(StageRun.in_battle()) battle_data 대신 의뢰의 전투 데이터와
## 파티(HP 유지)를 쓰고, 결과 버튼이 "계속"(승리 → 지도) / "처음으로"(패배 → 의뢰 실패) 가 된다.

## 카드로 준 피해 숫자를 하나 띄웠다 (연타 연출은 타격마다, 나머지는 대상마다 합쳐서 한 번)
signal damage_shown(unit: BattleUnit, amount: int)
## 왼쪽 아래의 궁극기 버튼을 눌렀다 (show_ultimate 가 켜져 있을 때만)
signal ultimate_requested(unit: BattleUnit)

## 켜면 왼쪽 아래의 궁극기 버튼을 규칙과 상관없이 늘 보이고, 누르면 ultimate_requested 만 알린다 (연출 미리보기용, 2026-12-28)
var show_ultimate := false

## 플레이할 전투 데이터 (기본: battles/test_battle.tres)
@export var battle_data: BattleData
## 적 행동 사이 간격 (초). 0 이면 자동으로 진행하지 않는다 (테스트에서 직접 step_enemy 를 부름).
@export var enemy_delay := 0.7
## 난수 시드. "다시 하기"마다 1씩 늘어난다.
@export var battle_seed := 0
## 손패에서 이만큼(픽셀) 위로 끌어 올린 뒤 놓으면 자신·근접 카드를 쓴다 (대상 고를 필요 없는 카드)
@export var drag_play_height := 120.0
## 전투 기록에 남길 줄 수
@export var log_lines := 8
@export_group("손패")  # i18n-ignore (인스펙터 묶음 이름)
## 접힌 손패 카드의 아래쪽이 화면 밖으로 묻히는 길이 (px). 마우스를 올린 카드만 설명까지 펼쳐진다
@export var hand_sink := 96.0
## 펼쳐지는 카드가 이만큼 아래에서 떠오른다 (px)
@export var hand_rise := 36.0
## 떠오르고 미끄러지는 빠르기 (클수록 빠름, 1초에 남은 거리의 대략 이 배수만큼)
@export var hand_rise_speed := 14.0
## 펼친 카드와 화면 양 끝 사이에 남기는 거리 (px)
@export var hand_edge := 12.0
@export_group("")
@export_group("드로우 연출")  # i18n-ignore (인스펙터 묶음 이름)
## 뽑힌 카드가 덱 뭉치에서 한 장씩 출발하는 간격 (초)
@export var draw_interval := 0.07
## 덱 뭉치 → 손패 자리까지 날아가는 시간 (초, 감속). 0 이하면 연출 없이 바로 제자리·앞면
@export var draw_fly_time := 0.25
## 손패 자리에서 뒷면 → 앞면으로 뒤집는 시간 (초)
@export var draw_flip_time := 0.1
## 출발할 때 카드 크기 배율 (1 = 손패 크기)
@export var draw_start_scale := 0.5
## 출발할 때 카드 기울기 (도, 음수 = 왼쪽으로 기울어짐)
@export var draw_start_rotation := -15.0
## 카드가 출발할 때마다 낼 소리 (비우면 소리 없음)
@export var draw_sound: AudioStream
@export_group("묘지 연출")  # i18n-ignore (인스펙터 묶음 이름)
## 쓴·버린 카드가 손패에서 묘지 뭉치까지 날아가는 시간 (초). 제외(소멸) 카드는 이 시간 동안 흐려지며 사라진다. 0 이하면 바로 사라짐
@export var discard_fly_time := 0.3
## 차례 끝에 손패 여러 장이 묘지로 갈 때 한 장씩 출발하는 간격 (초)
@export var discard_interval := 0.04
## 묘지 뭉치에 닿을 때 카드 크기 배율 (1 = 손패 크기)
@export var discard_end_scale := 0.4
## 묘지 뭉치에 닿을 때 카드 기울기 (도)
@export var discard_end_rotation := 12.0
@export_group("")
## 시험용 아이템: 의뢰 밖에서(F6 시험 전투) 가방에 넣어 두는 소비 아이템. "다시 하기" 때도 다시 채운다. 의뢰 전투에서는 쓰지 않는다
@export var test_items: Array[ConsumableData] = []
## 의뢰가 아닌 시험 전투(F6)의 날씨 (weather/*.tres). 비우면 날씨 없음 — 비는 배경 씬에 저장된 값 그대로
@export var test_weather: WeatherData
## 의뢰의 일반 전투에서 이겼을 때 소비 아이템 1개가 나올 확률 (0 ~ 1, 전투 공통 값). 보스·시험 전투는 드랍 없음
@export_range(0.0, 1.0) var item_drop_chance := 0.4
## 의뢰의 일반 전투에서 이겼을 때 카드 보상으로 보여 줄 후보 장수 (그중 1장을 고른다). 보스·시험 전투는 카드 보상 없음
@export var card_reward_count := 3

@export_group("피격 반응 (공통값)")  # i18n-ignore (인스펙터 묶음 이름)
## hit 때 대상 위치에 띄우는 이펙트 씬 (한 번 재생하고 스스로 지워지는 씬). 비우면 이펙트 없음. 카드 연출 씬의 hit_effect 가 있으면 그것
@export var hit_effect: PackedScene
## hit 때 효과음. 비우면 소리 없음. 카드 연출 씬의 hit_sound 가 있으면 그것
@export var hit_sound: AudioStream
## hit 때 화면 흔들림 세기 (픽셀). 카드 연출 씬의 hit_shake 가 0 이상이면 그것
@export var hit_shake := 6.0
## hit 때 대상 캐릭터 그림 흔들림 세기 (픽셀, 공통값만)
@export var hit_unit_shake := 4.0
## 흔들림이 약해지며 멈추는 데 걸리는 시간 (초)
@export var shake_time := 0.2
## 효과음 음높이를 매번 이만큼(비율) 안에서 무작위로 바꾼다 (0.08 = ±8%)
@export var pitch_jitter := 0.08
## 히트스톱: hit 순간 연출(공격자·이펙트·이동)과 대상 그림을 함께 느리게 하는 시간 (초). 카드 연출 씬의 hitstop_time 이 0 이상이면 그것
## (2026-11-21 사용자 결정: 정지 대신 슬로우모션)
@export var hitstop_time := 0.15
## 히트스톱 동안의 배속 (0 = 정지, 0.2 = 5배 느리게). 카드 연출 씬의 hitstop_speed 가 0 이상이면 그것
@export var hitstop_speed := 0.2
## 히트스톱 정지: hit 순간 슬로우모션 앞에 완전히(0배속) 멈추는 시간 (초, 2026-12-07). 0 이면 바로 슬로우모션.
## 카드 연출 씬의 hitstop_freeze 가 0 이상이면 그것
@export var hitstop_freeze := 0.0
## 피격 번쩍임: hit 순간 대상 그림을 이 색(1 보다 크면 하얗게 빛남)으로 했다가 flash_time 초 동안 원래 색으로
@export var flash_color := Color(3, 3, 3)
## 피격 번쩍임이 사라지는 시간 (초)
@export var flash_time := 0.08
## 넉백: hit 순간 대상 그림이 공격자 반대쪽으로 밀리는 거리 (화면 픽셀). 카드 연출 씬의 knockback 이 0 이상이면 그것
@export var knockback := 12.0
## 넉백 뒤 제자리로 천천히 돌아오는 시간 (초)
@export var knockback_return := 0.25
## 피격 찌그러짐: hit 순간 대상 그림의 배율 (x = 가로, y = 세로, 1 = 그대로). 발밑 기준으로 눌렸다가
## squash_return 초 동안 탄성 있게 원래 크기로 (2026-12-09, 설계 docs/superpowers/specs/2026-12-09-hit-squash-design.md).
## 카드 연출 씬의 squash 가 둘 다 0 보다 크면 그것
@export var squash := Vector2(1.15, 0.85)
## 찌그러진 그림이 원래 크기로 돌아오는 시간 (초). 카드 연출 씬의 squash_return 이 0 이상이면 그것
@export var squash_return := 0.25
## 에너지 쉴드 이펙트 씬 (루트 ShieldEffect, 2026-12-28). 쉴드를 얻을 때와 쉴드가 피해를 막을 때 띄우고,
## 끝날 때까지 다음 행동을 막는다. 비우면 둘 다 없음
@export var shield_effect: PackedScene

@export_group("조준 강조")  # i18n-ignore (인스펙터 묶음 이름)
## 카드·아이템을 조준하는 동안 본인과 맞는 유닛 말고 나머지가 어두워지는 비율 (0 = 끔)
@export_range(0.0, 1.0, 0.01) var aim_dim := 0.2
## 어두워지고 돌아오는 데 걸리는 시간 (초)
@export var aim_fade_time := 0.1
## 아웃라인 색: 쓰는 본인
@export var aim_actor_color := Color("fff3d6")
## 아웃라인 색: 맞는 적
@export var aim_enemy_color := Color("ff3b3b")
## 아웃라인 색: 받는 아군
@export var aim_ally_color := Color("5cc8ff")

@export_group("숫자 색")  # i18n-ignore (인스펙터 묶음 이름)
## 피해 숫자 색 (부호 없이 색으로 구분)
@export var damage_color := Color("ff5a5a")
## 회복 숫자 색
@export var heal_color := Color("7ee08a")
## 방어도 숫자 색
@export var block_color := Color("7fb8ff")
## "회피"와 그때 받는 것의 글자 색
@export var dodge_color := Color("77dfc7")

@export_group("강조 (공통값)")  # i18n-ignore (인스펙터 묶음 이름)
## 피해 숫자 크기: 1 + (피해 / 대상 최대 HP, 최대 1) × 이 값. 최대 HP 를 한 번에 깎으면 1 + 이 값 배
@export var big_number_boost := 0.6
## 치명타 피해 숫자 크기 배율
@export var crit_number_scale := 1.3
## 치명타가 있으면 결과 표시 때 화면을 hit_shake × 이 값으로 한 번 더 흔든다
## (hit_shake 등은 카드별 값이 있으면 그것 — 2026-11-21)
@export var crit_shake_boost := 1.3
## 치명타가 있으면 결과 표시 때 히트스톱 슬로우모션을 hitstop_time × 이 값 동안 한 번 더 (2026-11-21)
@export var crit_hitstop_boost := 1.3
## 쓰러뜨린 결과면 결과 표시 때 화면 흔들림·히트스톱 슬로우모션을 (카드별 값 또는 공통값) × 이 값으로 한 번 더
@export var kill_boost := 1.8
## 임팩트 프레임(연출 impact 키) 동안 행위자·맞은 대상 실루엣 색 (2026-12-07, 사용자 결정: 흰색). 배경 덮개 색은 World/ImpactBack 노드의 color
@export var impact_color := Color.WHITE
## 방향 있는 화면 흔들림 (2026-12-07): 흔들리는 동안 공격 축으로 왕복하는 횟수.
## 0.5 = 공격 방향으로 밀렸다 한 번 돌아오고 끝, 1 = 밀렸다 반대로 되튄 뒤 제자리, 클수록 떨림에 가까움
@export_range(0.25, 4.0, 0.25) var shake_cycles := 1.0
## 방향 있는 화면 흔들림: 옆(공격 축에 수직) 떨림 세기 = 흔들림 세기 × 이 비율. 0 이면 공격 방향으로만
@export_range(0.0, 1.0, 0.05) var shake_side := 0.1
## 카메라 밀어 주기 (2026-12-07): hit 때 화면 전체가 공격 방향으로 쏠리는 거리 (화면 px). 0 = 끔.
## 카드 연출 씬의 camera_push 가 0 이상이면 그것
@export var camera_push := 0.0
## 카메라 밀어 주기 시간 (초): 앞 20% 에 쏠리고 나머지 동안 돌아옴
@export var camera_push_time := 0.25

const GRID_CELL := preload("res://Scenes/ui/battle_screen/grid_cell.tscn")
const UNIT_TOKEN := preload("res://Scenes/ui/battle_screen/unit_token.tscn")
## 유닛 줄. 적의 줄은 좌우를 뒤집은 상속 씬이다
const STATUS_ROWS := {
	BattleTypes.Side.ALLY: preload("res://Scenes/ui/battle_screen/unit_status_row.tscn"),
	BattleTypes.Side.ENEMY: preload("res://Scenes/ui/battle_screen/unit_status_row_enemy.tscn"),
}
## 위쪽의 결정·잠식 기호 하나
const FIELD_ICON := preload("res://Scenes/ui/battle_screen/field_icon.tscn")
const FLOAT_NUMBER := preload("res://Scenes/ui/battle_screen/float_number.tscn")
const CARD_VIEW := preload("res://Scenes/ui/card_view/card_view.tscn")
## 카드 보상 후보 한 칸의 틀 (상점과 같은 칸: CardView %Card + Button %Button)
const CARD_OFFER := preload("res://Scenes/ui/shop_screen/shop_card_offer.tscn")
## 본능 고르기 카드 한 장 (홍연 3단계 2026-12-05)
const INSTINCT_CARD := preload("res://Scenes/ui/battle_screen/instinct_card.tscn")
## 임팩트 프레임 실루엣 셰이더 (2026-12-07)
const IMPACT_SILHOUETTE := preload("res://Scripts/performances/impact_silhouette.gdshader")

## 지금 진행 중인 세션
var session: BattleSession
## 이 배경에서만 쓸 유닛·칸·카드 그림이 있으면 연결한다 (garden_style.gd). 없으면 공용 그림을 그대로 쓴다.
var _presentation: Node
## 지금 고른 카드 (없으면 null)
var selected: CardData = null
## 고른 카드의 손패 번호 (없으면 -1). 같은 카드 리소스가 여러 장 있어도(타격 4장 등) 한 장만 고르기 위해 번호로 기억한다.
var selected_index := -1
## 지금 고른(끌고 있는) 아이템의 가방 칸 번호 (없으면 -1). 카드와 아이템은 동시에 고르지 않는다.
var selected_item := -1
## 드랍 후보 아이템 폴더 (이 폴더의 소비 아이템 중 하나가 같은 확률로 나온다). 테스트에서 바꾼다.
var drop_pool_dir := StageRun.ITEM_DIR
## 카드 보상 후보 폴더 (하위 폴더 포함, 파티 캐릭터의 카드만 후보). 테스트에서 바꾼다.
var card_pool_dir := CardPool.DEFAULT_DIR
## 이번 승리의 보상 (결과 창 보상 목록). 의뢰 전투에서 이겼을 때만 있고, 패배·시험 전투는 null
var reward: BattleReward = null

# --- 씬의 노드 ---
@onready var _bg_layer: Control = %BackgroundLayer
@onready var _round_label: Label = %RoundLabel
@onready var _order: TurnOrderRow = %Order            # 위 가운데: 행동 순서
@onready var _ally_panel: StatusColumn = %AllyPanel    # 왼쪽: 아군 줄
@onready var _enemy_panel: StatusColumn = %EnemyPanel  # 오른쪽: 적 줄
@onready var _active_panel: ActivePanel = $UiLayer/BottomLeft  # 왼쪽 아래: 지금 차례인 사람
@onready var _ink: BattleInk = %InkFrame               # 가장자리의 먹
@onready var _notes: AimNotes = %AimNotes              # 고르는 동안 발밑의 글
@onready var _tips: BattleTips = %Tips                 # 설명 쪽지
@onready var _toast: Toast = %Toast                    # 위쪽의 짧은 알림
@onready var _hints: ExpeditionHints = %FirstHints     # 첫 원정 안내
@onready var _ghost: UnitGhost = %DashGhost            # 덮치기로 고른 칸에 비치는 유닛
@onready var _ally_grid: GridContainer = %AllyGrid
@onready var _enemy_grid: GridContainer = %EnemyGrid
@onready var _hand: Control = %Hand
@onready var _deck_pile: PileButton = %DeckPile        # 오른쪽 아래 덱 장수 (뽑힌 카드가 여기서 나온다)
@onready var _discard_pile: PileButton = %DiscardPile  # 오른쪽 아래 묘지 장수 (쓴 카드가 여기로 간다)
@onready var _exile_pile: PileButton = %ExilePile      # 제외 장수 (있을 때만 보인다)
@onready var _end_turn: Button = %EndTurnButton
@onready var _bag_button: Button = %BagButton
@onready var _move_button: Button = %MoveButton
@onready var _bag_panel: BagPanel = %BagPanel
@onready var _log: Label = %Log  # 전투 기록. 화면에는 숨겨 둔다 (보이게 하려면 씬에서 Log 의 Visible 을 켠다)
@onready var _float_layer: Control = %FloatLayer
@onready var _arrow: TargetArrow = %TargetArrow  # 바닥을 따라가는 화살 (World 안)
@onready var _result: Control = %ResultOverlay
@onready var _result_label: Label = %ResultLabel
@onready var _restart_button: Button = %RestartButton
@onready var _drop_box: Control = %DropBox
@onready var _drop_label: Label = %DropLabel    # 바꿀 칸 고르기 안내 (받을 아이템 이름 포함)
@onready var _drop_slots: HBoxContainer = %DropSlots
@onready var _reward_list: VBoxContainer = %RewardList     # 결과 창 보상 목록
@onready var _reward_template: Button = %RewardTemplate     # 보상 한 줄의 틀 (숨김, 복제해서 쓴다)
@onready var _card_pick: Control = %CardPick                # 카드 보상 고르기 창
@onready var _card_pick_row: HBoxContainer = %CardPickRow   # 카드 후보 칸들
@onready var _card_pick_skip: Button = %CardPickSkip        # 카드 고르기 창 닫기 (보상 줄은 남음)
@onready var _result_box: Control = %ResultOverlay/Box       # 결과 글자·보상 목록·계속 버튼 묶음 (카드 고르기 창이 열리면 숨김)
@onready var _skip_button: Button = %SkipButton
@onready var _enemy_timer: Timer = %EnemyTimer
@onready var _intent_card: EnemyCard = %IntentCard  # 할 일 딱지에 마우스를 올리면 그 적의 머리 위에 뜨는 카드 (2026-12-08)
@onready var _hand_reason: Label = %HandReason      # 펼친 카드 위의 "왜 못 쓰는지"
## 카드 연출 씬을 띄우는 곳. 월드(0층) 안, 유닛(z 1)보다 위(z 2) — 행위자 복사본도 어둠·조명·노말맵을 받게 (2026-11-27 사용자 결정)
@onready var _perf_layer: Control = %PerformanceLayer
@onready var _aim_veil: AimVeil = %AimVeil  # 조준하는 동안 배경을 어둡게 덮는 판 (World 안, 배경 바로 위)
@onready var _impact_back: ColorRect = %ImpactBack  # 임팩트 프레임 동안 배경을 덮는 판 (World 안, 배경 바로 위)
## 피격 이펙트를 띄우는 곳. 앞쪽 층(3층)이라 어둠을 안 받고 밝게 보인다
@onready var _fx_layer: Control = %EffectLayer
## 연출 카메라가 움직이는 월드 묶음 (배경·격자). UI 는 여기에 없어서 고정된다
@onready var _world: Control = %World
## 연출 카메라가 움직이는 앞쪽 월드 묶음 (피격 이펙트·숫자 레이어, 3층). World 와 같은 변환을 받는다 — UI 위에 밝게 그리려고 둘로 나눔
@onready var _world_front: Control = %WorldFront
@onready var _queue: PerformanceQueue = %PerformanceQueue
@onready var _hit_sound: AudioStreamPlayer = %HitSound
@onready var _draw_sound: AudioStreamPlayer = %DrawSound  # 드로우 연출 출발 소리 (draw_sound)
@onready var _instinct_pick: Control = %InstinctPick       # 본능 고르기: 회색 반투명 판 (홍연 3단계)
@onready var _instinct_title: Label = %InstinctTitle      # "혈안 레벨 N — 본능을 고르세요"
@onready var _instinct_row: HBoxContainer = %InstinctRow  # 본능 카드 3장 자리

var _aiming := false                    # 카드·아이템을 조준하는 중인지
var _focusing := false                  # 조준 중이거나 적의 예고를 보는 중인지 (나머지가 어두워진다)
var _looked: BattleUnit = null          # 화면 어딘가에서 마우스로 보고 있는 유닛 (_look_at)
var _forecast_key := []                 # 지금 보여 주는 예상이 무엇에 대한 것인지. 마우스를 움직일 때마다 다시 세지 않으려고
var _field_shown := []                  # 위쪽에 그려 둔 결정·잠식 [[상태, 수치], …]
var _aim_lit: Array[BattleUnit] = []    # 조준 중에 어두워지지 않는 유닛 (본인 + 맞는 유닛)
var _cells := {}        # Vector3i(편, 열, 행) → GridCell
var _tokens := {}       # BattleUnit → UnitToken
var _rows := {}         # BattleUnit → UnitStatusRow
var _intent_unit: BattleUnit = null    # 호버 중인 예고 아이콘의 주인 (없으면 null)
var _intent: EnemyIntent = null        # 호버 중인 예고 (대상 강조·카드 정보가 이것을 따른다)
## 적의 카드와 그 적(할 일 딱지) 사이의 간격 (px). x = 옆에 둘 때, y = 위에 둘 때
@export var intent_card_gap := Vector2(18, 12)
var _round := 0         # 라운드 번호 (ROUND_START 를 셈)
var _rain: Rain                    # 배경의 비 부품 (없으면 null)
var _no_weather_rain := 0.0        # 날씨가 없을 때의 비 세기
var _weather_tween: Tween          # 날씨를 걷는 중 (_clear_weather)
var _log_texts: Array[String] = []
var _dragging := false  # 손패 카드를 누른 채 끌고 있는지
var _dragging_item := false  # 가방 칸을 누른 채 끌고 있는지 (카드의 _dragging 과 같은 역할)
var _move_mode := false  # 이동 버튼을 눌러 이동 칸을 고르는 중인지
var _move_hover := Vector3i(-1, -1, -1)  # 이동 모드에서 마우스가 올라간 칸 (편, 열, 행)
var _press_pos := Vector2.ZERO
var _first_expedition := false  # 첫 원정의 전투인지 (안내 글·칸 공격 회피 보상·정해진 전리품)
var _stage_mode := false  # 의뢰(스테이지) 전투인지. 그러면 결과 버튼이 "다시 하기" 대신 지도로/처음으로 간다
var _won := false         # 마지막 전투를 이겼는지 (의뢰 모드 결과 버튼용)
var _recorder: PerformanceRecorder  # 이번 전투의 이벤트 → 연출 단계 기록기
var _pending_winner := -1  # 연출 중에 전투가 끝났으면 이긴 편 (연출이 끝나면 결과 창). 없으면 -1
var _lifts := {}  # 손패 카드 노드 → 떠오른 정도 (0 = 내려감, 1 = 다 떠오름). 노드를 유지하므로 다시 그려도 이어진다
## 드로우 연출 중인 카드 노드 → 지난 시간(초). 음수 = 아직 덱 뭉치에서 출발 전 (그만큼 기다림)
var _flights := {}
var _hand_owner: BattleUnit = null  # 지금 손패 노드들의 주인 (바뀌면 노드를 모두 새로 만든다)
var _hand_reset := false            # 새 차례가 열렸다 — 다음에 손패를 그릴 때 노드를 모두 새로 만든다
const HAND_GAP := 9.0               # 손패 카드 사이 간격 (px, 넘치면 겹침)
var _opened: CardView = null        # 지금 설명까지 펼친 손패 카드 (없으면 null)
## 못 쓰는 까닭(BattleSession.why_not) → 보여 줄 글의 키. 여기 없는 까닭은 UI_CARD_WHY_COST
const WHY_KEYS := {"sp": "UI_CARD_WHY_SP", "hp": "UI_CARD_WHY_HP", "block": "UI_CARD_WHY_BLOCK", "sealed": "UI_CARD_WHY_SEALED",
	"melee_target": "UI_CARD_WHY_MELEE", "origin": "UI_CARD_WHY_TARGET", "condition": "UI_CARD_WHY_CONDITION"}
## 묘지로 날아가는 중인 카드 노드 → 그 카드의 주인 (도착하면 빠짐 — 묘지 장수는 도착한 것만 센다)
var _to_pile := {}
var _zoom_tween: Tween  # 지금 돌아오는 중인 줌 펀치 (줌이 겹치면 앞의 것을 멈추려고 기억)
var _shields := {}  # 지금 떠 있는 에너지 쉴드 (BattleUnit → ShieldEffect)
var _combo_step: PerformanceStep  # 타격마다 숫자를 띄우는 중인 연타 단계
var _combo_shown := 0            # 그중 숫자를 이미 띄운 타격 수
var _hit_step: PerformanceStep  # hit 키가 나온 단계 (막는 쉴드를 결과 때 또 띄우지 않게)
var _impact_saved: Array = []  # 임팩트 프레임 동안 바꾼 값: [노드, 속성 이름, 원래 값] — 끝나면 되돌림
var _impact_gen := 0  # 임팩트 번호 — 겹치면 마지막 임팩트가 끝날 때만 되돌림
var _cam_perf: CardPerformance  # 마지막으로 카메라를 따라간 연출
var _cam_following := false  # 연출 카메라를 따라가는 중인지 (연출이 지워지면 _cam_perf 가 null 처럼 보여서 따로 기억)
var _cam0 := Transform2D.IDENTITY  # 그 연출의 시작 카메라 자세
var _cam_base := Transform2D.IDENTITY  # 그 연출이 시작할 때의 월드 변환 (앞 연출이 덜 돌아왔어도 튀지 않게)
var _cam_return := 0.2  # 그 연출이 끝난 뒤 카메라가 돌아오는 시간 (초)
var _cam_tween: Tween  # 카메라 복귀 tween
var _screen_shake: Tween  # 화면 흔들기 tween (_shake_screen)
var _screen_push: Tween  # 카메라 밀어 주기 tween (_push_screen)
var _shake_off := Vector2.ZERO  # 지금 흔들기 화면 이동 (px) — 밀기와 더해 뷰포트에 넣음
var _push_off := Vector2.ZERO  # 지금 밀어 주기 화면 이동 (px)
var _fx_rng := RandomNumberGenerator.new()  # 흔들림·음높이·아이템 드랍 판정용 난수. 전투 rng 와 따로 (전투 결과 재현에 영향 없게)


func _ready() -> void:
	_end_turn.pressed.connect(press_end_turn)
	_bag_button.pressed.connect(toggle_bag)
	# "← 사무소로": 확인 없이 의뢰를 끝내고 사무소로 (F6 시험 전투에서도 사무소로)
	%BackButton.pressed.connect(StageRun.leave_run)
	%SettingsButton.pressed.connect(%SettingsPanel.open)
	_move_button.pressed.connect(toggle_move)
	%UltimateButton.pressed.connect(_on_ultimate_pressed)
	# 설명 쪽지, 그리고 순서의 얼굴에 마우스를 올리면 그 유닛을 짚어 준다
	_tips.watch_field(%WeatherIcon)
	_tips.watch_order(_order)
	_order.hovered.connect(func(face: TurnPortrait): _look_at(face.unit))
	_order.unhovered.connect(_look_at.bind(null))
	# 창 비율이 바뀌면 칸의 자리도 바뀐다
	resized.connect(func(): _clear_ink.call_deferred())
	_bag_panel.item_pressed.connect(_on_item_pressed)
	_bag_panel.item_released.connect(_on_item_released)
	_bag_panel.discard_requested.connect(_on_item_discard)
	_bag_panel.visible = false
	# 결과 창의 보상: 가방이 가득 찼을 때 바꿀 칸 누르기 / 취소, 카드 고르기 창 넘어가기
	_skip_button.pressed.connect(skip_drop)
	_card_pick_skip.pressed.connect(close_card_pick)
	_reward_template.visible = false
	_card_pick.visible = false
	for i in _drop_slots.get_child_count():
		var slot := _drop_slots.get_child(i) as ItemSlot
		slot.index = i
		slot.pressed.connect(swap_drop)
	_drop_box.visible = false
	_restart_button.pressed.connect(_on_result_button)
	_enemy_timer.timeout.connect(_on_enemy_timer)
	# 연출 대기열: 연출 씬은 PerformanceLayer 에 띄우고, 유닛 박스는 _tokens 에서 찾는다
	_queue.layer = _perf_layer
	# 궁극기가 시작될 때 흐려질 UI 층들 (UltimateFocus)
	for l: CanvasLayer in [$UiLayer, $OverlayLayer]:
		l.add_to_group(UltimateFocus.UI_GROUP)
	_queue.token_of = func(u): return _tokens.get(u)
	_queue.step_results.connect(_on_step_results)
	_queue.drained.connect(_on_drained)
	_queue.hit.connect(_on_hit)
	_queue.zoom.connect(_on_zoom)
	_queue.impact.connect(_on_impact)
	_queue.weather_clear.connect(_clear_weather)
	_fx_rng.randomize()
	_arrow.visible = false
	_result.visible = false
	# 의뢰 지도에서 전투 노드로 들어왔으면 의뢰의 전투 데이터와 파티(HP 유지)를 쓴다
	_stage_mode = StageRun.in_battle()
	_first_expedition = _stage_mode and StageRun.expedition != null
	if _stage_mode:
		battle_data = StageRun.battle_data()
		# 전투마다 새 시드. 씬 기본값(0)을 그대로 쓰면 모든 전투의 첫 손패·행동 순서가 같아진다
		battle_seed = StageRun.expedition.seed_value + StageRun.progress.at if StageRun.expedition else randi()
	# 배경 씬: 의뢰 전투는 의뢰의 배경(없으면 전투 데이터의 것), 그 밖은 전투 데이터의 배경. 없으면 뒤의 단색만 보인다
	var bg_scene: PackedScene = StageRun.battle_background(battle_data) if _stage_mode \
		else (battle_data.background if battle_data else null)
	if bg_scene:
		var bg := bg_scene.instantiate()
		_bg_layer.add_child(bg)
		_presentation = bg.get_node_or_null("Presentation")
		if _presentation:
			_presentation.setup(self)
		# 하루 순환: 의뢰 전투는 시작 시각이 무작위 (순수 그래픽 — 전역 randf 라 전투 시드와 무관).
		# 그 밖(F6 시험 전투)은 배경에 정한 시각 그대로
		if _stage_mode:
			for m in bg.find_children("*", "BattleMood", true, false):
				(m as BattleMood).time_of_day = randf() * 24.0
		# 배경의 비 부품. 날씨가 없을 때의 세기: 의뢰 전투는 0, 그 밖은 배경에 저장된 값
		for r in bg.find_children("*", "Rain", true, false):
			_rain = r
			_no_weather_rain = 0.0 if StageRun.current_request else _rain.amount
	if battle_data == null:
		push_warning("BattleScreen: battle_data 가 비어 있어요")
		return
	var allies: Array[BattleUnit] = []
	if _stage_mode:
		allies = StageRun.living_party()
	_start(BattleSession.new(battle_data, allies, battle_seed))


# --- 입력 진입점 (마우스 처리도 이 함수들을 부른다. 테스트도 이걸로 조작한다) ---

## 손패 index 번째 카드를 고른다. 이미 고른 카드면 자신·근접 카드는 바로 쓴다.
## 지금 쓸 수 없는 카드(대상 없음, SP 부족 등)거나 아군 차례가 아니면 false.
func select_card(index: int) -> bool:
	if not _input_ok() or index < 0 or index >= session.active.hand.size():
		return false
	var card := session.active.hand[index]
	if index == selected_index:
		# 같은 카드를 다시 누름: 자신 카드 = 사용, 근접 카드 = 자동 대상에 사용 (덮치기 카드는 칸을 골라야 해서 안 씀)
		var kind := _attack_type(card)
		if not _is_dash(card) and (kind == "self" or kind == "melee"):
			_play(null)
		return true
	if not _can_aim(card):
		return false
	selected = card
	selected_index = index
	# 카드를 고르면 고른 아이템은 내려놓고 이동 모드도 끈다
	selected_item = -1
	_move_mode = false
	_dragging_item = false
	refresh()
	return true


## 유닛을 눌렀을 때: 고른 카드가 있고 그 유닛이 대상 후보면 카드를 쓴다.
## 아이템을 고른 상태면 그 유닛(살아 있는 아군)에게 아이템을 쓴다.
func click_unit(u: BattleUnit) -> bool:
	if selected_item >= 0:
		return _use_item(u)
	if not _input_ok() or selected == null or u == null:
		return false
	if not session.targets_for(selected).has(u):
		return false
	var kind := _attack_type(selected)
	_play(u if kind == "ranged" or kind == "ally" else null)
	return true


## 칸을 눌렀을 때: 카드를 고른 상태면 그 칸의 유닛을 대상으로, 이동 모드면 그 칸으로 이동.
## 이동하면 이동 모드는 꺼진다 (이동력이 남아도 다시 버튼을 눌러야 함 — 2026-11-17 사용자 승인).
func click_cell(side: int, cell: Vector2i) -> bool:
	if not _input_ok():
		return false
	# 덮치기 카드: 갈 수 있는 내 진영 칸이면 그 칸으로 쓰고, 아니면 고르기를 취소한다 (홍연 4단계 2026-12-08)
	if selected and _is_dash(selected):
		if side == session.active.side and session.dash_cells(selected).has(cell):
			_play(null, cell)
			return true
		cancel()
		return false
	if selected or selected_item >= 0:
		return click_unit(session.battle.unit_at(side, cell))
	if not _move_mode or side != session.active.side or not session.reachable_cells().has(cell):
		return false
	_move_mode = false
	var token: UnitToken = _tokens.get(session.active)
	var before := token.global_position if token else Vector2.ZERO
	if not session.move(cell):
		refresh()
		return false
	if _first_expedition and token:
		# 판정은 즉시 끝낸다. 표시만 새 칸까지 이어서 움직인다.
		var prior: Tween = token.get_meta("walk",null) if token.has_meta("walk") else null
		if prior and prior.is_valid():
			prior.kill()
		var destination := token.position
		token.global_position = before
		var walk := token.create_tween()
		token.set_meta("walk",walk)
		walk.tween_property(token,"position",destination,.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		StageRun.sound.play("rush",-17.,1.32)
	return true


## 이동 버튼: 이동 모드를 켜고 끈다. 켤 수 있는 건 입력을 받을 수 있고 이동력이 남았을 때뿐.
## 켜면 고른 카드·아이템은 내려놓는다.
func toggle_move() -> void:
	if _move_mode:
		_move_mode = false
	elif _can_move():
		_move_mode = true
		selected = null
		selected_index = -1
		_dragging = false
		selected_item = -1
		_dragging_item = false
	refresh()


## 이동 모드인지 (이동 버튼이 눌려 있고 갈 수 있는 칸이 빛나는 중)
func is_move_mode() -> bool:
	return _move_mode


## 이동 버튼을 쓸 수 있는지: 입력을 받을 수 있고 지금 유닛의 이동력이 남았을 때
func _can_move() -> bool:
	return _input_ok() and session.active.move_left > 0


## 가방을 연다 / 닫는다 (TAB 또는 가방 버튼). 열어 보는 것은 언제든 된다 (적 차례·연출 중에도).
## 닫으면 고른 아이템은 내려놓는다.
func toggle_bag() -> void:
	_bag_panel.visible = not _bag_panel.visible
	if not _bag_panel.visible:
		selected_item = -1
		_dragging_item = false
	if session:
		_draw_bag()
		refresh()


## 가방이 열려 있는지
func is_bag_open() -> bool:
	return _bag_panel.visible


## 가방 index 칸의 아이템을 고른다 (끌기 시작). 고른 카드는 내려놓는다.
## 아군 차례가 아니거나(적 차례·연출 중·전투 끝) 빈 칸이거나 쓸 대상이 없으면 false.
func select_item(index: int) -> bool:
	if not _input_ok():
		return false
	var items := session.inventory.items
	if index < 0 or index >= items.size():
		return false
	if session.item_targets(items[index]).is_empty():
		return false
	selected = null
	selected_index = -1
	_dragging = false
	_move_mode = false
	selected_item = index
	refresh()
	return true


## 취소 (우클릭 / ESC). 순서: 이동 모드 → 고른 아이템 → (고른 카드가 없으면) 열린 가방 닫기 → 고른 카드 내려놓기.
## 무언가 취소했으면 true, 취소할 게 없었으면 false (ESC 는 이때 설정 창을 연다)
func cancel() -> bool:
	# 본능 고르기 창은 고를 때까지 닫히지 않는다 (넘기기 없음). ESC 설정 창도 열지 않게 처리한 것으로 친다
	if _instinct_pick.visible:
		return true
	# 결과 창: 카드 고르기 창 → 바꿀 칸 고르기 순서로 닫는다 (보상 줄은 남음)
	if _card_pick.visible:
		close_card_pick()
		return true
	if _drop_box.visible:
		skip_drop()
		return true
	if _move_mode:
		_move_mode = false
		refresh()
		return true
	if selected_item >= 0:
		selected_item = -1
		_dragging_item = false
		refresh()
		return true
	if selected == null and is_bag_open():
		toggle_bag()
		return true
	var had_card := selected != null
	selected = null
	selected_index = -1
	_dragging = false
	refresh()
	return had_card


## 차례 종료 버튼
func press_end_turn() -> void:
	if not _input_ok():
		return
	selected = null
	selected_index = -1
	selected_item = -1
	_dragging_item = false
	_move_mode = false
	session.end_player_turn()


## 보상 줄 "공허 조각": 의뢰 지갑에 넣는다 (한 번만).
func click_shards() -> void:
	if reward and reward.claim_shards(StageRun.wallet):
		_draw_rewards()
		_focus_result()   # 누른 줄이 사라져도 키보드 포커스가 남게


## 보상 줄 "아이템": 가방에 빈 칸이 있으면 바로 넣고, 가득 찼으면 바꿀 칸 고르기(DropBox)를 연다.
func click_item() -> void:
	if reward == null or reward.item == null:
		return
	if reward.claim_item(session.inventory):
		_close_drop()
	else:
		_show_swap()


## 가방이 가득 찼을 때: index 칸의 아이템을 버리고 보상 아이템으로 바꾼다.
func swap_drop(index: int) -> void:
	if reward == null or not reward.swap_item(session.inventory, index):
		return
	_close_drop()


## 바꿀 칸 고르기 취소: 아이템 보상 줄은 그대로 남는다.
func skip_drop() -> void:
	_close_drop()


## 보상 줄 "카드 추가": 카드 후보(승리 때 정한 그대로) 고르기 창을 연다.
## 칸 하나 = 상점 카드 칸 틀(shop_card_offer.tscn: 카드 + 버튼). 버튼 = "<주인> 덱에 추가"
## 창이 열린 동안은 결과 묶음(계속·다른 보상 줄·바꿀 칸)을 숨겨, 고르거나 넘어가기 전에는 다른 것을 누를 수 없게 한다.
func open_card_pick() -> void:
	if reward == null or reward.cards.is_empty():
		return
	_drop_box.visible = false
	_result_box.visible = false
	for c in _card_pick_row.get_children():
		_card_pick_row.remove_child(c)
		c.queue_free()
	for i in reward.cards.size():
		var offer := CARD_OFFER.instantiate()
		_card_pick_row.add_child(offer)
		var offer_card: CardView = offer.get_node("%Card")
		offer_card.set_card(reward.cards[i], reward.card_owners[i].data)
		var button: Button = offer.get_node("%Button")
		button.text = tr("UI_BATTLE_ADD_TO_DECK") % reward.card_owners[i].data.loc_name()
		button.pressed.connect(pick_card.bind(i))
	_card_pick.visible = true
	(_card_pick_row.get_child(0).get_node("%Button") as Button).grab_focus()


## 카드 후보 index 를 골라 주인의 의뢰 덱에 넣고 창을 닫는다.
func pick_card(index: int) -> void:
	if reward and reward.claim_card(index):
		close_card_pick()


## 카드 고르기 창을 닫는다. 고르지 않았으면 카드 보상 줄은 남는다 (다시 열면 같은 후보).
func close_card_pick() -> void:
	_card_pick.visible = false
	_result_box.visible = true
	_draw_rewards()
	_focus_result()


# --- 본능 고르기 (홍연 3단계 2026-12-05) ---
# 레벨업으로 고르기 대기가 생기면 연출이 끝난 뒤 회색 판 위에 본능 카드(후보)를 띄운다.
# 고를 때까지 다른 입력은 막힌다 (_input_ok 가 세션의 대기를 본다). 대기가 남아 있으면 고른 뒤 다시 열린다.

## 대기가 있으면 창을 열고(이미 열려 있으면 그대로), 없으면 닫는다.
func _update_instinct_pick() -> void:
	if not session.pick_pending():
		_close_instinct_pick()
		return
	if _instinct_pick.visible and _instinct_row.get_child_count() > 0:
		return
	_open_instinct_pick()


## 후보 수만큼 본능 카드를 만들어 띄운다. 제목에 혈안 레벨 (상태가 없으면 레벨 생략).
func _open_instinct_pick() -> void:
	_clear_instinct_row()
	var offers := session.instinct_offers()
	for i in offers.size():
		var card: InstinctCard = INSTINCT_CARD.instantiate()
		_instinct_row.add_child(card)
		card.set_instinct(offers[i])
		card.picked.connect(_on_instinct_picked.bind(i))
	var eye := session.active.get_status("blood_eye")
	_instinct_title.text = (tr("UI_BATTLE_PICK_INSTINCT_LEVEL") % eye.level) if eye else tr("UI_BATTLE_PICK_INSTINCT")
	_instinct_pick.visible = true


## 본능 카드 index 를 골랐을 때: 창을 닫고 세션에 알린다 (changed → refresh 에서 남은 대기가 있으면 다시 열림)
func _on_instinct_picked(index: int) -> void:
	_close_instinct_pick()
	session.pick_instinct(index)


func _close_instinct_pick() -> void:
	_instinct_pick.visible = false
	_clear_instinct_row()


func _clear_instinct_row() -> void:
	for c in _instinct_row.get_children():
		_instinct_row.remove_child(c)
		c.queue_free()


## 바꿀 칸 고르기 구역을 닫고 보상 목록·가방을 다시 그린다.
func _close_drop() -> void:
	_drop_box.visible = false
	_draw_rewards()
	_draw_bag()
	_focus_result()


## "다시 하기": 같은 전투 데이터로 새 전투 (시드 +1).
func restart() -> void:
	battle_seed += 1
	_start(BattleSession.new(battle_data, [], battle_seed))


# --- 세션 연결 ---

func _start(s: BattleSession) -> void:
	_enemy_timer.stop()
	# 지난 전투의 쉴드와 그 기다림을 버린다
	for fx in _shields.values():
		if is_instance_valid(fx):
			fx.queue_free()
	_shields.clear()
	_hit_step = null
	_combo_step = null
	_queue.drop_holds()
	_queue.clear_stay()
	session = s
	session.battle.strike_evaded.connect(_dodge_notice)
	if _first_expedition:
		session.battle.dodge_rewards = true
		session.battle.teach_dodge = StageRun.expedition.fights == 0
		session.battle.clean_escape.connect(_reward_escape)
		session.battle.events.subscribe(BattleTypes.Event.UNIT_MOVED, StageRun.expedition.count_move)
		_hints.begin()
	# 가방: 의뢰 전투면 의뢰의 가방(전투가 끝나도 남음), 시험 전투면 test_items 로 채운 임시 가방
	if _stage_mode:
		session.inventory = StageRun.inventory
		session.battle.field_statuses = StageRun.field_statuses()
		session.battle.base_weather = StageRun.battle_weather()
	else:
		session.inventory = Inventory.new()
		for item in test_items:
			session.inventory.add(item)
		session.battle.base_weather = test_weather
	_show_weather(session.battle.base_weather)
	selected = null
	selected_index = -1
	selected_item = -1
	_dragging_item = false
	_looked = null
	_round = 0
	_pending_winner = -1
	_log_texts.clear()
	_result.visible = false
	reward = null
	_drop_box.visible = false
	_card_pick.visible = false
	_result_box.visible = true
	_draw_rewards()
	_build_board()
	_recorder = PerformanceRecorder.new(session.battle)
	session.changed.connect(_on_changed)
	# 같은 캐릭터의 다음 차례(행동 횟수 2)도 새로 뽑은 손패이므로 노드를 새로 만들어 날아오게 한다
	session.turn_started.connect(func(_u): _hand_reset = true)
	session.finished.connect(_on_finished)
	session.start()
	_flush()
	# 시작하자마자 쉴드를 얻으면(철벽 결정) 막을 기다리는 중이지만, 화면이 비어 보이지 않게 한 번 그린다
	_redraw()


## 격자 칸·유닛 박스·상태 줄을 데이터 크기만큼 새로 깐다.
## 배경 씬에 아군·적 격자판(BattleBoard)이 있으면 그 칸을 쓰고, 없으면 기본 격자(AllyGrid·EnemyGrid)를 깐다.
func _build_board() -> void:
	# 1. 지난 전투의 유닛 박스를 지운다 (격자판 칸은 지우지 않으므로 그 위의 박스를 따로 지워야 한다)
	for t in _tokens.values():
		if is_instance_valid(t):
			t.queue_free()
	for parent in [_ally_grid, _enemy_grid, _ally_panel, _enemy_panel]:
		for c in parent.get_children():
			parent.remove_child(c)
			c.queue_free()
	_cells.clear()
	_tokens.clear()
	_rows.clear()
	var bt := session.battle
	# 2. 칸: 배경의 격자판이 있으면 그것, 없으면 기본 격자
	var use_boards := _use_background_boards(bt)
	_ally_grid.visible = not use_boards
	_enemy_grid.visible = not use_boards
	if not use_boards:
		_build_default_grids(bt)
	# 3. 유닛 박스
	for u in bt.units:
		var t: UnitToken = UNIT_TOKEN.instantiate()
		if _presentation:
			_presentation.configure_token(t, u)
		t.amount_of = func(intent: EnemyIntent): return session.intent_preview(u, intent)
		t.set_unit(u)
		t.pressed.connect(func(unit): click_unit(unit))
		t.mouse_entered.connect(_look_at.bind(u))
		t.mouse_exited.connect(_look_at.bind(null))
		t.intent_hovered.connect(show_intent)
		t.intent_unhovered.connect(hide_intent)
		_tokens[u] = t
	# 4. 유닛 줄: 서 있는 행 순서대로, 같은 행이면 앞사람부터. 쓰러지거나 움직여도 순서는 그대로 둔다
	var order := bt.units.duplicate()
	order.sort_custom(func(a: BattleUnit, b: BattleUnit): return a.cell.x > b.cell.x if a.cell.y == b.cell.y else a.cell.y < b.cell.y)
	for u: BattleUnit in order:
		var row: UnitStatusRow = STATUS_ROWS[u.side].instantiate()
		(_ally_panel if u.side == BattleTypes.Side.ALLY else _enemy_panel).add_child(row)
		row.set_unit(u, _frames_of(u))
		row.hovered.connect(_look_at)
		row.unhovered.connect(func(_unit): _look_at(null))
		_tips.watch_row(row)
		_rows[u] = row
	_ally_panel.arrange(true)
	_enemy_panel.arrange(true)
	# 5. 먹이 칸을 가리지 않게 (기본 격자는 이 프레임 끝에야 칸 자리가 정해진다)
	_clear_ink.call_deferred()


## 이 전투에서만 쓰는 u 의 그림 (없으면 null = 유닛 데이터의 그림)
func _frames_of(u: BattleUnit) -> SpriteFrames:
	return _tokens[u].stage_frames if _tokens.has(u) else null


## u 의 발밑 (화면 좌표). 흔들리는 중이면 원래 자리
func _feet_of(u: BattleUnit) -> Vector2:
	var t: UnitToken = _tokens[u]
	return t.get_global_transform() * Shaker.origin(t.sprite())


## 칸 at(편, 열, 행)에 유닛이 서면 발이 놓일 자리 (화면 좌표)
func _cell_feet(at: Vector3i) -> Vector2:
	var c: GridCell = _cells[at]
	var t: UnitToken = _tokens.values()[0]
	return c.get_global_transform() * (c.center() - t.custom_minimum_size * 0.5 + Shaker.origin(t.sprite()))


## 가장자리의 먹에게 칸들의 자리를 알린다
func _clear_ink() -> void:
	var points := PackedVector2Array()
	for c: GridCell in _cells.values():
		if c.is_visible_in_tree():
			points.append_array(c.get_global_transform() * c.corners())
	_ink.keep_clear(points)


## 화면 어딘가(유닛 줄·순서의 얼굴·장면의 유닛)에서 u 를 보고 있다: 나머지 두 곳에서도 같은 유닛을 짚어 준다 (null = 아무도)
func _look_at(u: BattleUnit) -> void:
	_looked = u
	_order.mark(u)
	if not _focusing:
		_draw_outlines([])


## 왼쪽 아래의 궁극기 버튼: 쓸 수 있으면 쓰고, 아니면 왜 못 쓰는지 알린다. 연출 미리보기에서는 눌렀다고만 알린다
func _on_ultimate_pressed() -> void:
	var u := session.active
	if show_ultimate:
		ultimate_requested.emit(u)
	elif not _input_ok():
		return
	elif session.can_use_ultimate():
		use_ultimate(u)
	elif u.ultimate_used:
		_toast.say(tr("UI_BATTLE_ULTIMATE_USED"))
	else:
		# 궁극기 설명의 첫 줄 = 언제 쓸 수 있는지
		_toast.say(u.data.ultimate.loc_description().get_slice("\n", 0))


## u 의 차례이고 지금 쓸 수 있으면 궁극기를 쓴다 (연출은 카드와 같이 대기열이 재생)
func use_ultimate(u: BattleUnit) -> void:
	if not _input_ok() or session.active != u or not session.can_use_ultimate():
		return
	# 고르던 카드·아이템은 놓는다
	selected = null
	selected_index = -1
	selected_item = -1
	_dragging_item = false
	session.use_ultimate()
	_draw_active()


## 배경 씬 안의 아군·적 격자판 칸을 이번 전투 크기에 맞게 켜고 _cells 에 넣는다.
## 두 편의 판이 다 있고 전투 크기(최대 5×5)를 그릴 수 있을 때만 true.
func _use_background_boards(bt: Battle) -> bool:
	# 1. 배경에서 편마다 판 하나를 찾는다
	var boards := {}
	for b in _find_boards(_bg_layer):
		boards[b.side] = b
	if boards.size() < 2:
		return false
	for side in boards:
		if not boards[side].supports(bt.cols_of(side), bt.grid_rows):
			push_warning("BattleScreen: 전투 크기가 격자판(5×5)보다 커서 기본 격자를 써요")
			return false
	# 2. 쓰는 칸만 켜고, 어느 편의 어느 칸인지 알려 준다
	for side in boards:
		var used: Dictionary = boards[side].use_cells(bt.cols_of(side), bt.grid_rows)
		for at in used:
			var c: GridCell = used[at]
			c.setup(side, at)
			# 다시 하기로 판을 또 쓰면 같은 칸이 두 번 연결되지 않게 한다
			if not c.pressed.is_connected(click_cell):
				c.pressed.connect(click_cell)
			_cells[Vector3i(side, at.x, at.y)] = c
	return true


## node 아래의 모든 격자판 (배경 씬 안 어디에 넣어도 찾는다)
func _find_boards(node: Node) -> Array[BattleBoard]:
	var out: Array[BattleBoard] = []
	for c in node.get_children():
		if c is BattleBoard:
			out.append(c)
		out.append_array(_find_boards(c))
	return out


## 기본 격자: 데이터 크기만큼 grid_cell.tscn 을 복제해 AllyGrid·EnemyGrid 에 깐다.
func _build_default_grids(bt: Battle) -> void:
	_ally_grid.columns = bt.cols_of(BattleTypes.Side.ALLY)
	_enemy_grid.columns = bt.cols_of(BattleTypes.Side.ENEMY)
	for y in bt.grid_rows:
		# 아군 격자: 왼쪽이 후열(0), 오른쪽이 전열 → 가운데를 향함
		for x in bt.cols_of(BattleTypes.Side.ALLY):
			_add_cell(_ally_grid, BattleTypes.Side.ALLY, Vector2i(x, y))
		# 적 격자: 왼쪽이 전열(큰 값) → 가운데를 향함
		for x in range(bt.cols_of(BattleTypes.Side.ENEMY) - 1, -1, -1):
			_add_cell(_enemy_grid, BattleTypes.Side.ENEMY, Vector2i(x, y))


func _add_cell(grid: GridContainer, side: int, cell: Vector2i) -> void:
	var c: GridCell = GRID_CELL.instantiate()
	grid.add_child(c)
	c.setup(side, cell)
	c.pressed.connect(func(s, at): click_cell(s, at))
	_cells[Vector3i(side, cell.x, cell.y)] = c


## 기록기에 쌓인 단계를 연출 대기열로 넘긴다. 연출 없는 단계는 이 호출 안에서 바로 그려진다.
func _flush() -> void:
	if _recorder:
		_queue.push(_recorder.take_steps())


## 대기열이 단계 하나의 결과를 보여 줄 때: 숫자·기록, 그리고 그 단계가 끝났을 때의 값으로 박스·상태 줄
func _on_step_results(step: PerformanceStep) -> void:
	var is_card := step.kind == PerformanceStep.Kind.CARD
	# 1. 카드: 사용 기록, 연출 씬이 없으면 박스 그림의 동작만, 피해는 대상별 합계 숫자 하나
	if is_card:
		var to: String = (" → " + step.target.data.loc_name()) if step.target and step.target != step.actor else ""
		_add_log("%s: %s%s" % [step.actor.data.loc_name(), step.card.loc_name(), to])
		var token: UnitToken = _tokens.get(step.actor)
		var has_perf := PerformanceQueue.scene_of(step) != null
		if not has_perf and token:
			token.play_card_animation(step.card)
			if step.card.animation == &"attack":
				var skin: String = step.actor.data.get_meta("skin","")
				match skin:
					"kasper_holt": StageRun.sound.play("slash",-11.)
					"wes_brandt": StageRun.sound.play("string",-9.,.8)
					"ines_halver": StageRun.sound.play("rush",-15.,.78)
					"protagonist": StageRun.sound.play("rush",-13.,1.3)
		# 판정과 상태 갱신은 즉시 처리하고, 타격 표시만 무기가 닿는 장에 맞춘다.
		if not has_perf and token and step.card.animation == &"attack":
			# 무기가 닿을 때 막는 쉴드가 뜨므로, 그 사이에 다음 카드를 못 쓰게 미리 잡아 둔다
			var wait := _queue.hold() if shield_effect and not step.blocked_units().is_empty() else 0
			token.on_attack_contact(func():
				_show_card_impact(step, false)
				if wait:
					_queue.release(wait))
		else:
			_show_card_impact(step, has_perf)
		# 연출이 있는 카드만: 쓰러뜨림·치명타는 결과가 보이는 순간 한 번 더 강조 (설계 5-1 의 6·7)
		if has_perf:
			_emphasize(step)
	else:
		_show_block_shields(step)
	# 2. 나머지 이벤트: 숫자·기록 (카드의 피해 숫자는 위에서 합쳐 띄웠으므로 기록만)
	for e in step.events:
		_show_event(e, not is_card)
	# 3. 박스: 이 단계가 끝났을 때의 HP·방어도·위치
	for u in step.state:
		var t: UnitToken = _tokens.get(u)
		if t == null:
			continue
		t.show_state(step.state[u])
		_place_token(t, u.side, step.state[u].cell)
		if _rows.has(u):
			_rows[u].show_state(step.state[u])
	# 4. 얻은 쉴드의 막 (자리를 옮긴 뒤의 유닛 위에)
	_show_gain_shields(step)


## 연타 단계의 타격 숫자를 last 번째(0부터)까지 띄운다. 이미 띄운 타격은 건너뛴다
func _pop_hits(step: PerformanceStep, last: int) -> void:
	if _combo_step != step:
		_combo_step = step
		_combo_shown = 0
	var hits := step.hits()
	while _combo_shown <= last and _combo_shown < hits.size():
		for e: BattleEvent in hits[_combo_shown]:
			_pop_damage(e.target, e.amount, e.crit)
		_combo_shown += 1


# 피해 숫자 하나 (클수록, 치명이면 더 크게)
func _pop_damage(u: BattleUnit, amount: int, crit: bool) -> void:
	_pop(u, str(amount), damage_color, number_scale(amount, u.get_stat(BattleTypes.Stat.HP), crit))
	damage_shown.emit(u, amount)


func _show_card_impact(step: PerformanceStep, has_perf: bool) -> void:
	var totals := step.damage_totals()
	# 연타 연출: 타격 숫자는 hit 키마다 떴으니 남은 것만 띄우고, 여기서는 타격이 아닌 피해(반격 등)만 합쳐 띄운다
	var perf := _queue.current_performance()
	if has_perf and perf and perf.is_combo():
		var hits := step.hits()
		_pop_hits(step, hits.size() - 1)
		for h in hits:
			for e: BattleEvent in h:
				if e.type == BattleTypes.Event.DAMAGE_TAKEN:
					totals[e.target] -= e.amount
		for u in totals.keys():
			if totals[u] <= 0:
				totals.erase(u)
	# 막는 쉴드는 hit 키마다 뜬다. hit 키가 없던 카드는 여기서
	if _hit_step != step:
		_show_block_shields(step)
	if not has_perf:
		# 연출 씬이 없으면 hit 키도 없으므로, 피해를 받은 유닛의 맞는 동작을 여기서 튼다 (2026-11-25).
		# 쓴 유닛 자신은 빼서 공격 동작을 끊지 않는다
		for u in totals:
			var hit_token: UnitToken = _tokens.get(u)
			if hit_token and u != step.actor:
				hit_token.play_hit()
				var by: UnitToken = _tokens.get(step.actor)
				_kick_leaves(hit_token.sprite().global_position,
					effect_direction(by.get_global_rect().get_center(), hit_token.get_global_rect().get_center()) if by else Vector2.ZERO, 1.4)
				if _first_expedition:
					_flash(hit_token.sprite(),flash_color,.09)
					Shaker.shake(hit_token.sprite(),5.,.13,_fx_rng)
					_shake_screen(3.5,.1)
		var skin: String = step.actor.data.get_meta("skin","")
		if totals.is_empty():
			StageRun.sound.play("guard",-14.)
		elif skin == "ines_halver" or skin == "rift_watcher":
			StageRun.sound.play("shock",-12.)
		else:
			StageRun.sound.play("impact",-11.,.84 if skin == "void_hound" else 1.1)
	var crits := step.crit_targets()
	for u in totals:
		_pop_damage(u, totals[u], crits.has(u))


## 연출의 hit 키: 대상들의 맞는 반응 (설계 5장 — 캐릭터 그림·화면 흔들림, 피격 이펙트, 효과음).
## 숫자는 띄우지 않는다 (결과는 show_results 때). 연타 연출만 타격마다 그 숫자를 띄우고, 마무리가 아니면 약하게 (2026-12-28). 카드 연출 씬에 값이 있으면 공통값 대신 그것을 쓴다.
func _on_hit(step: PerformanceStep, perf: CardPerformance) -> void:
	var fx: PackedScene = perf.hit_effect if perf.hit_effect else hit_effect
	if perf.no_hit_effect:
		fx = null
	var snd: AudioStream = perf.hit_sound if perf.hit_sound else hit_sound
	var screen := perf.hit_shake if perf.hit_shake >= 0.0 else hit_shake
	var stop := perf.hitstop_time if perf.hitstop_time >= 0.0 else hitstop_time
	var slow := perf.hitstop_speed if perf.hitstop_speed >= 0.0 else hitstop_speed
	var freeze := perf.hitstop_freeze if perf.hitstop_freeze >= 0.0 else hitstop_freeze
	var push := perf.knockback if perf.knockback >= 0.0 else knockback
	var push_back := perf.knockback_return if perf.knockback_return >= 0.0 else knockback_return
	var sq := perf.squash if perf.squash.x > 0.0 and perf.squash.y > 0.0 else squash
	var sq_back := perf.squash_return if perf.squash_return >= 0.0 else squash_return
	var unit_shake := perf.hit_unit_shake if perf.hit_unit_shake >= 0.0 else hit_unit_shake
	var s_time := perf.shake_time if perf.shake_time >= 0.0 else shake_time
	var f_color := perf.flash_color if perf.flash_color.a > 0.0 else flash_color
	var f_time := perf.flash_time if perf.flash_time >= 0.0 else flash_time
	var jitter := perf.pitch_jitter if perf.pitch_jitter >= 0.0 else pitch_jitter
	# 연타: 이 타격의 숫자. 마무리가 아니면 반응을 줄이고 멈추지 않는다
	var cam_push := perf.camera_push if perf.camera_push >= 0.0 else camera_push
	if perf.is_combo():
		_pop_hits(step, perf.hit_index)
		if not perf.is_last_hit():
			var k := perf.combo_strength
			screen *= k
			unit_shake *= k
			push *= k
			cam_push *= k
			sq = Vector2.ONE.lerp(sq, k)
			stop = 0.0
			freeze = 0.0
	var from: UnitToken = _tokens.get(step.actor)
	# 1. 대상마다: 캐릭터 그림 흔들림, 대상 위치에 이펙트
	for u in step.hit_targets():
		var t: UnitToken = _tokens.get(u)
		if t == null:
			continue
		Shaker.shake(t.sprite(), unit_shake, s_time, _fx_rng)
		_flash(t.sprite(), f_color, f_time)
		t.play_hit()
		if from and u != step.actor:
			_kick_leaves(Shaker.origin(t.sprite()) + t.global_position,
				effect_direction(from.get_global_rect().get_center(), t.get_global_rect().get_center()), 1.4)
			_knockback(t.sprite(), signf(t.get_global_rect().get_center().x - from.get_global_rect().get_center().x), push, push_back)
			_squash(t.sprite(), sq, sq_back)
		if fx:
			var e: Node = fx.instantiate()
			# 방향을 받는 이펙트(피격 불똥 HitBurst 등)는 행위자 → 이 대상 방향, 즉 대상 뒤쪽으로 튄다 (2026-12-09)
			if from and u != step.actor and e.has_method(&"set_direction"):
				e.call(&"set_direction", effect_direction(from.get_global_rect().get_center(), t.get_global_rect().get_center()))
			_fx_layer.add_child(e)
			if e is Node2D or e is Control:
				e.global_position = t.sprite_center()  # 캐릭터 그림 가운데 (2026-12-09)
	_hit_step = step
	_show_block_shields(step, perf.hit_index if perf.is_combo() else -1)
	# 2. 화면 전체 흔들림 (공격 방향으로 밀렸다 되튐)
	var dir := hit_direction(step)
	_shake_screen(screen, s_time, dir)
	_push_screen(dir, cam_push, camera_push_time)
	# 3. 효과음 (음높이는 매번 조금씩 다르게)
	if not snd and not step.hit_targets().is_empty():
		StageRun.sound.play("impact",-12.)
	if snd:
		_hit_sound.volume_linear = StageRun.sound.effects
		_hit_sound.stream = snd
		_hit_sound.pitch_scale = 1.0 + _fx_rng.randf_range(-jitter, jitter)
		_hit_sound.play()
	# 4. 히트스톱: 완전 정지 → 슬로우모션 (공격자만 느려지면 어색하므로 대상 그림도 함께)
	_hitstop(perf, step.hit_targets(), stop, slow, freeze)


## 피격 번쩍임: 그림을 color 로 했다가 time 초 동안 원래 색(흰색)으로 (값은 _on_hit 이 공통값/카드별 값으로 정함)
func _flash(sprite: CanvasItem, color: Color, time: float) -> void:
	sprite.modulate = color
	sprite.create_tween().tween_property(sprite, "modulate", Color.WHITE, maxf(time, 0.001))


## 넉백: 그림을 dir(+1 오른쪽 / −1 왼쪽) 쪽으로 dist 픽셀 밀었다가 back 초 동안 제자리로.
## 흔들림(position)과 겹쳐도 되게 그림의 offset 을 움직인다. 겹친 넉백도 원래 offset 으로 돌아온다.
func _knockback(sprite: AnimatedSprite2D, dir: float, dist: float, back: float) -> void:
	if dist <= 0.0 or dir == 0.0:
		return
	var home: Vector2 = sprite.get_meta(&"_kb_home", sprite.offset)
	sprite.set_meta(&"_kb_home", home)
	sprite.set_meta(&"_kb_count", int(sprite.get_meta(&"_kb_count", 0)) + 1)
	# offset 은 그림 크기(scale) 기준이라 화면 픽셀로 맞춘다
	var sx := absf(sprite.global_scale.x) if sprite.global_scale.x != 0.0 else 1.0
	sprite.offset = home + Vector2(dir * dist / sx, 0)
	var tw := sprite.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(sprite, "offset", home, maxf(back, 0.001))
	tw.finished.connect(func():
		var n := int(sprite.get_meta(&"_kb_count", 1)) - 1
		sprite.set_meta(&"_kb_count", n)
		if n <= 0:
			sprite.offset = home
			sprite.remove_meta(&"_kb_home")
			sprite.remove_meta(&"_kb_count"))


## 피격 찌그러짐: 그림을 원래 크기 × s 로 했다가 back 초 동안 탄성 있게 원래 크기로 (모양은 squash_at).
## 그림 원점이 발밑이라 발은 바닥에 붙은 채 눌린다. 겹쳐 맞아도 처음 기억한 원래 크기로 돌아온다 (넉백과 같은 방식).
func _squash(sprite: AnimatedSprite2D, s: Vector2, back: float) -> void:
	if s == Vector2.ONE or back <= 0.0:
		return
	var home: Vector2 = sprite.get_meta(&"_sq_home", sprite.scale)
	sprite.set_meta(&"_sq_home", home)
	# 겹치면 앞의 tween 을 멈추고 새로 시작 — 멈춘 tween 은 finished 가 안 오므로 마지막 것만 원래 크기로 되돌린다
	if sprite.has_meta(&"_sq_tween"):
		var old: Tween = sprite.get_meta(&"_sq_tween")
		if old and old.is_valid():
			old.kill()
	sprite.scale = home * s
	var tw := sprite.create_tween()
	sprite.set_meta(&"_sq_tween", tw)
	tw.tween_method(func(dt: float): sprite.scale = home * squash_at(s, dt, back), 0.0, back, back)
	tw.finished.connect(func():
		sprite.scale = home
		sprite.remove_meta(&"_sq_home")
		sprite.remove_meta(&"_sq_tween"))


## 찌그러짐 모양: 맞은 지 dt 초일 때의 배율. 0 초엔 s, back 초 이후엔 (1, 1), 사이는 elastic out 으로 살짝 튕기며 돌아온다.
## 게임(_squash)과 연출 화면 독이 같은 곡선을 쓰려고 순수 함수로 둔다.
static func squash_at(s: Vector2, dt: float, back: float) -> Vector2:
	if back <= 0.0 or dt >= back:
		return Vector2.ONE
	var p := clampf(dt / back, 0.0, 1.0)
	# elastic out: 0 → 1 로 가며 1 을 조금 넘었다 돌아옴 (p = 0 에서 정확히 0)
	var k := pow(2.0, -10.0 * p) * sin((p * 10.0 - 0.75) * TAU / 3.0) + 1.0
	return s.lerp(Vector2.ONE, k)


## 연출 씬·이동·대상 그림을 freeze 초 동안 완전히 멈췄다가(0 이면 건너뜀), time 초 동안 speed 배속으로 느리게(0 이면 멈춤)
## 한 뒤 보통 속도로 되돌린다 (정지 단계 2026-12-07, 설계 docs/superpowers/specs/2026-12-07-hitstop-freeze-design.md).
## UI·타이머·흔들림은 느려지지 않는다 (Engine.time_scale 을 쓰지 않는 이유).
## 겹친 히트스톱: 배속은 그 노드를 처음 멈춘 히트스톱만 정하고, 모든 히트스톱이 끝나야 풀린다.
func _hitstop(perf: CardPerformance, targets: Array[BattleUnit], time: float, speed := 0.0, freeze := 0.0) -> void:
	freeze = maxf(freeze, 0.0)
	time = maxf(time, 0.0)
	if time <= 0.0 and freeze <= 0.0:
		return
	var sprites: Array[AnimatedSprite2D] = []
	for u in targets:
		if _tokens.has(u):
			sprites.append(_tokens[u].sprite())
	var tw := _queue.return_tween if _queue.current_performance() == perf else null
	speed = maxf(speed, 0.0)
	# 1. 멈춤 수를 세고, 처음 멈춘 노드만 이 히트스톱이 배속을 정한다
	var own_perf := _hold(perf)
	var own_sprites: Array[AnimatedSprite2D] = []
	for sp in sprites:
		if _hold(sp):
			own_sprites.append(sp)
	# 2. 완전 정지 → 3. 슬로우모션
	# (연출이 그사이 끝나 지워졌을 수 있으므로 넘기기 전에 확인 — 지워진 객체를 타입 있는 인자로 넘기면 오류)
	if freeze > 0.0:
		_set_hitstop_speed(perf if own_perf and is_instance_valid(perf) else null, tw if own_perf else null, own_sprites, 0.0)
		await get_tree().create_timer(freeze).timeout
	if time > 0.0:
		_set_hitstop_speed(perf if own_perf and is_instance_valid(perf) else null, tw if own_perf else null, own_sprites, speed)
		await get_tree().create_timer(time).timeout
	# 4. 풀기 (마지막 히트스톱만 1 배속으로)
	if is_instance_valid(perf) and _release(perf):
		perf.set_speed(1.0)
		if tw and tw.is_valid():
			tw.set_speed_scale(1.0)
	for sp in sprites:
		if is_instance_valid(sp) and _release(sp):
			sp.speed_scale = 1.0


## 히트스톱 배속 적용: 연출 씬(null 이면 건너뜀)·복귀 tween·대상 그림들을 speed 배속으로. 지워진 노드는 건너뛴다
func _set_hitstop_speed(perf: CardPerformance, tw: Tween, sprites: Array[AnimatedSprite2D], speed: float) -> void:
	if perf and is_instance_valid(perf):
		perf.set_speed(speed)
		if tw and tw.is_valid():
			tw.set_speed_scale(speed)
	for sp in sprites:
		if is_instance_valid(sp):
			sp.speed_scale = speed


## 히트스톱 멈춤 수를 하나 늘린다. 처음 멈추는 거면 true
func _hold(n: Node) -> bool:
	var c := int(n.get_meta(&"_hitstop", 0)) + 1
	n.set_meta(&"_hitstop", c)
	return c == 1


## 히트스톱 멈춤 수를 하나 줄인다. 마지막이면 true (이제 다시 움직여도 됨)
func _release(n: Node) -> bool:
	var c := int(n.get_meta(&"_hitstop", 1)) - 1
	if c > 0:
		n.set_meta(&"_hitstop", c)
		return false
	n.remove_meta(&"_hitstop")
	return true


## 임팩트 프레임이 보이는 중인지
func is_impact_active() -> bool:
	return _impact_back.visible


## 연출의 impact 키 (임팩트 프레임, 설계 docs/superpowers/specs/2026-12-07-impact-frame-design.md):
## time 초 동안 배경을 검은 판으로 덮고, 행위자(연출 씬 Actor)·맞은 대상 그림은 impact_color 실루엣, 나머지 유닛 그림은 검게.
## 원래 material·modulate 는 기억했다가 되돌린다 (Smear 가 붙인 material 도 그 객체 그대로). 겹치면 끝 시각만 늦춘다.
func _on_impact(step: PerformanceStep, time: float) -> void:
	# 설정의 "화면 번쩍임"을 끄면 화면이 뒤집히는 임팩트 프레임도 안 나온다
	if time <= 0.0 or not GameSettings.screen_flash:
		return
	_impact_gen += 1
	var gen := _impact_gen
	if not is_impact_active():
		_start_impact(step)
	await get_tree().create_timer(time).timeout
	if gen == _impact_gen:
		_end_impact()


## 임팩트 프레임 모양으로 바꾼다 (바꾼 값은 _impact_saved 에 기억)
func _start_impact(step: PerformanceStep) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = IMPACT_SILHOUETTE
	mat.set_shader_parameter(&"color", impact_color)
	# 1. 실루엣: 연출 씬의 행위자 + 맞은 대상 그림
	var lit: Array[CanvasItem] = []
	var perf := _queue.current_performance()
	if perf:
		var actor := perf.get_node_or_null(^"%Actor") as CanvasItem
		if actor:
			lit.append(actor)
	for u in step.hit_targets():
		var t: UnitToken = _tokens.get(u)
		if t and not lit.has(t.sprite()):
			lit.append(t.sprite())
	for n in lit:
		_impact_saved.append([n, &"material", n.material])
		n.material = mat
	# 2. 나머지 유닛 그림은 검게 (검은 판 위에서 안 보이게)
	for u in _tokens:
		var sp: CanvasItem = _tokens[u].sprite()
		if not lit.has(sp):
			_impact_saved.append([sp, &"modulate", sp.modulate])
			sp.modulate = Color.BLACK
	# 3. 유닛 앞을 덮는 배경 부품(구름 그림자 등, 그룹 impact_hidden)은 투명하게
	for n: CanvasItem in get_tree().get_nodes_in_group(&"impact_hidden"):
		if is_ancestor_of(n):
			_impact_saved.append([n, &"modulate", n.modulate])
			n.modulate = Color.TRANSPARENT
	_impact_back.visible = true


## 임팩트 프레임을 끝내고 바꾼 값을 되돌린다 (그사이 지워진 노드는 건너뜀)
func _end_impact() -> void:
	for e in _impact_saved:
		if is_instance_valid(e[0]):
			e[0].set(e[1], e[2])
	_impact_saved.clear()
	_impact_back.visible = false


## 연출의 zoom 키 (줌 펀치): 기준 대상을 중심으로 화면을 1 + strength 배로 키웠다가 time 초 동안 원래대로.
func _on_zoom(step: PerformanceStep, strength: float, time: float) -> void:
	var t: UnitToken = _tokens.get(step.target if step.target else step.actor)
	var center := t.get_global_rect().get_center() if t else get_global_rect().get_center()
	pivot_offset = get_global_transform().affine_inverse() * center
	scale = Vector2.ONE * (1.0 + strength)
	# 앞의 줌이 아직 돌아오는 중이면 멈춘다. 그대로 두면 앞의 줌이 끝나면서 중심을 되돌려,
	# 아직 확대 중인 이번 줌의 화면이 튄다
	if _zoom_tween and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_zoom_tween.tween_property(self, "scale", Vector2.ONE, maxf(time, 0.01))
	_zoom_tween.finished.connect(func(): pivot_offset = Vector2.ZERO)


## 피해 숫자 크기. 피해가 대상 최대 HP 에 가까울수록 크고, 치명타면 crit_number_scale 배.
func number_scale(amount: int, max_hp: int, crit: bool) -> float:
	var ratio := clampf(float(amount) / maxf(float(max_hp), 1.0), 0.0, 1.0)
	var s := 1.0 + ratio * big_number_boost
	return s * crit_number_scale if crit else s


## 쓰러뜨린 결과·치명타 결과 강조: 화면 흔들림 + 히트스톱 슬로우모션 한 번 더 (2026-11-21 사용자 결정).
## 기준값은 재생 중인 연출 씬의 카드별 값이 있으면 그것, 없으면 공통값 (hit 때와 같은 규칙)
func _emphasize(step: PerformanceStep) -> void:
	var perf := _queue.current_performance()
	var screen := perf.hit_shake if perf and perf.hit_shake >= 0.0 else hit_shake
	var s_time := perf.shake_time if perf and perf.shake_time >= 0.0 else shake_time
	var stop := perf.hitstop_time if perf and perf.hitstop_time >= 0.0 else hitstop_time
	var slow := perf.hitstop_speed if perf and perf.hitstop_speed >= 0.0 else hitstop_speed
	var freeze := perf.hitstop_freeze if perf and perf.hitstop_freeze >= 0.0 else hitstop_freeze
	# 1. 쓰러뜨림: 흔들림 세기·시간, 정지·슬로우모션 시간 모두 kill_boost 배 (쓰러뜨림과 치명타가 겹치면 쓰러뜨림만)
	if not step.killed().is_empty():
		_shake_screen(screen * kill_boost, s_time * kill_boost, hit_direction(step))
		if perf:
			_hitstop(perf, step.hit_targets(), stop * kill_boost, slow, freeze * kill_boost)
	# 2. 치명타: 흔들림 세기 crit_shake_boost 배, 정지·슬로우모션 시간 crit_hitstop_boost 배
	elif not step.crit_targets().is_empty():
		_shake_screen(screen * crit_shake_boost, s_time, hit_direction(step))
		if perf:
			_hitstop(perf, step.hit_targets(), stop * crit_hitstop_boost, slow, freeze * crit_hitstop_boost)


## 이 단계에서 쉴드를 얻은 유닛마다 막이 켜진다 (여러 번 얻어도 한 번)
func _show_gain_shields(step: PerformanceStep) -> void:
	for u in step.block_gained_units():
		var fx := _spawn_shield(u)
		if fx:
			fx.play_gain(_shield_size(u))


## 이 단계에서 쉴드가 피해를 막은 유닛마다 맞은 쪽 막이 비친다. hit 가 0 이상이면 그 번째 타격이 막힌 유닛만 (연타)
func _show_block_shields(step: PerformanceStep, hit := -1) -> void:
	for u in step.blocked_units(hit):
		var fx := _spawn_shield(u)
		if fx:
			fx.play_block(_shield_size(u), _shield_side(step.actor, u))


# 유닛 그림 가운데에 쉴드 이펙트를 띄우고, 지워질 때까지 대기열을 잡아 둔다. 떠 있던 막은 새것으로 바꾼다
func _spawn_shield(u: BattleUnit) -> ShieldEffect:
	var t: UnitToken = _tokens.get(u)
	if shield_effect == null or t == null or not t.is_inside_tree():
		return null
	var fx: ShieldEffect = shield_effect.instantiate()
	_fx_layer.add_child(fx)
	fx.global_position = t.body_rect().get_center()
	_queue.hold_until_freed(fx)
	var old = _shields.get(u)
	if is_instance_valid(old):
		old.queue_free()
	_shields[u] = fx
	# 임팩트 프레임 중에 뜨면 같이 숨겼다가 끝날 때 보인다
	if _impact_back.visible:
		_impact_saved.append([fx, &"modulate", fx.modulate])
		fx.modulate = Color.TRANSPARENT
	return fx


# 유닛 그림 크기 (이펙트 층 좌표 px)
func _shield_size(u: BattleUnit) -> Vector2:
	return _tokens[u].body_rect().size / _fx_layer.get_global_transform().get_scale().abs()


# 맞은 쪽 (1 오른쪽, −1 왼쪽) = 때린 유닛이 있는 쪽. 때린 유닛이 없거나(출혈 등) 자신이면 상대 진영 쪽
func _shield_side(actor: BattleUnit, u: BattleUnit) -> float:
	var from: UnitToken = _tokens.get(actor)
	if from and actor != u:
		var dx: float = from.get_global_rect().get_center().x - _tokens[u].get_global_rect().get_center().x
		if absf(dx) > 1.0:
			return signf(dx)
	return 1.0 if u.side == BattleTypes.Side.ALLY else -1.0


## 이벤트 하나를 떠오르는 숫자·전투 기록·라운드 번호로 보여 준다. pop_damage 가 false 면 피해 숫자는 안 띄운다.
func _show_event(e: BattleEvent, pop_damage: bool) -> void:
	var E := BattleTypes.Event
	match e.type:
		E.ROUND_START:
			_round += 1
		E.DAMAGE_TAKEN:
			if pop_damage:
				_pop(e.target, str(e.amount), damage_color)
			_add_log(tr("UI_BATTLE_LOG_DAMAGE").format({"actor": _who(e), "target": e.target.data.loc_name(), "amount": e.amount}))
		E.BLOCK_GAINED:
			_pop(e.target, str(e.amount), block_color)
			_add_log(tr("UI_BATTLE_LOG_BLOCK").format({"name": e.target.data.loc_name(), "amount": e.amount}))
		E.HEALED:
			_pop(e.target, str(e.amount), heal_color)
			_add_log(tr("UI_BATTLE_LOG_HEAL").format({"name": e.target.data.loc_name(), "amount": e.amount}))
		E.HP_LOST:
			# 피해가 아닌 HP 감소 (음수 아이템). 숫자는 피해 숫자와 같은 색
			_pop(e.target, str(e.amount), damage_color)
			_add_log("%s HP -%d" % [e.target.data.loc_name(), e.amount])
		E.UNIT_MOVED:
			_add_log(tr("UI_BATTLE_LOG_MOVE").format({"name": e.actor.data.loc_name(), "amount": e.amount}))
		E.UNIT_DIED:
			_add_log(tr("UI_BATTLE_LOG_DIED") % e.target.data.loc_name())
		E.ITEM_USED:
			StageRun.sound.play("droplet",-9.)
			_add_log(tr("UI_BATTLE_LOG_ITEM").format({"item": e.source.loc_name(), "target": e.target.data.loc_name()}))
		E.WEATHER_CHANGED:
			# 앞 날씨를 부른 연출이 남긴 것(핏빛 비)도 걷는다
			_queue.clear_stay()
			_show_weather(e.source)
			if e.source:
				_add_log(tr("UI_BATTLE_LOG_WEATHER") % e.source.loc_name())
			else:
				_add_log(tr("UI_BATTLE_LOG_WEATHER_NONE"))


## 날씨 아이콘과 배경의 비를 weather 에 맞춘다 (null = 날씨 없음). 배경에 비 부품이 없으면 아이콘만
func _show_weather(weather: WeatherData) -> void:
	if _weather_tween:
		_weather_tween.kill()
	%WeatherIcon.modulate.a = 1.0
	%WeatherIcon.set_weather(weather)
	if _rain:
		_rain.amount = weather.rain if weather else _no_weather_rain


## 연출의 clear_weather 키: 아이콘과 배경의 비를 time 초에 걸쳐 걷는다 (흐린 하늘·번개·빗소리도 비를 따라 사라짐).
## 다음에 날씨가 바뀌거나 전투를 새로 시작하면 _show_weather 가 다시 맞춘다
func _clear_weather(time: float) -> void:
	if _weather_tween:
		_weather_tween.kill()
	_weather_tween = create_tween().set_parallel()
	_weather_tween.tween_property(%WeatherIcon, ^"modulate:a", 0.0, time)
	if _rain:
		_weather_tween.tween_property(_rain, ^"amount", 0.0, time)
	_weather_tween.chain().tween_callback(%WeatherIcon.set_weather.bind(null))


func _on_changed() -> void:
	_flush()
	# 가방은 연출 중에도 다시 그린다 (연출 중에는 아이템이 어두워야 한다)
	_draw_bag()
	# 연출 중이면 다시 그리기·적 진행은 연출이 끝난 뒤(_on_drained)
	if _queue.is_busy():
		return
	refresh()
	_continue_enemy()


## 적 차례면 잠깐 뒤에 진행 (enemy_delay 가 0 이면 부르는 쪽이 직접 step_enemy)
func _continue_enemy() -> void:
	if session.is_enemy_turn() and enemy_delay > 0.0 and _enemy_timer.is_stopped():
		_enemy_timer.start(enemy_delay)


## 연출이 다 끝남: 미뤄 둔 다시 그리기·적 진행·결과 창
func _on_drained() -> void:
	refresh()
	if _pending_winner != -1:
		_show_result(_pending_winner)
		return
	_continue_enemy()


func _on_enemy_timer() -> void:
	session.step_enemy()


func _on_finished(winner: int) -> void:
	_enemy_timer.stop()
	selected = null
	selected_index = -1
	selected_item = -1
	_dragging_item = false
	_flush()
	# 연출 중이면 결과 창은 연출이 끝난 뒤
	if _queue.is_busy():
		_pending_winner = winner
		return
	_show_result(winner)


func _show_result(winner: int) -> void:
	_pending_winner = -1
	_won = winner == BattleTypes.Side.ALLY
	_result_label.text = tr("UI_BATTLE_VICTORY") if _won else tr("UI_BATTLE_DEFEAT")
	_hints.hide()
	if _first_expedition:
		_bag_panel.hide()
		StageRun.sound.play("bell" if _won else "omen",-9.)
		StageRun.sound.cue("frontier")
	# 의뢰 전투: 이기면 지도로 계속, 지면 의뢰 실패 → 시작 화면 (CLAUDE.md 의뢰 스테이지 규칙)
	if _stage_mode:
		_restart_button.text = tr("UI_BATTLE_CONTINUE") if _won else tr("UI_ROOM_RESTART")
	# 보상: 의뢰 전투에서 이겼을 때만. 결과 창의 보상 줄을 눌러야 챙겨지고, "계속"을 누르면 안 챙긴 건 사라진다
	reward = _roll_reward() if _stage_mode and _won else null
	if reward and StageRun.expedition:
		_restart_button.text = tr("UI_HB_TAKE")
	_drop_box.visible = false
	_card_pick.visible = false
	_result_box.visible = true
	_draw_rewards()
	_result.visible = true
	_focus_result()


## 이번 승리의 보상을 정한다 (전투 보상 설계 2026-11-19).
## - 공허 조각: 전투 데이터의 shard_reward (일반·보스 모두)
## - 아이템: 일반 전투만, item_drop_chance 확률로 후보 중 하나
## - 카드: 일반 전투만, 살아 있는 파티원의 카드 중 card_reward_count 장 (상점과 같은 규칙)
## 보스는 이기면 의뢰가 끝나므로 아이템·카드 없음.
## 난수는 전투 난수(Battle.rng)가 아니라 화면용 난수 — 같은 시드의 전투 결과가 보상 때문에 달라지지 않게.
func _roll_reward() -> BattleReward:
	var shards := battle_data.shard_reward if battle_data else 0
	var drop: ConsumableData = null
	var cards: Array[CardData] = []
	var owners: Array[BattleUnit] = []
	if not StageRun.is_boss_battle() and not StageRun.expedition:
		drop = StageRun.roll_item_drop(item_drop_chance, StageRun.item_pool(drop_pool_dir), _fx_rng)
		var picked := CardPool.pick_party_cards(StageRun.living_party(), CardPool.load_all(card_pool_dir),
				card_reward_count, _fx_rng)
		cards.assign(picked.cards)
		owners.assign(picked.owners)
	if StageRun.expedition and not StageRun.is_boss_battle():
		# 전리품은 연출 난수와 분리한다. 같은 원정과 장소면 같은 물건이 나온다.
		var loot := RandomNumberGenerator.new()
		loot.seed = StageRun.expedition.seed_value * 31 + StageRun.progress.at
		var guaranteed := StageRun.expedition.fights == 0 or StageRun.progress.current().kind == StageNode.Kind.ELITE
		drop = StageRun.roll_item_drop(1.0 if guaranteed else item_drop_chance, StageRun.item_pool(), loot)
		for u in StageRun.living_party():
			var index := FirstFloor.KEYS.find(u.data.get_meta("skin",""))
			if index >= 0:
				cards.append(FirstFloor.special(index))
				owners.append(u)
	return BattleReward.new(shards, drop, cards, owners)


## 결과 창의 보상 목록을 남은 보상만큼 다시 그린다 (줄 = RewardTemplate 복제).
## 줄 순서: 공허 조각 → 아이템 → 카드 추가. 남은 보상이 없으면 목록을 숨긴다.
func _draw_rewards() -> void:
	for c in _reward_list.get_children():
		if c != _reward_template:
			_reward_list.remove_child(c)
			c.queue_free()
	_reward_list.visible = reward != null and not reward.is_empty()
	if not _reward_list.visible:
		return
	if reward.shards > 0:
		_add_reward_row(tr("UI_HB_HBAG" if _first_expedition else "UI_SHOP_SHARDS") % reward.shards, click_shards)
	if reward.item:
		_add_reward_row(tr("UI_BATTLE_REWARD_ITEM") % reward.item.loc_name(), click_item)
	if not reward.cards.is_empty():
		_add_reward_row(tr("UI_BATTLE_REWARD_CARD"), open_card_pick)


## 결과 창의 키보드 포커스: 남은 보상 줄이 있으면 첫 줄, 없으면 "계속" 버튼.
## 스페이스/엔터 한 번에 "계속"이 눌려 안 챙긴 보상이 사라지지 않게 한다 (코드 리뷰 2026-11-19).
func _focus_result() -> void:
	for row in _reward_list.get_children():
		if row != _reward_template and row.visible and _reward_list.visible:
			(row as Button).grab_focus()
			return
	_restart_button.grab_focus()


## 보상 줄 하나를 만든다: 템플릿을 복제해 글자를 넣고, 누르면 action 을 부른다.
func _add_reward_row(text: String, action: Callable) -> void:
	var row := _reward_template.duplicate() as Button
	row.text = text
	row.visible = true
	row.pressed.connect(action)
	_reward_list.add_child(row)


## 가방이 가득 찼을 때 바꿀 칸 고르기 구역을 연다 (가방 5칸을 보여 준다).
func _show_swap() -> void:
	_drop_label.text = tr("UI_BATTLE_DROP_FULL") % reward.item.loc_name()
	var items := session.inventory.items
	for i in _drop_slots.get_child_count():
		(_drop_slots.get_child(i) as ItemSlot).set_item(items[i] if i < items.size() else null)
	_drop_box.visible = true


## 결과 창 버튼: 의뢰 전투면 지도로(승리)/시작 화면으로(패배), 아니면 "다시 하기"
func _on_result_button() -> void:
	if not _stage_mode:
		restart()
	elif _won:
		if StageRun.expedition and reward:
			reward.claim_shards(StageRun.wallet)
		StageRun.complete_node()
	else:
		StageRun.fail_run()


# --- 그리기 ---

## 세션의 지금 상태로 화면 전체를 다시 그린다.
## 연출 중에는 그리지 않는다 (아직 안 보여 준 결과가 미리 보이지 않게). 연출이 끝나면 다시 부른다.
func refresh() -> void:
	if session == null or _queue.is_busy():
		return
	_redraw()


func _redraw() -> void:
	_forecast_key = []
	_update_instinct_pick()
	var bt := session.battle
	var hero := session.active
	# 이동 모드는 이동할 수 없게 되면(적 차례·전투 끝·이동력 0) 저절로 꺼진다
	if _move_mode and not _can_move():
		_move_mode = false
	# 1. 위: 라운드, 모두에게 걸린 것, 행동 순서
	_round_label.text = tr("UI_BATTLE_ROUND") % _round
	_draw_field()
	_order.show_queue(session.turn_queue(), _frames_of)
	# 2. 고른 아이템·보고 있던 예고가 아직 있는지 (가방이 바뀌었거나 적이 이미 썼으면 푼다)
	if selected_item >= session.inventory.items.size():
		selected_item = -1
	var targets: Array[BattleUnit] = []
	if selected:
		targets = session.targets_for(selected)
	elif selected_item >= 0:
		targets = session.item_targets(session.inventory.items[selected_item])
		if targets.is_empty():
			selected_item = -1
	_check_intent()
	# 3. 유닛 박스: 서 있는 칸으로 옮기고 다시 그림 / 유닛 줄
	var now := hero if hero else session.pending_enemy()
	for u in _tokens:
		var t: UnitToken = _tokens[u]
		_place_token(t, u.side, u.cell)
		t.set_highlight(targets.has(u))
		t.visible = u.alive
	for u in _rows:
		_rows[u].refresh()
		_rows[u].is_active = u == now
	for c: GridCell in _cells.values():
		c.active = now != null and c.side == now.side and c.cell == now.cell
	# 4. 칸 표시·화살·적의 칸 공격
	_draw_marks(null)
	var strikes := _draw_tiles()
	_hints.visible = _first_expedition and not is_bag_open() and not _result.visible
	if _first_expedition:
		_hints.tell(session, strikes, selected != null, _move_mode, _intent != null and _intent.is_tile_strike())
	# 5. 아래: 지금 차례인 사람, 손패, 카드 더미 (적 차례에는 첫 아군의 것), 버튼
	_draw_active()
	_draw_hand()
	var who := hero if hero else _first_living_ally()
	if who:
		_update_deck_pile(who)
		_update_discard_pile(who)
		_exile_pile.count = who.exiled.size()
		_exile_pile.visible = _exile_pile.count > 0
	_draw_bag()
	_update_arrow()


## 위쪽의 결정·잠식 기호를 지금 걸린 것에 맞춘다. 잠식이 깊을수록 가장자리의 먹이 안쪽으로 번진다
func _draw_field() -> void:
	var now := session.battle.field_statuses.map(func(f: FieldStatus): return [f.status, f.stacks])
	if now == _field_shown:
		return
	_field_shown = now
	for old in %FieldIcons.get_children():
		%FieldIcons.remove_child(old)
		old.queue_free()
	var erosion := 0
	for f in session.battle.field_statuses:
		var icon: FieldIcon = FIELD_ICON.instantiate()
		%FieldIcons.add_child(icon)
		icon.set_status(f.status, f.stacks)
		_tips.watch_field(icon)
		if f.status.id == "erosion":
			erosion = f.stacks
	_ink.erosion = erosion


## 왼쪽 아래(얼굴·SP·이동·궁극기)와 차례 종료 버튼. 카드를 쓰는 순간에도 바로 부른다 — 연출이 끝나기 전에 SP 가 꺼지고 버튼이 잠기게
func _draw_active() -> void:
	var u := session.active
	var enemy := session.pending_enemy()
	if u:
		_active_panel.show_ally(u, _frames_of(u))
		_active_panel.set_move(_can_move(), _move_mode)
		if show_ultimate:
			_active_panel.always_ultimate(u.data.ultimate_performance != null)
		else:
			_active_panel.set_ultimate(u.data.ultimate, _input_ok() and session.can_use_ultimate())
		# 고른 카드에 들 SP 만큼 불꽃이 깜빡인다
		%SpFlames.set_spend(session.battle.effective_card(u, selected).sp if selected else 0)
	elif enemy:
		_active_panel.show_enemy(enemy, _frames_of(enemy))
	else:
		_active_panel.hide()
	# 쓸 수 있는 카드가 없으면 차례 종료가 지금 할 일이다 (등불색)
	var ok := _input_ok()
	_end_turn.disabled = not ok
	_end_turn.text = tr("UI_BATTLE_TURN_ENEMY") if session.is_enemy_turn() else tr("UI_BATTLE_END_TURN")
	_end_turn.theme_type_variation = &"LampButton" if ok and not u.hand.any(_can_aim) else &""


## 가방 버튼의 개수와 가방 패널의 칸들을 다시 그린다. 쓸 수 없는 때(적 차례·연출 중·전투 끝)는 아이템이 어둡다.
func _draw_bag() -> void:
	var items := session.inventory.items
	_bag_button.text = tr("UI_BAG_BUTTON").format({"count": items.size(), "max": Inventory.CAPACITY})
	_bag_button.set_pressed_no_signal(_bag_panel.visible)
	_bag_panel.show_items(items, _input_ok(), selected_item)


## 유닛 박스를 그 칸으로 옮긴다 (이미 그 칸이면 그대로).
func _place_token(t: UnitToken, side: int, at: Vector2i) -> void:
	var cell: GridCell = _cells.get(Vector3i(side, at.x, at.y))
	if cell == null or t.get_parent() == cell:
		return
	var moved := t.get_parent() != null
	var before := t.sprite().global_position if moved else Vector2.ZERO
	if moved:
		t.get_parent().remove_child(t)
	cell.add_child(t)
	# 칸 중심에 놓는다. 격자판 칸은 사각형이라 경계 상자 중심과 다르다
	t.position = cell.center() - t.custom_minimum_size * 0.5
	# 자리를 옮겼으면 떠난 칸과 닿은 칸의 바닥 낙엽이 튄다 (처음 놓일 때는 안 튐)
	if moved:
		var after := t.sprite().global_position
		_kick_leaves(before, before.direction_to(after), 0.7)
		_kick_leaves(after, before.direction_to(after), 1.0)


## 발밑(전역 좌표)의 바닥 낙엽을 dir 쪽으로 튀긴다. 낙엽 부품(GroundLeaves)이 없는 배경에서는 아무 일도 없다
func _kick_leaves(at: Vector2, dir: Vector2, power: float) -> void:
	get_tree().call_group(GroundLeaves.GROUP, &"kick", at, dir, power)


# --- 적 행동 예고 호버 (2026-12-08, 설계 docs/superpowers/specs/2026-12-08-enemy-intent-design.md) ---

## 적 u 의 할 일 딱지에 마우스가 올라왔을 때: 그 적의 머리 위에 카드(그 적의 지금 스탯으로 계산한 수치)를
## 띄우고, 그 행동이 지금 맞힐 유닛(대상 + 광역)을 강조한다. 마우스를 올리지 않으면 타겟팅은 보이지 않는다 (사용자 결정).
func show_intent(u: BattleUnit, intent: EnemyIntent) -> void:
	if u == null or intent == null or intent.card == null:
		return
	_intent_unit = u
	_intent = intent
	_intent_card.show_card(intent.card, u.data, _frames_of(u), session.intent_numbers(u, intent))
	_intent_card.visible = true
	_place_intent_card()
	_look_at(u)
	refresh()


## 예고 아이콘에서 마우스가 떠났을 때: 카드 정보와 대상 강조를 지운다.
func hide_intent() -> void:
	_intent_unit = null
	_intent = null
	_intent_card.visible = false
	_look_at(null)
	refresh()


## 마우스를 올린 예고가 칸 공격이면 그 공격이 치는 아군 칸만 붉게 칠하고, 예상 피해(방어도 빼기 전)와 횟수를 적는다.
## 마우스를 올리지 않으면 붉은 칸은 없다 (2026-12-24 사용자 결정). 모든 전투에서 쓴다.
## 돌려주는 값은 마우스와 상관없이 모든 적의 합계 (첫 원정 안내 글용): {"count": {칸: 횟수}, "damage": {칸: 피해}}
func _draw_tiles() -> Dictionary:
	var danger := {}
	var amounts := {}
	# 마우스를 올린 공격 하나의 칸별 횟수 (화면에 칠할 것)
	var shown := {}
	for enemy in session.battle.living(BattleTypes.Side.ENEMY):
		for plan in enemy.intents:
			for at in plan.locked_tiles:
				var ally := session.battle.unit_at(BattleTypes.Side.ALLY,at)
				var value := maxi(0,session.card_preview_for(enemy,plan.card,ally))
				danger[at] = danger.get(at,0) + 1
				amounts[at] = amounts.get(at,0) + value
				if plan == _intent:
					shown[at] = shown.get(at,0) + 1
	for key in _cells:
		if key.x == BattleTypes.Side.ALLY:
			var pos := Vector2i(key.y,key.z)
			_cells[key].set_danger(shown.get(pos,0))
	return {"count": danger, "damage": amounts}


func _reward_escape(u: BattleUnit) -> void:
	StageRun.expedition.escapes += 1
	var text := tr(ExpeditionHints.escape_key())
	_add_log(u.data.loc_name()+"  ·  "+text)
	_pop(u, text, dodge_color, .75)
	StageRun.sound.play("glass",-11.,1.12)


## 칸 공격이 빗나갔을 때 그 칸 위에 "회피" 를 띄운다. 회피 횟수는 첫 원정만 센다 (정산 화면용).
func _dodge_notice(enemy: BattleUnit, at: Vector2i) -> void:
	if _first_expedition:
		StageRun.expedition.dodges += 1
	_add_log(enemy.data.loc_name() + "  ·  " + tr("UI_HB_DODGE"))
	var tile: GridCell = _cells[Vector3i(BattleTypes.Side.ALLY, at.x, at.y)]
	_pop_at(tile.get_global_transform() * tile.center() - Vector2(0, 50), tr("UI_HB_DODGE"), dodge_color)
	StageRun.sound.play("slash",-15.,1.32)


## 보고 있던 예고가 이미 쓰였거나 주인이 쓰러졌으면 그만 본다. 아니면 카드의 결과값을 다시 센다 (대상이 실시간이라)
func _check_intent() -> void:
	if _intent == null:
		return
	if not _intent_unit.alive or not _intent_unit.intents.has(_intent):
		_intent_unit = null
		_intent = null
		_intent_card.visible = false
		return
	_intent_card.show_numbers(session.intent_numbers(_intent_unit, _intent))


## 적의 카드를 그 적의 머리 위에 둔다: 그 적과 가까이 선 다른 적의 할 일 딱지도 가리지 않는 높이.
## 뒷줄이 화면 위쪽인 배경이라 자리가 모자라면 그림을 빼서 낮게 하고, 설명이 길어 그래도 안 되면 옆에 둔다
func _place_intent_card() -> void:
	var mine := _intent_area(_intent_unit)
	var left := 402.0  # 아군 줄 오른쪽
	var right := _enemy_panel.get_global_rect().position.x - 6.0
	if _bag_panel.visible:
		right = minf(right, _bag_panel.get_global_rect().position.x - 6.0)
	# 1. 머리 위. 그림이 있는 채로, 없는 채로
	for picture in [true, false]:
		_intent_card.with_picture = picture
		var x := clampf(mine.get_center().x - _intent_card.size.x / 2.0, left, right - _intent_card.size.x)
		var bottom := mine.position.y
		for u in session.battle.living(BattleTypes.Side.ENEMY):
			var area := _intent_area(u)
			if area.end.x > x and area.position.x < x + _intent_card.size.x:
				bottom = minf(bottom, area.position.y)
		var y := bottom - intent_card_gap.y - _intent_card.size.y
		if y >= _free_top(x, _intent_card.size.x):
			_intent_card.global_position = Vector2(x, y).round()
			return
	# 2. 옆. 오른쪽 먼저, 자리가 없거나 맞을 유닛을 가리면 왼쪽
	var card_size := _intent_card.size
	var hit := session.battle.intent_targets(_intent_unit, _intent).map(func(t): return _tokens[t].body_rect())
	var at := func(x: float) -> Vector2:
		var top := _free_top(x, card_size.x)
		return Vector2(x, clampf(mine.position.y, top, maxf(top, _hand.global_position.y - card_size.y)))
	var spots := [at.call(mine.end.x + intent_card_gap.x), at.call(mine.position.x - intent_card_gap.x - card_size.x)]
	var fit := spots.filter(func(p: Vector2): return p.x >= left and p.x + card_size.x <= right)
	var clear := fit.filter(func(p: Vector2): return not hit.any(func(r: Rect2): return r.intersects(Rect2(p, card_size))))
	_intent_card.global_position = (clear + fit + [spots[1]])[0].round()


## 화면 위쪽에서 카드를 둘 수 있는 가장 높은 자리 (y): 위쪽 정보 줄 아래, 첫 원정 안내 글이 그 자리에 있으면 글 아래
func _free_top(x: float, width: float) -> float:
	var top := 87.0
	if _hints.visible:
		for l: Control in _hints.get_children():
			var r := l.get_global_rect()
			if l.visible and r.end.x > x and r.position.x < x + width:
				top = maxf(top, r.end.y + 6.0)
	return top


## 적 u 의 그림과 할 일 딱지를 합친 자리 (화면 좌표). 할 일 딱지가 없으면 그림만
func _intent_area(u: BattleUnit) -> Rect2:
	var t: UnitToken = _tokens[u]
	var area := t.body_rect()
	var row: Control = t.get_node("%IntentRow")
	return area.merge(row.get_global_rect()) if row.get_child_count() > 0 else area


## 칸 표시와 조준 강조 (설계 docs/superpowers/specs/2026-12-29-aim-focus-design.md).
## 카드·아이템을 조준하면 본인과 맞는 유닛 전부에 아웃라인, 맞는 유닛의 칸에 범위 색(주황)을 넣고 나머지는 어둡게 한다.
## 고를 수 있을 뿐인 유닛은 표시하지 않는다 (사용자 결정). 덮치기는 갈 수 있는 칸(하늘)도, 이동 모드면 이동 가능 칸만 보인다.
## 적의 예고에 마우스를 올린 동안에는 그 적과 맞을 아군이 같은 방식으로 도드라진다.
## 그대로 했을 때 생길 일(HP·출혈 등)은 유닛 줄의 막대와 발밑의 글로 보여 준다.
## hover: 화살이 닿은 유닛 (없으면 null), dash_to: 덮치기 카드를 올려 둔 칸.
func _draw_marks(hover: BattleUnit, dash_to := BattleTypes.NO_CELL) -> void:
	for k in _cells:
		_cells[k].set_mark(GridCell.Mark.NONE)
	var actor := session.active
	_aiming = actor != null and (selected != null or selected_item >= 0)
	_focusing = _aiming or _intent != null
	var hits: Array[BattleUnit] = []
	if _aiming:
		hits = _aim_hits(hover, dash_to)
	elif _intent:
		hits = session.battle.intent_targets(_intent_unit, _intent)
	# 1. 칸
	var lifted: Array[GridCell] = []
	if _aiming:
		# 지금 차례인 유닛의 칸도 어두워지지 않게
		_mark(actor.side, actor.cell, GridCell.Mark.NONE, lifted)
		if selected and _is_dash(selected):
			for cell in session.dash_cells(selected):
				_mark(actor.side, cell, GridCell.Mark.PICK if cell == dash_to else GridCell.Mark.MOVE, lifted)
	elif actor and _move_mode:
		# 이동 버튼을 눌렀을 때만 이동 칸을 표시한다
		for cell in session.reachable_cells():
			_mark(actor.side, cell, GridCell.Mark.PICK if Vector3i(actor.side, cell.x, cell.y) == _move_hover else GridCell.Mark.MOVE)
	for u in hits:
		# 자신에게 쓰는 카드는 본인 아웃라인만으로 충분해서 본인 칸을 칠하지 않는다
		if not (u == actor and selected and _attack_type(selected) == "self"):
			_mark(u.side, u.cell, GridCell.Mark.AREA if _aiming else GridCell.Mark.TARGET, lifted)
	_aim_veil.show_cells(lifted)
	# 2. 덮치기: 고른 칸에 서게 될 모습
	if _aiming and dash_to != BattleTypes.NO_CELL and dash_to != actor.cell:
		_ghost.stand(_tokens[actor].sprite(), _cell_feet(Vector3i(actor.side, dash_to.x, dash_to.y)))
	else:
		_ghost.hide()
	# 3. 어두워지지 않는 유닛과 아웃라인
	_aim_lit = hits.duplicate()
	var by := actor if _aiming else _intent_unit
	if _focusing and not _aim_lit.has(by):
		_aim_lit.append(by)
	_draw_outlines(hits)
	# 4. 이대로 하면 생길 일
	_draw_forecast(hover, dash_to, not hits.is_empty())


## 유닛들의 아웃라인: 쓰는 본인(크림색), 맞는 유닛(적 빨강 · 아군 하늘색), 아무것도 안 고를 때는 마우스로 보고 있는 유닛.
## 본인이 자기 카드에 맞아도 본인 색을 유지한다. 맞는 유닛과 보고 있는 유닛의 줄은 얼굴 테두리가 희다
func _draw_outlines(hits: Array[BattleUnit]) -> void:
	for u in _tokens:
		var enemy: bool = u.side == BattleTypes.Side.ENEMY
		var c := Color.TRANSPARENT
		if _aiming and u == session.active:
			c = aim_actor_color
		elif hits.has(u):
			c = aim_enemy_color if enemy else aim_ally_color
		elif u == _looked and not _aiming or _intent and u == _intent_unit:
			c = aim_enemy_color if enemy else UiInk.WHITE
		_tokens[u].set_outline(c)
		_tokens[u].light_intent(_intent if u == _intent_unit else null)
	for u in _rows:
		_rows[u].looked = u == _looked or hits.has(u)


## 고른 카드·아이템 또는 보고 있는 적의 예고대로 하면 생길 일을 보여 준다. on 이 false 면 지운다
func _draw_forecast(hover: BattleUnit, dash_to: Vector2i, on: bool) -> void:
	# 같은 것을 가리키고 있으면 다시 세지 않는다
	var key := [selected_index, selected_item, _intent, hover, dash_to, on]
	if key == _forecast_key:
		return
	_forecast_key = key
	var f: BattleForecast = null
	if on and selected:
		f = session.card_forecast(selected, hover, dash_to)
	elif on and selected_item >= 0:
		f = session.item_forecast(session.inventory.items[selected_item], hover)
	elif on:
		f = session.intent_forecast(_intent_unit, _intent)
	for u in _rows:
		var c: BattleForecast.Change = f.changes.get(u) if f else null
		if c:
			_rows[u].preview(c.hp, c.stamina, c.block_gain)
		else:
			_rows[u].clear_preview()
	if f:
		_notes.show_forecast(f, _feet_of)
	else:
		_notes.clear()


## 유닛 u 의 발밑에 적힌 예상 (없으면 null)
func note_of(u: BattleUnit) -> AimNote:
	return _notes.note_of(u)


## 지금 조준한 대로 쓰면 맞는 유닛들 (규칙과 같은 함수로 구한다). 화살표가 아직 아무에게도 안 닿았으면 빈 목록
func _aim_hits(hover: BattleUnit, dash_to: Vector2i) -> Array[BattleUnit]:
	var none: Array[BattleUnit] = []
	if selected_item >= 0:
		if selected_item >= session.inventory.items.size():
			return none
		var item := session.inventory.items[selected_item]
		return session.battle.item_affected(item, hover) if hover and session.item_targets(item).has(hover) else none
	var eff := session.battle.effective_card(session.active, selected)
	var origin := hover
	if eff.dash_range > 0:
		# 덮치기: 올려 둔 칸에 서면 맞을 적
		origin = session.dash_target(selected, dash_to) if session.dash_cells(selected).has(dash_to) else null
	elif eff.attack_type == "self":
		origin = session.active
	elif hover == null or not session.targets_for(selected).has(hover):
		origin = null
	return session.battle.area_targets(origin, eff.area) if origin else none


## 어둡기를 delta 초만큼 옮긴다: 조준 중이거나 적의 예고를 보는 중이면 배경과 _aim_lit 밖의 유닛은 aim_dim 까지, 아니면 0 으로.
func _step_aim(delta: float) -> void:
	var step := aim_dim * delta / aim_fade_time if aim_fade_time > 0.0 else 1.0
	_aim_veil.dim = move_toward(_aim_veil.dim, aim_dim if _focusing else 0.0, step)
	for u in _tokens:
		var t: UnitToken = _tokens[u]
		t.dim = move_toward(t.dim, aim_dim if _focusing and not _aim_lit.has(u) else 0.0, step)


## 칸 하나에 표시를 넣는다. lifted 를 주면 그 칸을 목록에 담고, 칸 대신 조준 판이 그리게 한다 (어두워지지 않게).
func _mark(side: int, cell: Vector2i, kind: int, lifted = null) -> void:
	var c: GridCell = _cells.get(Vector3i(side, cell.x, cell.y))
	if c:
		c.set_mark(kind, lifted != null)
		if lifted != null and not lifted.has(c):
			lifted.append(c)


## 손패: 지금 아군의 카드를 CardView 로 깐다. 손패에서는 대체 카드로 보인다 (CLAUDE.md 카드 대체).
## 카드는 접힌 모습(이름과 계산된 큰 숫자)이고, 쓸 수 없는 카드는 어둡다. 자리와 펼침은 매 프레임 _update_hand_lift 가 정한다.
## 드로우 연출 (설계 2026-12-09-card-draw-animation-design.md): 카드 노드를 지우지 않고 새 손패와 순서대로 짝짓는다.
##   짝지은 노드 = 그대로 두고 내용만 다시, 짝 없는 새 카드 = 뽑힌 카드 → 덱 뭉치에서 날아옴, 짝 없는 옛 노드 = 바로 지움.
##   손패 주인이 바뀌거나 새 차례가 열리면 옛 노드는 모두 지우고 새 손패는 모두 날아온다.
##   %Hand 의 자식 순서 = 손패 순서 (날아오는 카드 포함).
func _draw_hand() -> void:
	var hero := session.active
	# 1. 주인이 바뀌었거나 새 차례면 옛 노드를 모두 지운다
	if hero != _hand_owner or _hand_reset or hero == null:
		_clear_hand(_hand_owner)
		_hand_owner = hero
		_hand_reset = false
	if hero == null:
		return
	# 2. 옛 노드와 새 손패를 짝짓는다 (노드마다 원래 카드를 meta "hand_card" 로 기억)
	var old_nodes := _hand.get_children()
	var old_cards := old_nodes.map(func(n): return n.get_meta("hand_card"))
	var pairs := HandLayout.pair_up(old_cards, hero.hand)
	var kept := {}
	var views: Array[CardView] = []
	var launches := 0
	var wait := _launch_wait()
	for i in hero.hand.size():
		var v: CardView
		if pairs[i] >= 0:
			v = old_nodes[pairs[i]]
			kept[v] = true
		else:
			v = CARD_VIEW.instantiate()
			v.compact = true
			v.tips_on_hover = false  # 쪽지는 카드가 다 펼쳐진 자리에서 _open_card 가 띄운다
			v.set_meta("hand_card", hero.hand[i])
			_hand.add_child(v)
			v.pivot_offset = v.compact_size / 2.0
			v.gui_input.connect(_on_card_input.bind(v))
			_lifts[v] = 0.0
			if draw_fly_time > 0.0:
				# 뽑힌 카드: 앞서 기다리는 카드 뒤로 draw_interval 간격을 두고 출발한다
				_flights[v] = -(wait + launches * draw_interval)
				launches += 1
				v.visible = false
				v.set_face_down(true)
		views.append(v)
	# 3. 짝 없는 옛 노드(쓴 카드)는 손패에서 빼서 묘지로 날리거나(제외면 흐려지며) 지운다
	for n in old_nodes:
		if not kept.has(n):
			_release_card(n, hero, 0.0)
	# 4. 자식 순서 = 손패 순서, 내용 다시 채우기
	for i in views.size():
		var v := views[i]
		_hand.move_child(v, i)
		var card := hero.hand[i]
		v.set_card(session.battle.effective_card(hero, card), hero.data, _frames_of(hero))
		v.show_numbers(session.card_numbers(card))
		v.set_dimmed(not _can_aim(card))
	if _opened:
		_explain_opened()
	# 5. 연출 없는 새 카드는 바로 제자리에 (연출 중인 카드는 _update_hand_lift 가 옮긴다)
	var xs := _hand_xs()
	for i in views.size():
		if not _flights.has(views[i]) and views[i].position == Vector2.ZERO:
			views[i].position = Vector2(xs[i], _hand_low_y(views[i]))


## 손패 노드를 모두 뺀다 (주인이 바뀜·새 차례·전투 다시 시작). old_owner 의 묘지로 간 카드는 차례대로 날아간다
func _clear_hand(old_owner: BattleUnit) -> void:
	var i := 0
	for n in _hand.get_children():
		if _release_card(n, old_owner, i * discard_interval):
			i += 1


## 손패에서 빠진 카드 노드 n 을 보낸다 (묘지 연출 2026-12-10, 사용자 결정 A — 놓는 즉시):
## 주인의 묘지(버린 더미)에 있으면 delay 초 뒤 묘지 뭉치로 날아가고, 제외 더미에 있으면 그 자리에서 흐려지며 사라지고,
## 어디에도 없으면(다시 시작 등) 바로 지운다. 묘지로 날렸으면 true.
func _release_card(n: Node, owner: BattleUnit, delay: float) -> bool:
	var v := n as CardView
	var card = n.get_meta("hand_card", null)
	# 펼친 채로 쓴 카드는 접어서 보낸다 (보이는 자리의 가운데는 그대로)
	if v == _opened:
		_open_card(null)
	if v:
		v.selected = false
	var to_discard: bool = owner != null and v != null and owner.discard.has(card)
	var to_exile: bool = owner != null and v != null and owner.exiled.has(card)
	if discard_fly_time <= 0.0 or not (to_discard or to_exile):
		_forget_card(n)
		return false
	# 손패에서 떼어 손패 줄의 부모(UI 층)로 옮긴다 — 화면 위 자리는 그대로
	_lifts.erase(v)
	_flights.erase(v)
	v.reparent(_hand.get_parent(), true)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_face_down(false)
	v.visible = true
	var tw := v.create_tween()
	if to_exile:
		tw.tween_property(v, "modulate:a", 0.0, discard_fly_time)
		tw.tween_callback(v.queue_free)
		return false
	_to_pile[v] = owner
	var to := _discard_pile.mouth() - v.size / 2.0
	tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.tween_property(v, "global_position", to, discard_fly_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(v, "scale", Vector2.ONE * discard_end_scale, discard_fly_time)
	tw.tween_property(v, "rotation_degrees", discard_end_rotation, discard_fly_time)
	tw.set_parallel(false)
	tw.tween_callback(_land_in_pile.bind(v))
	return true


## 묘지 뭉치에 닿음: 노드를 지우고 묘지 장수를 다시 센다
func _land_in_pile(v: CardView) -> void:
	_to_pile.erase(v)
	v.queue_free()
	if session:
		_update_discard_pile(_hand_owner if _hand_owner else _first_living_ally())


## 지금 묘지 뭉치로 날아가는 중인 카드 수
func cards_flying_to_pile() -> int:
	return _to_pile.size()


## 묘지 장수: who 의 버린 더미에서 아직 날아가는 중인 그 유닛 카드를 뺀 수
func _update_discard_pile(who: BattleUnit) -> void:
	var n := 0
	if who:
		n = who.discard.size()
		for owner in _to_pile.values():
			if owner == who:
				n -= 1
	_discard_pile.count = maxi(0, n)


## 아래 숫자들이 기준으로 삼는 유닛: 살아 있는 첫 아군 (없으면 null)
func _first_living_ally() -> BattleUnit:
	var allies := session.battle.living(BattleTypes.Side.ALLY)
	return allies[0] if not allies.is_empty() else null


## 손패 노드 하나를 지우고 기록(떠오름·비행)에서도 뺀다
func _forget_card(n: Node) -> void:
	_lifts.erase(n)
	_flights.erase(n)
	_hand.remove_child(n)
	n.queue_free()


## 새로 뽑힌 첫 카드가 출발 전에 기다릴 시간: 아직 출발 못 한 카드가 있으면 그 뒤로 draw_interval 만큼
func _launch_wait() -> float:
	var wait := 0.0
	for e in _flights.values():
		if e < 0.0:
			wait = maxf(wait, -e + draw_interval)
	return wait


## 손패 카드마다 목표 왼쪽 x (자식 순서대로, HandLayout.xs)
func _hand_xs() -> Array[float]:
	var n := _hand.get_child_count()
	var w: float = (_hand.get_child(0) as CardView).compact_size.x if n > 0 else 0.0
	return HandLayout.xs(n, w, _hand.size.x, HAND_GAP, UiInk.DOT)


## 접힌 카드의 높이 (y): 손패 줄 아래에 붙은 위치에서 hand_sink 만큼 더 내려감
func _hand_low_y(v: CardView) -> float:
	return _hand.size.y - v.compact_size.y + hand_sink


## 손패 index 번 카드가 드로우 연출 중인지 (덱 뭉치에서 출발 전·날아오는 중·뒤집히는 중). 그동안은 마우스로 못 고른다
func is_card_flying(index: int) -> bool:
	return index >= 0 and index < _hand.get_child_count() and _flights.has(_hand.get_child(index))


## 덱 뭉치에 보이는 장수: 지금 손패 주인의 실제 덱 + 아직 덱 뭉치에서 출발하지 않은 카드 수.
## 손패 주인이 없으면(적 차례) fallback(아래 숫자들이 보여 주는 첫 아군)의 덱 — 적 차례에 빈 뭉치로 깜빡이지 않게
func deck_count_shown(fallback: BattleUnit = null) -> int:
	var who := _hand_owner if _hand_owner else (fallback if fallback else session.active)
	if who == null:
		return 0
	var waiting := 0
	if who == _hand_owner:
		for e in _flights.values():
			if e < 0.0:
				waiting += 1
	return who.deck.size() + waiting


## 덱 장수. who = 손패 주인이 없을 때 보여 줄 유닛
func _update_deck_pile(who: BattleUnit) -> void:
	_deck_pile.count = deck_count_shown(who)


## 뽑힌 카드가 나오는 자리 (손패 줄 좌표)
func _deck_pile_center() -> Vector2:
	return _hand.get_global_transform().affine_inverse() * _deck_pile.mouth()


func _on_card_input(event: InputEvent, view: CardView) -> void:
	# 날아오는 카드는 못 고른다
	if _flights.has(view):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_pos = get_global_mouse_position()
			_dragging = select_card(_clicked_index(view, _press_pos)) and selected != null
		elif _dragging:
			_release_drag(get_global_mouse_position())


## 손을 뗐을 때 (mouse = 뗀 화면 위치): 대상 유닛 위면 사용.
## 대상을 고를 필요 없는 자신·근접 카드는 drag_play_height 넘게 끌어 올렸으면 어디서 떼든 사용 (근접은 자동 대상, 2026-11-17).
## 그 밖에는 (끌지 않고 그 자리에서 뗀 클릭도) 고르기를 취소해 카드가 손패로 돌아간다. (2026-11-15 사용자 결정)
func _release_drag(mouse: Vector2) -> void:
	_dragging = false
	if selected == null:
		return
	# 덮치기 카드: 뗀 자리의 칸으로 (칸 밖이면 취소)
	if _is_dash(selected):
		var at := _cell_under(mouse)
		if at.x < 0:
			cancel()
		else:
			click_cell(at.x, Vector2i(at.y, at.z))
		return
	var hover := _unit_under(mouse)
	if hover and click_unit(hover):
		return
	if _attack_type(selected) in ["self", "melee"] and _press_pos.y - mouse.y > drag_play_height:
		_play(null)
		return
	cancel()


# --- 아이템 끌기 (카드와 같은 규칙) ---

## 가방 칸을 눌렀을 때: 그 아이템을 고르고 끌기 시작한다.
func _on_item_pressed(index: int) -> void:
	_dragging_item = select_item(index)


## 누른 가방 칸에서 손을 뗐을 때 (마우스가 어디에 있든 누른 칸이 알려 준다).
func _on_item_released(_index: int) -> void:
	if _dragging_item:
		_release_item_drag(get_global_mouse_position())


## 아이템을 끌어 가방의 버리기 칸에서 뗐을 때: 그 아이템을 버린다 (상점 설계 2026-11-17).
## 끌기는 아이템을 쓸 수 있을 때(아군 카드 사용 페이즈)만 시작되므로 버리기도 그때만 된다.
func _on_item_discard(index: int) -> void:
	if not _dragging_item:
		return
	_dragging_item = false
	selected_item = -1
	session.inventory.remove_at(index)
	refresh()


## 아이템을 끌다가 손을 뗐을 때 (mouse = 뗀 화면 위치): 쓸 수 있는 아군 위면 사용.
## 그 밖에는 (끌지 않고 그 자리에서 뗀 클릭도) 고르기를 취소하고 아이템은 가방에 남는다 — 카드의 2026-11-15 규칙과 같다.
func _release_item_drag(mouse: Vector2) -> void:
	_dragging_item = false
	if selected_item < 0:
		return
	var hover := _unit_under(mouse)
	if hover and click_unit(hover):
		return
	selected_item = -1
	refresh()


## 고른 아이템을 u 에게 쓴다. 아군 차례가 아니거나 u 가 대상(살아 있는 아군)이 아니면 false (이때는 아이템을 그대로 고른 채 둔다).
## 쓰고 나면 고르기를 풀고, 가방은 열린 채 둔다.
func _use_item(u: BattleUnit) -> bool:
	if not _input_ok() or u == null or selected_item >= session.inventory.items.size():
		return false
	if not session.item_targets(session.inventory.items[selected_item]).has(u):
		return false
	var index := selected_item
	selected_item = -1
	_dragging_item = false
	if not session.use_item(index, u):
		refresh()
		return false
	return true


## TAB(입력 액션 toggle_bag): 가방 열기/닫기. 결과 창이 떠 있으면 무시한다.
## _unhandled_input 이 아니라 _input 에서 받는다: 버튼에 포커스가 있으면 TAB 을 UI 가 먼저(포커스 이동으로) 써 버린다.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_bag") and not _result.visible and not _instinct_pick.visible:
		toggle_bag()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	# M: 이동 모드 켜고 끄기 (모든 전투)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M and _can_move() and not _bag_panel.visible:
		toggle_move()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		cancel()
	elif event.is_action_pressed("ui_cancel"):
		# 취소할 게 없으면 설정 창 (창이 떠 있는 동안 전투 일시정지, 우클릭은 열지 않음)
		if not cancel():
			%SettingsPanel.open()
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _dragging:
		_release_drag(get_global_mouse_position())
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _dragging_item:
		_release_item_drag(get_global_mouse_position())


func _process(delta: float) -> void:
	_update_camera()
	# 아이템 사용·궁극기·차례 종료로 고르기가 풀리면 연출 중이라 refresh() 가 건너뛰어도 조준 강조를 바로 지운다
	if _aiming and selected == null and selected_item < 0:
		_draw_marks(null)
		_update_arrow()
	_step_aim(delta)
	if _intent_card.visible:
		_place_intent_card()
	if selected or selected_item >= 0:
		_update_arrow()
	elif _move_mode:
		# 이동할 칸 위의 마우스를 따라 그 칸의 색을 바꾼다
		var over := _cell_under(get_global_mouse_position())
		if over != _move_hover:
			_move_hover = over
			_draw_marks(null)
	_update_hand_lift(delta, _hand_index_under(get_global_mouse_position()))


## 연출 카메라 (설계 docs/superpowers/specs/2026-11-19-performance-timeline-design.md 3장):
## 재생 중인 연출에 Camera 가 있으면 시작 자세 대비 지금 자세만큼 월드 묶음을 움직이고,
## perform 이 끝나면(행위자 복귀와 함께) return_time 동안 원래대로 돌린다. Camera 가 없는 연출은 월드를 건드리지 않는다.
func _update_camera() -> void:
	var perf := _queue.current_performance()
	if perf and perf.has_camera() and perf != _cam_perf:
		_cam_perf = perf
		_cam_following = true
		_cam0 = perf.camera_xform()
		_cam_base = _world.get_transform()
		_cam_return = perf.return_time if perf.return_time >= 0.0 else _queue.default_return_time
		if _cam_tween and _cam_tween.is_valid():
			_cam_tween.kill()
		perf.done.connect(_return_camera, CONNECT_ONE_SHOT)
	if not _cam_following:
		return
	if perf == null or perf != _cam_perf:
		_return_camera()
		return
	# 연출 루트 좌표 → 월드 묶음 좌표 (연출은 World 안에 있으므로 World 기준이라야 월드 자신의 변환이 섞이지 않는다)
	var t := _world.get_global_transform().affine_inverse() * perf.get_global_transform()
	_set_world_xform(_cam_base * CameraMath.world_xform(t, _cam0, perf.camera_xform()))


## 카메라 따라가기를 멈추고 return_time 동안 월드를 원래대로 돌린다
func _return_camera() -> void:
	if not _cam_following:
		return
	_cam_following = false
	var from := _world.get_transform()
	_cam_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_cam_tween.tween_method(func(k: float): _set_world_xform(from.interpolate_with(Transform2D.IDENTITY, k)),
		0.0, 1.0, maxf(_cam_return, 0.01))


## 화면 전체를 strength 픽셀 세기로 time 초 동안 흔든다 (Shaker 와 같은 모양: 무작위 방향, 점점 약해져 원래 자리로).
## 루트가 아니라 뷰포트의 canvas_transform 을 흔든다: 전투 화면은 CanvasLayer 로 나뉘어 있고(전투 무드 1단계),
## UI·연출·덮개 층은 follow_viewport 라서 이것을 따라 같이 흔들린다. 층마다 좌표가 어긋나지 않는다.
## 흔드는 도중에 또 흔들면 앞의 흔들기를 멈추고 새로 시작한다.
## dir(길이 1)이 있으면 공격 방향으로 밀렸다 되튀는 모양(directional_offset), 없으면 무작위 (2026-12-07)
func _shake_screen(strength: float, time: float, dir := Vector2.ZERO) -> void:
	if not is_inside_tree() or strength <= 0.0 or time <= 0.0:
		return
	var vp := get_viewport()
	if _screen_shake and _screen_shake.is_valid():
		_screen_shake.kill()
	_screen_shake = create_tween()
	_screen_shake.tween_method(func(t: float):
		var off: Vector2
		if dir != Vector2.ZERO:
			off = directional_offset(dir, strength, t, _fx_rng.randf_range(-1.0, 1.0), shake_cycles, shake_side)
		else:
			var left := strength * (1.0 - t)
			off = Vector2(_fx_rng.randf_range(-left, left), _fx_rng.randf_range(-left, left))
		_shake_off = off
		_apply_screen_offset(vp),
		0.0, 1.0, time)
	_screen_shake.finished.connect(func():
		_shake_off = Vector2.ZERO
		_apply_screen_offset(vp))


## 카메라 밀어 주기: 화면 전체를 dir(길이 1) 쪽으로 dist px 쏠렸다가 time 초 안에 돌린다 (push_offset 모양).
## 흔들기와 같은 뷰포트 이동에 더한다. 밀기 도중 또 밀면 앞의 것을 멈추고 새로 시작한다
func _push_screen(dir: Vector2, dist: float, time: float) -> void:
	if not is_inside_tree() or dir == Vector2.ZERO or dist <= 0.0 or time <= 0.0:
		return
	var vp := get_viewport()
	if _screen_push and _screen_push.is_valid():
		_screen_push.kill()
	_screen_push = create_tween()
	_screen_push.tween_method(func(t: float):
		_push_off = push_offset(dir, dist, t)
		_apply_screen_offset(vp),
		0.0, 1.0, time)
	_screen_push.finished.connect(func():
		_push_off = Vector2.ZERO
		_apply_screen_offset(vp))


## 흔들기 + 밀기 이동을 뷰포트에 넣는다
func _apply_screen_offset(vp: Viewport) -> void:
	vp.canvas_transform = Transform2D(0.0, _shake_off + _push_off)


## 카메라 밀어 주기의 t(0~1 진행) 시점 화면 이동: 앞 20% 동안 dir × dist 까지 빠르게(ease-out),
## 나머지 동안 부드럽게(ease-in-out) 0 으로
static func push_offset(dir: Vector2, dist: float, t: float) -> Vector2:
	const IN := 0.2
	var k: float
	if t < IN:
		var x := t / IN
		k = 1.0 - (1.0 - x) * (1.0 - x)
	else:
		var x := clampf((t - IN) / (1.0 - IN), 0.0, 1.0)
		k = 1.0 - x * x * (3.0 - 2.0 * x)
	return dir * dist * k


## 방향 있는 흔들림의 t(0~1 진행) 시점 화면 이동 (설계 docs/superpowers/specs/2026-12-07-directional-shake-design.md).
## 공격 축: 처음에 dir 쪽으로 strength 만큼 → cycles 번 왕복하며 줄어 t=1 에 0.
## 옆: side_noise(−1~1) × strength × side, 같이 줄어듦
static func directional_offset(dir: Vector2, strength: float, t: float, side_noise: float, cycles := 1.0, side := 0.1) -> Vector2:
	var fade := 1.0 - t
	var along := strength * fade * cos(t * TAU * cycles)
	var side_off := side_noise * strength * side * fade
	return dir * along + dir.orthogonal() * side_off


## 피격 이펙트 방향 (화면 기준, 길이 1): 행위자 자리 from → 대상 자리 to. 같은 자리면 Vector2.ZERO
static func effect_direction(from: Vector2, to: Vector2) -> Vector2:
	var d := to - from
	return d.normalized() if d.length() > 0.001 else Vector2.ZERO


## 이 단계의 공격 방향 (화면 기준, 길이 1): 행위자 토큰 중심 → 맞은 대상(자신 제외) 토큰 중심들의 평균.
## 행위자·대상이 없거나 같은 자리면 Vector2.ZERO (무작위 흔들림)
func hit_direction(step: PerformanceStep) -> Vector2:
	var from: UnitToken = _tokens.get(step.actor)
	if from == null:
		return Vector2.ZERO
	var sum := Vector2.ZERO
	var n := 0
	for u in step.hit_targets():
		var t: UnitToken = _tokens.get(u)
		if t and u != step.actor:
			sum += t.get_global_rect().get_center()
			n += 1
	if n == 0:
		return Vector2.ZERO
	var d := sum / n - from.get_global_rect().get_center()
	return d.normalized() if d.length() > 0.001 else Vector2.ZERO


## 흔드는 도중에 화면이 닫히면(씬 전환·도주) 뷰포트가 어긋난 채로 남지 않게 되돌린다
func _exit_tree() -> void:
	var moved := false
	for tw: Tween in [_screen_shake, _screen_push]:
		if tw and tw.is_valid():
			tw.kill()
			moved = true
	_shake_off = Vector2.ZERO
	_push_off = Vector2.ZERO
	if moved:
		get_viewport().canvas_transform = Transform2D.IDENTITY


## 월드 묶음 둘(World·WorldFront)에 같은 변환을 넣는다
func _set_world_xform(x: Transform2D) -> void:
	for w: Control in [_world, _world_front]:
		w.pivot_offset = Vector2.ZERO
		w.position = x.origin
		w.rotation = x.get_rotation()
		w.scale = x.get_scale()


## 마우스 아래의 손패 카드 번호 (없으면 -1).
## 펼친 카드가 옆 카드를 덮고 있으므로 먼저 본다. 나머지는 접힌 카드의 자리(가로는 다음 카드 앞까지, 세로는 윗변 ~ 화면 아래)로 보므로
## 카드가 펼쳐지고 접히는 동안에도 마우스 아래의 카드가 바뀌지 않는다.
func _hand_index_under(pos: Vector2) -> int:
	if _opened:
		var big := _opened.get_global_rect()
		big.end.y = maxf(big.end.y, get_viewport_rect().size.y)
		if big.has_point(pos):
			return _opened.get_index()
	# 겹친 손패에서는 나중 카드가 위에 그려지므로 뒤에서부터 본다
	var at := pos - _hand.global_position
	var xs := _hand_xs()
	for i in range(xs.size() - 1, -1, -1):
		var v: CardView = _hand.get_child(i)
		var end := xs[i + 1] if i + 1 < xs.size() else xs[i] + v.compact_size.x
		if not _flights.has(v) and at.x >= xs[i] and at.x < end and at.y >= _hand_low_y(v):
			return i
	return -1


## 손패 카드 view 를 눌렀을 때 고를 번호. 펼친 카드가 옆 카드를 덮고 있으면 클릭은 아래의 노드로 가므로 보이는 카드로 바꾼다
func _clicked_index(view: CardView, mouse: Vector2) -> int:
	var i := _hand_index_under(mouse)
	return i if i >= 0 else view.get_index()


## 지금 설명까지 펼친 손패 카드의 번호 (없으면 -1)
func opened_card() -> int:
	return _opened.get_index() if _opened else -1


## 손패 카드의 자리와 펼침. 평소에는 접힌 카드가 아래에 걸쳐 있고, 마우스를 올린 카드(hover)만 설명까지 펼쳐진다.
## 고른 카드는 손패 위에서는 펼쳐져 있다가, 겨누려고 끌어 올리면(mouse 가 손패보다 위) 장면을 가리지 않게 접힌다.
## 가로는 HandLayout.xs 로 미끄러진다(손패가 늘고 줄 때). delta 초만큼 목표 쪽으로 부드럽게. 드로우 연출 중인 카드는 _fly_card 가 움직인다
func _update_hand_lift(delta: float, hover: int, mouse := get_global_mouse_position()) -> void:
	# 1. 펼칠 카드
	var want := hover
	if selected:
		want = selected_index if mouse.y >= _hand.global_position.y else -1
	elif session and session.pick_pending():
		want = -1
	var view: CardView = _hand.get_child(want) if want >= 0 and want < _hand.get_child_count() else null
	_open_card(null if view and _flights.has(view) else view)
	# 2. 자리
	var xs := _hand_xs()
	var k := minf(1.0, delta * hand_rise_speed)
	var launched := false
	for i in xs.size():
		var v: CardView = _hand.get_child(i)
		if _flights.has(v):
			launched = _fly_card(v, delta, Vector2(xs[i], _hand_low_y(v))) or launched
			continue
		var target := 1.0 if v == _opened else 0.0
		var lift: float = lerpf(_lifts.get(v, 0.0), target, k)
		if absf(lift - target) < 0.001:
			lift = target
		_lifts[v] = lift
		v.selected = v == _opened or (selected != null and i == selected_index)
		if v == _opened:
			v.position = Vector2(_opened_x(v, xs[i]), _hand.size.y - v.size.y + hand_rise * (1.0 - lift))
			continue
		v.position.x = lerpf(v.position.x, xs[i], k)
		if absf(v.position.x - xs[i]) < 0.5:
			v.position.x = xs[i]
		v.position.y = _hand_low_y(v) - hand_rise * lift
	# 3. 못 쓰는 까닭은 펼친 카드를 따라간다
	if _hand_reason.visible and _opened:
		var r := _opened.get_global_rect()
		_hand_reason.global_position = Vector2(r.get_center().x - _hand_reason.size.x / 2.0, r.position.y - _hand_reason.size.y - 9.0).round()
	if launched and session:
		_update_deck_pile(_hand_owner)


## 펼친 카드의 왼쪽 x (손패 줄 안의 자리): 접힌 자리의 가운데에서 양옆으로 넓어지고, 화면 밖으로 나가지 않는다
func _opened_x(v: CardView, slot_x: float) -> float:
	var x := slot_x - (v.size.x - v.compact_size.x) / 2.0 + _hand.global_position.x
	return clampf(x, hand_edge, get_viewport_rect().size.x - hand_edge - v.size.x) - _hand.global_position.x


## 설명까지 펼칠 손패 카드를 바꾼다 (null = 모두 접음)
func _open_card(v: CardView) -> void:
	if v == _opened:
		return
	if _opened and is_instance_valid(_opened):
		# 접기: 접힌 카드의 자리로 돌아가고 옆 카드 밑으로
		var middle := _opened.position.x + _opened.size.x / 2.0
		_opened.compact = true
		_opened.selected = false
		_opened.position.x = middle - _opened.size.x / 2.0
		_opened.z_index = 0
		_opened.hide_tips()
	_opened = v
	if v:
		v.compact = false
		v.z_index = 2
	_explain_opened()


## 펼친 카드에 덧붙이는 것: 쓸 수 있으면 거는 상태의 뜻(쪽지), 못 쓰면 그 까닭
func _explain_opened() -> void:
	_hand_reason.visible = false
	if _opened == null:
		return
	var reason := session.why_not(_opened.get_meta("hand_card")) if session.active == _hand_owner else ""
	if reason == "" or reason == "turn":
		_opened.show_tips()
		return
	_opened.hide_tips()
	_hand_reason.text = tr(WHY_KEYS.get(reason, "UI_CARD_WHY_COST"))
	_hand_reason.visible = true
	_hand_reason.size = Vector2(0, 48)


## 드로우 연출 한 프레임: 출발 전(음수 시간)엔 숨김 → 출발 때 덱 뭉치 가운데에서 작고 기울어진 뒷면으로 나타나 소리 →
## draw_fly_time 동안 감속하며 to(지금 자리 — 도중에 손패가 바뀌면 바뀐 자리)로 → draw_flip_time 동안 가로로 접혔다 앞면으로 펼침.
## 끝나면 보통 손패 카드. 이번 프레임에 출발했으면 true (덱 뭉치 장수를 줄이려고).
func _fly_card(v: CardView, delta: float, to: Vector2) -> bool:
	var before: float = _flights[v]
	var e := before + delta
	_flights[v] = e
	if e < 0.0:
		return false
	var just_launched := before < 0.0
	v.visible = true
	if just_launched and draw_sound:
		_draw_sound.volume_linear = StageRun.sound.effects
		_draw_sound.stream = draw_sound
		_draw_sound.play()
	if e < draw_fly_time:
		var p := ease(e / draw_fly_time, 0.4)  # 0.4 = 감속 (ease out)
		var from := _deck_pile_center() - v.size / 2.0
		v.position = from.lerp(to, p)
		var s := lerpf(draw_start_scale, 1.0, p)
		v.scale = Vector2(s, s)
		v.rotation_degrees = lerpf(draw_start_rotation, 0.0, p)
		v.set_face_down(true)
		return just_launched
	v.position = to
	v.rotation_degrees = 0.0
	var f := (e - draw_fly_time) / draw_flip_time if draw_flip_time > 0.0 else 1.0
	if f < 1.0:
		# 가로 배율 1 → 0 (뒷면) → 1 (앞면)
		v.set_face_down(f < 0.5)
		v.scale = Vector2(absf(1.0 - 2.0 * f), 1.0)
		return just_launched
	v.scale = Vector2.ONE
	v.set_face_down(false)
	_flights.erase(v)
	_lifts[v] = 0.0
	return just_launched


## 화살과 조준 표시를 지금 마우스 자리에 맞춘다. 화살은 바닥을 따라 곧게: 지금 차례인 유닛의 발밑 → 노리는 유닛의 발밑.
## 근접은 자동 대상까지, 덮치기는 서게 될 칸에서 맞을 적까지, 원거리·아군은 대상을 정하기 전에는 마우스까지.
## 적의 예고에 마우스를 올리면 그 적 → 지금 대상 (붉은색). 아이템은 화살 없이 그림이 마우스를 따라온다 (BagPanel).
func _update_arrow() -> void:
	_arrow.visible = false
	if session == null:
		return
	var mouse := get_global_mouse_position()
	# 1. 아이템: 마우스 아래 유닛에게 쓰면 어떻게 될지만 보여 준다
	if selected_item >= 0:
		if session.active and is_bag_open() and selected_item < session.inventory.items.size():
			_draw_marks(_unit_under(mouse))
		return
	if selected == null:
		if _intent:
			_point_intent()
		return
	var actor := session.active
	if actor == null:
		return
	# 2. 카드: 누구를 노리고 어디에 서게 되는지
	var kind := _attack_type(selected)
	var hover: BattleUnit = null
	var from := _feet_of(actor)
	if _is_dash(selected):
		var at := _cell_under(mouse)
		var cell := Vector2i(at.y, at.z)
		if at.x != actor.side or not session.dash_cells(selected).has(cell):
			cell = BattleTypes.NO_CELL
		show_aimed_amount(null, cell)
		_draw_marks(null, cell)
		if cell != BattleTypes.NO_CELL:
			hover = session.dash_target(selected, cell)
			from = _cell_feet(at)
	else:
		var targets := session.targets_for(selected)
		if kind == "melee":
			hover = targets[0] if not targets.is_empty() else null
		elif kind != "self" and targets.has(_unit_under(mouse)):
			hover = _unit_under(mouse)
		show_aimed_amount(hover)
		_draw_marks(hover)
	# 3. 화살. 자기 발밑에서 자기에게는 그리지 않는다
	if hover and hover != actor:
		var to := _feet_of(hover)
		var way := 1.0 if to.x >= from.x else -1.0
		var up := Vector2(0, -6 if hover.side == BattleTypes.Side.ENEMY else -60)
		_arrow.visible = true
		_arrow.set_points(from + Vector2(36 * way, 0) + up, to - Vector2(72 * way, 0) + up, UiInk.LAMP)
	elif hover == null and (kind == "ranged" or kind == "ally") and not _is_dash(selected) and mouse.y < _hand.global_position.y:
		_arrow.visible = true
		_arrow.set_points(from + Vector2(30, -72), mouse, UiInk.LAMP)


# 보고 있는 적의 예고: 그 적 → 지금 대상. 칸 공격은 아군이 피한 뒤에도 실제로 칠 칸까지. 대상이 자신·없음이면 화살 없음
func _point_intent() -> void:
	var to: Vector2
	if _intent.is_tile_strike():
		to = _cell_feet(Vector3i(BattleTypes.Side.ALLY, _intent.locked_cell.x, _intent.locked_cell.y))
	else:
		var target := session.battle.intent_origin(_intent_unit, _intent)
		if target == null or target == _intent_unit or not _tokens.has(target):
			return
		to = _feet_of(target)
	_arrow.visible = true
	_arrow.set_points(_feet_of(_intent_unit) + Vector2(-48, -78), to + Vector2(60, -72), UiInk.RED)


## 고른 카드의 숫자를 지금 올려 둔 대상 기준 결과값으로 바꾼다 (설계 2026-12-27-card-result-number).
## origin: 마우스 아래의 쓸 수 있는 대상, dash_to: 덮치기 카드를 올려 둔 칸. 비우면 대상을 정하기 전 값.
## 고르기를 풀면 손패를 다시 그리면서(_draw_hand) 원래 값으로 돌아간다.
func show_aimed_amount(origin: BattleUnit, dash_to := BattleTypes.NO_CELL) -> void:
	var view := _selected_view()
	if selected and view:
		view.show_numbers(session.card_numbers(selected, origin, dash_to))


func _selected_view() -> CardView:
	if session.active == null:
		return null
	var i := selected_index
	return _hand.get_child(i) as CardView if i >= 0 and i < _hand.get_child_count() else null


## 화면 좌표 아래에 있는 살아 있는 유닛 (없으면 null)
func _unit_under(pos: Vector2) -> BattleUnit:
	for u in _tokens:
		var t: UnitToken = _tokens[u]
		if u.alive and t.is_visible_in_tree() and t.get_global_rect().has_point(pos):
			return u
	return null


# --- 도우미 ---

## 고른 카드를 쓴다. origin: 원거리·아군 카드의 대상, dash_to: 덮치기 카드의 도착 칸.
func _play(origin: BattleUnit, dash_to := BattleTypes.NO_CELL) -> void:
	var card := selected
	var view := _selected_view()
	var hero := session.active
	selected = null
	selected_index = -1
	_dragging = false
	# 조준 화살표·대상 칸 표시는 바로 지운다 — 연출 중에는 refresh() 가 건너뛰어져 남아 있었다 (2026-12-08)
	_arrow.visible = false
	_draw_marks(null)
	if not session.play(card, origin, dash_to):
		refresh()
		return
	_draw_active()
	# 묘지 연출 (사용자 결정 A): 쓴 카드는 공격 연출을 기다리지 않고 바로 손패에서 빠져 묘지로 (제외면 흐려짐).
	# 연출 중에는 refresh 가 손패를 다시 그리지 않으므로 여기서 직접 뺀다. 남은 카드는 _update_hand_lift 가 미끄러뜨린다
	# 같은 카드가 여러 장이면 장수로 본다: 이 카드의 손패 노드가 손패에 남은 장수보다 많으면 쓴 장이 빠진 것
	var nodes := _hand.get_children().filter(func(n): return n.get_meta("hand_card", null) == card).size()
	if view and is_instance_valid(view) and view.get_parent() == _hand and nodes > hero.hand.count(card):
		_release_card(view, hero, 0.0)


## 덮치기 카드인지 (손패에서 보이는 카드 기준, CardData.dash_range > 0)
func _is_dash(card: CardData) -> bool:
	return card != null and session.active != null and session.battle.effective_card(session.active, card).dash_range > 0


## 지금 이 카드를 조준할 수 있는지: 덮치기 카드는 갈 칸이 있어야, 나머지는 대상이 있어야 한다.
func _can_aim(card: CardData) -> bool:
	if _is_dash(card):
		return not session.dash_cells(card).is_empty()
	return not session.targets_for(card).is_empty()


## 화면 좌표 아래의 격자 칸 Vector3i(편, 열, 행). 없으면 (−1, −1, −1). 칸 모양(격자판 quad)대로 판정한다.
func _cell_under(pos: Vector2) -> Vector3i:
	for k in _cells:
		var c: GridCell = _cells[k]
		if c.is_visible_in_tree() and c._has_point(c.get_global_transform().affine_inverse() * pos):
			return k
	return Vector3i(-1, -1, -1)


func _input_ok() -> bool:
	return session != null and session.active != null and not session.is_finished() and not _queue.is_busy() \
		and not session.pick_pending()


func _attack_type(card: CardData) -> String:
	return session.battle.effective_card(session.active, card).attack_type if session.active else card.attack_type


## 전투 기록에 쓸 "누가": 행위자 이름. 행위자가 없으면(상태·아이템으로 생긴 효과) 출처 이름을 괄호로.
func _who(e: BattleEvent) -> String:
	if e.actor:
		return e.actor.data.loc_name()
	if e.source is StatusData or e.source is ConsumableData:
		return "(%s)" % e.source.loc_name()
	return tr("UI_BATTLE_LOG_WHO_STATUS")


func _pop(u: BattleUnit, text: String, color: Color, size_scale := 1.0) -> void:
	var t: UnitToken = _tokens.get(u)
	if t and t.is_inside_tree():
		_pop_at(t.get_global_rect().get_center() - Vector2(0, 70), text, color, size_scale)


## 화면 자리 at 을 가운데로 글자를 띄운다. 가로 가운데 맞춤·흩어짐은 FloatNumber.pop 이 한다
func _pop_at(at: Vector2, text: String, color: Color, size_scale := 1.0) -> void:
	var f: FloatNumber = FLOAT_NUMBER.instantiate()
	_float_layer.add_child(f)
	f.global_position = at
	f.pop(text, color, size_scale)


func _add_log(line: String) -> void:
	_log_texts.append(line)
	while _log_texts.size() > log_lines:
		_log_texts.pop_front()
	_log.text = "\n".join(_log_texts)
