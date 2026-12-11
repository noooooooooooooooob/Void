@tool
class_name LevelStep
extends Resource
## 레벨 표의 한 단계. LevelUpEffect.steps 에 넣는다 (steps[0] = 레벨 0, 전투 시작에 적용).
## 예) 혈안 1단계 "반개": 코인 3 → 반개 상태 걸기, 미몽 떼기 (홍연 2단계 2026-12-05)

## 툴팁에 보일 이 단계의 설명 줄 (예: "반개 — 공격 +10%"). 지금 단계 줄은 노란 글씨로 강조된다.
@export var line: String
## 언어별 설명 줄 묶음. 옛 칸 line 을 대신할 새 칸
@export var line_loc: Dictionary[String, String] = {}
## 이 단계로 오르는 데 필요한 코인(레벨 상태의 수치). 레벨 0 단계는 쓰지 않음.
@export var coins_needed: int = 0
## 이 단계가 되면 거는 상태들 (보통 숨은 상태 — StatusData.hidden)
@export var apply: Array[StatusData] = []
## 이 단계가 되면 떼는 상태 id 들 (예: 레벨 1 에서 "mimong")
@export var remove_ids: Array[String] = []


## 지금 언어의 설명 줄
func loc_line() -> String:
	return Loc.pick(line_loc)
