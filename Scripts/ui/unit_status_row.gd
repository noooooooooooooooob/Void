class_name UnitStatusRow
extends PanelContainer
## 왼쪽(아군)·오른쪽(적) 상태 패널의 한 줄: 이름, HP 바, 방어도, 스태미너, 상태 아이콘(수치·마우스 올리면 설명).
## 전투 화면이 유닛 수만큼 unit_status_row.tscn 을 복제한다.

## ★ 궁극기 버튼을 눌렀다 (unit = 이 줄의 유닛)
signal ultimate_pressed(unit: BattleUnit)

## 이 줄이 보여 주는 유닛
var unit: BattleUnit

@onready var _name: Label = %Name             # 이름
@onready var _hp_bar: ProgressBar = %HpBar    # HP 바
@onready var _hp: Label = %Hp                 # "HP/최대"
@onready var _block: Label = %Block           # "방어도 N"
@onready var _stamina: Label = %Stamina       # "스태미너 N"
@onready var _status_icons: HFlowContainer = %StatusIcons  # 상태 아이콘 칸 묶음 (줄이 넘치면 다음 줄)
@onready var _ultimate: Button = %UltimateButton  # ★ 궁극기 버튼 (씬 기본값 = 숨김)

## 상태 아이콘 한 칸 씬 (상태 수만큼 복제)
const STATUS_ICON := preload("res://Scenes/ui/battle_screen/status_icon.tscn")


func _ready() -> void:
	_ultimate.pressed.connect(func(): ultimate_pressed.emit(unit))


## ★ 궁극기 버튼을 보인다. 궁극기 연출이 없는 유닛이면 누를 수 없다.
func show_ultimate() -> void:
	_ultimate.visible = true
	_ultimate.disabled = unit == null or unit.data.ultimate_performance == null


## 전투의 ★: 궁극기 규칙이 있는 유닛만 보이고, 지금 쓸 수 있을 때(usable)만 눌린다. 툴팁 = 궁극기 이름과 설명
func update_ultimate(usable: bool) -> void:
	var ult := unit.data.ultimate if unit else null
	_ultimate.visible = ult != null
	_ultimate.disabled = not usable
	if ult:
		_ultimate.tooltip_text = "%s\n%s" % [ult.loc_name(), ult.loc_description()]


## 보여 줄 유닛을 정하고 바로 그린다.
func set_unit(u: BattleUnit) -> void:
	unit = u
	refresh()


## 유닛의 지금 값으로 다시 그린다. 죽은 유닛은 흐리게.
func refresh() -> void:
	if unit == null:
		return
	var sts := []
	for inst in unit.statuses:
		sts.append([inst.data, inst.stacks])
	_render(unit.hp, unit.block, unit.stamina, sts, unit.alive)


## 연출 중 결과를 보여 줄 때: 실제 유닛 값 대신 그 단계가 끝났을 때의 값으로 그린다.
## s = PerformanceStep.state 의 한 유닛 값 (hp, block, stamina, statuses, alive)
func show_state(s: Dictionary) -> void:
	if unit == null:
		return
	_render(s.hp, s.block, s.stamina, s.statuses, s.alive)


## statuses = [[StatusData, 수치], ...]
func _render(hp: int, block: int, stamina: int, statuses: Array, alive: bool) -> void:
	var max_hp := unit.get_stat(BattleTypes.Stat.HP)
	_name.text = unit.data.loc_name()
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_hp.text = "%d/%d" % [hp, max_hp]
	_block.text = tr("UI_STATUS_BLOCK") % block
	_stamina.text = tr("UI_STATUS_STAMINA") % stamina
	# 상태 아이콘: 있던 칸을 다시 쓰고 모자라면 만들고 남으면 뺀다.
	# 갱신마다 새로 만들면 마우스 아래 칸이 바뀌어 열린 툴팁이 닫히므로 (코드 리뷰 2026-12-02)
	# 패시브는 수치가 0 이어도 늘 보인다 (사용자 결정 2026-12-05). 다른 상태는 0 이면 이미 떨어져 있다.
	# 숨은 상태(혈안의 레벨 효과 등)는 칸에 안 보인다.
	var shown := statuses.filter(func(pair): return not pair[0].hidden)
	while _status_icons.get_child_count() < shown.size():
		_status_icons.add_child(STATUS_ICON.instantiate())
	while _status_icons.get_child_count() > shown.size():
		# remove_child 먼저 — queue_free 는 프레임 끝이라 개수가 바로 안 줄어듦
		var extra := _status_icons.get_child(_status_icons.get_child_count() - 1)
		_status_icons.remove_child(extra)
		extra.queue_free()
	for i in shown.size():
		var icon: StatusIcon = _status_icons.get_child(i)
		icon.set_status(shown[i][0], shown[i][1], unit)
	modulate.a = 1.0 if alive else 0.45
