## MOD-613：环图配额补不齐的四类原因与误报边界。
## 小图：抢末位（先后冲突）、随机小问题全列举对照逐点试填；真实图：原配置与原生成器对照、精英下限 2 / 3、多类型抢位、
## 换种子可出图、配置矛盾、开关、诊断前后正式生成不变。全量种子与耗时在 tools/mod_613_quota_table.gd
extends RefCounted

const Q := preload("res://core/run/mod_613/mod613_quota_bounds.gd")


## 第 1 环三点一条线 1-2-3；精英与商店不许相邻；每类各要 1
static func last_slot() -> Array:
	var cfg := RingMapConfig.sample(2)
	cfg.spec_for_ring(1).quota = {"elite": [1, 1], "shop": [1, 1]}
	cfg.spec_for_ring(2).quota = {}
	cfg.no_adjacent = [["elite", "shop"]]
	var g := MapGraph.new()
	for i in [1, 2, 3]:
		var n := MapNode.new()
		n.id = i
		n.type = &"battle"
		n.layout = {"ring": 1}
		g.add_node(n)
	g.connect_nodes(1, 2)
	g.connect_nodes(2, 3)
	return [g, cfg]


static func run_last_slot(t: TestCase) -> void:
	t.begin("MOD-613 · 抢末位：精英先抽到中间点，商店没处放；同一拓扑放宽后有解 = 选点先后冲突")
	var conflicts := 0
	var fine := 0
	for s in range(1, 61):
		var pair := last_slot()
		var g: MapGraph = pair[0]
		var cfg: RingMapConfig = pair[1]
		var p := Q.problem_of(g, cfg, {})
		var ty := Q.Typer.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		ty.quota_only(g, cfg, rng, {})
		var shop_gap := false
		for f: Dictionary in ty.fills:
			if String(f["type"]) == "shop" and int(f["end"]) < int(f["need"]):
				shop_gap = true
		if shop_gap:
			conflicts += 1
			t.check(g.get_node(2).type == &"elite", "种子 %d：缺商店时精英在中间点" % s)
			var sol := Q.solve(p)
			t.check(String(sol["verdict"]) == "ok" and Q.check(p, sol["witness"]), "种子 %d：放宽后有见证填法 %s" % [s, str(sol["witness"])])
			t.check(Q.classify([], 1, "shop", "ok", "ok") == Q.ORDER, "种子 %d：归为选点先后冲突" % s)
		else:
			fine += 1
	t.check(conflicts > 0 and fine > 0, "60 个种子里有冲突也有凑齐（冲突 %d，凑齐 %d）" % [conflicts, fine])
	var b := Q.brute(Q.problem_of(last_slot()[0], last_slot()[1], {}))
	t.check(bool(b["feasible"]) and int(b["count"]) == 2, "全列举：恰好两种填法（精英在一端、商店在另一端），%s" % str(b))


## 随机小问题：直接造宽松模型（1～2 环、每环 2～4 点、随机边、固定点、危险度、被吸收、配额、禁邻）
static func random_problem(rng: RandomNumberGenerator) -> Dictionary:
	var types := ["elite", "shop", "rest"]
	var nodes := {}
	var adj := {}
	var id := 1
	var rings := rng.randi_range(1, 2)
	for r in range(1, rings + 1):
		for k in rng.randi_range(2, 4):
			var fixed := rng.randf() < 0.2
			nodes[id] = {"ring": r, "type": (types[rng.randi_range(0, 2)] if fixed else "battle"), "fixed": fixed, "danger": rng.randi_range(0, 2),
				"absorbed": rng.randf() < 0.15}
			adj[id] = []
			id += 1
	for a in nodes:
		for c in nodes:
			if int(a) < int(c) and rng.randf() < 0.4:
				adj[a].append(int(c))
				adj[c].append(int(a))
	var quota := {}
	for r in range(1, rings + 1):
		var per := {}
		for ty in types:
			var lo := rng.randi_range(0, 2)
			per[ty] = [lo, lo + rng.randi_range(0, 1)]
		quota[r] = per
	var pairs := []
	for pr in [["elite", "elite"], ["shop", "shop"], ["rest", "rest"], ["elite", "shop"]]:
		if rng.randf() < 0.5:
			pairs.append(pr)
	return {"nodes": nodes, "adj": adj, "quota": quota, "pairs": pairs, "haven": ["rest", "shop"], "mandatory": ["elite", "shop", "rest"], "danger_cap": 1}


