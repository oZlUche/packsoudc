## MOD-493：局终净值、战绩、探索和成长合计的取整（整数比例独立复算 vs RunResult.compute_score）
extends RefCounted

const S := preload("res://core/run/mod_493/mod493_score_components.gd")
const Grid := preload("res://tests/meta/test_meta_grid.gd")


## 通用样例：走过 14、赢 9（精英 1）、输 2、搜索 5
static func base_run() -> RunResult:
	var r := RunResult.new()
	r.outcome = &"defeated"
	r.reason = &"vitality_depleted"
	r.visited = 14
	r.battles_won = 9
	r.elite_won = 1
	r.battles_lost = 2
	r.searches = 5
	return r


static func extracted_run() -> RunResult:
	var r := base_run()
	r.outcome = &"extracted"
	r.reason = &"extract"
	r.loot_net = 400
	r.value = 400
	r.safe_net = 50
	r.safe_value = 50
	r.crafts = 2
	r.boss_won = 1
	r.battles_won = 10
	return r


## 表里的样例（工具也用）：[名, RunResult, lit, 规矩或 null, 预期带差（只记录的已知差异）]
static func cases() -> Array:
	var out: Array = []
	out.append(["战败 · 普通", base_run(), 0, null, false])
	var r := base_run()
	r.safe_net = 30
	r.loot_net = 999
	out.append(["战败 · 棋盘不计、保险箱计", r, 0, null, false])
	out.append(["撤离 · 新点亮 3 · 进阶三", _lv(extracted_run(), 3), 3, null, false])
	out.append(["撤离 · 关闭战利计分", extracted_run(), 0, S.rules_copy({"loot_counts": false}), false])
	out.append(["撤离 · 撤离另加 7", extracted_run(), 0, S.rules_copy({"extract_bonus": 7}), false])
	r = base_run()
	r.battles_won = 1
	r.elite_won = 1
	r.boss_won = 1
	out.append(["胜场少于精英 + 首领", r, 0, null, false])
	r = extracted_run()
	r.run_level = 2
	out.append(["成长 1→2 级", r, 0, null, false])
	r = extracted_run()
	r.run_level = 5
	out.append(["成长 5 级 · 进阶二", _lv(r, 2), 1, null, false])
	for lv in [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 20, -1]:
		out.append(["定表 · 档 %d" % lv, _lv(extracted_run(), lv), 1, null, false])
	var linear := S.rules_copy({"difficulty_mults": [] as Array[float]})
	for lv in [0, 3, 7, -2]:
		out.append(["线性 · 档 %d" % lv, _lv(extracted_run(), lv), 1, linear, false])
	out.append(["整数临界 · 20×1.15=23", _sum(20, 2), 0, null, false])
	out.append(["整数临界 · 100×1.15=115（裸浮点 114.999…）", _sum(100, 2), 0, null, false])
	out.append(["整数临界 · 19×1.15=21.85", _sum(19, 2), 0, null, false])
	out.append(["整数临界 · 100×1.35=135", _sum(100, 3), 0, null, false])
	out.append(["整数临界 · 99×1.35=133.65", _sum(99, 3), 0, null, false])
	out.append(["逐项取整 · 10+10 ×1.05", _two(10, 5, 1), 0, null, false])
	r = _sum(-7, 1)
	out.append(["负战利 · −7×1.05", r, 0, null, false])
	var tiny := S.rules_copy({"difficulty_mults": [0.99995] as Array[float]})
	out.append(["自造系数 0.99995 · 容差越过整数", _sum(1, 0), 0, tiny, true])
	return out


static func _lv(r: RunResult, lv: int) -> RunResult:
	r.difficulty_level = lv
	return r


## 只有战利一项、合计 [param n] 的撤离局
static func _sum(n: int, lv: int) -> RunResult:
	var r := RunResult.new()
	r.outcome = &"extracted"
	r.loot_net = n
	r.difficulty_level = lv
	return r


static func _two(loot: int, visits: int, lv: int) -> RunResult:
	var r := _sum(loot, lv)
	r.visited = visits
	return r


