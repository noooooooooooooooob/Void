@tool
class_name UnitData
extends Resource
## 캐릭터·적 한 명의 기본 데이터. 게임에서 쓸 유닛은 .tres 로 만들어 둔다.
## 전투에 들어가면 BattleUnit 이 이 데이터를 바탕으로 HP·SP 등을 들고 싸운다.
## 스탯 이름과 의미는 노션 "구현 확정"과 설계 문서 3.4 를 따른다.

## 화면에 보일 이름의 언어별 묶음 ({"ko": ..., "en": ...}). loc_name() 으로 읽는다.
@export var name_loc: Dictionary[String, String] = {}

@export_group("사원 명부")
## 급. 이 급까지 열린 카드만 보상과 상점에 나온다 (UnitGrade)
@export var grade: UnitGrade.Rank = UnitGrade.Rank.TRAINEE
## 이름 밑에 적는 한 줄 소개의 언어별 묶음. loc_intro() 로 읽는다. 비우면 "아직 적힌 것이 없다"
@export var intro_loc: Dictionary[String, String] = {}
## 오른쪽 종이에 붙는 큰 사진 (116×120 도트). `Art_src/ui/make_people.py` 가 일러스트로 만든다
@export var photo: Texture2D
## 사진 벽의 작은 사진 (48×48 도트)
@export var photo_small: Texture2D
## 전투에서 자기 차례에 왼쪽 아래에 뜨는 상반신 (780×780, 배경 없음). `Art_src/ui/make_people.py` 가 만든다. 비우면 안 뜬다
@export var bust: Texture2D
## 얼굴 칸(전투의 상태 줄·순서, 공허 지도)에 보이는 일러스트 얼굴 (240×240, 배경 없음). `Art_src/ui/make_people.py` 가 만든다.
## 비우면 전투 그림의 머리를 보인다
@export var face: Texture2D

@export_group("전투 그림")
## 전투 타일 위에서 쓰는 애니메이션 묶음 (SpriteFrames).
## 애니메이션 "idle" = 서 있을 때. 카드를 쓰면 그 카드의 animation 이름을 한 번 재생하고 idle 로 돌아온다.
## 비워 두면 그림 없이 색 박스만 보인다.
@export var battle_frames: SpriteFrames
## 전투 그림 배율. 전투 화면 유닛 박스의 기본 크기(큰 일러스트용)에 곱한다.
## 1 = 그대로 (브람 1202px 일러스트). 128px 픽셀 그림은 10 (= 화면에서 2배 정수 배율).
## 그림 중심의 화면 위치는 배율과 상관없이 같게 맞춘다.
@export var battle_scale: float = 1.0
## 픽셀 그림이면 켠다 — 키워도 흐려지지 않게 Nearest 로 그린다 (끄면 일러스트용 Linear).
@export var battle_pixel_art: bool = false
## 발광 그림 묶음 (2026-12-21, 없어도 됨). 조명을 무시하고 전투 그림 위에 겹쳐 그린다 (EmissionOverlay).
## 동작 이름·장 수·장 길이는 battle_frames 와 같게 맞추고 그림만 발광 시트로. 없는 동작이면 그동안 발광을 숨긴다.
@export var battle_emission_frames: SpriteFrames

