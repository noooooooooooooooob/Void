class_name UiInk
extends RefCounted
## 먹과 양피지 팔레트. 테마(`Scenes/ui/ink_theme.tres`)와 같은 값.
## 스크립트에서 상태에 따라 색을 바꿔야 할 때(지금 차례, 모자란 값, 좋은·나쁜 효과)만 여기 값을 쓴다.
## 값을 바꾸면 테마도 같이 바꾼다 (`tests/ui/test_ink_theme.gd` 가 확인).

## 화면의 한 점 (1080p 기준 px). 그림과 글꼴이 640×360 을 3배로 키운 것이라 자리도 이 배수로 맞춘다
const DOT := 3.0

## 공허의 먹, 밝은 버튼 위 글자
const INK := Color("0b0b0e")
## 먹 위 본문, 밝은 버튼
const WHITE := Color("e9ecec")
## 먹 위 보조 글자
const GREY := Color("9aa0ab")
## 못 누르는 것의 글자
const TEXT2 := Color("8a919d")
## 가는 줄, 빈 막대
const LINE := Color("3a3d46")
## 어두운 버튼 바탕
const BOX := Color("1c1e24")
## 등불색: 지금 것·고른 것·주로 할 일
const LAMP := Color("ffb93c")
const LAMP_LIGHT := Color("ffe2a0")
const LAMP_DARK := Color("b26b12")
## 적·위험 / 방어도 / 아군·회복 / 공허
const RED := Color("e2483d")
const BLUE := Color("58a6d8")
const GREEN := Color("7cb566")
const VIOLET := Color("a487e6")
## 달라질 값: 좋아짐 / 나빠짐
const GOOD := Color("a8dc92")
const BAD := Color("ff7a6b")
## 상태 기호 밑줄: 좋은 효과 / 나쁜 효과
const GOOD_LINE := Color("6fae60")
const BAD_LINE := Color("d14a3d")
## 양피지 바탕 / 종이 위 글자 / 종이 위 보조 글자 / 붉은 밀랍 / 청록 도장
const PAPER := Color("e8dcb9")
const PAPER_TEXT := Color("231a12")
const PAPER_SOFT := Color("54391d")
const WAX := Color("8a2a1c")
const TEAL := Color("28554e")
## 얼굴 칸 바탕: 아군 / 적
const ALLY_BACK := Color("27463a")
const ENEMY_BACK := Color("571f1d")
## 카드 종류: 공격 / 스킬 / 특수 / 적 전용
const ATTACK := Color("b8352c")
const SKILL := Color("2f6ea3")
const SPECIAL := Color("6e52ad")
const ENEMY := Color("2b2d34")
## 스태미너 막대 / 그 숫자
const STAMINA := Color("a7a8ab")
const STAMINA_TEXT := Color("b4b5b8")


## 길이 px 를 홀수 점(3·9·15…)으로 올린 값.
## 높이가 다른 것들을 한 줄에 가운데로 맞출 때, 높이가 모두 홀수 점이면 어느 것도 반 점씩 어긋나지 않는다
static func odd_dots(px: float) -> float:
	var dots := ceili(px / DOT)
	return (dots + 1 - dots % 2) * DOT


## 먹 위에서 쓰는 밝은 색을 종이 위에서 읽히는 색으로: 색조는 그대로 두고 짙고 어둡게 (날씨·패시브 기호).
## 흐린 색일수록 더 짙어진다. 회색은 거의 회색으로 남는다
static func on_paper(color: Color) -> Color:
	var dark := Color.from_hsv(color.h, 1.0 - pow(1.0 - color.s, 2.2), minf(color.v, 0.66))
	while dark.srgb_to_linear().get_luminance() > 0.13:
		dark = dark.darkened(0.04)
	return dark


## 종이에 적는 제목: 두 줄의 폭이 가장 고르게 되는 띄어쓰기에서 줄을 바꿔 넣는다.
## 그렇게 나눠도 글 칸(자동 줄바꿈을 켠 Label 의 폭)보다 넓으면 글을 그대로 넣고 줄바꿈은 Label 에 맡긴다
static func put_even(label: Label, text: String) -> void:
	var room := INF
	if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		room = maxf(label.size.x, label.custom_minimum_size.x)
	var font := label.get_theme_font("font")
	var px := label.get_theme_font_size("font_size")
	var width := func(part: String) -> float: return font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var best := text
	for i in text.length():
		if text[i] != " ":
			continue
		var widest := maxf(width.call(text.left(i)), width.call(text.substr(i + 1)))
		if widest <= room:
			room = widest
			best = text.left(i) + "\n" + text.substr(i + 1)
	label.text = best
