## MOD-628：战前编译到战斗开场，生命上限有没有重复计入（核查用，不改宿主、不改平衡）。
##
## 一条链逐段记：基线（基值 / 加算 / 乘算）→ 物品生命 → 编译 spec.max_hp → from_spec 克隆基线并改写基值
## → 运行时首次取值 stat(max_hp) → 资源池上限 → 回放 initial → 首次挨打后的剩余生命。
## 「独立单次」由本文件自己按 base ×（1 + 乘算）+ 加算 + 物品生命算一遍，不读编译器结果；
## 「单次副本」只在 from_spec 那一刻把基线生命上限的加算 / 乘算临时清零（基值已含它们），跑完马上还原，宿主一行不改。
class_name Mod628MaxHpOnce
extends RefCounted

## 开关：关掉只停本项核查（不改原结果、不动随机流）
const SWITCH := &"battle.max_hp_once"
const STAGES: Array[String] = ["baseline", "items", "compiled", "rt_base", "rt_first", "pool_max", "initial", "first_hit"]


## 本文件自己算的单次值（定点）：基线 base ×（1 + 乘算之和）+ 加算之和 + 各件物品生命。[param mods] 只看生命上限那几条
static func independent(base_hp: float, mods: Array, item_hp: float) -> int:
	var flat := 0.0
	var pct := 0.0
	for m in mods:
		var sm := m as StatModifier
		if sm == null or sm.stat != BattleStats.MAX_HP:
			continue
		if sm.mode == StatModifier.Mode.MULT:
			pct += sm.amount
		else:
			flat += sm.amount
	return StatMath.from_float(base_hp * maxf(0.0, 1.0 + pct / 100.0) + flat + item_hp)


## 编译结果里基线那一项的三个数 + 物品生命合计（定点）
static func baseline_part(spec: CombatantSpec) -> Dictionary:
	var v: StatValue = spec.baseline.ensure(BattleStats.MAX_HP) if spec.baseline != null else StatValue.new()
	var items := 0
	for it in spec.items:
		items += (it as CompiledItem).stats.total_of(BattleStats.MAX_HP)
	return {"base": v.base, "flat": v.flat, "percent": v.percent, "total": v.total(), "items": items}


## 照原样 from_spec（宿主路径）；[param once] 真 = 单次副本：from_spec 前把基线生命上限的加算 / 乘算清零，之后还原
static func runtime_of(spec: CombatantSpec, side: int, once: bool) -> CombatantRuntime:
	if not once or spec.baseline == null or not spec.baseline.has(BattleStats.MAX_HP):
		return CombatantRuntime.from_spec(spec, side)
	var v := spec.baseline.ensure(BattleStats.MAX_HP)
	var keep := [v.flat, v.percent]
	v.flat = 0
	v.percent = 0
	var rt := CombatantRuntime.from_spec(spec, side)
	v.flat = int(keep[0])
	v.percent = int(keep[1])
	return rt


## 打一场并逐段记下 side 0 的生命上限链。[param rng_seed] 两边共用，单次副本与原路径同一随机流
static func chain(me: CombatantSpec, foe: CombatantSpec, rng_seed: int, once: bool, limit: float = BattleSim.DEFAULT_TIME_LIMIT, overtime: OvertimeRules = null) -> Dictionary:
	var part := baseline_part(me)
	var before := _spec_sig(me)
	var a := runtime_of(me, 0, once)
	var b := CombatantRuntime.from_spec(foe, 1)
	var rt_v := a.base.ensure(BattleStats.MAX_HP)
	var rt_base := {"base": rt_v.base, "flat": rt_v.flat, "percent": rt_v.percent}
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var ctx := BattleContext.create(a, b, rng)
	var first := a.stat(BattleStats.MAX_HP)
	var pool := a.resources.maximum(BattleStats.RES_HP)
	var cur := a.resources.current(BattleStats.RES_HP)
	var trace := BattleTrace.new()
	ctx.trace = trace
	ctx.overtime = OvertimeRules.or_default(overtime)
	var res := BattleSim.run_context(ctx, limit)
	var init_hp: Array = (res.initial["sides"][0]["resources"] as Dictionary).get(BattleStats.RES_HP, [0, 0])
	var hit := {}
	for e in trace.of_kind(BattleTrace.DAMAGE):
		var d: Dictionary = e["data"]
		if int(d.get("victim", -1)) == 0 and int(d.get("hp_lost", 0)) > 0:
			hit = {"t": StatMath.to_float(int(e["t"])), "before": StatMath.to_int(int(d["hp_before"])), "lost": StatMath.to_int(int(d["hp_lost"])),
				"after": StatMath.to_int(int(d["hp_after"]))}
			break
	var fin: Array = (res.final["sides"][0]["resources"] as Dictionary).get(BattleStats.RES_HP, [0, 0]) if not res.final.is_empty() else [0, 0]
	return {
		"once": once, "baseline": part, "compiled": me.max_hp, "rt_base": rt_base, "rt_first": first, "pool_max": pool, "pool_cur": cur,
		"initial": [int(init_hp[0]), int(init_hp[1])], "first_hit": hit, "winner": res.winner, "duration": res.duration,
		"final": [int(fin[0]), int(fin[1])], "spec_kept": _spec_sig(me) == before,
	}


