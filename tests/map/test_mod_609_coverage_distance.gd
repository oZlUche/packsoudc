## MOD-609：环图补覆盖的步数表按新增同类点局部更新，在隔离副本里逐轮对照整张重算。
## 小图：单向、到不了、来源已在、旧来源被替换（守卫回退）；抽样种子：照抄 = 原版，局部 = 照抄（每轮步数表、超标集合、得分、改型、随机流、成图）。
## 全量种子与耗时在 tools/mod_609_distance_table.gd
extends RefCounted

const Q := preload("res://core/run/mod_609/mod609_coverage_distance.gd")
const CHAPTER := "res://data/chapters/free_mode.tres"
const SEEDS: Array[int] = [5301, 5377]


static func config(scale_id: StringName) -> Resource:
	var ch: ChapterDef = load(CHAPTER)
	var cfg: Resource = ch.map_source.generator_config.duplicate(true)
	var p = cfg.call("scale_by_id", scale_id)
	cfg.call("apply_scale", scale_id, int(p.rings.x))
	return cfg


## 一条线 0-1-2-3-4-5，外加一个孤点 6；edges: [a, b, 单向]
static func line(edges: Array) -> MapGraph:
	var g := MapGraph.new()
	for i in 7:
		var n := MapNode.new()
		n.id = i
		n.type = &"battle"
		g.add_node(n)
	for e in edges:
		var ed := g.connect_nodes(int(e[0]), int(e[1]))
		ed.directed = bool(e[2])
	return g


static func run_small(t: TestCase) -> void:
	t.begin("MOD-609 · 小图：局部更新 = 整张重算（双向、单向、到不了、来源已在）")
	var both := [[0, 1, false], [1, 2, false], [2, 3, false], [3, 4, false], [4, 5, false]]
	var g := line(both)
	g.get_node(0).type = &"rest"
	var r := Q.local_vs_full(g, &"rest", 5)
	t.check(r["same"], "双向：在另一头加一个，步数表一样（%s）" % str(r["local"]))
	t.check(int(r["visits"]) < 7, "只走了更近的那一半（访问 %d）" % int(r["visits"]))
	var one := [[0, 1, true], [1, 2, true], [2, 3, true], [3, 4, true], [4, 5, true]]
	g = line(one)
	g.get_node(0).type = &"rest"
	r = Q.local_vs_full(g, &"rest", 3)
	t.check(r["same"], "单向 0→5：从 3 只往后更新（%s）" % str(r["local"]))
	t.eq(int((r["local"] as Dictionary).get(2, -1)), 2, "3 号往回走不了，2 号仍按 0 号算 2 步")
	t.check(not (r["local"] as Dictionary).has(6), "孤点 6 到不了，表里没有")
	g = line(both)
	g.get_node(2).type = &"rest"
	r = Q.local_vs_full(g, &"rest", 2)
	t.check(r["same"] and int(r["visits"]) == 0, "来源已在：什么都不动")


static func run_guard(t: TestCase) -> void:
	t.begin("MOD-609 · 守卫：旧来源消失 / 拓扑变了 → 整张重算")
	var g := line([[0, 1, false], [1, 2, false], [2, 3, false], [3, 4, false], [4, 5, false]])
	g.get_node(0).type = &"rest"
	var p := Q.Probe.new()
	p.mode = "local"
	p._g = g
	p._full(&"rest", "首轮")
	g.get_node(5).type = &"rest"
	t.eq(p._local_ok(&"rest", 5), "", "只多了 5：能局部")
	g.get_node(3).type = &"rest"
	g.get_node(0).type = &"battle"
	t.eq(p._local_ok(&"rest", 3), "旧来源消失或换了类型", "【构造】0 号被换走：回退")
	p._full(&"rest", "旧来源消失或换了类型")
	g.connect_nodes(6, 0)
	t.eq(p._local_ok(&"rest", 3), "拓扑或方向变了", "【构造】多了一条边：回退")
	t.eq(p._local_ok(&"rest", -1), "无法确认新增点", "没有新增点：回退")


static func run_seeds(t: TestCase) -> void:
	t.begin("MOD-609 · large、medium 抽样种子：照抄 = 原版；局部更新逐轮一致")
	for scale_id in [&"large", &"medium"]:
		var cfg := config(scale_id)
		for s in SEEDS:
			var cap := Q.capture(cfg, s)
			t.check(bool(cap["ok"]), "%s %d：原版成图" % [scale_id, s])
			for k in (cap["shots"] as Array).size():
				var shot: Dictionary = cap["shots"][k]
				var orig := Q.replay(shot, "orig")
				var base := Q.replay(shot, "base")
				var local := Q.replay(shot, "local")
				if shot.has("types"):
					t.check(orig["types"] == shot["types"] and int(orig["rng"]) == int(shot["rng_after"]), "%s %d 第 %d 次：原版重放 = 原版生成" % [scale_id, s, k + 1])
				t.check(base["types"] == orig["types"] and int(base["rng"]) == int(orig["rng"]), "%s %d 第 %d 次：照抄 = 原版" % [scale_id, s, k + 1])
				t.eq(Q.first_diff(base, local), "", "%s %d 第 %d 次：局部逐轮一致（%d 轮，整张 %d / 局部 %d）" % [scale_id, s, k + 1, int(local["rounds"]), int(local["full"]), int(local["local"])])
