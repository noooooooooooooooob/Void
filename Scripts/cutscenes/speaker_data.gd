@tool
class_name SpeakerData
extends Resource
## 컷신 대사의 화자 한 명. dialogue/speakers/<id>.tres 로 저장된다.
## 컷신 재생기가 대사 표의 화자 id 로 이 데이터를 찾아 이름 키와 초상화를 얻는다.

## 화자 폴더
const DIR := "res://dialogue/speakers/"

## 대사 표(CSV)의 _speaker 열에 적는 id
@export var id: String
## 이름 번역 키 (예: NAME_HERO). dialogue/names.csv 에 있다.
@export var name_key: String
## 표정 → 초상화. 키 ""(빈 문자열)는 기본 표정. 비우면 초상화 없이 이름만 나온다.
@export var portraits: Dictionary[String, Texture2D] = {}


## 초상화가 하나라도 있는지
func has_portrait() -> bool:
	return not portraits.is_empty()


## 표정에 맞는 초상화. 없는 표정이면 기본("") → 아무 첫 그림 → null 순서로 대신한다.
func portrait_for(expression: String) -> Texture2D:
	if portraits.has(expression):
		return portraits[expression]
	if portraits.has(""):
		return portraits[""]
	for key in portraits:
		return portraits[key]
	return null


## dir 폴더에서 id 가 같은 화자를 찾는다. 파일 이름이 아니라 파일 안의 id 로 비교한다. 없으면 null.
static func find(dir: String, id: String) -> SpeakerData:
	for path in ResDir.tres_paths(dir):
		var s := load(path) as SpeakerData
		if s and s.id == id:
			return s
	return null
