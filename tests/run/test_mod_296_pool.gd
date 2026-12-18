## MOD-296 主题奖励池资格与有放回抽取（[Mod296Config] [Mod296Pool] [Mod296Run]）：全部真实奖励池（data/reward_pools）与临时小池，
## 原 RewardPool.weight_of / probabilities / draw；同 ID 多行、深度放宽边界、稀有度倾斜、缺定义、章节、空池、零抽、连续重复抽中；
## 逐次比原抽取与下一随机值，调用方随机数不动，理论概率不用抽样频次代替。
extends RefCounted


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", [])


static func _pool(rows: Array, gain: float = 0.0, relax: float = 0.0) -> RewardPool:
	var p := RewardPool.new()
	p.id = &"t296"
	p.level_rarity_gain = gain
	p.level_depth_relax = relax
	for r in rows:
		var e := RewardPoolEntry.new()
		e.item = StringName(String(r[0]))
		e.weight = float(r[1])
		if r.size() > 2:
			for k in (r[2] as Dictionary):
				if k == "chapters":
					e.chapters.assign(r[2][k])
				else:
					e.set(k, r[2][k])
		p.entries.append(e)
	return p


## 稀有度为 [param r] 的一件（按 id 排序取第一件）
static func _of_rarity(items: ItemDatabase, r: int) -> StringName:
	var ids: Array = items.ids()
	ids.sort_custom(func(a, b): return String(a) < String(b))
	for id in ids:
		if items.get_def(id).rarity == r:
			return id
	return &""


static func _rng(s: int) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = s
	return g


static func run_config(t: TestCase) -> void:
	t.begin("MOD-296 · 开关：缺省开，关 / 非布尔只停明细（仍给原 probabilities），存读；没池")
	t.eq(Mod296Config.from({}).why(), "", "缺省开")
	t.eq(Mod296Config.from({"pool.draw_detail": false}).why(), "off", "关")
	t.eq(Mod296Config.from({"pool.draw_detail": 0}).why(), "invalid", "非布尔")
	t.eq(Mod296Run.restore(Mod296Run.save(Mod296Config.from({"pool.draw_detail": false}))).why(), "off", "存读")
	var c := _content()
	var p: RewardPool = RewardPool.load_all()[&"medicine"]
	var ex := Mod296Pool.explain(p, c.items, c.chapter.id, 0.5, 0, Mod296Config.from({"pool.draw_detail": false}))
	t.eq([String(ex["why"]), (ex["rows"] as Array).size(), ex["orig"]], ["plain:off", 0, p.probabilities(c.items, c.chapter.id, 0.5, 0)], "关：只给原概率")
	t.eq(Mod296Pool.explain(null, c.items, c.chapter.id, 0.0, 0)["why"], "no_pool", "没池")
	t.eq(Mod296Pool.draws(p, c.items, c.chapter.id, 0.0, 0, null)["why"], "no_rng", "没随机数")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-296 · 全部真实池 × 深度 0 / 0.5 / 1 × 难度 0 / 6 / 12：逐行权重同原 weight_of，同物合计概率同原 probabilities，概率和为 1；逐次 20 抽同原 draw、下一随机值同")
	var c := _content()
	var pools := RewardPool.load_all()
	t.check(pools.size() >= 10, "真实池 %d 个" % pools.size())
	var bad := 0
	var draws_bad := 0
	var n := 0
	for pid in pools:
		var p: RewardPool = pools[pid]
		for d in [0.0, 0.5, 1.0]:
			for lv in [0, 6, 12]:
				n += 1
				var ex := Mod296Pool.explain(p, c.items, c.chapter.id, d, lv)
				if not bool(ex["ok"]):
					bad += 1
				var sum := 0.0
				for k in ex["items"]:
					sum += float(ex["items"][k]["p"])
				if not ex["items"].is_empty() and not is_equal_approx(sum, 1.0):
					bad += 1
				var g := _rng(n * 31 + 7)
				var dr := Mod296Pool.draws(p, c.items, c.chapter.id, d, lv, g, 20)
				if not bool(dr["ok"]):
					draws_bad += 1
	t.eq([bad, draws_bad], [0, 0], "%d 组全对上" % n)


