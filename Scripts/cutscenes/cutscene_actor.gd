class_name CutsceneActor
extends Node2D
## 컷신 배우. 컷신 씬에서 캐릭터 그림 노드 옆(또는 부모)에 놓고 speaker_id 를 적으면,
## 컷신 재생기(Cutscene)가 그 화자의 대사를 이 배우의 머리 위에 말풍선으로 띄운다.
## 노드 위치 = 발밑.

## 대사 표 `_speaker` 열과 같은 화자 id (SpeakerData.id)
@export var speaker_id: String = ""
## 발밑에서 머리 위 말풍선 꼬리 끝까지의 오프셋 (화면 px, 위쪽이 음수)
@export var bubble_offset := Vector2(0, -150)

## 말풍선이 가리킬 머리 위 화면 좌표 (캔버스 변환 포함 — 카메라·스케일이 걸려도 맞음)
func head_screen_position() -> Vector2:
	return get_global_transform_with_canvas() * bubble_offset
