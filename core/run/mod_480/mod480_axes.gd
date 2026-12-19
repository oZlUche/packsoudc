## MOD-480：三条区间条件的独立判定。只看事实表 {steps, bracket（缺 = 没接段位）, band, eroded}，
## 自己算侵蚀深度与每条的合法范围，不调 StepsWithin / BracketWithin / ErosionDepthWithin 的 check。
class_name Mod480Axes
extends RefCounted


## 侵蚀深度：没开始（eroded < 0）或点还没被侵蚀（band > eroded）= -1，否则 eroded - band
static func depth(facts: Dictionary) -> int:
	var e := int(facts.get("eroded", -1))
	var b := int(facts.get("band", 0))
	if e < 0 or b > e:
		return -1
	return e - b


## 一条条件的现值（段位缺 = -1）
static func value(kind: String, facts: Dictionary) -> int:
	match kind:
		"steps":
			return int(facts.get("steps", 0))
		"bracket":
			return int(facts.bracket) if facts.has("bracket") else -1
		"depth":
			return depth(facts)
	return 0


## 区间判定：max < 0 = 不封顶；段位另要求现值 >= 0（没段位永远不满足）
static func passes(spec: Dictionary, facts: Dictionary) -> bool:
	var v := value(String(spec.kind), facts)
	var lo := int(spec.get("min", 0))
	var hi := int(spec.get("max", -1))
	if String(spec.kind) == "bracket" and v < 0:
		return false
	return v >= lo and (hi < 0 or v <= hi)


## 合法范围文本：[lo, hi] 或 [lo, +inf)；反向区间（hi 在 0..lo-1）标 empty
static func range_of(spec: Dictionary) -> String:
	var lo := int(spec.get("min", 0))
	var hi := int(spec.get("max", -1))
	if hi < 0:
		return "[%d, inf)" % lo
	if hi < lo:
		return "empty"
	return "[%d, %d]" % [lo, hi]


## 首个不过的下标；都过 -1
static func first_fail(specs: Array, facts: Dictionary) -> int:
	for i in specs.size():
		if not passes(specs[i], facts):
			return i
	return -1
