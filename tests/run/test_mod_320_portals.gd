extends RefCounted
## MOD-320：环图传送边配对与道路校验。实图（RingMapConfig.sample(5)，旁听生成器记下连边前的图与随机流位置）复演每次尝试，
## 与最终图逐对比；小图测零名额、点不足、最少步数边界、前一条边缩短后续距离、端点重复与非正代价；道路校验副本与存读。

const K := preload("res://core/run/mod_320/mod320_keys.gd")
const M := preload("res://core/run/mod_320/mod320_portals.gd")
const G := preload("res://core/run/mod_320/mod320_gen.gd")


static func _cfg(count: int, min_steps: int = 4, cost: int = 2) -> RingMapConfig:
	var cfg := RingMapConfig.sample(5)
	cfg.portal_count = count
	cfg.portal_min_steps = min_steps
	cfg.portal_cost = cost
	return cfg


## 一条直线 1-2-…-n（加一个结构点 0 挂在 1 上）
static func _line(n: int) -> MapGraph:
	var g := MapGraph.new()
	var s := MapNode.new()
	s.id = 0
	s.type = &"spawn"
	g.add_node(s)
	for i in range(1, n + 1):
		var m := MapNode.new()
		m.id = i
		m.type = &"battle"
		g.add_node(m)
	g.connect_nodes(0, 1)
	for i in range(1, n):
		g.connect_nodes(i, i + 1)
	return g


static func _state(sd: int) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	return r.state


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-320 · 明细开关：缺省开、布尔照用、非布尔只停这一项；零名额；点不足")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var pre := _line(6).to_dict()
	t.eq(M.replay(pre, _cfg(1), _state(1), {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	var zero := M.replay(pre, _cfg(0), _state(1))
	t.eq([zero["stop"], (zero["rows"] as Array).size(), zero["made"]], ["zero", 0, 0], "零名额：不抽")
	var gen := G.new()
	var g0 := gen.generate(_cfg(0), 3)
	t.eq(M.read(g0)["pairs"], [], "零名额实图：没有传送边")
	var tiny := MapGraph.new()
	for i in 2:
		var n := MapNode.new()
		n.id = i
		n.type = &"spawn" if i == 0 else &"battle"
		tiny.add_node(n)
	tiny.connect_nodes(0, 1)
	var few := M.replay(tiny.to_dict(), _cfg(2), _state(1))
	t.eq([few["stop"], few["candidates"], few["skipped"], few["tries"]], ["few_ids", 1, [0], 0], "只剩一个普通点：一次不抽（结构点 0 被滤掉）")


static func run_small(t: TestCase) -> void:
	t.begin("MOD-320 · 小图：最少步数边界、前一条边缩短后续距离、端点重复、非正代价")
	var pre := _line(6).to_dict()
	var keep := JSON.stringify(pre)
	var edge := M.replay(pre, _cfg(1, 5), _state(1))
	t.eq([edge["stop"], (edge["portals"] as Array)[0]["pair"] if edge["made"] > 0 else "", (edge["portals"] as Array)[0]["dist"] if edge["made"] > 0 else -1], ["filled", "1-6", 5], "最少 5 步：只有两头 1、6 恰好够（5 步）")
	var over := M.replay(pre, _cfg(1, 6), _state(1))
	t.eq([over["stop"], over["made"], over["tries"]], ["tries", 0, 400], "最少 6 步：一对都不够，抽满 400 次停")
	t.check(not (over["tally"] as Dictionary).has("made") and int((over["tally"] as Dictionary).get("short", 0)) > 0, "全是 short / same（%s）" % [over["tally"]])
	t.eq(JSON.stringify(pre), keep, "复演不改传入的图")
	# 前一条边缩短后续距离：直线 1…10，两条，最少 4 步；找一次被判 short、但只看道路其实够远的尝试
	var line := _line(10)
	var road := line.to_dict()
	var shortened := -1
	var used_seen := false
	for sd in range(1, 80):
		var r := M.replay(road, _cfg(2, 4), _state(sd))
		for row in r["rows"]:
			if row["why"] == "used":
				used_seen = true
			if row["why"] == "short" and r["made"] >= 1 and shortened < 0:
				var d := int(MapNavigator.distance_map(line, int(row["a"])).get(int(row["b"]), -1))
				if d >= 4:
					shortened = sd
					print("  · " + "种子 %d 第 %d 次：%d→%d 道路 %d 步，实时图（含已连传送边）只 %d 步，判不够" % [sd, row["try"], row["a"], row["b"], d, row["dist"]])
	t.check(shortened > 0, "找得到前一条传送边缩短后续距离的尝试")
	t.check(used_seen, "有抽到已用端点、跳过的尝试（端点不重复）")
	for c in [0, -3]:
		var r := M.replay(pre, _cfg(1, 3, c), _state(2))
		t.eq([r["cost_set"], r["cost_used"], (r["portals"] as Array)[0]["cost"] if r["made"] > 0 else -1], [c, 0, 0], "代价 %d：按 0 连" % c)
	var gen := G.new()
	var g := gen.generate(_cfg(2, 4, -3), 3)
	var costs: Array = []
	for row in M.read(g)["rows"]:
		costs.append(row["cost"])
	t.eq(costs, [0, 0], "实图代价 -3：两条都是 0")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-320 · 实图：复演逐对与最终图相同；不连结构点、端点不重复、两端道路步数够；道路校验副本与存读")
	for sd in [3, 7, 11]:
		var gen := G.new()
		var cfg := _cfg(3, 4, 2)
		var g := gen.generate(cfg, sd)
		t.not_null(g, "种子 %d 生成" % sd)
		if g == null:
			continue
		var rp := M.replay(gen.snap, cfg, gen.rng_state)
		var rd := M.read(g)
		var mine: Array = (rp["portals"] as Array).map(func(p: Dictionary) -> String: return String(p["pair"]))
		mine.sort()
		t.eq(mine, rd["pairs"], "种子 %d：复演连的 %s 与最终图同（尝试 %d 次，%s）" % [sd, mine, rp["tries"], rp["tally"]])
		t.eq(rp["stop"], "filled", "种子 %d：名额满了停" % sd)
		var ok := true
		for row in rd["rows"]:
			ok = ok and not bool(row["structural"]) and int(row["cost"]) == 2 and int(row["road_steps"]) >= 4
		t.check(ok, "种子 %d：不连结构点、代价 2、去传送边后两端道路 ≥ 4 步" % sd)
		var live_ok := true
		for p in rp["portals"]:
			live_ok = live_ok and int(p["dist"]) >= 4
		t.check(live_ok, "种子 %d：连的时候实时距离 ≥ 4" % sd)
		t.eq(rd["dup_ends"], [], "种子 %d：端点不重复" % sd)
		var rs := M.roads(g)
		t.eq([rs["copy_portals"], rs["roads_same"], rs["copy_edges"], rs["inside_run"], rs["after_run"]], [0, true, int(rs["edges"]) - int(rs["portals"]), 0, rs["portals"]], "种子 %d：副本只少传送边；run_without_portals 里看不到、跑完装回" % sd)
		t.check(rs["original_same"], "种子 %d：校验后原图存档逐字相同（版本号 +%d）" % [sd, rs["version_moved"]])
		t.eq(rs["load_pairs"], rs["pairs"], "种子 %d：存读保留传送边" % sd)
		t.eq(gen.calls, gen.attempts_used, "种子 %d：每次尝试都走到连边这一步（%d 次）" % [sd, gen.calls])