static func run_same_id(t: TestCase) -> void:
	t.begin("MOD-296 · 同 ID 多行：A 两行（1 + 3，后一行深 0.5 才有）、B 一行 2 —— 浅处 A 只算一行，深处两行合起来 4/6；与原一致")
	var c := _content()
	var a := _of_rarity(c.items, 0)
	var b := _of_rarity(c.items, 1)
	var p := _pool([[a, 1.0], [a, 3.0, {"min_depth": 0.5}], [b, 2.0]])
	var sh := Mod296Pool.explain(p, c.items, c.chapter.id, 0.2, 0)
	t.eq([bool(sh["ok"]), sh["items"][String(a)]["rows"], String(sh["rows"][1]["why"])], [true, [0], "too_shallow"], "浅：A 只一行")
	t.check(is_equal_approx(float(sh["items"][String(a)]["p"]), 1.0 / 3.0), "浅：A = 1/3")
	var dp := Mod296Pool.explain(p, c.items, c.chapter.id, 0.6, 0)
	t.eq([bool(dp["ok"]), dp["items"][String(a)]["rows"]], [true, [0, 1]], "深：A 两行")
	t.check(is_equal_approx(float(dp["items"][String(a)]["p"]), 4.0 / 6.0), "深：A = 4/6，与原 %.4f" % float(dp["orig"][a]))


static func run_relax(t: TestCase) -> void:
	t.begin("MOD-296 · 深度放宽边界：最浅 0.5、每档放宽 0.025 —— 难度 0 深 0.49 不行；难度 1 深 0.475 恰好够（容差内），0.474 不行；难度 4 深 0.4 够；深度超 1 按 1 算")
	var c := _content()
	var a := _of_rarity(c.items, 0)
	var p := _pool([[a, 1.0, {"min_depth": 0.5}]], 0.0, 0.025)
	var cases := [[0.49, 0, "too_shallow"], [0.5, 0, ""], [0.475, 1, ""], [0.474, 1, "too_shallow"], [0.4, 4, ""], [0.39, 4, "too_shallow"]]
	for cs in cases:
		var r := Mod296Pool.row(p, 0, c.items, c.chapter.id, cs[0], cs[1])
		t.eq([String(r["why"]), bool(r["match"])], [cs[2], true], "深 %.3f 难度 %d：%s" % [cs[0], cs[1], cs[2] if cs[2] != "" else "合格"])
	var deep := _pool([[a, 2.0, {"deep_mult": 3.0}]])
	var r1 := Mod296Pool.row(deep, 0, c.items, c.chapter.id, 1.7, 0)
	t.eq([float(r1["depth"]), float(r1["deep"]), float(r1["weight"]), bool(r1["match"])], [1.0, 3.0, 6.0, true], "深度夹到 1：2 × 3")


static func run_tilt(t: TestCase) -> void:
	t.begin("MOD-296 · 稀有度倾斜：gain 0.1、难度 12 —— 稀有度 0 不变，稀有度 3 × (1 + 0.1 × 12 × 3) = 4.6；难度倍率 hard_mult^档；与原一致")
	var c := _content()
	var a := _of_rarity(c.items, 0)
	var r3 := _of_rarity(c.items, 3)
	t.check(r3 != &"", "有稀有度 3 的件")
	var p := _pool([[a, 1.0], [r3, 1.0, {"hard_mult": 1.05}]], 0.1, 0.0)
	var ex := Mod296Pool.explain(p, c.items, c.chapter.id, 0.0, 12)
	t.check(bool(ex["ok"]), "对账无差：%s" % str(ex["diff"]))
	t.check(is_equal_approx(float(ex["rows"][0]["tilt"]), 1.0) and is_equal_approx(float(ex["rows"][1]["tilt"]), 4.6), "倾斜 1 / 4.6")
	t.check(is_equal_approx(float(ex["rows"][1]["hard"]), pow(1.05, 12)), "难度倍率 1.05^12")
	var z := Mod296Pool.explain(p, c.items, c.chapter.id, 0.0, 0)
	t.check(is_equal_approx(float(z["items"][String(a)]["p"]), 0.5), "难度 0：各半")
	var no_db := Mod296Pool.row(p, 1, null, c.chapter.id, 0.0, 12)
	t.eq([float(no_db["tilt"]), bool(no_db["match"])], [1.0, true], "观察：不给道具库时不倾斜（原样）")


