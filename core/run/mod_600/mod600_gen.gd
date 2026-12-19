## MOD-600 环图生成器副本：原 RingMapGenerator.build 逐行照抄，只把类型分配换成可早停的 Mod600Typer；
## 早停时 build 返回 null，半成品图留在 stopped_graph（只给可证不变的那几条校验用，不做全套校验）。
class_name Mod600Gen
extends RingMapGenerator

var stop_early := false
var last_typer: Mod600Typer = null
var stopped_graph: MapGraph = null


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	stopped_graph = null
	last_typer = null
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
	var typer := Mod600Typer.new()
	typer.stop_early = stop_early
	last_typer = typer
	if not typer.assign(_graph, _cfg, _rng):
		build_note = "类型分配失败：" + typer.note
		return null
	if typer.stopped:
		stopped_graph = _graph
		build_note = "早停：补位后覆盖不达标"
		return null
	_add_portals()
	return _graph
