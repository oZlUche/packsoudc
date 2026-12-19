## MOD-479：宿主 StatMath 与独立复算逐项对照，及连乘轴「逐步定点」与「只在末端取整」的首差。
## 明细关时只算宿主值，不记行。
class_name Mod479Chain
extends RefCounted

const R := preload("res://core/run/mod_479/mod479_ref.gd")

var cfg: Dictionary
var rows: Array = []


func _init(raw: Variant = {}) -> void:
	cfg = Mod479Keys.resolve(raw)


func _on() -> bool:
	return bool(cfg.on)


## op: mul / div / to_int / from_percent；返回宿主值
func ask(op: String, a: int, b: int = 0) -> int:
	var host := 0
	var own := {}
	match op:
		"mul":
			host = StatMath.mul(a, b)
			own = R.mul(a, b)
		"div":
			host = StatMath.div(a, b)
			own = R.div(a, b)
		"to_int":
			host = StatMath.to_int(a)
			own = R.to_int(a)
		"from_percent":
			host = StatMath.from_percent(a)
			own = R.from_percent(a)
	if _on():
		rows.append({"op": op, "a": a, "b": b, "host": host, "own": own.v, "way": own.way, "r": own.r, "den": own.den,
			"safe": R.safe(a, b) if op != "to_int" and op != "from_percent" else true})
	return host


func first_diff() -> Dictionary:
	for r in rows:
		if (r as Dictionary).host != (r as Dictionary).own:
			return r
	return {}


## 连乘轴：宿主 StatAxes.factor（逐层 mul / 负层再 div）对照只在末端取整的精确值。
## 正层 n：round(per^n / 100^(n-2))，per 为步长百分数；负层 n：round(100^(n+2) / per^n)。
## 在 int64 内能精确算的层数：正 0..9，负 1..7
static func compound_exact(per: int, stacks: int) -> int:
	if stacks == 0:
		return R.ONE
	var n := absi(stacks)
	var p := 1
	for _i in n:
		p *= per
	var h := 1
	if stacks > 0:
		for _i in n - 2:
			h *= 100
		if n == 1:
			return per * 100
		return R.round_div(p, h).v
	for _i in n + 2:
		h *= 100
	return R.round_div(h, p).v


## 一条轴逐层：[{stacks, host, exact, d}]，d = host − exact
static func compound_table(axis: StringName, from: int, to: int) -> Array:
	var per := int(StatAxes.step_of(axis))
	var out: Array = []
	for s in range(from, to + 1):
		var h := StatAxes.factor(axis, s)
		var e := compound_exact(per, s)
		out.append({"stacks": s, "host": h, "exact": e, "d": h - e})
	return out


## 加算百分比轴逐层：宿主走浮点（from_float(stacks × step / 100)），独立账走整数（stacks × step × 100）
static func percent_table(axis: StringName, from: int, to: int) -> Array:
	var step100 := roundi(StatAxes.step_of(axis) * 100.0)
	var out: Array = []
	for s in range(from, to + 1):
		var own := maxi(0, R.ONE + s * step100)
		out.append({"stacks": s, "host": StatAxes.factor(axis, s), "own": own})
	return out