static func run_filters(t: TestCase) -> void:
	t.begin("MOD-296 · 缺定义、章节、零权重、空池：各自写为什么不合格；全不合格 → 空、原 probabilities 也空、draw 不动随机数")
	var c := _content()
	var a := _of_rarity(c.items, 0)
	var p := _pool([["no_such_item", 5.0], [a, 0.0], [a, 1.0, {"chapters": [&"other_chapter"]}], [a, 2.0]])
	var ex := Mod296Pool.explain(p, c.items, c.chapter.id, 0.0, 0)
	var whys := []
	for r in ex["rows"]:
		whys.append(String(r["why"]))
	t.eq(whys, ["no_def", "zero_weight", "chapter", ""], "四行：缺定义 / 零权重 / 章节 / 合格")
	t.eq([bool(ex["ok"]), float(ex["items"][String(a)]["p"])], [true, 1.0], "只剩一行：概率 1")
	var empty := _pool([["no_such_item", 5.0], [a, 0.0]])
	var e2 := Mod296Pool.explain(empty, c.items, c.chapter.id, 0.0, 0)
	t.eq([String(e2["why"]), e2["orig"], bool(e2["ok"])], ["empty", {}, true], "全不合格：空")
	var g := _rng(5)
	var st := g.state
	var dr := Mod296Pool.draws(empty, c.items, c.chapter.id, 0.0, 0, g, 3)
	t.eq([String(dr["why"]), dr["draws"], dr["orig"], bool(dr["ok"]), g.state], ["empty", [], [], true, st], "空池：不抽、原 draw 也空、下一随机值同、调用方 rng 不动")
	t.eq((Mod296Pool.explain(_pool([]), c.items, c.chapter.id, 0.0, 0))["why"], "empty", "没行的池")


static func run_zero_and_repeat(t: TestCase) -> void:
	t.begin("MOD-296 · 零抽与连续重复：n = 0 不消耗随机数；单候选抽 6 次 6 次都是它（有放回、streak 6）；两候选 50 抽逐次同原，连中记 streak")
	var c := _content()
	var a := _of_rarity(c.items, 0)
	var b := _of_rarity(c.items, 1)
	var p1 := _pool([[a, 1.0]])
	var g := _rng(9)
	var z := Mod296Pool.draws(p1, c.items, c.chapter.id, 0.0, 0, g, 0)
	t.eq([String(z["why"]), int(z["consumed"]), bool(z["ok"])], ["zero", 0, true], "零抽")
	var n0 := _rng(9).randi()
	t.eq(int(z["next"]), n0, "零抽后下一随机值 = 没抽过的")
	var one := Mod296Pool.draws(p1, c.items, c.chapter.id, 0.0, 0, g, 6)
	t.eq([one["orig"], int(one["max_streak"]), bool(one["ok"])], [[String(a), String(a), String(a), String(a), String(a), String(a)], 6, true], "单候选：6 次同一件")
	var p2 := _pool([[a, 1.0], [b, 9.0]])
	var two := Mod296Pool.draws(p2, c.items, c.chapter.id, 0.0, 0, _rng(77), 50)
	t.check(bool(two["ok"]), "50 抽逐次同原、下一随机值同：%s" % str(two["diff"]))
	t.check(int(two["max_streak"]) >= 2, "连续重复抽中（最长 %d）" % int(two["max_streak"]))
	var ex := Mod296Pool.explain(p2, c.items, c.chapter.id, 0.0, 0)
	t.check(is_equal_approx(float(ex["items"][String(b)]["p"]), 0.9), "理论概率 0.9（按权重，不按这 50 抽的频次）")
	for d in two["draws"]:
		if int(d["k"]) == 0:
			t.check(float(d["roll"]) >= 0.0 and float(d["roll"]) < 1.0, "第 1 抽掷数 %.4f" % float(d["roll"]))
