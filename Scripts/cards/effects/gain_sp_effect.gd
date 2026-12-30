@tool
class_name GainSpEffect
extends CardEffect
## SP 얻기 효과. 대상의 SP 가 floor(amount × 배율) 만큼 오른다.
## 최대 SP 를 넘어도 된다 — 넘친 SP 는 그 유닛의 다음 차례 시작(SP 가득 회복)에 최대 SP 로 돌아간다
## (소비 아이템과 같은 규칙). 0 아래로는 내려가지 않는다. 배율 0 이하면 아무것도 안 함.
## 예) 사혈: HP 10 소모 → SP +1 (target SELF) / 문턱: SP — 수치만큼 SP (홍연 1단계 2026-12-04)

## 얻을 SP
@export var amount: int = 1
## 배율 (비우면 1). 예) 상태 수치
@export var multiplier: ValueSource


func add_numbers(ctx: EffectContext, out: CardNumbers) -> void:
	var change := floori(amount * scale_of(ctx, multiplier)) if ctx else (amount if multiplier == null else 0)
	if change != 0:
		out.add(CardNumbers.Kind.SP, "%+d" % change)


func apply(ctx: EffectContext) -> void:
	var mult := scale_of(ctx, multiplier)
	if mult <= 0.0:
		return
	var change := floori(amount * mult)
	if change == 0:
		return
	for t in resolve_targets(ctx):
		t.sp = maxi(0, t.sp + change)
