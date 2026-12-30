extends PanelContainer
## 상태 아이콘 툴팁 상자 (status_tooltip.tscn 의 루트). 칸 지도의 날씨 그림(WeatherIcon)이 쓴다 — 전투 화면은 InfoTip 을 쓴다.
## Godot 은 커스텀 툴팁을 기본 툴팁 틀(TooltipPanel — 어두운 상자) 안에 넣어서, 그대로 두면 흰 상자가 이중 틀로 보인다.
## 그래서 이 상자가 그 틀에 들어가는 순간 틀의 배경을 비워 우리 상자만 보이게 한다 (코드 리뷰 2026-12-02).
## 다른 툴팁(아이템 칸 등 글자 툴팁)은 건드리지 않는다.

## 툴팁 추가 줄 중 강조 줄(StatusInstance.highlighted_note)의 글자색. 흰 배경에서 읽히는 진한 금색.
## 예) 혈안 — 지금 레벨의 단계 줄 (홍연 2단계 2026-12-05)
@export var highlight_color: Color = Color(0.85, 0.62, 0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PARENTED and get_parent() is PopupPanel:
		get_parent().add_theme_stylebox_override("panel", StyleBoxEmpty.new())
