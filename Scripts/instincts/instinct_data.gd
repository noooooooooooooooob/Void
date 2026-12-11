@tool
class_name InstinctData
extends Resource
## 본능 하나의 데이터 (홍연 3단계 2026-12-05, 설계 docs/superpowers/specs/2026-12-05-hongyeon-instincts-design.md).
## 혈안 레벨이 오를 때마다 본능 3장 중 1장을 고르고, 고른 본능의 상태(status)가 이번 전투 동안 걸린다.
## 본능은 카드가 아니다 — 덱·보상·상점에 나오지 않고, 고르기 화면(instinct_card.tscn)에서만 카드 모양으로 보인다.
## 유닛의 본능 풀 = UnitData.instincts. 파일은 instincts/<캐릭터>/<이름>.tres

## 빌드 값 → 화면에 보일 이름
const BUILD_NAMES := {"bleed": "출혈", "frenzy": "광폭", "survival": "생존", "link": "연계", "common": "공용"}

## 본능 id (같은 풀 안에서 겹치지 않게)
@export var id: String
## 화면에 보일 이름. 예) 송곳니
@export var display_name: String
## 설명 (고르기 카드에 그대로 보임)
@export_multiline var description: String
## 언어별 이름 묶음 ({"ko": ..., "en": ...}). 옛 칸 display_name 를 대신할 새 칸 (옮긴 뒤 옛 칸 삭제 예정)
@export var name_loc: Dictionary[String, String] = {}
## 언어별 설명 묶음. 옛 칸 description 를 대신할 새 칸
@export var description_loc: Dictionary[String, String] = {}
## 빌드 분류. 후보 1장은 이번 전투에서 가장 많이 쓴 카드 빌드(CardData.build)의 본능에서 뽑는다.
@export_enum("bleed", "frenzy", "survival", "link", "common") var build: String = "common"
## 고르기 카드 그림. 비우면 빌드 색 판
@export var art: Texture2D
## 고르면 주인에게 걸 상태 (건 유닛 = 주인, 전투 끝까지)
@export var status: StatusData
## 걸 때 수치 (수치를 쓰는 상태만 — 예: 죽지 않는 심장 1)
@export var stacks: int = 0


## 지금 언어의 이름
func loc_name() -> String:
	return Loc.pick(name_loc)


## 지금 언어의 설명
func loc_description() -> String:
	return Loc.pick(description_loc)
