## MOD-603 环图生成器副本：完整 generate（派生种子、至多 32 次、按最终校验决定重试）照原样，build 照原样逐句抄一份，
## 只把类型分配换成 [Mod603Typer]（补下限只剩原类型时停止本轮补缺）。每次尝试记派生种子、补缺中途缺口、分配后最终缺口、拒因、末次诊断与最终图。
## 原生成器、原配置都不动；配置由调用方复制后传进来。
class_name Mod603Gen
extends RingMapGenerator

## 每次尝试：{i, seed, built, note, fills, final{"r:t": n}, fails[], tally{}, state, stopped_same, hit_guard, us}
var tries: Array[Dictionary] = []
var typer_last: Mod603Typer = null
var result: MapGraph = null


## 照 [method MapGenerator.generate]：同一个派生种子、同一个失败汇总；多记每次尝试
func generate(cfg: Resource, base_seed: int, attempts: int = MAX_ATTEMPTS) -> MapGraph:
	attempts_used = 0
	failure_tally = {}
	tries.clear()
	result = null
	var rng := RandomNumberGenerator.new()
	var last := MapValidation.new()
	for i in maxi(1, attempts):
		attempts_used = i + 1
		rng.seed = derive_seed(base_seed, i)
		build_note = ""
		typer_last = null
		var t0 := Time.get_ticks_usec()
		var graph := build(cfg, rng)
		var rec := {"i": i, "seed": rng.seed, "built": graph != null, "note": build_note, "fills": [], "final": {}, "fails": [], "tally": {}, "state": rng.state,
			"stopped_same": false, "hit_guard": false, "us": 0}
		if typer_last != null:
			rec["fills"] = typer_last.fills
			rec["stopped_same"] = typer_last.stopped_same
			rec["hit_guard"] = typer_last.hit_guard
			rec["trims"] = typer_last.trims
			for f: Dictionary in typer_last.fills:
				rec["final"]["%d:%s" % [int(f["ring"]), String(f["type"])]] = typer_last.final_count(int(f["ring"]), String(f["type"]))
		last = MapValidation.new()
		if graph == null:
			last.fail(&"build", build_note if build_note != "" else "生成器没能造出图")
		else:
			validate(graph, last)
		rec["us"] = Time.get_ticks_usec() - t0
		rec["fails"] = last.failures.duplicate(true)
		rec["tally"] = last.tally()
		rec["text"] = last.to_text()
		tries.append(rec)
		if last.ok():
			result = graph
			return graph
		var tally := last.tally()
		for rule in tally:
			failure_tally[rule] = int(failure_tally.get(rule, 0)) + int(tally[rule])
	return null


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	return _build_copy(cfg, rng)


## 原 RingMapGenerator.build 逐句抄来，只把 RingTypeAssigner 换成 Mod603Typer
func _build_copy(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	_cfg = cfg as RingMapConfig
	if _cfg == null or _cfg.ring_count() <= 0 or _cfg.routes.is_empty():
		return null
	_rng = rng
	_graph = MapGraph.new()
	_graph.layout_kind = &"ring"
	_graph.layout_meta = {
		"ring_count": _cfg.ring_count(), "ring_slots": {},
		# 这张图自己带着边长上限：校验、编辑器都从图上读，不必手上有配置
		"edge_max_ring_offset": _cfg.edge_max_ring_offset,
		"edge_max_slot_offset": _cfg.edge_max_slot_offset,
		"edge_max_arc_span": _cfg.tangential_span_max,
		"fill_cap": _cfg.fill_cap,
		"zone_rules": _rules().to_dict(),
	}
	_ring_slots = []
	_protected_nodes = {}
	_protected_edges = {}
	_next_id = 1
	_zones_missing = 0
	_zone_links = []
	_zone_heads = []
	_zone_gate_links = []
	_zones_skipped = 0
	_zones_on_route = {}
	_extra_steps = []
	_route_ends = {}
	_paths = []
	_styles = []
	_exit_tails = {}
	# 几片高危区由规模模板说了算：min 必须有，多出来的在 [min, max] 里随机
	_zone_range = _cfg.zone_count_range()
	# 指定了片数就要那么多（已经被夹进规模的范围了）；没指定就在范围里随机
	if _zone_range.y <= 0:
		_zones_pending = 0
	elif _cfg.zone_count >= 0:
		_zones_pending = _zone_range.y
	else:
		_zones_pending = _rng.randi_range(_zone_range.x, _zone_range.y)
	_zone_target = _zones_pending
	_pivot_done = {}
	_pivot_rings = _schedule_pivots()
	_graph.layout_meta["pivot_links"] = []
	_graph.layout_meta["pivot_arcs"] = []

	_make_core()
	if not _make_ring_nodes():
		return null
	if not _lay_skeleton():
		return null
	_lay_pivots()
	# 路线与换乘都铺完了，高危区才从非搜索路线的后半段岔出来、长进剩下的空位（报告 053 第三条）——
	# 和路线同步长的时候，它一半的失败是占走了路线自己的下一步
	_lay_zones()
	# 受保护的结构先建（骨架已经在了，接着是高危区的生长树），候选边后建 ——
	# 候选边碰上会交叉的情况自己让路，不能反过来让骨架去迁就它
	_link_zone_trees()
	_link_candidates()
	_isolate_zones()
	_repair_inward()
	_rescue_stranded()
	_reconnect_islands()
	_break_tangentials()
	_fix_crossings()
	# 拓扑齐了，再填类型。分开两步：出了错分得清是路没铺好还是类型填错了
	var typer := Mod603Typer.new()
	typer_last = typer
	if not typer.assign(_graph, _cfg, _rng):
		build_note = "类型分配失败：" + typer.note
		return null
	_add_portals()
	return _graph
