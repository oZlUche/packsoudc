## MOD-430：状态携带的属性轴随层数增减。
## 只读分解一条轴：直接层（axes[0]）、系统层（axes[1]）、每个状态「实际层数 × 每层带的轴层」，独立求合计，
## 再按轴表独立算因子 / 固定值，与 CombatantRuntime.axis_total、StatAxes.factor 及最终属性对照。
class_name Mod430Share
extends RefCounted

const K := preload("res://core/run/mod_430/mod430_keys.gd")


## 分解：{direct, system, carried: [{buff, stacks, per, part}], carried_sum, total, host_total}
static func split(rt: CombatantRuntime, axis: StringName) -> Dictionary:
	var pair: Array = rt.axes.get(axis, [0, 0])
	var carried: Array = []
	var sum := 0
	for b in rt.buffs:
		var per := 0
		for a in b.def.axes:
			if a != null and (a as BuffAxis).axis == axis:
				per += (a as BuffAxis).stacks
		if per == 0:
			continue
		carried.append({"buff": String(b.def.id), "stacks": b.stacks, "per": per, "part": per * b.stacks})
		sum += per * b.stacks
	var total := int(pair[0]) + int(pair[1]) + sum
	return {"direct": int(pair[0]), "system": int(pair[1]), "carried": carried, "carried_sum": sum, "total": total,
		"host_total": rt.axis_total(axis), "same": total == rt.axis_total(axis)}


## 独立算因子（浮点）：复合轴 = (步长 / 100) 的 |n| 次方，负层取倒数；百分比轴 = 1 + n × 步长 / 100（不低于 0）
static func factor_of(axis: StringName, n: int) -> float:
	var step := StatAxes.step_of(axis)
	if StatAxes.is_compound(axis):
		var f := pow(step / 100.0, absi(n))
		return f if n >= 0 else 1.0 / f
	return maxf(0.0, 1.0 + n * step / 100.0)


## 定点逐层复刻（独立整数算，不调宿主）：复合轴每层 × 每层步长（四舍五入到定点），负层取倒数（四舍五入）；
## 百分比轴 = 1 + n × 步长%，低于 0 钳在 0。返回 {value, raw（钳位前，复合轴同 value）, clamped}
static func factor_fixed(axis: StringName, n: int) -> Dictionary:
	var one := StatMath.ONE
	var step := StatAxes.step_of(axis)
	if StatAxes.is_compound(axis):
		var per := roundi(step * float(one) / 100.0)
		var f := one
		for _i in absi(n):
			f = _round_div(f * per, one)
		if n < 0:
			f = _round_div(one * one, maxi(1, f))
		return {"value": f, "raw": f, "clamped": false}
	var raw := one + roundi(n * step * float(one) / 100.0)
	return {"value": maxi(0, raw), "raw": raw, "clamped": raw < 0}


## 非负整数四舍五入除法
static func _round_div(a: int, b: int) -> int:
	@warning_ignore("integer_division")
	return (a + b / 2) / b


## 与宿主因子比：定点复刻须逐位相等（不设容差）；逐层取整造成的偏移另记为与浮点理论值的定点差（只记），钳位单列
static func factor_check(axis: StringName, n: int) -> Dictionary:
	var fx := factor_fixed(axis, n)
	var host := StatAxes.factor(axis, n)
	var mine := factor_of(axis, n)
	return {"mine": mine, "host": StatMath.to_float(host), "host_fp": host, "fixed": fx["value"], "exact": int(fx["value"]) == host,
		"round_gap": host - StatMath.from_float(mine), "clamped": fx["clamped"], "ok": int(fx["value"]) == host}


## 某件道具某项属性的最终值，与「去掉这条轴的值 × 独立因子」比。base_value 是同一件在合计为 0 时的值。
## 定点：want_fp = 基础定点 × 复刻因子（四舍五入）须逐位相等；浮点理论值只作参考，记定点差
static func final_check(rt: CombatantRuntime, uid: int, key: StringName, axis: StringName, base_value: float) -> Dictionary:
	var n := int(split(rt, axis)["total"])
	var got_fp := rt.item_stat(uid, key)
	var fx := factor_fixed(axis, n)
	var want_fp := _round_div(StatMath.from_float(base_value) * int(fx["value"]), StatMath.ONE)
	var want := base_value * factor_of(axis, n)
	return {"total": n, "got": StatMath.to_float(got_fp), "want": want, "got_fp": got_fp, "want_fp": want_fp,
		"float_gap": got_fp - StatMath.from_float(want), "clamped": fx["clamped"], "ok": got_fp == want_fp}


## 定义快照：每个状态定义的轴（不应被运行时改写）
static func def_snapshot(defs: Array) -> Array:
	var out: Array = []
	for d in defs:
		var row: Array = []
		for a in (d as BuffDef).axes:
			row.append([String((a as BuffAxis).axis), (a as BuffAxis).stacks])
		out.append([String((d as BuffDef).id), row])
	return out


static func detail(rt: CombatantRuntime, axis: StringName, raw: Variant = {}) -> Dictionary:
	var k := K.resolve(raw)
	if not k["on"]:
		return k
	var s := split(rt, axis)
	s["on"] = true
	return s
