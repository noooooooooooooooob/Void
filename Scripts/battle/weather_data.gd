@tool  # 에디터에서 .tres 를 만들고 고칠 수 있게. 부작용 없는 데이터라 안전
class_name WeatherData
extends Resource
## 전투 날씨 하나의 데이터. `.tres` 는 `weather/` 폴더에 둔다 (파일 이름 = id).
## 날씨 = 편마다 걸 상태 묶음. 전투(Battle)가 시작할 때와 날씨가 바뀔 때 살아 있는 유닛 전원에게 건다.
## 의뢰마다 나올 날씨는 RequestData.weathers 에서 정한다.
## 설계 docs/superpowers/specs/2026-12-27-battle-weather-design.md

## 날씨 id. 파일 이름과 같게 ("rain")
@export var id := ""
## 언어별 이름 묶음. loc_name() 으로 읽는다
@export var name_loc: Dictionary[String, String] = {}
## 언어별 효과 설명 묶음 ("모든 유닛 공격력 −10%"). loc_description() 으로 읽는다
@export var description_loc: Dictionary[String, String] = {}
## 날씨 아이콘 그림 (정사각형). 비우면 색 네모 + 이름 첫 글자로 보인다
@export var icon: Texture2D
## 전투 화면 위와 의뢰 게시판에서 이름 앞에 붙는 기호 (흰 도트 그림, Art/ui/ink/icons). 색은 symbol_color
@export var symbol: Texture2D
## 기호 색
@export var symbol_color := Color.WHITE
## 이 날씨 동안 아군에게 거는 상태. 면역이 막지 않게 PASSIVE, 상태 칸에 안 보이게 hidden 으로 만든다
@export var ally_statuses: Array[StatusData] = []
## 이 날씨 동안 적에게 거는 상태. 규칙은 ally_statuses 와 같다
@export var enemy_statuses: Array[StatusData] = []
## 배경에 내리는 비의 세기 (0 = 안 옴, 0.3 = 보통, 1 = 폭우). 배경 씬에 비 부품(Rain)이 있어야 보인다
@export_range(0.0, 1.0, 0.01) var rain := 0.0


## side 편(BattleTypes.Side)에게 거는 상태들
func statuses_for(side: int) -> Array[StatusData]:
	return ally_statuses if side == BattleTypes.Side.ALLY else enemy_statuses


## 효과가 있는 날씨인지 (맑음처럼 거는 상태가 없으면 false)
func has_effect() -> bool:
	return not (ally_statuses.is_empty() and enemy_statuses.is_empty())


## 화면에 쓰는 한 줄 ("비: 모든 유닛 공격력 −10%")
func line() -> String:
	return tr("UI_WEATHER_LINE").format({"name": loc_name(), "effect": loc_description()})


## 지금 언어의 이름
func loc_name() -> String:
	return Loc.pick(name_loc)


## 지금 언어의 효과 설명
func loc_description() -> String:
	return Loc.pick(description_loc)