## 얼굴 칸(상태 줄·순서·명부)에서 보일 자리를 옮기는 양 (도트, +x = 오른쪽, +y = 아래).
## 얼굴 칸은 전투 그림의 머리를 저절로 찾는데, 망치처럼 머리보다 높은 것이 있는 그림만 이 값으로 맞춘다
@export var portrait_shift: Vector2i = Vector2i.ZERO
## 기본 연출 (2026-12-06): 연출 씬이 없는 카드를 쓰면 카드 분류에 맞는 이 씬을 재생한다 (루트 = CardPerformance).
## 비우면 그 분류는 연출 없이 카드의 animation 만 제자리에서 재생. 적 전용 카드는 기본 연출 없음.
## 공격 카드의 기본 연출
@export var attack_performance: PackedScene
## 스킬 카드의 기본 연출
@export var skill_performance: PackedScene
## 특수 카드의 기본 연출
@export var special_performance: PackedScene
## 궁극기 연출 씬 (2026-12-28, 루트 = CardPerformance). 규칙은 아래 ultimate.
@export var ultimate_performance: PackedScene
## 궁극기 규칙 (비우면 궁극기 없음). 이름·설명·사용 조건(conditions)·효과(effects)만 쓴다 — SP·대상 등 나머지 카드 칸은 무시.
## 조건을 만족하면 자기 차례에 전투당 한 번 쓸 수 있다 (사용자 결정 2026-12-28)
@export var ultimate: CardData
@export_group("스탯")
## 최대 HP
@export var max_hp: int = 100
## 최대 SP. 자기 차례가 시작될 때 가득 회복된다.
@export var max_sp: int = 3
## 공격. 피해·회복 효과의 기준 스탯 (수치 = 공격 × %).
@export var attack: int = 10
## 방어. 방어도 효과의 기준 스탯. 받는 피해를 줄이지는 않는다 (기획 결정).
@export var defense: int = 10
## 속도 범위 (최소~최대). 매 라운드 행동마다 이 범위에서 속도를 굴리고, 클수록 먼저 행동한다.
## 감속·가속 보정은 굴린 값에 적용되고, 라운드 중에 바뀌면 행동 순서가 즉시 다시 정렬된다.
@export var speed_min: int = 1
@export var speed_max: int = 10
## 행동 횟수. 한 라운드에 몇 번 행동하는지. 행동마다 속도를 따로 굴린다. 버프·장비로 바뀔 수 있다.
@export var actions_per_round: int = 1
## 이동속도. 자기 차례에 움직일 수 있는 칸 수 (상하좌우 한 칸 = 1).
@export var move: int = 2
## 치명확률 (%). 피해 효과에만, 맞는 유닛마다 따로 판정.
@export var crit_rate: int = 0
## 치명피해 (%). 150 이면 치명타 때 ×1.5.
@export var crit_damage: int = 150
## 어그로. 적의 원거리 공격 대상을 고를 때 살아 있는 아군의 어그로 비율로 가중 랜덤 (모두 0 이면 균등, 2026-11-05).
@export var aggro: int = 0
## 최대 스태미너. 받은 피해(방어도로 막은 양 포함)만큼 깎이고, 준 피해의 절반만큼 회복. 0 이 되면 기절·탈진(미정).
@export var max_stamina: int = 100

@export_group("덱")
## 자기 차례에 뽑는 카드 수 (아군 기준. 적은 1장).
@export var draw_count: int = BattleTypes.DEFAULT_DRAW
## 보스면 덱을 섞지 않고 덱 순서대로 한 장씩 쓴다.
@export var is_boss: bool = false
## 전투에 들고 가는 카드들
@export var deck: Array[CardData] = []
## 공용 카드(타격·방어 …)의 그림으로 쓸 동작: 카드 id → 이 캐릭터의 동작 한 장 (CardPose).
## 이 캐릭터만 쓰는 카드는 여기 말고 카드 쪽(CardData.pose)에 둔다
@export var card_poses: Dictionary[String, CardPose] = {}

@export_group("패시브·장비")
## 전투 시작 시 붙는 패시브 상태들
@export var passives: Array[StatusData] = []
## 착용 장비들 (전투 시작 시 장비의 상태들이 붙는다)
@export var equipment: Array[EquipmentData] = []
## 본능 풀: 레벨업(혈안 등) 때 3장 중 1장을 고를 본능들. 비우면 고르기 없음 (홍연 3단계 2026-12-05)
@export var instincts: Array[InstinctData] = []


## 지금 언어의 이름
func loc_name() -> String:
	return Loc.pick(name_loc)


## 지금 언어의 한 줄 소개 (없으면 "")
func loc_intro() -> String:
	return Loc.pick(intro_loc)
