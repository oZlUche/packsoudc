## MOD-346：猎手实选档与校准参考档对照（只读明细）。把探索段的实选档（wanted_of：段位表优先，没有才走强度规则，取步数区间中点）、
## 每个候选档的样本（有效场次、胜率、在五成哪一边）和参考档（离五成最近）分开列：缺胜率（没有有效场次）的档单列，
## 两档等距时列出并列的全部档并说原工具挑了哪一个（先到者）；固定汇总照 decorate 同口径复核。保留原强度规则，不写回实局。
class_name Mod346Fit
extends RefCounted

const K := preload("res://core/run/mod_346/mod346_keys.gd")
const EPS := 1e-9


## 实选档是怎么来的：{mid, hi, path: bracket / rule / none, bracket, table_tier, rule_tier, wanted, same_as_original}
static func explain_wanted(dummy: Dictionary, hunter: HunterDef, pool: EnemyPool, node: MapNode, difficulty: int = 0,
		brackets: Array[int] = [] as Array[int]) -> Dictionary:
	var steps_raw: Array = dummy.get("steps", [0, 0])
	var hi := int(steps_raw[1]) if int(steps_raw[1]) >= 0 else int(steps_raw[0]) + 5
	var mid := (int(steps_raw[0]) + hi) >> 1
	var out := {"mid": mid, "hi": hi, "open_end": int(steps_raw[1]) < 0, "path": "none", "bracket": -1, "table_tier": -1, "rule_tier": -1, "wanted": 0}
	if hunter != null and not brackets.is_empty():
		out["bracket"] = HunterMechanic.bracket_of_steps(brackets, mid)
		out["table_tier"] = hunter.strength_for_bracket(int(out["bracket"]))
	var rule: StrengthRule = hunter.strength_rule if hunter != null and hunter.strength_rule != null else (pool.strength_rule if pool != null else null)
	if rule != null and pool != null:
		out["rule_tier"] = pool.clamp_strength(rule.wanted(node, 0.5, difficulty, &"", {"steps": mid, "searches": 0}))
	if int(out["table_tier"]) >= 0:
		out["path"] = "bracket"
		out["wanted"] = pool.clamp_strength(int(out["table_tier"])) if pool != null else int(out["table_tier"])
	elif int(out["rule_tier"]) >= 0:
		out["path"] = "rule"
		out["wanted"] = out["rule_tier"]
	out["same_as_original"] = int(out["wanted"]) == HunterBench.wanted_of(dummy, hunter, pool, node, difficulty, brackets)
	return out


## 候选档：{tiers: [{tier, fights, wins, rate, side}], missing, ref, ref_gap, ties, original_pick, original_counts_missing}
## [param rates] 是 {档（字符串或整数）: cell}；没有有效场次的档不进参考
static func fit(rates: Dictionary, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	var keys: Array = rates.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	var tiers: Array = []
	var missing: Array = []
	var gap := INF
	for k in keys:
		var c: Dictionary = rates[k]
		var n := int(c.get("fights", 0))
		var row := {"tier": int(k), "fights": n, "wins": int(c.get("wins", 0)), "rate": null, "side": "missing"}
		if n <= 0:
			missing.append(int(k))
		else:
			var r := float(c["rate"])
			row["rate"] = r
			row["side"] = "half" if absf(r - 0.5) < EPS else ("above" if r > 0.5 else "below")
			gap = minf(gap, absf(r - 0.5))
		tiers.append(row)
	var ties: Array = []
	for row in tiers:
		if row["rate"] != null and absf(absf(float(row["rate"]) - 0.5) - gap) < EPS:
			ties.append(row["tier"])
	# 原工具：按档从小到大，严格小于才换，没有有效场次的档按胜率 0 也算
	var orig := -1
	var og := INF
	for k in keys:
		var g := absf(float((rates[k] as Dictionary).get("rate", 0.0)) - 0.5)
		if g < og:
			og = g
			orig = int(k)
	var ref: Variant = null
	var ref_gap: Variant = null
	if not ties.is_empty():
		ref = ties[0]
		ref_gap = gap
	return {"on": true, "why": "ok" if ref != null else "no_rates", "tiers": tiers, "missing": missing, "ref": ref,
		"ref_gap": ref_gap, "ties": ties, "original_pick": orig,
		"original_counts_missing": not missing.is_empty() and (ref == null or orig != ref)}


## 原 run 的结果逐段：{段: {wanted, best, samples, fit, best_same}}
static func run_view(result: Dictionary) -> Dictionary:
	var out := {}
	for k in result:
		var row: Dictionary = result[k]
		var f := fit(row["rates"])
		out[k] = {"wanted": row["wanted"], "best": row["best"], "samples": row["samples"], "fit": f, "best_same": int(row["best"]) == int(f["original_pick"]),
			"gap": int(row["best"]) - int(row["wanted"])}
	return out


## 固定汇总照 decorate 同口径：{段: {wanted, candidates: [{cell, tier, p}], skipped, ties, chosen（并列取先到）, original_chosen（原口径）}}；不改 [param summary]
static func decorate_view(summary: Dictionary, wanted: Dictionary) -> Dictionary:
	var out := {}
	var meta: Dictionary = summary.get("cell_meta", {})
	for c in summary["cells"]:
		var m: Dictionary = meta.get(c, {})
		var k := str(m.get("bracket", ""))
		if not out.has(k):
			out[k] = {"wanted": wanted.get(k, null), "candidates": [], "skipped": [], "ties": [], "chosen": null, "gap": INF}
		var wr: Variant = (summary["cells"][c] as Dictionary).get("win_rate", null)
		if wr == null:
			(out[k]["skipped"] as Array).append(c)
			continue
		(out[k]["candidates"] as Array).append({"cell": c, "tier": m.get("tier"), "p": float(wr["p"])})
	for k in out:
		var best := INF
		for x in out[k]["candidates"]:
			best = minf(best, absf(float(x["p"]) - 0.5))
		for x in out[k]["candidates"]:
			if absf(absf(float(x["p"]) - 0.5) - best) < EPS:
				(out[k]["ties"] as Array).append(x["tier"])
		out[k]["chosen"] = out[k]["ties"][0] if not (out[k]["ties"] as Array).is_empty() else null
		out[k]["gap"] = null
		if best < INF:
			out[k]["gap"] = best
		# 原 decorate：按汇总里的先后、浮点严格小于才换（0.3 与 0.7 差的是浮点尾数，不一定算并列）
		var og := INF
		out[k]["original_chosen"] = null
		for x in out[k]["candidates"]:
			if absf(float(x["p"]) - 0.5) < og:
				og = absf(float(x["p"]) - 0.5)
				out[k]["original_chosen"] = x["tier"]
	return out