static func run_cases(t: TestCase) -> void:
	t.begin("MOD-493 · 四项与总分：整数比例复算 = compute_score / score_parts / to_dict；重复重算不变")
	var known := 0
	for c in cases():
		var row := S.check(c[1], c[2], c[3])
		if c[4]:
			known += 1
			t.check(not (row["diffs"] as Array).is_empty(), "%s：已知差异应出现" % c[0])
			continue
		t.eq(row["diffs"], [] as Array[String], "%s：%s" % [c[0], str(row["want"])])
	t.eq(known, 1, "只记录的已知差异 1 例")


static func run_rounding_columns(t: TestCase) -> void:
	t.begin("MOD-493 · 浮点容差与逐项取整分列：100×1.15 裸浮点少 1、加容差对上；10+10 逐项取整少 1；0.99995 容差多 1")
	var row := S.check(_sum(100, 2), 0)
	t.eq([row["got"], row["raw_gap"], row["eps_gap"]], [115, -1, 0], "100×1.15")
	row = S.check(_sum(20, 2), 0)
	t.eq([row["got"], row["raw_gap"], row["eps_gap"]], [23, 0, 0], "20×1.15 裸浮点就是 23")
	row = S.check(_sum(19, 2), 0)
	t.eq([row["got"], row["raw_gap"], row["want"]["rem"]], [21, 0, 850000], "19×1.15：余 0.85")
	row = S.check(_two(10, 5, 1), 0)
	t.eq([row["want"]["sum"], row["got"], row["item_gap"]], [20, 21, -1], "合计后取整 21，逐项取整 20")
	row = S.check(_sum(1, 0), 0, S.rules_copy({"difficulty_mults": [0.99995] as Array[float]}))
	t.eq([row["want"]["score"], row["got"], row["eps_gap"]], [0, 1, 1], "0.99995：精确 0，加 0.0001 后取整得 1")
	row = S.check(_sum(-7, 1), 0)
	t.eq([row["got"], row["want"]["score"]], [-8, -8], "负合计向下取整：−7.35 → −8")
	var rules := ScoreRules.load_rules()
	var worst := 0
	for m in rules.difficulty_mults:
		var num: int = S.ratio(m)["num"]
		t.check(S.ratio(m)["exact"], "表内系数 %s 恰是百万分之几" % str(m))
		for sum in range(1, 400):
			var rem := posmod(sum * num, S.DEN)
			if rem != 0:
				worst = maxi(worst, rem)
	t.check(S.DEN - worst > 100, "表内系数余数最大 %d / %d：距下一整数远大于容差 0.0001" % [worst, S.DEN])



static func run_mult_table(t: TestCase) -> void:
	t.begin("MOD-493 · 难度系数：定表 0～12、越表取末项、负档取首项；线性负档按 0")
	var rules := ScoreRules.load_rules()
	for lv in [-3, 0, 5, 12, 13, 99]:
		t.eq(rules.mult(lv), S.mult_of(rules, lv), "定表档 %d" % lv)
	t.eq(rules.mult(99), 1.9, "越表 = 1.9")
	t.eq(rules.mult(-3), 1.0, "负档 = 1.0")
	var linear := S.rules_copy({"difficulty_mults": [] as Array[float]})
	for lv in [-2, 0, 3, 7]:
		t.eq(linear.mult(lv), S.mult_of(linear, lv), "线性档 %d" % lv)
	t.eq(linear.mult(-2), 1.0, "线性负档 = 1.0")
	t.eq(ScoreRules.load_rules().difficulty_mults.size(), 13, "共用规矩没被副本改动")


