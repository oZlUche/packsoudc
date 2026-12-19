## MOD-477：缺失属性、默认基础值与显式零。
## 原 StatSet：ensure 缺键时按 BattleStats.default_base 建（haste 1.0、暴击率 0.10、暴击伤害 1.5，其余 0）；set_base 覆盖不累加；
## total_of 有键 = 基础 ×（1 + 乘算之和，不低于 0）+ 加算，缺键 = 默认基础非 0 时返回它、否则返回回退值；percent_factor 缺键 = 1；
## erase 删键；clone 逐项复制。StatModifier.apply_to：次数 ≤ 0 或数值 0 不动（不建键），否则 ensure 后乘算加百分比 × 次数、加算加定点 × 次数。
## 这里用自己的整数表重算同样的规矩，逐步比键是否存在、键序、基础 / 加算 / 乘算、两种回退下的读数与乘算因子；
## 每步读之前和读之后各记一次键表，核读不建键；副本两边各自改，核不串改。固定倍率，不重测 MOD-286 的乘加顺序；只读，不改宿主。
class_name Mod477Presence
extends RefCounted

const ONE := 10000
const KEYS := [&"haste", &"crit_chance", &"crit_damage", &"damage", &"stamina_cost"]
## 自己记的默认基础（定点）
const DEFAULTS := {&"haste": 10000, &"crit_chance": 1000, &"crit_damage": 15000}
const NEG := -7


# ---------- 自己的整数表 ----------

static func _round(a: int, b: int) -> int:
	var p := a * b
	@warning_ignore("integer_division")
	return (p + ONE / 2) / ONE if p >= 0 else -((-p + ONE / 2) / ONE)


static func m_total(m: Dictionary, key: StringName, fallback: int) -> int:
	if not m.has(key):
		var d := int(DEFAULTS.get(key, 0))
		return d if d != 0 else fallback
	var e: Array = m[key]
	return _round(int(e[0]), maxi(0, ONE + int(e[2]))) + int(e[1])


static func m_factor(m: Dictionary, key: StringName) -> int:
	return maxi(0, ONE + int((m[key] as Array)[2])) if m.has(key) else ONE


static func _m_ensure(m: Dictionary, key: StringName) -> Array:
	if not m.has(key):
		m[key] = [int(DEFAULTS.get(key, 0)), 0, 0]
	return m[key]


static func _fix(v: float) -> int:
	return roundi(v * ONE)


static func m_apply(m: Dictionary, op: Array) -> void:
	var key := StringName(String(op[1]))
	match String(op[0]):
		"base":
			_m_ensure(m, key)[0] = _fix(float(op[2]))
		"ensure":
			_m_ensure(m, key)
		"erase":
			m.erase(key)
		"mod":
			var amount := float(op[3])
			var times := int(op[4])
			if times <= 0 or amount == 0.0:
				return
			var e := _m_ensure(m, key)
			if String(op[2]) == "mult":
				e[2] = int(e[2]) + _fix(amount / 100.0) * times
			else:
				e[1] = int(e[1]) + _fix(amount) * times


static func m_keys(m: Dictionary) -> Array:
	var k: Array = m.keys().map(func(x: StringName) -> String: return String(x))
	k.sort()
	return k


static func m_clone(m: Dictionary) -> Dictionary:
	var c := {}
	for k: StringName in m:
		c[k] = (m[k] as Array).duplicate()
	return c


# ---------- 原入口 ----------

static func r_apply(s: StatSet, op: Array) -> void:
	var key := StringName(String(op[1]))
	match String(op[0]):
		"base":
			s.set_base(key, StatMath.from_float(float(op[2])))
		"ensure":
			s.ensure(key)
		"erase":
			s.erase(key)
		"mod":
			var mode := StatModifier.Mode.MULT if String(op[2]) == "mult" else StatModifier.Mode.ADD
			StatModifier.make(key, mode, float(op[3])).apply_to(s, int(op[4]))


static func r_keys(s: StatSet) -> Array:
	return s.keys().map(func(x: Variant) -> String: return String(x))


## 一份读数：先记键表，再读所有项，再记一次键表
static func r_snap(s: StatSet) -> Dictionary:
	var before := r_keys(s)
	var has_before: Array = KEYS.map(func(k: StringName) -> bool: return s.has(k))
	var vals := {}
	for k: StringName in KEYS:
		var e: Variant = null
		if s.has(k):
			var v := s.ensure(k)     # 已存在，不会新建
			e = [v.base, v.flat, v.percent]
		vals[String(k)] = [s.has(k), s.total_of(k), s.total_of(k, NEG), s.percent_factor(k), s.total_int_of(k, NEG), e]
	var after := r_keys(s)
	var has_after: Array = KEYS.map(func(k: StringName) -> bool: return s.has(k))
	return {"keys": after, "vals": vals, "read_made": before != after or has_before != has_after}


