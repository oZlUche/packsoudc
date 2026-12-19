## MOD-524：拿 [Mod524PivotGen] 跑一批种子，按卡里列的情形计数，每种情形留第一个可复跑的种子。
class_name Mod524PivotSurvey
extends RefCounted

const GEN := preload("res://core/run/mod_524/mod524_pivot_gen.gd")

## 计数项（表里的列顺序）
const KEYS := [
	"maps", "failed", "pairs",
	"merge", "merge_core", "link", "link_existing", "link_wrap", "link_offset_lo", "link_offset_0", "link_offset_hi",
	"apart", "shared", "dup_cands",
	"exit", "arc", "long_arc", "arc_wrap", "arc_existing", "same_cell", "no_slot", "fell_through",
	"untried", "mismatch", "audit_bad",
]


## 一套配置跑 seeds 个种子（从 seed0 起）。返回 {counts, seeds, notes}
static func run(cfg: RingMapConfig, seed0: int, seeds: int) -> Dictionary:
	var counts := {}
	for key in KEYS:
		counts[key] = 0
	var first := {}
	var notes: Array[String] = []
	for s in range(seed0, seed0 + seeds):
		var gen = GEN.new()
		var g: MapGraph = gen.generate(cfg, s)
		if g == null:
			_hit(counts, first, "failed", s)
			continue
		_hit(counts, first, "maps", s)
		var outs: Dictionary = gen.outcomes()
		counts.pairs += outs.size()
		for key in outs:
			var kind := str(outs[key])
			_hit(counts, first, kind, s)
		for step in gen.adj_log:
			for row in step.rows:
				if row.kind == "apart":
					_hit(counts, first, "apart", s)
					continue
				if row.kind == "merge" and row.core:
					_hit(counts, first, "merge_core", s)
				if row.kind == "link":
					if row.edge_before:
						_hit(counts, first, "link_existing", s)
					if row.wrap:
						_hit(counts, first, "link_wrap", s)
					var off := int(row.offset)
					_hit(counts, first, "link_offset_0" if off == 0 else ("link_offset_lo" if off < 0 else "link_offset_hi"), s)
				if row.shared:
					_hit(counts, first, "shared", s)
				if int(row.cands) > 1:
					_hit(counts, first, "dup_cands", s)
		for plan in gen.arc_log:
			if plan.wrap:
				_hit(counts, first, "arc_wrap", s)
			if plan.existed:
				_hit(counts, first, "arc_existing", s)
		if not gen.untried_window_rings().is_empty():
			_hit(counts, first, "untried", s)
		if not gen.mismatches.is_empty():
			_hit(counts, first, "mismatch", s)
			notes.append("种子 %d：%s" % [s, gen.mismatches[0]])
		var bad: Array[String] = gen.audit(g)
		if not bad.is_empty():
			_hit(counts, first, "audit_bad", s)
			notes.append("种子 %d：%s" % [s, bad[0]])
	return {"counts": counts, "seeds": first, "notes": notes}


static func _hit(counts: Dictionary, first: Dictionary, key: String, s: int) -> void:
	counts[key] = int(counts.get(key, 0)) + 1
	if not first.has(key):
		first[key] = s


## 一张图的换道明细（逐环）：给证据和复跑用
static func detail(cfg: RingMapConfig, s: int) -> Array[String]:
	var out: Array[String] = []
	var gen = GEN.new()
	var g: MapGraph = gen.generate(cfg, s)
	if g == null:
		out.append("种子 %d：没生成出图" % s)
		return out
	out.append("种子 %d：安排环 %s，窗口 ±%d，调过相邻换道的环 %s，窗口里没调过的环 %s" % [s, gen.schedule,
		cfg.pivot_window, gen.tried_rings, gen.untried_window_rings()])
	for step in gen.adj_log:
		for row in step.rows:
			out.append("  第 %d 环 路线 %s 第 %d 次（安排 %d，偏 %+d）：%s 点 %d/%d%s%s%s" % [step.ring, row.pair, row.k,
				row.pivot, row.offset, row.kind, row.a, row.b, "，跨 0 号槽" if row.wrap else "",
				"，边原来就有" if row.edge_before else "", "，点被几对共用" if row.shared else ""])
	for e in gen.exit_log:
		if not (e.keys as Array).is_empty():
			out.append("  第 %d 环 路线 %d 出口弧标掉 %s" % [e.ring, e.route, e.keys])
	for plan in gen.arc_log:
		out.append("  兜底 第 %d 环 路线 %s 第 %d 次：%s 槽 %d→%d 点 %s%s%s" % [plan.ring, plan.pair, plan.k, plan.kind,
			plan.slot_a, plan.slot_b, plan.node_ids, "，跨 0 号槽" if plan.wrap else "", "，边原来都有" if plan.existed else ""])
	return out


## 钩子不改决定：同一种子，探针生成器与原生成器出的图逐点逐边相同（含 pivot_links / pivot_arcs）。返回不同的种子
static func differs_from_plain(cfg: RingMapConfig, seed0: int, seeds: int) -> Array[int]:
	var out: Array[int] = []
	for s in range(seed0, seed0 + seeds):
		var a: MapGraph = GEN.new().generate(cfg, s)
		var b: MapGraph = RingMapGenerator.new().generate(cfg, s)
		if _shape(a) != _shape(b):
			out.append(s)
	return out


static func _shape(g: MapGraph) -> String:
	if g == null:
		return "null"
	var edges: Array = []
	for e in g.edges:
		edges.append("%d-%d-%s" % [mini(e.from_id, e.to_id), maxi(e.from_id, e.to_id), e.kind])
	edges.sort()
	var types: Array = []
	for id in g.node_ids():
		types.append("%d:%s" % [id, g.get_node(id).type])
	return str([types, edges, g.layout_meta.get("pivot_links"), g.layout_meta.get("pivot_arcs")])


## 本卡用的配置：三套正式规模（小型样例、自由模式真实配置只读、大型样例）与三套只在本卡里改的变体
static func configs() -> Array:
	var real: RingMapConfig = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source.generator_config
	var win3 := RingMapConfig.sample(5)
	win3.pivot_window = 3
	var span0 := RingMapConfig.sample(5)
	span0.tangential_span_max = 0
	var span0_9 := RingMapConfig.sample(9)
	span0_9.tangential_span_max = 0
	return [
		["小型样例 5 环", RingMapConfig.sample(5), true],
		["自由模式真实配置 6 环", real, true],
		["大型样例 9 环", RingMapConfig.sample(9), true],
		["变体：窗口 ±3", win3, false],
		["变体：同环跨空 0", span0, false],
		["变体：9 环 + 跨空 0", span0_9, false],
	]
