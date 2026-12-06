@tool
class_name DeckTopRule
extends KeywordRule
## 섞은 뒤 덱 맨 위로: 이 규칙이 있는 키워드가 붙은 카드는 전투 시작과 덱을 다시 섞을 때마다
## 덱 맨 위(먼저 뽑히는 쪽)로 올라간다. 예) 개전 (홍연 1단계 2026-12-04, 광기의 문턱 계열)
## 손패·버린 더미·제외 더미에 있는 카드는 건드리지 않는다.


func goes_on_top() -> bool:
	return true