static func run_brute(t: TestCase) -> void:
	t.begin("MOD-613 · 小图全列举：逐点试填与全排列结论一致；单环无解 → 联合无解；见证都过全规则")
	var rng := RandomNumberGenerator.new()
	rng.seed = 613
	var agree := 0
	var yes := 0
	var no := 0
	var ring_sound := true
	var witness_ok := true
	for k in 300:
		var p := random_problem(rng)
		var b := Q.brute(p)
		var s := Q.solve(p)
		if (String(s["verdict"]) == "ok") == bool(b["feasible"]) and String(s["verdict"]) != "unknown":
			agree += 1
		else:
			t.check(false, "第 %d 个问题不一致：逐点试填 %s，全列举 %s" % [k, str(s), str(b)])
		if bool(b["feasible"]):
			yes += 1
			witness_ok = witness_ok and Q.check(p, s["witness"])
		else:
			no += 1
		for r in p["quota"]:
			if String(Q.solve(p, Q.STEP_BUDGET, [int(r)])["verdict"]) == "none" and bool(b["feasible"]):
				ring_sound = false
	t.check(agree == 300, "300 个随机小问题全部一致（%d）" % agree)
	t.check(yes > 30 and no > 30, "有解 %d、无解 %d，两边都有足够样本" % [yes, no])
	t.check(ring_sound, "单环无解时全列举也无解")
	t.check(witness_ok, "所有见证填法过全规则")


static func run_host(t: TestCase) -> void:
	t.begin("MOD-613 · 原配置：副本与原生成器逐次一致（尝试次数、各点类型），配额无缺口")
	for sc in [&"medium", &"large"]:
		for s in [1, 2]:
			var c := Q.host_compare(Q.real(sc), s)
			t.check(bool(c["host_ok"]) and bool(c["ok"]) and bool(c["attempts_same"]) and bool(c["types_same"]),
				"%s 种子 %d：原 %d 次 / 副本 %d 次，类型一致 %s" % [sc, s, int(c["host_attempts"]), int(c["attempts"]), str(c["types_same"])])
	var sv := Q.survey(Q.real(&"medium"), [1, 2])
	t.check(String(sv["verdict"]["head"]) == "可出图" and (sv["verdict"]["kinds"] as Dictionary).is_empty(), "medium 结论：%s" % str(sv["verdict"]))


static func run_tight(t: TestCase) -> void:
	t.begin("MOD-613 · 精英下限 2：换种子可出图；停在「只剩原类型」不等于容量不足（误报反例）")
	var cfg := Q.uniform({"elite": [2, 2], "rest": [0, 1], "shop": [0, 1]})
	t.check(Q.config_check(cfg).is_empty(), "配置本身不矛盾")
	var r3 := Q.run_seed(cfg, 3)
	t.check(bool(r3["ok"]) and int(r3["attempts"]) == 9, "种子 3 第 %d 次出图" % int(r3["attempts"]))
	var gapped := 0
	for a: Dictionary in r3["tries"]:
		if not (a["gaps"] as Array).is_empty():
			gapped += 1
	t.check(gapped > 0, "出图之前有 %d 次尝试有配额缺口 —— 一次缺口不能判整份配置无解" % gapped)
	var r2 := Q.run_seed(cfg, 2)
	var stalled_order := 0
	for a: Dictionary in r2["tries"]:
		for g: Dictionary in a["gaps"]:
			if String(g["why"]) == "只剩原类型" and String(g["kind"]) == Q.ORDER:
				stalled_order += 1
				if stalled_order == 1:
					t.check(bool(a.get("witness_ok", false)), "第 %d 次：见证填法过全规则" % (int(a["i"]) + 1))
	t.check(stalled_order > 0, "种子 2：补缺停在「只剩原类型」、但这张拓扑放宽后有解的缺口 %d 个" % stalled_order)
	var v := Q.verdict(Q.config_check(cfg), [r2, r3])
	t.check(String(v["head"]) == Q.SAMPLING, "种子 2 用尽、种子 3 出图 → %s" % String(v["head"]))

	t.begin("MOD-613 · 精英下限 3：抽到的拓扑都容量不足，但只说抽到的拓扑")
	var cfg3 := Q.uniform({"elite": [3, 3], "rest": [0, 1], "shop": [0, 1]})
	var sv := Q.survey(cfg3, [1])
	t.check(int(sv["verdict"]["passed"]) == 0 and int(sv["verdict"]["topo"]["none"]) > 0, "种子 1：%s" % str(sv["verdict"]))
	t.check(String(sv["verdict"]["head"]) != Q.CONTRADICTION and String(sv["verdict"]["head"]).contains("不推出整份配置无解"), "结论不说整份无解：%s" % sv["verdict"]["head"])
	var capacity := 0
	for a: Dictionary in sv["runs"][0]["tries"]:
		for g: Dictionary in a["gaps"]:
			if String(g["kind"]) == Q.CAPACITY:
				capacity += 1
				var basis: Array = a["basis"]
				for b: Dictionary in basis:
					if int(b["ring"]) == int(g["ring"]):
						t.check(not (b["rows"] as Array).is_empty(), "容量不足的环有依据行：%s" % str(b))
				break
		if capacity > 0:
			break
	t.check(capacity > 0, "有单环放宽后仍无解的缺口")


