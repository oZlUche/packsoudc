## MOD-584：环图候选连边期间换成局部查边表 / 按环分桶查交叉，在隔离副本里逐行对照原实现。
## 自由模式的环图配置按开局屏的规模套（同 MapSource._resolve_random），种子走 MapGenerator.generate 的重试
extends RefCounted

const Q := preload("res://core/run/mod_584/mod584_link_index.gd")
const CHAPTER := "res://data/chapters/free_mode.tres"
## 测试里抽的种子（全量 5301–5380 在 tools/mod_584_link_table.gd）
const SEEDS: Array[int] = [5301, 5302, 5377]


## 规模 [param scale_id] 的配置（复制一份，不改章节资产）
static func config(scale_id: StringName) -> Resource:
	var ch: ChapterDef = load(CHAPTER)
	var cfg: Resource = ch.map_source.generator_config.duplicate(true)
	var p = cfg.call("scale_by_id", scale_id)
	cfg.call("apply_scale", scale_id, int(p.rings.x))
	return cfg


## 原版生成器（不经子类）的结果：尝试次数、成图边序
static func original(cfg: Resource, base_seed: int) -> Dictionary:
	var gen := RingMapGenerator.new()
	var g := gen.generate(cfg, base_seed)
	return {"used": gen.attempts_used, "edges": Q.Probe.edge_list(g) if g != null else []}


static func run_modes_agree(t: TestCase) -> void:
	for scale_id in [&"large", &"medium"]:
		var cfg := config(scale_id)
		for s in SEEDS:
			var orig := original(cfg, s)
			var base := Q.run(cfg, s, &"base")
			t.eq(int(base["used"]), int(orig["used"]), "%s %d：子类照抄与原版尝试次数一样（%d）" % [scale_id, s, orig["used"]])
			t.check(base["edges"] == orig["edges"], "%s %d：子类照抄与原版成图边序一样" % [scale_id, s])
			for m in [&"local", &"ring", &"both"]:
				var r := Q.run(cfg, s, m)
				var d := Q.first_diff(base, r)
				t.eq(d, "", "%s %d %s：逐行一致" % [scale_id, s, m])
				for a in r["attempts"]:
					t.eq((a["stale"] as Array).size(), 0, "%s %d %s：窗口结束时表和图对得上" % [scale_id, s, m])


static func run_retry_5377(t: TestCase) -> void:
	var cfg := config(&"large")
	var r := Q.run(cfg, 5377, &"both")
	t.check(int(r["used"]) > 1, "large 5377 要重试（%d 次）" % int(r["used"]))
	var reached := 0
	for a in r["attempts"]:
		if bool(a["reached"]):
			reached += 1
	t.check(reached >= 1, "至少一次尝试进了候选连边窗口（%d / %d）" % [reached, (r["attempts"] as Array).size()])


## 无四岔命中时的独立对照：手搭两环四点，先连 q–u（外 q、内 u），再连会和它交叉的 p–t —— 只有一条挡、度数够、同区 → 走四岔
static func run_quad_constructed(t: TestCase) -> void:
	for m in Q.MODES:
		var p := Q.Probe.new()
		p.mode = m
		var cfg := RingMapConfig.sample(2)
		p._cfg = cfg
		p._rng = RandomNumberGenerator.new()
		p._graph = MapGraph.new()
		p._protected_nodes = {}
		p._protected_edges = {}
		p.cur = {"lookups": [], "crossers": [], "joins": [], "links": [], "rng": [], "quads": 0, "detours": 0, "updates": 0}
		p._graph.layout_meta = {"ring_slots": {1: 8, 2: 8}, "edge_max_arc_span": 1}
		var ids := {}
		for row in [["p", 2, 0], ["q", 2, 1], ["u", 1, 0], ["t", 1, 1]]:
			var n := MapNode.new()
			n.id = 100 + ids.size()
			n.layout = {"ring": row[1], "order": row[2]}
			p._graph.add_node(n)
			ids[row[0]] = n.id
		p._graph.connect_nodes(ids["q"], ids["u"], &"radial")
		p.table = {}
		p.index = {}
		for e in p._graph.edges:
			p.table[MapJunctions.edge_key(e.from_id, e.to_id)] = e
			p._index_add(e)
		p.in_window = true
		var via: Array[int] = p._link(ids["p"], ids["t"], false)
		p.in_window = false
		t.eq(via, [ids["t"]] as Array[int], "%s：连上了" % m)
		t.eq(int(p.cur["quads"]), 1, "%s：走的是四岔（%s）" % [m, p.cur["links"]])
		t.eq(p._graph.edges.size(), 6, "%s：四点连满 6 条" % m)
		t.eq(p._protected_edges.size(), 6, "%s：6 条都保护" % m)