## 逐段比单次期望（定点）：第一处不等的段名；全等返回 ""
static func first_split(row: Dictionary, want: int) -> String:
	var part: Dictionary = row["baseline"]
	if int(part["total"]) + int(part["items"]) != want:
		return "baseline"
	if int(row["compiled"]) != want:
		return "compiled"
	var rt: Dictionary = row["rt_base"]
	if StatMath.mul(int(rt["base"]), maxi(0, StatMath.ONE + int(rt["percent"]))) + int(rt["flat"]) != want:
		return "rt_base"
	if int(row["rt_first"]) != want:
		return "rt_first"
	if int(row["pool_max"]) != want:
		return "pool_max"
	if int((row["initial"] as Array)[1]) != StatMath.to_int(want):
		return "initial"
	var hit: Dictionary = row["first_hit"]
	if not hit.is_empty() and int(hit["before"]) != StatMath.to_int(want):
		return "first_hit"
	return ""


## 原路径与单次副本并排：两边各一条链 + 首次偏差 + 多出多少（整数）
static func pair(me: CombatantSpec, foe: CombatantSpec, rng_seed: int, want: int, limit: float = BattleSim.DEFAULT_TIME_LIMIT, overtime: OvertimeRules = null) -> Dictionary:
	var host := chain(me, foe, rng_seed, false, limit, overtime)
	var one := chain(me, foe, rng_seed, true, limit, overtime)
	return {
		"want": StatMath.to_int(want), "host": host, "once": one,
		"host_split": first_split(host, want), "once_split": first_split(one, want),
		"extra": int((host["initial"] as Array)[1]) - StatMath.to_int(want),
	}


## 一行表：段 → 值（整数），给工具与记录用
static func row_text(row: Dictionary) -> String:
	var part: Dictionary = row["baseline"]
	var rt: Dictionary = row["rt_base"]
	var hit: Dictionary = row["first_hit"]
	return "基线 %s（加 %s，乘 %+.0f%%）+ 物品 %s → 编译 %s → from_spec 基值 %s（加 %s，乘 %+.0f%%）→ 首取 %s → 池 %s → initial %s → 首击 %s" % [
		_n(part["base"]), _n(part["flat"]), StatMath.to_float(int(part["percent"])) * 100.0, _n(part["items"]), _n(row["compiled"]),
		_n(rt["base"]), _n(rt["flat"]), StatMath.to_float(int(rt["percent"])) * 100.0, _n(row["rt_first"]), _n(row["pool_max"]),
		"%d/%d" % [int(row["initial"][0]), int(row["initial"][1])],
		("%d−%d=%d" % [int(hit["before"]), int(hit["lost"]), int(hit["after"])]) if not hit.is_empty() else "无"]


## 开关看法：settings.module_switches 里写了 false 才关；关掉不跑、不碰随机流
static func on(switches: Dictionary) -> bool:
	return bool(switches.get(String(SWITCH), true)) if switches != null else true


static func _n(v: Variant) -> String:
	var f := StatMath.to_float(int(v))
	return str(int(f)) if is_equal_approx(f, roundf(f)) else "%.2f" % f


static func _spec_sig(spec: CombatantSpec) -> String:
	var v: StatValue = spec.baseline.ensure(BattleStats.MAX_HP) if spec.baseline != null else StatValue.new()
	return "%d|%d|%d|%d" % [spec.max_hp, v.base, v.flat, v.percent]
