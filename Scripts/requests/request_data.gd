@tool  # 에디터(Godot AI MCP)에서 의뢰 .tres 를 만들고 고칠 수 있게. 부작용 없는 데이터라 안전
class_name RequestData
extends Resource
## 의뢰 한 건 (사무소 의뢰 게시판에 꽂히는 쪽지 하나). `.tres` 는 `requests/` 폴더에 둔다.
## 의뢰 게시판(RequestsBoard)이 이 폴더를 읽어 쪽지와 오른쪽 의뢰서를 만든다.
## 설계 docs/superpowers/specs/2026-11-24-request-board-design.md
##
## 지금은 어떤 의뢰를 골라도 같은 1층 의뢰(랜덤 지도)가 시작되고, 전투 배경만 의뢰마다 다르다(background).
## 고른 의뢰는 StageRun.current_request 에 남는다.
## 등급·지역·보상·목표는 글일 뿐이다 (자금·명성·목표 진행 시스템이 아직 없음).

## 의뢰 종류. 게시판의 종류 탭과 의뢰서의 종류 줄이 이것을 본다 (값 순서는 .tres 에 숫자로 저장되므로 바꾸지 않는다)
enum Kind {
	MAIN,    ## 본 이야기 (장 번호가 있음)
	REPEAT,  ## 반복 의뢰 (끝내도 게시판에 남음)
	SIDE,    ## 사이드 의뢰 (한 번뿐인 곁가지 의뢰, 2026-12-03)
}
## 게시판 종류 탭 (전체 / 본편 / 사이드 / 반복, 2026-12-03 사용자 결정)
enum Filter { ALL, MAIN, SIDE, REPEAT }
## 게시판 수락 보기 (전체 / 수락한 것만 / 수락 안 한 것만)
enum Show { ALL, ACCEPTED, NOT_ACCEPTED }
## 게시판 정렬. 어느 정렬이든 수락한 의뢰가 맨 앞, 잠긴 의뢰가 맨 뒤
enum Sort {
	DEFAULT,     ## 긴급 → 본편(장 순서) → 사이드 → 반복 → 번호
	DIFFICULTY,  ## 어려운 것 먼저 → 번호
	CODE,        ## 번호 순
	TITLE,       ## 제목 가나다 순
}
## 정렬 버튼에 보이는 이름의 번역 키 (Sort 순서)
const SORT_KEYS := ["UI_BOARD_SORT_DEFAULT", "UI_BOARD_SORT_DIFFICULTY", "UI_BOARD_SORT_CODE", "UI_BOARD_SORT_TITLE"]

## 의뢰 번호. 의뢰서의 종류 줄 오른쪽 끝에 보인다 ("REQ-0312"). 정렬의 마지막 기준
@export var code := "REQ-0000"
## 언어별 의뢰 제목 묶음 ("하수도에서 올라온 검은 것"). 본 이야기면 카드에서 앞에 "3장 · " 이 자동으로 붙는다
@export var title_loc: Dictionary[String, String] = {}
## 본 이야기 / 반복 의뢰
@export var kind := Kind.REPEAT
## 본 이야기의 장 번호 (1~). 반복 의뢰는 쓰지 않는다
@export_range(0, 99) var chapter := 0
## 급한 의뢰. 쪽지에 붉은 "급함" 딱지가 붙고 의뢰서에 둥근 도장이 찍힌다. 목록 맨 앞으로 간다
@export var urgent := false

@export_group("의뢰인")  # i18n-ignore (인스펙터 묶음 이름)
## 언어별 의뢰인 이름 묶음 (의뢰서의 말 끝에 "- 하수도 감독관")
@export var client_loc: Dictionary[String, String] = {}
## 의뢰인 초상 그림. 지금 보이는 곳은 없다 (의뢰서는 장소 사진을 쓴다, 2026-12-30)
@export var portrait: Texture2D
## 언어별 의뢰인 대사 묶음 (의뢰서의 붉은 줄 옆, 따옴표까지 넣어서)
@export var quote_loc: Dictionary[String, String] = {}

@export_group("사진")  # i18n-ignore (인스펙터 묶음 이름)
## 의뢰서와 공허 지도의 장소 쪽지에 붙는 사진 (630×384, 아래쪽이 늘 보인다). `Art_src/ui/make_photos.py` 가 배경과 적 그림으로 만든다
@export var photo: Texture2D
## 게시판 쪽지에 붙는 풍경 사진 (288×108). 같은 스크립트가 만든다
@export var note_photo: Texture2D