static func run_crowd(t: TestCase) -> void:
	t.begin("MOD-613 · 多类型抢位（精英 2、休息 2、商店 1）：各类分开列，未知不冒充结论")
	var cfg := Q.uniform({"elite": [2, 2], "rest": [2, 2], "shop": [1, 1]})
	var r := Q.run_seed(cfg, 2, 6)
	var kinds := {}
	for a: Dictionary in r["tries"]:
		for g: Dictionary in a["gaps"]:
			kinds[g["kind"]] = true
			t.check([Q.CAPACITY, Q.CAPACITY_CROSS, Q.ORDER, Q.UNKNOWN].has(String(g["kind"])), "缺口归类 %s" % String(g["kind"]))
	t.check(not kinds.is_empty(), "6 次尝试的缺口种类：%s" % str(kinds.keys()))
	var a0: Dictionary = r["tries"][0]
	var shared := 0
	for b: Dictionary in a0["basis"]:
		shared += (b["shared"] as Array).size()
	t.check(shared > 0, "依据里列出了多类型共用候选（%d 组）" % shared)


static func run_contra(t: TestCase) -> void:
	t.begin("MOD-613 · 配置本身矛盾：与拓扑无关，结论只在这里说整份无解")
	var cfg := Q.uniform({"elite": [3, 2], "rest": [0, 1], "shop": [0, 1]})
	var c := Q.config_check(cfg)
	t.check(c.size() == 5 and String(c[0]["rule"]) == "下限大于上限", "五环都报下限大于上限：%s" % str(c[0]))
	var cfg2 := Q.uniform({"elite": [6, 6], "rest": [6, 6], "shop": [6, 6]})
	var c2 := Q.config_check(cfg2)
	var sum_rule := false
	for x in c2:
		sum_rule = sum_rule or String(x["rule"]) == "下限之和超过槽位"
	t.check(sum_rule, "下限之和 18 超过槽位：%s" % str(c2))
	t.check(Q.classify(c, 3, "elite", "ok", "ok") == Q.CONTRADICTION, "有矛盾时缺口归配置矛盾")
	var v := Q.verdict(c, [])
	t.check(String(v["head"]) == Q.CONTRADICTION, "结论 %s" % String(v["head"]))


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-613 · 开关与隔离：关了不跑；诊断前后正式生成结果不变；配置资产不变")
	var cfg := Q.real(&"medium")
	t.check(String(Q.look({Q.KEY: false}, cfg, [1])["why"]) == "关闭", "关闭")
	t.check(String(Q.look({Q.KEY: "yes"}, cfg, [1])["why"]) == "开关值不是布尔", "坏值")
	t.check(not Q.look({Q.KEY: false}, cfg, [1]).has("survey"), "关了没有诊断明细")
	var before := RingMapGenerator.new().generate(Q.real(&"medium"), 7)
	var on := Q.look({}, Q.uniform({"elite": [2, 2], "rest": [0, 1], "shop": [0, 1]}), [1], 4)
	var after := RingMapGenerator.new().generate(Q.real(&"medium"), 7)
	t.check(on.has("survey"), "开着有诊断明细")
	t.check(before != null and after != null and str(before.to_dict()) == str(after.to_dict()), "危险配置诊断前后，原配置正式生成同一张图")
	var asset: RingMapConfig = (load(Q.CHAPTER) as ChapterDef).map_source.generator_config
	var mins := 0
	for spec in asset.rings:
		for k in spec.quota:
			mins += int(spec.quota[k][0])
	t.check(mins == 0, "章节资产配额下限仍全为 0")


static func run_alone(t: TestCase) -> void:
	t.begin("MOD-613 · 依据：同类禁邻时单放最多几个 = 最大独立集")
	var pair := last_slot()
	var cfg: RingMapConfig = pair[1]
	cfg.no_adjacent = [["elite", "elite"]]
	var p := Q.problem_of(pair[0], cfg, {})
	t.check(Q.max_alone(p, [1, 2, 3] as Array[int], "elite") == 2, "一条线三点：两端各一个")
	t.check(Q.max_alone(p, [1, 2, 3] as Array[int], "shop") == 3, "不禁邻的类型：候选全可放")
