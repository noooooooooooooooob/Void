class_name UiPaletteV7
extends RefCounted
## v7 양피지·핀보드 팔레트 (Figma `Project Void UI Wireframes` › v7 · 양피지 핀보드 › 00-B 규칙 노트, 2026-12-02).
## 타이틀·메인 메뉴·사무소·의뢰 게시판 스크립트가 상태(선택·비활성 등)에 따라 글자색을 바꿀 때 쓴다.
## 예전 v6 연보라 `UiPalette` 는 지금 쓰는 곳이 없지만 지우지 않고 남겨 둠 (2026-12-02).
## 사무소 테마(`Scenes/ui/office_theme.tres`, 타이틀도 같이 씀)와 같은 값을 유지한다.

## 진한 잉크: 종이 위 본문·제목 글자
const INK := Color("231a12")
## 세피아: 종이 위 보조 글자 (영문 부제, 의뢰인, 번호)
const SEPIA := Color("5e4326")
## 양피지: 어두운 나무판·밀랍 버튼 위 밝은 글자
const PARCHMENT := Color("dcc89a")
## 바랜 양피지: 나무판 위 보조 글자
const PARCHMENT_DIM := Color("a8916a")
## 밀랍 빨강: 강조(선택 번호, 긴급, 주 버튼 바탕)
const WAX := Color("7e2a1e")
## 청록 잉크: 반복 의뢰·완료
const TEAL := Color("2f5c55")
## 놋쇠: 자금
const BRASS := Color("b08a4a")
