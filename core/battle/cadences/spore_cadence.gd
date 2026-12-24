## GARDENER-04【菌灵】的发射节奏：每 [member CooldownCadence.seconds] 秒一轮，一轮 [member burst] 发、发与发隔 [member gap] 秒（不吃急速）。
## 种子让头一轮只等一半；伏击在蓄好之后再等 [member wait] 秒，这段时间里由 [SporeAmbushCadence] 抢先
class_name SporeCadence
extends CooldownCadence

## 这一轮下一发是第几发（0 起）
const NEXT := &"spore_next"
## 刚打的这一发是第几发
const FIRED := &"spore_fired"

@export var burst: int = 1
@export var gap: float = 0.2
@export var wait: float = 0.0
@export var sprout: bool = false


func next_time(ctx: RuleContext, now: int) -> int:
	var st := ctx.state()
	if not st.has(READY_AT):
		var first := _duration(ctx)
		if sprout:
			first = roundi(first * 0.5)
		st[READY_AT] = now + first + StatMath.from_float(wait)
	return int(st[READY_AT])


func commit(ctx: RuleContext, now: int) -> void:
	var st := ctx.state()
	var i := int(st.get(NEXT, 0))
	st[FIRED] = i
	if i < burst - 1:
		st[NEXT] = i + 1
		st[READY_AT] = now + StatMath.from_float(gap)
	else:
		st[NEXT] = 0
		st[READY_AT] = now + maxi(MIN_PERIOD, _duration(ctx) - StatMath.from_float(gap) * (burst - 1))


func estimated_hz(stats: StatSet) -> float:
	return super(stats) * burst
