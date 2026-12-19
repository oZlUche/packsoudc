## MOD-439：出手所需的绝对值与百分比交集。按出手前资源与上限独立复算四个界：
## 百分比界换成定点门槛（至少 = 上限 × p ÷ 100 向上取整，至多 = 向下取整），绝对界换成定点点数；
## 零界与未设界分开记，缺资源单记。交集 = 已设各界全过，放行 = 交集 与 取反 异或（缺资源时放行 = 取反）。
class_name Mod439Bounds
extends RefCounted

const K := preload("res://core/run/mod_439/mod439_keys.gd")


## 未设 = 负数；零是有效界
static func bounds_of(c: ResourceCondition) -> Array:
	return [["min_pct", c.min_percent >= 0, c.min_percent], ["max_pct", c.max_percent >= 0, c.max_percent],
		["abs_min", c.absolute_min >= 0.0, c.absolute_min], ["abs_max", c.absolute_max >= 0.0, c.absolute_max]]


## 独立判定：{has, cur, mx, bounds: [{bound, set, limit（定点门槛，未设 = null）, ok（未设 = null）}], inter, final}
static func judge(has: bool, cur: int, mx: int, c: ResourceCondition) -> Dictionary:
	var rows: Array = []
	var inter := true
	for b in bounds_of(c):
		var row := {"bound": b[0], "set": b[1], "limit": null, "ok": null}
		if bool(b[1]) and has:
			var lim := 0
			var ok := false
			match String(b[0]):
				"min_pct":
					lim = ceili_div(mx * int(b[2]), 100)
					ok = cur >= lim
				"max_pct":
					lim = floori_div(mx * int(b[2]), 100)
					ok = cur <= lim
				"abs_min":
					lim = StatMath.from_float(float(b[2]))
					ok = cur >= lim
				_:
					lim = StatMath.from_float(float(b[2]))
					ok = cur <= lim
			row["limit"] = lim
			row["ok"] = ok
			inter = inter and ok
		rows.append(row)
	var final := c.negate
	var inter_out: Variant = null
	if has:
		final = inter != c.negate
		inter_out = inter
	return {"has": has, "cur": cur, "mx": mx, "bounds": rows, "inter": inter_out, "final": final}


static func ceili_div(a: int, b: int) -> int:
	@warning_ignore("integer_division")
	var q := a / b
	if a % b != 0 and (a > 0) == (b > 0):
		q += 1
	return q


static func floori_div(a: int, b: int) -> int:
	@warning_ignore("integer_division")
	var q := a / b
	if a % b != 0 and (a > 0) != (b > 0):
		q -= 1
	return q


## 构造项：在 [param rc] 上同时跑独立判定与宿主 can_pay，并核条件本身不改任何资源
static func check(rc: RuleContext, c: ResourceCondition) -> Dictionary:
	var before := snap(rc)
	var x := expect(rc, c)
	x["host"] = c.can_pay(rc)
	x["untouched"] = snap(rc) == before
	return x


## 双方资源快照（核只读）
static func snap(rc: RuleContext) -> Array:
	return [rc.owner.resources.snapshot(), rc.opponent().resources.snapshot()]


## 按检查方此刻的资源独立判定
static func expect(rc: RuleContext, c: ResourceCondition) -> Dictionary:
	var who := rc.side_of(c.on_self)
	var has := who != null and who.resources.has(c.resource_key)
	return judge(has, who.resources.current(c.resource_key) if has else 0, who.resources.maximum(c.resource_key) if has else 0, c)


## 实战账：探针记的每次检查 → 与日志里紧接着的发动 / 跳过对照。{rows, bad}
static func ledger(trace: BattleTrace, book: Array) -> Dictionary:
	var rows: Array = []
	for b in book:
		var row: Dictionary = (b as Dictionary).duplicate(true)
		row["outcome"] = "none"
		row["spent"] = {}
		row["by"] = ""
		var bad: Array = []
		if bool(row["final"]) != bool(row["host"]):
			bad.append("final")
		if not bool(row["untouched"]):
			bad.append("touched")
		for i in range(int(row["mark"]), trace.entries.size()):
			var e: Dictionary = trace.entries[i]
			var k := String(e["kind"])
			if (k == BattleTrace.RULE_FIRE or k == BattleTrace.RULE_SKIP) and int(e["side"]) == int(row["side"]) and int((e["data"] as Dictionary).get("order", -1)) == int(row["order"]):
				var d: Dictionary = e["data"]
				row["outcome"] = "fire" if k == BattleTrace.RULE_FIRE else String(d.get("reason", "skip"))
				row["spent"] = d.get("spent", {})
				var by: Variant = d.get("cost", {})
				row["by"] = String((by as Dictionary).get("cost", "")) if by is Dictionary else ""
				break
		if not bool(row["host"]) and row["outcome"] == "fire":
			bad.append("fired_on_refuse")
		row["bad"] = bad
		rows.append(row)
	return {"rows": rows, "bad": rows.filter(func(r: Dictionary) -> bool: return not (r["bad"] as Array).is_empty())}


## 明细：开关关了只给开关结果
static func detail(rc: RuleContext, c: ResourceCondition, raw: Variant = {}) -> Dictionary:
	var k := K.resolve(raw)
	if not bool(k["on"]):
		return k
	var out := check(rc, c)
	out.merge(k)
	return out
