## MOD-479：定点运算的独立复算。只用整数商余：先取绝对值的商 q 与余 r，再按 2r 与除数比大小定舍入
## （2r > d 进位、2r == d 半单位远离零进位、2r < d 舍去），符号最后补。不调 StatMath。
class_name Mod479Ref
extends RefCounted

const ONE := 10_000
## 安全量级：|a × b| 不超过 int64 上限（2^63 - 1）
const SAFE := 9_223_372_036_854_775_807


## num / den，半单位远离零；返回 {v, q, r, den, way}。den 为 0 时 way = "zero_den"、v = 0
static func round_div(num: int, den: int) -> Dictionary:
	if den == 0:
		return {"v": 0, "q": 0, "r": 0, "den": 0, "way": "zero_den"}
	var n := absi(num)
	var d := absi(den)
	@warning_ignore("integer_division")
	var q := n / d
	var r := n - q * d
	var way := "exact"
	if r != 0:
		if 2 * r > d:
			way = "up"
		elif 2 * r == d:
			way = "half"
		else:
			way = "down"
	var mag := q + (1 if way == "up" or way == "half" else 0)
	var neg := (num < 0) != (den < 0)
	return {"v": -mag if neg and mag != 0 else mag, "q": q, "r": r, "den": d, "way": way}


static func mul(a: int, b: int) -> Dictionary:
	return round_div(a * b, ONE)


static func div(a: int, b: int) -> Dictionary:
	return round_div(a * ONE, b)


static func to_int(v: int) -> Dictionary:
	return round_div(v, ONE)


static func from_percent(p: int) -> Dictionary:
	return round_div(ONE * p, 100)


static func safe(a: int, b: int) -> bool:
	if a == 0 or b == 0:
		return true
	@warning_ignore("integer_division")
	var lim := SAFE / absi(b)
	return absi(a) <= lim