static func run_growth_and_old_rows(t: TestCase) -> void:
	t.begin("MOD-493 · 零成长字段兼容：1 级没有 growth 键、没有 level 键；存档历史行按 score_parts 复算等于 score")
	var r := extracted_run()
	r.compute_score()
	t.check(not r.score_parts.has("growth"), "1 级：score_parts 没有 growth")
	t.check(not r.to_dict().has("level"), "1 级：to_dict 没有 level")
	r.run_level = 2
	r.compute_score()
	t.eq(int(r.score_parts.get("growth", 0)), 30, "2 级：growth 30")
	t.eq(int(r.to_dict().get("level", 0)), 2, "2 级：to_dict level 2")
	t.eq(S.row_score({"score": 353, "score_parts": {"loot": 0, "battle": 300, "explore": 53, "mult": 1}}), 353, "旧行没 growth：按 0")
	t.eq(S.row_score({"score": 10, "value": 10}), -1, "269 前的老行没有 score_parts")
	var n := 0
	for path in ["res://tests/fixtures/saves/2026-12-13-p00-loot/meta.json", "res://tests/fixtures/saves/2026-12-13-p00-returned/meta.json"]:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (d is Dictionary):
			continue
		for row in (d as Dictionary).get("history", []):
			if (row as Dictionary).has("score_parts"):
				n += 1
				t.eq(S.row_score(row), int(row["score"]), "%s 历史行" % path.get_base_dir().get_file())
	t.check(n >= 2, "存档样本里有带 score_parts 的历史行（%d）" % n)


## 真入口：结算初算（lit 0）→ MetaState.absorb 补图鉴点亮重算；历史行与 to_dict 一致
static func real_row(p_seed: int, extracted: bool, level_up: bool) -> Dictionary:
	var c := Grid._content()
	var s: RunState = Grid._extracted(c, p_seed, Grid._kit(c))
	if not extracted:
		s.phase = RunState.Phase.DEFEATED
		s.end_reason = &"vitality_depleted"
	s.tally["battles_won"] = 4
	s.tally["elite_won"] = 1
	s.tally["searches"] = 3
	s.tally["crafts"] = 1
	var lv := LevelModule.of(s)
	if level_up and lv != null:
		var guard := 0
		while lv.level() < 2 and guard < 100000:
			lv.xp += 1.0
			guard += 1
	var r := RunResult.settle(s)
	var first := S.check(r, 0)
	var m := MetaState.new(GameFlow.load_meta_rules())
	var got := m.absorb(r, 0, false)
	var lit := int(got.get("lit", 0))
	var w := S.want(r, lit, ScoreRules.load_rules())
	var hist: Dictionary = m.history[0] if not m.history.is_empty() else {}
	return {"first": first, "lit": lit, "after": r.score, "after_want": int(w["score"]),
		"parts": r.score_parts.duplicate(), "parts_want": S.parts_of(w),
		"hist_score": int(hist.get("score", -1)), "hist_parts": hist.get("score_parts", {}),
		"level": r.run_level, "outcome": String(r.outcome), "got_score": int(got.get("score", -1))}


static func run_real_entry(t: TestCase) -> void:
	t.begin("MOD-493 · 真入口：settle 初算 = 复算（lit 0）；absorb 补点亮后重算 = 复算；历史行同分同四项；两轮隔离重放相同")
	for spec in [[21, true, false], [21, false, false], [33, true, true]]:
		var a := real_row(spec[0], spec[1], spec[2])
		var tag := "种子 %d %s%s" % [spec[0], a["outcome"], "（2 级）" if spec[2] else ""]
		t.eq(a["first"]["diffs"], [] as Array[String], tag + " 初算")
		t.eq(a["after"], a["after_want"], tag + " 补点亮 %d 后 %d" % [a["lit"], a["after"]])
		t.eq(a["parts"], a["parts_want"], tag + " 四项")
		t.eq([a["hist_score"], a["got_score"]], [a["after"], a["after"]], tag + " 历史行 / absorb 返回")
		t.eq(a["hist_parts"], a["parts"], tag + " 历史行四项")
		if spec[2]:
			t.eq([a["level"], int(a["parts"].get("growth", 0))], [2, 30], tag + " 成长 30")
		var b := real_row(spec[0], spec[1], spec[2])
		t.eq([b["after"], b["parts"], b["lit"]], [a["after"], a["parts"], a["lit"]], tag + " 第二轮相同")
