## MOD-493：局终计分四项（战利 / 战绩 / 探索 / 成长）与难度系数的取整核对。
##
## 只读。用整数比例（系数 × [constant DEN]）独立复算，再和 [method RunResult.compute_score]、
## [member RunResult.score_parts]、[method RunResult.to_dict] 对照；不改计分规矩、难度配置，也不碰见识授予。
class_name Mod493ScoreComponents
extends RefCounted

## 系数按百万分比化成整数
const DEN := 1000000


## 难度系数（独立写一遍：有表按表、越表取末项、负档取首项；没表按线性、负档当 0）
static func mult_of(rules: ScoreRules, level: int) -> float:
	var table: Array = rules.difficulty_mults
	if not table.is_empty():
		var i := level
		if i < 0:
			i = 0
		if i > table.size() - 1:
			i = table.size() - 1
		return float(table[i])
	return 1.0 + rules.difficulty_step * float(level if level > 0 else 0)


## 系数化成百万分比整数；[code]exact[/code] = 系数恰好是百万分之几
static func ratio(m: float) -> Dictionary:
	var num := roundi(m * DEN)
	return {"num": num, "exact": is_equal_approx(float(num) / DEN, m)}


## 整数向下取整除法（负数也向下）
static func floor_div(a: int, b: int) -> int:
	@warning_ignore("integer_division")
	return (a - posmod(a, b)) / b


## 独立复算：四项、合计、整数结果，以及浮点写法的两个对照
static func want(r: RunResult, lit: int, rules: ScoreRules) -> Dictionary:
	var extracted := r.outcome == &"extracted"
	var loot := 0
	if rules.loot_counts:
		loot = r.safe_net
		if extracted:
			loot += r.loot_net
	var normal := r.battles_won - r.elite_won - r.boss_won
	if normal < 0:
		normal = 0
	var battle := normal * int(rules.kill.get("normal", 0)) + r.elite_won * int(rules.kill.get("elite", 0)) \
		+ r.boss_won * int(rules.kill.get("boss", 0))
	var explore := r.visited * int(rules.explore.get("visited", 0)) + r.searches * int(rules.explore.get("search", 0)) \
		+ r.crafts * int(rules.explore.get("craft", 0)) + (lit if lit > 0 else 0) * int(rules.explore.get("lit", 0))
	if extracted:
		explore += rules.extract_bonus
	var lv_over := r.run_level - 1
	var growth := (lv_over if lv_over > 0 else 0) * (rules.per_level if rules.per_level > 0 else 0)
	var m := mult_of(rules, r.difficulty_level)
	var rt := ratio(m)
	var num: int = rt["num"]
	var sum := loot + battle + explore + growth
	var exact := floor_div(sum * num, DEN)
	var per_item := 0
	for v in [loot, battle, explore, growth]:
		per_item += floor_div(int(v) * num, DEN)
	return {
		"loot": loot, "battle": battle, "explore": explore, "growth": growth, "sum": sum,
		"mult": m, "num": num, "ratio_exact": rt["exact"], "rem": posmod(sum * num, DEN),
		"score": exact, "per_item": per_item,
		"float_raw": floori(float(sum) * m), "float_eps": floori(float(sum) * m + 0.0001),
	}


## 期望的 score_parts（1.0 存成 1；没成长不写 growth）
static func parts_of(w: Dictionary) -> Dictionary:
	var p := {"loot": w["loot"], "battle": w["battle"], "explore": w["explore"], "mult": MapGraph.normalize(w["mult"])}
	if int(w["growth"]) > 0:
		p["growth"] = w["growth"]
	return p


## 跑真入口一次并对照；返回一行：差异列表 + 浮点容差 / 逐项取整的差
static func check(r: RunResult, lit: int, rules: ScoreRules = null) -> Dictionary:
	var real_rules := rules if rules != null else ScoreRules.load_rules()
	var w := want(r, lit, real_rules)
	var got := r.compute_score(lit, rules)
	var parts := r.score_parts.duplicate()
	var again := r.compute_score(lit, rules)
	var diffs: Array[String] = []
	if got != int(w["score"]):
		diffs.append("score %d vs %d" % [got, int(w["score"])])
	if r.score != got:
		diffs.append("score 字段 %d vs 返回 %d" % [r.score, got])
	if parts != parts_of(w):
		diffs.append("parts %s vs %s" % [str(parts), str(parts_of(w))])
	if again != got or r.score_parts != parts:
		diffs.append("重算不一致")
	var d := r.to_dict()
	if int(d["score"]) != got or d["score_parts"] != parts:
		diffs.append("to_dict 不一致")
	if (r.run_level > 1) != d.has("level"):
		diffs.append("to_dict level 键")
	if d.has("level") and int(d["level"]) != r.run_level:
		diffs.append("to_dict level 值")
	return {
		"want": w, "got": got, "parts": parts, "diffs": diffs,
		"eps_gap": got - int(w["score"]),
		"raw_gap": int(w["float_raw"]) - int(w["score"]),
		"item_gap": int(w["per_item"]) - int(w["score"]),
	}


## 旧记录 / 存档历史行：按行里的 score_parts 复算分（缺 growth 当 0）；没有 score_parts 的老行返回 -1
static func row_score(row: Dictionary) -> int:
	if not row.has("score_parts"):
		return -1
	var p: Dictionary = row["score_parts"]
	var sum := int(p.get("loot", 0)) + int(p.get("battle", 0)) + int(p.get("explore", 0)) + int(p.get("growth", 0))
	var num: int = ratio(float(p.get("mult", 1)))["num"]
	return floor_div(sum * num, DEN)


## 规矩副本（不动共用的那份）
static func rules_copy(changes: Dictionary = {}) -> ScoreRules:
	var c := ScoreRules.load_rules().duplicate(true) as ScoreRules
	for k in changes:
		c.set(k, changes[k])
	return c
