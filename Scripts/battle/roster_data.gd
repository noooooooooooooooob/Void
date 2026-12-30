@tool
class_name RosterData
extends Resource
## 사원 명부에 나오는 사람들 (`entities/roster.tres`). 사원을 늘리려면 인스펙터에서 units 에 유닛 데이터를 더한다.

## 명부에 나오는 유닛들. 화면에는 급이 높은 순서로, 급이 같으면 이 순서대로 걸린다
@export var units: Array[UnitData] = []


## 급이 높은 사람부터. 급이 같으면 units 의 순서
func by_grade() -> Array[UnitData]:
	return sorted_by_grade(units)


## list 를 급이 높은 사람부터 늘어놓는다. 급이 같으면 list 의 순서 그대로, 빈 칸은 뺀다
static func sorted_by_grade(list: Array[UnitData]) -> Array[UnitData]:
	var out: Array[UnitData] = []
	for rank in range(UnitGrade.Rank.KNIGHT, -1, -1):
		out.append_array(list.filter(func(u): return u != null and u.grade == rank))
	return out
