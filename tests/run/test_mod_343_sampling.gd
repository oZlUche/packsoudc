extends RefCounted
## MOD-343：奖励池抽样区间与收益期望。实池按章节、深度、难度复核原 cell / table / problems；小池覆盖空池、必出、低概率零命中、
## 同物多行、深度边界、不同样本数与零样本；核命中总量、区间边界、偏离标记、汇总排序；分开一次采样波动与计算错误。

const K := preload("res://core/run/mod_343/mod343_keys.gd")
const M := preload("res://core/run/mod_343/mod343_sampling.gd")
const Stats := preload("res://core/run/calibration/reward_pool_stats.gd")


static func _items() -> ItemDatabase:
	var items := ItemDatabase.new()
	items.load_dir()
	return items


static func _pool(id: String, rows: Array) -> RewardPool:
	var p := RewardPool.new()
	p.id = StringName(id)
	var es: Array[RewardPoolEntry] = []
	for r in rows:
		var e := RewardPoolEntry.new()
		e.item = StringName(r[0])
		e.weight = float(r[1])
		if r.size() > 2:
			e.min_depth = float(r[2])
		es.append(e)
	p.entries = es
	p.level_rarity_gain = 0.0
	return p


static func _row(c: Dictionary, id: String) -> Dictionary:
	for r in c["rows"]:
		if r["item"] == id:
			return r
	return {}


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-343 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 2}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.check(_pool("x", [["bandage", 1]]), _items(), &"free_mode", 0.0, 0, 10, 1, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-343 · 实池：每格独立复算与原 cell 同；命中总量 = 样本数；期望同；problems 同口径同顺序")
	var items := _items()
	var pools := RewardPool.load_all()
	var chapters := ["free_mode", "clockwork_hourglass"]
	var calc := 0
	var fluct := 0
	var cells := 0
	var total_ok := true
	var exp_ok := true
	for pid in pools:
		for ch in chapters:
			for d in Stats.DEPTHS:
				for lv in Stats.LEVELS:
					var sd := hash("%s:%s:%s:%d:%d" % [pid, ch, d, lv, 7])
					var c := M.check(pools[pid], items, StringName(ch), d, lv, 400, sd)
					cells += 1
					if c["why"] != "ok":
						continue
					calc += int(c["kinds"]["calc_error"])
					fluct += int(c["kinds"]["fluctuation"])
					var sum := 0
					for r in c["rows"]:
						sum += int(r["hits"])
					total_ok = total_ok and sum == 400 and int(c["hits_total"]) == 400
					for k in c["exp"]:
						exp_ok = exp_ok and absf(float(c["exp"][k]) - float(c["orig"]["exp"][k])) < 1e-6
	t.eq(calc, 0, "%d 格：没有一行算出来与原表不同" % cells)
	t.check(total_ok, "每格各件命中加起来 = 400")
	t.check(exp_ok, "期望稀有度、价值、重量、格数、材料比例与原表同")
	t.check(fluct >= 0, "超出 ±4 个标准差的一次采样波动 %d 行（只是波动，不算错）" % fluct)
	var table := Stats.table(pools, items, chapters, 200, 3)
	t.eq(table.size(), M.order(pools, chapters).size(), "原 table 格数 = 池 × 章节 × 3 深度 × 4 难度")
	var keys: Array = table.map(func(c: Dictionary) -> String: return "%s|%s|%.1f|%d" % [c["pool"], c["chapter"], c["depth"], c["level"]])
	t.eq(keys, M.order(pools, chapters), "原 table 排序：池按 id、章节照给、深度、难度")
	t.eq(M.problems_of(table).size(), Stats.problems(table).size(), "重数的问题行数与原 problems 同")
	var empty_ok := true
	for c in table:
		if bool(c["empty"]):
			empty_ok = empty_ok and (c["rows"] as Array).is_empty() and (c["exp"] as Dictionary).is_empty()
	t.check(empty_ok, "原表空格没有行、没有期望")


static func run_small(t: TestCase) -> void:
	t.begin("MOD-343 · 小池：空池、必出、低概率零命中、同物多行、深度边界")
	var items := _items()
	var e := M.check(_pool("empty", []), items, &"free_mode", 0.0, 0, 100, 1)
	t.eq([e["why"], e["eligible"], e["rows"]], ["empty", 0, []], "空池：没有合格候选，不抽")
	t.check(bool(Stats.cell(_pool("empty", []), items, &"free_mode", 0.0, 0, 100, 1)["empty"]), "原 cell 也报空")
	var one := M.check(_pool("one", [["bandage", 3]]), items, &"free_mode", 0.0, 0, 50, 2)
	var r1 := _row(one, "bandage")
	t.eq([r1["p"], r1["hits"], r1["rate"], r1["off"], r1["z"], r1["kind"]], [1.0, 50, 1.0, false, 0.0, "ok"], "必出：概率 1、50 次全中、不偏离")
	t.check(float(r1["lo"]) < 1.0 and float(r1["lo"]) > 0.999 and float(r1["hi"]) == 1.0, "必出：原区间下界按 1e-9 托底略低于 1（%.6f）" % r1["lo"])
	var low := M.check(_pool("low", [["bandage", 1], ["salve", 0.00001]]), items, &"free_mode", 0.0, 0, 200, 3)
	var r2 := _row(low, "salve")
	t.eq([r2["hits"], r2["rate"], r2["off"], r2["kind"]], [0, 0.0, false, "ok"], "低概率零命中：0 次、不偏离")
	t.check(float(r2["hi"]) < 0.001 and float(r2["wilson"][1]) > 0.01, "零命中：原区间上界只有 %.6f，Wilson 上界 %.4f" % [r2["hi"], r2["wilson"][1]])
	var multi := M.check(_pool("multi", [["bandage", 1], ["bandage", 2], ["salve", 1]]), items, &"free_mode", 0.0, 0, 400, 4)
	t.eq([multi["eligible"], multi["rows_per_item"], _row(multi, "bandage")["p"]], [2, {"bandage": 2, "salve": 1}, 0.75], "同物两行：合成一件，概率 0.75")
	t.eq(multi["kinds"]["calc_error"], 0, "同物两行：与原表同")
	var deep := _pool("deep", [["bandage", 1], ["salve", 1, 0.5]])
	deep.level_depth_relax = 0.025
	t.eq(M.check(deep, items, &"free_mode", 0.5, 0, 10, 1)["eligible"], 2, "深度正好 0.5：门槛 0.5 的行合格")
	t.eq(M.check(deep, items, &"free_mode", 0.49, 0, 10, 1)["eligible"], 1, "深度 0.49：不合格")
	t.eq(M.check(deep, items, &"free_mode", 0.49, 1, 10, 1)["eligible"], 2, "深度 0.49 难度 1：放宽 0.025 后合格")
	t.eq(M.check(deep, items, &"free_mode", 0.47, 1, 10, 1)["eligible"], 1, "深度 0.47 难度 1：仍不合格")


static func run_samples(t: TestCase) -> void:
	t.begin("MOD-343 · 不同样本数与零样本：命中总量 = 样本数；零样本不报命中率")
	var items := _items()
	var pool := _pool("med", [["bandage", 2], ["salve", 1], ["bandage_roll", 1]])
	for n in [1, 10, 1000]:
		var c := M.check(pool, items, &"free_mode", 0.0, 0, n, 5)
		var sum := 0
		for r in c["rows"]:
			sum += int(r["hits"])
		t.eq([c["hits_total"], sum, c["kinds"]["calc_error"]], [n, n, 0], "样本 %d：命中总量 %d，与原表同" % [n, n])
	var widths: Array = [1, 10, 1000].map(func(n: int) -> float:
		var r := _row(M.check(pool, items, &"free_mode", 0.0, 0, n, 5), "bandage")
		return float(r["wilson"][1]) - float(r["wilson"][0]))
	t.check(widths[0] > widths[1] and widths[1] > widths[2], "样本越多区间越窄 %s" % str(widths))
	var z := M.check(pool, items, &"free_mode", 0.0, 0, 0, 5)
	t.eq([z["why"], z["hits_total"], _row(z, "bandage")["rate"], _row(z, "bandage")["off"]], ["no_samples", 0, null, null], "零样本：不报命中率、不判偏离")
	var o := Stats.cell(pool, items, &"free_mode", 0.0, 0, 0, 5)
	t.check(is_nan(float(o["rows"][0]["rate"])), "原 cell 零样本时命中率是 NaN（除零，宿主发现）")


static func run_kinds(t: TestCase) -> void:
	t.begin("MOD-343 · 偏离分开：一次采样波动（算得对）与计算错误（同一份命中算得不同）")
	var items := _items()
	var pool := _pool("rare", [["bandage", 999], ["salve", 1]])
	var found := {}
	for sd in range(1, 400):
		var c := M.check(pool, items, &"free_mode", 0.0, 0, 20, sd)
		if int(c["kinds"]["fluctuation"]) > 0:
			found = c
			break
	t.check(not found.is_empty(), "低概率件 20 次里中一次：超出 ±4 个标准差")
	if not found.is_empty():
		var r := _row(found, "salve")
		t.eq([r["hits"], r["off"], r["kind"], found["kinds"]["calc_error"]], [1, true, "fluctuation", 0], "这是一次采样波动，计算与原表一致")
		t.check(float(r["z"]) > 4.0, "离理论 %.1f 个标准差" % r["z"])
		var bad: Dictionary = (r["orig"] as Dictionary).duplicate()
		bad["hi"] = float(bad["hi"]) + 0.01
		t.eq(M.classify(r, bad), "calc_error", "同一份命中、区间上界不同：计算错误")
		bad = (r["orig"] as Dictionary).duplicate()
		bad["off"] = false
		t.eq(M.classify(r, bad), "calc_error", "同一份命中、偏离标记不同：计算错误")
		t.eq(M.classify(r, {}), "calc_error", "原表缺这一行：计算错误")