static func m_snap(m: Dictionary) -> Dictionary:
	var vals := {}
	for k: StringName in KEYS:
		var e: Variant = null
		if m.has(k):
			e = (m[k] as Array).duplicate()
		vals[String(k)] = [m.has(k), m_total(m, k, 0), m_total(m, k, NEG), m_factor(m, k), StatMath.to_int(m_total(m, k, NEG)), e]
	return {"keys": m_keys(m), "vals": vals, "read_made": false}


# ---------- 情形 ----------

## 每步：[目标 a|b, 操作…]；["clone"] 从 a 复制出 b
static func scenes() -> Array:
	return [
		{"name": "缺键读取", "ops": [["a", "read", ""]]},
		{"name": "负回退", "ops": [["a", "read", ""], ["a", "base", "damage", 3.0], ["a", "erase", "damage"]]},
		{"name": "显式零", "ops": [["a", "base", "damage", 0.0], ["a", "base", "haste", 0.0], ["a", "base", "crit_chance", 0.0], ["a", "base", "stamina_cost", 0.0]]},
		{"name": "只有乘算", "ops": [["a", "mod", "damage", "mult", 50.0, 1], ["a", "mod", "haste", "mult", 20.0, 1], ["a", "mod", "crit_chance", "mult", 50.0, 1],
			["a", "mod", "stamina_cost", "mult", -30.0, 1], ["a", "mod", "crit_damage", "mult", -150.0, 1]]},
		{"name": "重复覆盖基础", "ops": [["a", "base", "damage", 5.0], ["a", "mod", "damage", "add", 2.0, 1], ["a", "base", "damage", 8.0], ["a", "base", "haste", 1.5], ["a", "base", "haste", 0.8]]},
		{"name": "零次应用", "ops": [["a", "mod", "damage", "add", 4.0, 0], ["a", "mod", "haste", "mult", 10.0, -1], ["a", "mod", "crit_chance", "add", 0.0, 3]]},
		{"name": "固定倍率", "ops": [["a", "base", "damage", 10.0], ["a", "mod", "damage", "mult", 10.0, 3], ["a", "mod", "damage", "add", 1.5, 3],
			["a", "mod", "crit_chance", "add", 0.05, 2], ["a", "mod", "crit_damage", "add", 0.25, 2], ["a", "mod", "stamina_cost", "mult", -20.0, 2]]},
		{"name": "删后重建", "ops": [["a", "mod", "haste", "mult", 30.0, 1], ["a", "mod", "haste", "add", 0.2, 1], ["a", "erase", "haste"],
			["a", "mod", "haste", "mult", 10.0, 1], ["a", "base", "crit_damage", 2.0], ["a", "erase", "crit_damage"], ["a", "ensure", "crit_damage"]]},
		{"name": "副本不串改", "ops": [["a", "base", "damage", 6.0], ["a", "mod", "haste", "mult", 25.0, 1], ["a", "clone"],
			["a", "mod", "damage", "add", 2.0, 1], ["b", "mod", "haste", "mult", 25.0, 1], ["b", "erase", "damage"], ["a", "mod", "crit_chance", "add", 0.1, 1],
			["b", "base", "stamina_cost", 0.0]]},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


static func run(sc: Dictionary) -> Dictionary:
	var ra := StatSet.new()
	var rb: StatSet = null
	var ma := {}
	var mb: Variant = null
	var steps: Array = []
	var bad: Array = []
	for op: Array in sc["ops"]:
		var who := String(op[0])
		var rest := op.slice(1)
		if String(rest[0]) == "clone":
			rb = ra.clone()
			mb = m_clone(ma)
		elif String(rest[0]) != "read":
			if who == "a":
				r_apply(ra, rest)
				m_apply(ma, rest)
			else:
				r_apply(rb, rest)
				m_apply(mb, rest)
		var row := {"op": "%s:%s" % [who, " ".join(rest.map(func(x: Variant) -> String: return str(x)))],
			"a": r_snap(ra), "ma": m_snap(ma)}
		if rb != null:
			row["b"] = r_snap(rb)
			row["mb"] = m_snap(mb)
		for side: String in ["a", "b"]:
			if not row.has(side):
				continue
			var r: Dictionary = row[side]
			var e: Dictionary = row["m" + side]
			if r["read_made"]:
				bad.append("%s %s：读操作建了键" % [row["op"], side])
			if r["keys"] != e["keys"]:
				bad.append("%s %s：键序 %s != %s" % [row["op"], side, r["keys"], e["keys"]])
			for k: String in r["vals"]:
				if str(r["vals"][k]) != str(e["vals"][k]):
					bad.append("%s %s.%s：%s != %s" % [row["op"], side, k, r["vals"][k], e["vals"][k]])
		steps.append(row)
	return {"name": sc["name"], "steps": steps, "bad": bad}


static func look(cfg: Mod477Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod477Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run(s))
	return {"rows": rows}
