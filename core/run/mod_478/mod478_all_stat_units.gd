## MOD-478：「所有属性 +N%」修饰里的百分比与百分点（只读核对，不改 [BattleStats] / [StatModifier] / 内容系数）。
##
## 预期键表（本卡独立写下，不读 BattleStats 的常量）：
##   伤害、速度、生命上限、耐力上限、耐力回复、生命回复 —— 乘算，amount = N（百分比，终值 ×(1+N%)）
##   暴击率、暴击伤害 —— 加算，amount = N/100（百分点，终值 + N 个百分点）
## 核：列表（键、模式、单位、数量、无重复）；施加到一份属性集上的终值（独立按定点四舍五入复算）、作用次数、未列键不动；
## 改值（set_all_stats）与直接生成逐条一致；改列表不回头影响已施加的属性集；两份独立列表互不牵连
class_name Mod478AllStatUnits
extends RefCounted

const MULT_KEYS: Array[StringName] = [&"damage", &"haste", &"max_hp", &"max_stamina", &"regen_stamina", &"regen_hp"]
const POINT_KEYS: Array[StringName] = [&"crit_chance", &"crit_damage"]
## 暴击两项的默认基础（本卡独立写下：暴击率 10%、暴击伤害 150%；速度单位元 1）
const DEFAULTS := {&"haste": 1.0, &"crit_chance": 0.10, &"crit_damage": 1.5}
const ONE := 10000


static func expected(pct: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in MULT_KEYS:
		out.append({"stat": k, "mode": StatModifier.Mode.MULT, "amount": pct, "unit": "percent"})
	for k in POINT_KEYS:
		out.append({"stat": k, "mode": StatModifier.Mode.ADD, "amount": pct / 100.0, "unit": "point"})
	return out


## 一串修饰对不对得上预期键表
static func check_list(mods: Array, pct: float) -> Dictionary:
	var want := expected(pct)
	var rows: Array[Dictionary] = []
	var probs: Array[String] = []
	var seen := {}
	for m in mods:
		var sm := m as StatModifier
		if seen.has(sm.stat):
			probs.append("dup:%s" % sm.stat)
		seen[sm.stat] = true
	if mods.size() != want.size():
		probs.append("count:%d" % mods.size())
	for w in want:
		var hit: StatModifier = null
		for m in mods:
			if (m as StatModifier).stat == w["stat"]:
				hit = m
				break
		var row := {"stat": String(w["stat"]), "unit": w["unit"], "want_mode": int(w["mode"]), "want_amount": float(w["amount"]),
			"mode": -1, "amount": NAN, "ok": false}
		if hit == null:
			probs.append("missing:%s" % w["stat"])
		else:
			row["mode"] = int(hit.mode)
			row["amount"] = hit.amount
			row["ok"] = int(hit.mode) == int(w["mode"]) and is_equal_approx(hit.amount, float(w["amount"]))
			if not row["ok"]:
				probs.append("value:%s" % w["stat"])
		rows.append(row)
	for k in seen:
		if not MULT_KEYS.has(k) and not POINT_KEYS.has(k):
			probs.append("extra:%s" % k)
	return {"rows": rows, "problems": probs, "ok": probs.is_empty()}


static func _fp(v: float) -> int:
	return roundi(v * ONE)


static func _mulfp(a: int, b: int) -> int:
	var p := a * b
	@warning_ignore("integer_division")
	return (p + ONE / 2) / ONE if p >= 0 else -((-p + ONE / 2) / ONE)


## 独立复算：属性集 [param base]（键 → 小数基础值；没写的按默认）上把 +[param pct]% 施加 [param times] 次后每个键的终值（定点）
static func want_totals(base: Dictionary, pct: float, times: int = 1) -> Dictionary:
	var out := {}
	for k in MULT_KEYS + POINT_KEYS:
		var b := _fp(float(base.get(k, DEFAULTS.get(k, 0.0))))
		if MULT_KEYS.has(k):
			var per := _fp(pct / 100.0)
			out[k] = _mulfp(b, maxi(0, ONE + per * times))
		else:
			out[k] = b + _fp(pct / 100.0) * times
	return out


## 实际施加：新建属性集，按 [param base] 设基础值，再把 [param mods] 每条 apply_to(times)；返回属性集与每键被施加了几条
static func apply(mods: Array, base: Dictionary, times: int = 1) -> Dictionary:
	var s := StatSet.new()
	for k in base:
		s.set_base(StringName(k), _fp(float(base[k])))
	var hits := {}
	for m in mods:
		var sm := m as StatModifier
		sm.apply_to(s, times)
		hits[sm.stat] = int(hits.get(sm.stat, 0)) + 1
	return {"set": s, "hits": hits}


## 核一次施加：八项终值、每项作用次数、未列键（[param base] 里别的键）不动
static func check_apply(mods: Array, base: Dictionary, pct: float, times: int = 1) -> Dictionary:
	var a := apply(mods, base, times)
	var s: StatSet = a["set"]
	var want := want_totals(base, pct, times)
	var rows: Array[Dictionary] = []
	var probs: Array[String] = []
	for k in MULT_KEYS + POINT_KEYS:
		var got := s.total_of(k)
		var row := {"stat": String(k), "want": int(want[k]), "got": got, "hits": int(a["hits"].get(k, 0)), "created": s.has(k)}
		row["ok"] = got == int(want[k]) and int(row["hits"]) == 1
		if not row["ok"]:
			probs.append(String(k))
		rows.append(row)
	for k in base:
		var key := StringName(k)
		if MULT_KEYS.has(key) or POINT_KEYS.has(key):
			continue
		if s.total_of(key) != _fp(float(base[k])):
			probs.append("touched:%s" % k)
	return {"rows": rows, "set": s, "problems": probs, "ok": probs.is_empty()}


## 每键终值的快照（核「改列表不回头影响已施加的结果」）
static func totals_of(s: StatSet) -> Dictionary:
	var out := {}
	for k in MULT_KEYS + POINT_KEYS:
		out[String(k)] = s.total_of(k)
	return out
