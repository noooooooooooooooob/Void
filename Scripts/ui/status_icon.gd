class_name StatusIcon
extends MarginContainer
## 상태 기호 한 칸 (`status_icon.tscn`): 기호 + 숫자, 아래 줄 색으로 좋은 효과(초록)·나쁜 효과(빨강)를 가른다.
## 타고난 것(패시브)은 줄이 없다. 유닛 줄(UnitStatusRow)이 상태 수만큼 복제하고, 설명 쪽지도 그쪽이 띄운다.
## 그림(StatusData.icon)이 없으면 이름 첫 글자를 보인다.

## 보여 주는 상태 데이터
var data: StatusData
## 보여 주는 수치 (연출 중이면 그 순간의 값)
var stacks := 0
## 상태를 가진 유닛 (레벨과 추가 설명 줄을 찾을 때). 없어도 된다
var owner_unit: BattleUnit


func _ready() -> void:
	mouse_entered.connect(func(): %Hover.visible = true)
	mouse_exited.connect(func(): %Hover.visible = false)


## 보여 줄 상태를 정한다
func set_status(status: StatusData, count: int, status_owner: BattleUnit = null) -> void:
	data = status
	stacks = count
	owner_unit = status_owner
	# 1. 기호, 없으면 첫 글자
	%Picture.texture = status.icon
	%Picture.modulate = status.icon_color
	%Picture.visible = status.icon != null
	%Fallback.visible = status.icon == null
	%Letter.text = (status.loc_name() if status.loc_name() != "" else status.id).left(1).to_upper()
	# 2. 숫자: 수치를 쓰는 상태만. 레벨이 있는 상태는 레벨
	var shown := count
	if status.show_level and status_owner:
		var inst := status_owner.get_status(status.id)
		if inst:
			shown = inst.level
	%Stacks.visible = status.uses_stacks
	%Stacks.text = str(shown)
	# 3. 아래 줄: 좋은 효과 / 나쁜 효과
	%Line.visible = status.tag != BattleTypes.StatusTag.PASSIVE
	%Line.color = UiInk.BAD_LINE if status.tag == BattleTypes.StatusTag.DEBUFF else UiInk.GOOD_LINE