@export_group("정보")  # i18n-ignore (인스펙터 묶음 이름)
## 언어별 권장 등급 글 묶음 ("3급 이상"). 사원 등급 시스템이 생기기 전까지 글일 뿐
@export var rank_loc: Dictionary[String, String] = {}
## 언어별 지역 글 묶음 ("남부 · 하수도")
@export var region_loc: Dictionary[String, String] = {}
## 언어별 적 정보 글 묶음 ("괴한 ×1 · 잡졸 ×2")
@export var enemies_loc: Dictionary[String, String] = {}
## 언어별 목표 목록 (원소 하나 = 목표 하나의 언어 묶음, 위에서부터). 지금은 체크 없이 글만 보인다
@export var objectives_loc: Array[Dictionary] = []
## 언어별 보상 글 묶음 ("자금 500 · 카드 팩 ×1"). 쪽지에는 첫 토막만, 의뢰서에는 전부 보인다. 토막은 " · " 로 나눈다
@export var reward_text_loc: Dictionary[String, String] = {}
## 난이도 (1~3). 쪽지와 의뢰서의 붉은 점 수
@export_range(1, 3) var difficulty := 1:
	set(v):
		difficulty = clampi(v, 1, 3)

@export_group("전투")  # i18n-ignore (인스펙터 묶음 이름)
## 이 의뢰 전투(일반·엘리트·보스)의 배경 씬 (Scenes/backgrounds/*.tscn, 2026-12-04).
## 비어 있으면 전투 데이터(BattleData.background)의 배경을 쓴다
@export var background: PackedScene
## 이 의뢰에 나올 수 있는 날씨 (weather/*.tres, 2026-12-27). 전투 칸마다 이 중 하나를 같은 확률로 뽑는다.
## 비어 있으면 날씨가 없다 (실내 등). 배경에 비가 내리는지도 뽑힌 날씨가 정한다 (WeatherData.rain)
@export var weathers: Array[WeatherData] = []
## 이 의뢰의 일반·엘리트 전투 (적 구성은 배경에 맞춘 적들, 2026-12-04). 비어 있으면 기본 시험 전투
@export var battle: BattleData
## 이 의뢰의 보스 전투. 비어 있으면 기본 보스 전투
@export var boss_battle: BattleData

## 이 의뢰에 나가는 파티 (유닛과 아군 격자 칸, 2026-12-05). 비어 있으면 기본 시험 전투의 아군(홍연·브람)
@export var party: Array[BattleSlot] = []

@export_group("공허 지도")  # i18n-ignore (인스펙터 묶음 이름)
## 공허 지도 위 핀 자리 (0~1, 지도 왼쪽 위 = (0,0), 오른쪽 아래 = (1,1)). 수락한 의뢰만 지도에 핀으로 보인다
@export var map_position := Vector2(0.5, 0.5)
## 수도권 안쪽과 성벽 밖은 서로 다른 축척의 지도다. 핀 좌표도 각 지도 기준이다.
@export var outskirts := false

@export_group("잠금")  # i18n-ignore (인스펙터 묶음 이름)
## 잠긴 의뢰 (스토리 진행 전). 목록 맨 뒤에 흐리게 보이고 고를 수 없다
@export var locked := false
## 언어별 해금 조건 글 묶음 (잠긴 쪽지에 보임, "3장 완료 후 해금")
@export var unlock_hint_loc: Dictionary[String, String] = {}


## 카드 제목: 본 이야기는 "3장 · 제목", 반복 의뢰는 제목 그대로
func card_title() -> String:
	if kind == Kind.MAIN and chapter > 0:
		return tr("UI_REQ_CARD_TITLE").format({"chapter": chapter, "title": loc_title()})
	return loc_title()


## 자세히 보기 맨 위 줄 ("CHAPTER 03  —  MAIN STORY" / "REPEATABLE  —  SIDE REQUEST")
func chapter_line() -> String:
	match kind:
		Kind.MAIN:
			return "CHAPTER %02d  —  MAIN STORY" % chapter
		Kind.SIDE:
			return "ONE-OFF  —  SIDE REQUEST"
	return "REPEATABLE  —  SIDE REQUEST"


## 의뢰서의 종류 줄 ("본편 2장 · 북서부 · 산 신사" / "반복 · 남부 · 항구"). 지역 글이 없으면 종류만
func kind_line() -> String:
	var kind_text := tr("UI_REQ_KIND_REPEAT")
	if kind == Kind.SIDE:
		kind_text = tr("UI_REQ_KIND_SIDE")
	elif kind == Kind.MAIN:
		kind_text = tr("UI_REQ_KIND_CHAPTER").format({"chapter": chapter}) if chapter > 0 else tr("UI_REQ_KIND_MAIN")
	return kind_text if loc_region() == "" else kind_text + " · " + loc_region()


## 쪽지에 적는 보상: 보상 글의 첫 토막 ("자금 320 · 카드 팩 ×1" → "자금 320")
func money_text() -> String:
	return loc_reward_text().get_slice(" · ", 0)


