## MOD-588 环图生成器副本：只在独立副本上用。
## - build_copy：原 RingMapGenerator.build 逐行照抄，只把类型分配换成 Mod588Typer（mode replay 时不早停 = 原流程），
##   并在每次尝试记下补位后的覆盖判定、终判拒因、随机状态与分段耗时；
## - generate_copy：原 MapGenerator.generate 的循环照抄（同一 derive_seed、同一上限），用尽时不 push_error，末次诊断留在 last_text；
##   mode early：补位后覆盖不达标就结束这次尝试，记一条 coverage（文字同原校验格式）；
##   mode early_diag：同样结束类型分配，但不加传送点，直接把这张半成品图交给原整套校验，留下全部拒因（量保留诊断的成本与偏差）。
## replay 与原 generate 逐根对齐（图、尝试次数、failure_tally、末次诊断），证明副本照抄无误。
class_name Mod588Gen
extends RingMapGenerator

var mode := "replay"
var check := true
var keep_types := true
## 每次尝试：{seed, state, typed, fill_fail, fill_types, stopped, rules, fails, topo_us, type_us, cov_us, build_us, validate_us}
var tries: Array = []
var last_text := ""
var last_rules: Array = []
var _stopped := false


func generate_copy(cfg: Resource, base_seed: int, attempts: int = MAX_ATTEMPTS) -> MapGraph:
	attempts_used = 0
	failure_tally = {}
	tries = []
	last_text = ""
	last_rules = []
	var rng := RandomNumberGenerator.new()
	var last := MapValidation.new()
	for i in maxi(1, attempts):
		attempts_used = i + 1
		rng.seed = derive_seed(base_seed, i)
		build_note = ""
		_stopped = false
		tries.append({"seed": rng.seed, "typed": false, "fill_fail": [], "fill_types": {}, "stopped": false, "topo_us": 0, "type_us": 0, "cov_us": 0})
		var t0 := Time.get_ticks_usec()
		var graph := build(cfg, rng)
		var r: Dictionary = tries[-1]
		r["build_us"] = Time.get_ticks_usec() - t0
		r["state"] = rng.state
		var tv := Time.get_ticks_usec()
		last = MapValidation.new()
		if _stopped and mode == "early":
			for m: Dictionary in r["fill_fail"]:
				last.fail(&"coverage", Mod588Typer.coverage_text(m))
		elif graph == null:
			last.fail(&"build", build_note if build_note != "" else "生成器没能造出图")
		else:
			validate(graph, last)
		r["validate_us"] = Time.get_ticks_usec() - tv
		r["fails"] = last.failures.duplicate(true)
		r["rules"] = Mod588Gen.rules_of(last.failures)
		if last.ok() and not (_stopped and mode == "early_diag"):
			last_text = last.to_text()
			return graph
		var tally := last.tally()
		for rule in tally:
			failure_tally[rule] = int(failure_tally.get(rule, 0)) + int(tally[rule])
	last_text = last.to_text()
	last_rules = Mod588Gen.rules_of(last.failures)
	return null


static func rules_of(fails: Array) -> Array:
	var out := {}
	for f: Dictionary in fails:
		out[String(f["rule"])] = true
	var ks: Array = out.keys()
	ks.sort()
	return ks


## 原 build 的照抄（见文件头）
func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	var t_build := Time.get_ticks_usec()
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
	var topo_us := Time.get_ticks_usec() - t_build
	var typer := Mod588Typer.new()
	typer.check = check
	typer.keep_types = keep_types
	typer.stop_early = mode != "replay"
	var t_type := Time.get_ticks_usec()
	var assigned := typer.assign(_graph, _cfg, _rng)
	var r: Dictionary = tries[-1]
	r["topo_us"] = topo_us
	r["type_us"] = Time.get_ticks_usec() - t_type
	r["cov_us"] = typer.cov_us
	r["fill_fail"] = typer.fill_fail
	r["fill_types"] = typer.fill_types
	r["stopped"] = typer.stopped
	r["typed"] = true
	if not assigned:
		build_note = "类型分配失败：" + typer.note
		return null
	if typer.stopped:
		_stopped = true
		return _graph if mode == "early_diag" else null
	if keep_types and check:
		# 补位之后各步把 rest / shop 加了几个、去了几个（后续步骤能不能补上覆盖的直接指标）
		var added := 0
		var removed := 0
		for id in _graph.node_ids():
			var was := String(typer.fill_types.get(id, ""))
			var now := String(_graph.get_node(id).type)
			if was == now:
				continue
			if _cfg.coverage.has(now):
				added += 1
			if _cfg.coverage.has(was):
				removed += 1
		r["haven_added"] = added
		r["haven_removed"] = removed
	_add_portals()
	return _graph
