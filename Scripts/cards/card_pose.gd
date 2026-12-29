@tool
class_name CardPose
extends Resource
## 카드 그림으로 쓸 동작 한 장: 카드 주인의 전투 그림(UnitData.battle_frames)에서 어느 동작의 몇 번째 장을 어디에 놓을지.
## 카드 그림을 따로 그리지 않아도 카드마다 다른 장면이 보이게 한다. CardData.art 에 그림이 있으면 그 그림이 먼저다.
## 캐릭터 카드는 CardData.pose 에, 여러 캐릭터가 같이 쓰는 공용 카드는 유닛마다 UnitData.card_poses 에 둔다.

## 동작 이름 (battle_frames 의 애니메이션 이름). 예) claws
@export var animation: StringName
## 그 동작의 몇 번째 장 (0부터)
@export_range(0, 60) var frame := 0
## 머리 끝을 그림 칸 위에서 몇 도트 아래에 둘지 (음수면 그만큼 위가 잘린다)
@export var top := 4
## 가운데에서 옆으로 몇 도트 옮길지 (양수 = 오른쪽)
@export var side := 0
## 누운 그림처럼 아래쪽이 중요한 그림이면 켠다: 칸보다 크면 아래에 맞추고(위가 잘림), 작으면 가운데에 놓는다. top 은 무시한다.
@export var from_bottom := false
