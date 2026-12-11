class_name Loc
extends RefCounted
## 언어별 글 묶음(`{"ko": ..., "en": ...}`)에서 지금 언어의 글을 고르는 도우미.
## 데이터 리소스(카드·상태 등)가 글을 이 묶음으로 들고, 화면에 보일 때 `Loc.pick` 으로 읽는다.

## 켜면 지금 언어가 ko 가 아니고 그 언어 글이 없을 때 한국어 대신 가짜 긴 글을 돌려준다 (UI 넘침 확인용).
## 실행 인자 `--loc-pseudo` 로 켜는 건 GameSettings 담당.
static var pseudo := false

## 가짜 글 채움 문자열 (결정적). 필요한 길이만큼 반복해서 자른다.
const _FILLER := "Lorem ipsum dolor sit amet consectetur adipiscing elit "


## 묶음에서 지금 언어의 글을 고른다.
## 찾는 순서: 전체 locale(en_US) → 앞 2글자(en) → ko → "". 빈 문자열은 없는 것으로 친다.
static func pick(texts: Dictionary) -> String:
	var locale := TranslationServer.get_locale()
	var keys: Array[String] = [locale, locale.substr(0, 2)]
	for key in keys:
		var text := _text_of(texts, key)
		if text != "":
			return text
	var ko := _text_of(texts, "ko")
	# 한국어가 아닌 언어에서 번역이 빠졌으면 pseudo 모드에서 눈에 띄는 가짜 글로 바꾼다
	if pseudo and ko != "" and locale.substr(0, 2) != "ko":
		return _pseudo_text(ko.length() * 2)
	return ko


## 각 원소가 묶음인 목록을 지금 언어 글 목록으로 바꾼다.
static func pick_list(items: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for item in items:
		# 묶음(Dictionary)이 아닌 원소는 빈 글로 친다
		out.append(pick(item) if item is Dictionary else "")
	return out


## 한국어(필수)와 영어(선택)로 묶음을 만든다. 빈 칸은 넣지 않는다.
static func make(ko: String, en: String = "") -> Dictionary:
	var out := {}
	if ko != "":
		out["ko"] = ko
	if en != "":
		out["en"] = en
	return out


## 묶음에서 진짜 문자열만 꺼낸다 (null 등 다른 타입은 "" — str(null) 이 "<null>" 이 되는 것을 막음).
static func _text_of(texts: Dictionary, key: String) -> String:
	var value: Variant = texts.get(key)
	return String(value) if value is String or value is StringName else ""


## 길이 `length` 의 가짜 글 "⟦...⟧" (괄호 포함 최소 4글자).
static func _pseudo_text(length: int) -> String:
	var body := ""
	while body.length() < length:
		body += _FILLER
	return "⟦" + body.substr(0, maxi(length, 2)) + "⟧"
