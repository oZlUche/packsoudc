## MOD-485：通用战斗基线的缺键、倍率与固定加成（只读核对，不改 [RunState]）。
##
## 只用通用局内增益（[RunBuffDef] 里的 [StatBonus]），不接神坛、角色、难度、食堂；后续装备修饰为空（棋盘空）。
## 独立复算 buff_context → effective_baseline 的基线字典：
##   没有任何加成 → 原样返回角色基线（同一个对象，可能是 null）
##   否则从角色基线（没有就用默认三项：生命上限 25、耐力上限 100、耐力回复 8）复制一份，先乘后加：
##     倍率：缺键从属性默认值起（速度 1、暴击率 0.1、暴伤 1.5，其余 0），× (1 + Σ乘算%)；乘算之间相加
##     加值：缺键从 0 起，+ Σ加算
## 再和 compile_player 编出来的基线属性集、生命上限比；重复编译、撤销增益后原资源不变
class_name Mod485BaselineOverlay
extends RefCounted

const DEFAULT_STATS := {"max_hp": 25.0, "max_stamina": 100.0, "regen_stamina": 8.0}
const UNIT := {"haste": 1.0, "crit_chance": 0.1, "crit_damage": 1.5}


## 一个通用局内增益：[param rows] = [[属性, "add" | "mult", 数], ...]
static func buff(id: String, rows: Array) -> RunBuffDef:
	var d := RunBuffDef.new()
	d.id = StringName(id)
	var effs: Array[Effect] = []
	for r in rows:
		var e := StatBonus.new()
		e.stat = StringName(String(r[0]))
		e.mode = StatBonus.Mode.MULT if String(r[1]) == "mult" else StatBonus.Mode.ADD
		e.amount = float(r[2])
		effs.append(e)
	d.effects = effs
	return d


## 一局：只有角色基线（可为 null）、这些局外增益、一块空棋盘
static func make_run(base: CombatantBaseline, buffs: Array) -> RunState:
	var run := RunState.new()
	run.player_baseline = base
	run.board = GridInventory.new(Vector2i(4, 4), RunState.BOARD_ID, false)
	for b in buffs:
		var d := b as RunBuffDef
		run.buff_defs[d.id] = d
		run.meta_buffs.append(d.id)
	return run


## 独立复算：倍率、加值两张表（属性 → Σ）
static func sums(buffs: Array) -> Dictionary:
	var mult := {}
	var add := {}
	for b in buffs:
		for e in (b as RunBuffDef).effects:
			var sb := e as StatBonus
			if sb == null:
				continue
			var into := mult if sb.mode == StatBonus.Mode.MULT else add
			into[String(sb.stat)] = float(into.get(String(sb.stat), 0.0)) + sb.amount
	return {"mult": mult, "add": add}


## 独立复算基线字典；返回 {shared, stats}
static func want(base: CombatantBaseline, buffs: Array) -> Dictionary:
	var s := sums(buffs)
	var mult: Dictionary = s["mult"]
	var add: Dictionary = s["add"]
	if mult.is_empty() and add.is_empty():
		return {"shared": true, "stats": base.base_stats.duplicate() if base != null else {}, "null": base == null}
	var out: Dictionary = {}
	var src: Dictionary = base.base_stats if base != null else DEFAULT_STATS
	for k in src:
		out[String(k)] = float(src[k])
	for k in mult:
		out[k] = float(out.get(k, UNIT.get(k, 0.0))) * (1.0 + float(mult[k]) / 100.0)
	for k in add:
		out[k] = float(out.get(k, 0.0)) + float(add[k])
	return {"shared": false, "stats": out, "null": false}


static func _dict(b: CombatantBaseline) -> Dictionary:
	var out := {}
	if b == null:
		return out
	for k in b.base_stats:
		out[String(k)] = float(b.base_stats[k])
	return out


## 核一局：effective_baseline 的字典与是否共用、compile_player 的基线属性集与生命上限、原基线不变、重复编译一样
static func check(base: CombatantBaseline, buffs: Array) -> Dictionary:
	var before := _dict(base)
	var run := make_run(base, buffs)
	var w := want(base, buffs)
	var eff := run.effective_baseline()
	var probs: Array[String] = []
	var shared := eff == base
	if shared != bool(w["shared"]):
		probs.append("shared")
	var got := _dict(eff)
	var keys := {}
	for k in got:
		keys[k] = true
	for k in w["stats"]:
		keys[k] = true
	var rows: Array[Dictionary] = []
	for k in keys:
		var g: Variant = got.get(k, null)
		var x: Variant = w["stats"].get(k, null)
		var ok: bool = g != null and x != null and is_equal_approx(float(g), float(x))
		if not ok:
			probs.append("dict:%s" % k)
		rows.append({"stat": k, "want": x, "got": g, "ok": ok})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["stat"]) < String(b["stat"]))
	var spec := run.compile_player()
	var spec2 := run.compile_player()
	var compiled := {}
	var src_stats: Dictionary = w["stats"] if not bool(w["null"]) else DEFAULT_STATS
	for k in src_stats:
		var fp := spec.baseline.total_of(StringName(k))
		compiled[k] = fp
		if fp != StatMath.from_float(float(src_stats[k])):
			probs.append("compiled:%s" % k)
		if spec2.baseline.total_of(StringName(k)) != fp:
			probs.append("repeat:%s" % k)
	var hp_want := maxi(0, StatMath.from_float(float(src_stats.get("max_hp", 0.0))))     # 编译最后把生命上限钳到不低于 0
	if spec.max_hp != hp_want:
		probs.append("max_hp")
	if _dict(base) != before:
		probs.append("base_mutated")
	return {"rows": rows, "shared_want": w["shared"], "shared_got": shared, "eff_null": eff == null, "compiled": compiled,
		"max_hp": spec.max_hp, "problems": probs, "ok": probs.is_empty(), "run": run}


## 撤销：一局里把增益全清掉后，effective_baseline 回到角色基线本身、编译值回到原值
static func check_clear(base: CombatantBaseline, buffs: Array) -> Dictionary:
	var c := check(base, buffs)
	var run: RunState = c["run"]
	run.meta_buffs.clear()
	var eff := run.effective_baseline()
	var spec := run.compile_player()
	var probs: Array[String] = []
	if eff != base:
		probs.append("not_shared_after_clear")
	var src: Dictionary = _dict(base) if base != null else DEFAULT_STATS
	for k in src:
		if spec.baseline.total_of(StringName(k)) != StatMath.from_float(float(src[k])):
			probs.append("compiled:%s" % k)
	return {"before": c, "problems": probs, "ok": probs.is_empty() and bool(c["ok"])}