## 의뢰서에 적는 보상 글 (BBCode): 첫 숫자를 굵게 ("자금 [b]320[/b] · 카드 팩 ×1")
func reward_markup() -> String:
	return RegEx.create_from_string("\\d[\\d,]*").sub(loc_reward_text(), "[b]$0[/b]")


## 게시판에서 고를 수 있는지 (잠기지 않았으면)
func is_selectable() -> bool:
	return not locked


## 종류 탭에 걸리는지
func matches(filter: Filter) -> bool:
	match filter:
		Filter.MAIN:
			return kind == Kind.MAIN
		Filter.SIDE:
			return kind == Kind.SIDE
		Filter.REPEAT:
			return kind == Kind.REPEAT
	return true


## 게시판 순서로 정렬한 새 배열 (원본은 그대로).
## 규칙: 수락한 의뢰(accepted 의 번호) 먼저 → 잠기지 않은 것 먼저 → 그다음 sort 기준 → 번호 순
static func sort_for_board(list: Array[RequestData], accepted: PackedStringArray = PackedStringArray(), sort := Sort.DEFAULT) -> Array[RequestData]:
	var out := list.duplicate()
	out.sort_custom(func(a: RequestData, b: RequestData) -> bool: return _board_less(a, b, accepted, sort))
	return out


## list 중 filter(종류 탭)와 show(수락 보기)에 걸리는 것만 (순서 유지)
static func filtered(list: Array[RequestData], filter: Filter, show := Show.ALL, accepted: PackedStringArray = PackedStringArray()) -> Array[RequestData]:
	var out: Array[RequestData] = []
	for r in list:
		if not r.matches(filter):
			continue
		var on := r.code in accepted
		if (show == Show.ACCEPTED and not on) or (show == Show.NOT_ACCEPTED and on):
			continue
		out.append(r)
	return out


## dir 폴더의 의뢰 전부를 게시판 순서로. 폴더가 없으면 빈 배열 (하위 폴더는 보지 않는다)
static func load_all(dir: String) -> Array[RequestData]:
	var out: Array[RequestData] = []
	for path in ResDir.tres_paths(dir):
		var r := load(path) as RequestData
		if r:
			out.append(r)
	return sort_for_board(out)


## sort_for_board 의 비교: a 가 b 보다 앞이면 true
static func _board_less(a: RequestData, b: RequestData, accepted: PackedStringArray, sort: Sort) -> bool:
	# 1. 수락한 의뢰 먼저, 잠긴 의뢰는 맨 뒤 (어느 정렬이든)
	var a_on := a.code in accepted
	var b_on := b.code in accepted
	if a_on != b_on:
		return a_on
	if a.locked != b.locked:
		return not a.locked
	# 2. 고른 정렬 기준
	match sort:
		Sort.DIFFICULTY:
			if a.difficulty != b.difficulty:
				return a.difficulty > b.difficulty
		Sort.TITLE:
			# 지금 언어의 제목 기준 (en 이면 영어 제목 순)
			if a.loc_title() != b.loc_title():
				return a.loc_title() < b.loc_title()
		Sort.DEFAULT:
			if a.urgent != b.urgent:
				return a.urgent
			if a.kind != b.kind:
				return _kind_rank(a.kind) < _kind_rank(b.kind)
			if a.kind == Kind.MAIN and a.chapter != b.chapter:
				return a.chapter < b.chapter
	# 3. 마지막은 번호 순
	return a.code < b.code


## 기본 정렬에서 종류 순서: 본편 → 사이드 → 반복
static func _kind_rank(k: Kind) -> int:
	match k:
		Kind.MAIN:
			return 0
		Kind.SIDE:
			return 1
	return 2


## 지금 언어의 제목
func loc_title() -> String:
	return Loc.pick(title_loc)


## 지금 언어의 의뢰인 이름
func loc_client() -> String:
	return Loc.pick(client_loc)


## 지금 언어의 의뢰인 대사
func loc_quote() -> String:
	return Loc.pick(quote_loc)


## 지금 언어의 권장 등급 글
func loc_rank() -> String:
	return Loc.pick(rank_loc)


## 지금 언어의 지역 글
func loc_region() -> String:
	return Loc.pick(region_loc)


## 장소 이름만: 지역 글의 마지막 토막 ("북서부 · 산 신사" → "산 신사"). 지역 글이 없으면 ""
func loc_place() -> String:
	return loc_region().split(" · ")[-1]


## 지금 언어의 적 정보 글
func loc_enemies() -> String:
	return Loc.pick(enemies_loc)


## 지금 언어의 보상 글
func loc_reward_text() -> String:
	return Loc.pick(reward_text_loc)


## 지금 언어의 목표 목록
func loc_objectives() -> PackedStringArray:
	return Loc.pick_list(objectives_loc)


## 지금 언어의 해금 조건 글
func loc_unlock_hint() -> String:
	return Loc.pick(unlock_hint_loc)
