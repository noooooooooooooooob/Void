class_name HandLayout
extends RefCounted
## 손패 배치 계산 (모두 static, 화면 없이 계산만). 전투 화면(BattleScreen)의 손패가 쓴다.
## 드로우 연출 설계 docs/superpowers/specs/2026-12-09-card-draw-animation-design.md:
##   - 카드는 가운데 정렬로 한 줄, 간격 gap. 손패 폭을 넘으면 간격을 줄여 겹친다
##   - 손패를 다시 그릴 때 카드 노드를 지우지 않고 새 손패와 순서대로 짝짓는다 (짝 없는 새 카드 = 뽑힌 카드)


## count 장을 width 폭에 놓을 때 카드마다 왼쪽 x (손패 영역 기준, 왼쪽 → 오른쪽).
## 전체 폭(count × card_w + 사이 간격)이 width 이하면 가운데 정렬·간격 gap,
## 넘으면 첫 카드 x = 0, 마지막 카드 오른쪽 끝 = width 가 되게 간격을 줄인다 (음수 간격 = 겹침).
## dot 을 주면 자리를 그 배수로 맞춘다 (픽셀 아트의 한 점 = 3px. 어긋나면 카드 픽셀이 반 칸씩 밀려 보인다).
static func xs(count: int, card_w: float, width: float, gap: float, dot := 0.0) -> Array[float]:
	var out: Array[float] = []
	if count <= 0:
		return out
	var total := count * card_w + (count - 1) * gap
	var start := (width - total) / 2.0
	var step := card_w + gap
	if total > width and count > 1:
		start = 0.0
		step = (width - card_w) / (count - 1)
	for i in count:
		out.append(snappedf(start + i * step, dot))
	return out


## new 의 칸마다 짝지은 old 번호 (없으면 −1). old 를 앞에서부터 한 번만 훑는다:
## new[i] 마다 지금 위치부터 같은 값을 찾으면 짝짓고 그 다음 칸으로 넘어가고, 못 찾으면 −1 (위치 그대로).
## 같은 카드가 여러 장이어도 순서대로 짝지어진다 (타격 ×2 중 하나를 쓰면 남은 한 장은 그대로).
static func pair_up(old: Array, new: Array) -> Array[int]:
	var out: Array[int] = []
	var j := 0
	for item in new:
		var k := old.find(item, j)
		if k < 0:
			out.append(-1)
		else:
			out.append(k)
			j = k + 1
	return out
