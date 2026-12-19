## MOD-530：高危区精英和搜索点的实际落位。两种图：
## 小图：按一张小表手搭（每点给环、类型、区、危险），写路线成员、各区的成员与门点、预先锁定的点、两类最低数与种子；
## 宿主实例按 assign 开头摆好，只跑 _assign_zone_content，再用只含 zone_min 的类型规矩跑 RingTypeAssigner.validate。
## 实图：真实生成器（RingMapConfig.sample(N)）造出的拓扑，去掉传送边、类型全换回占位 battle，用记录版类型分配（Mod530Typer）完整跑一遍
## assign，记下高危区内容这一步前后的类型与锁定，再跑生成器自己的 validate。
## 独立账只用四张清单（区域成员、门点、路线、已锁定的点）与这一步开始时的随机数状态，自己排精英候选（先门后成员，滤掉路线上被吸收的点与锁定点，
## 不重复）、取前几个，再把余下未锁定的成员自己洗牌取搜索点，逐区列候选顺序、实际锁定与缺额。
class_name Mod530Bench
extends RefCounted

var cfg: Dictionary
var spec: Dictionary = {}
var real := false
var graph: MapGraph = null
var typer: Mod530Typer = null
var conf: RingMapConfig = null


static func small(p: Dictionary, raw: Variant = {}) -> Mod530Bench:
	var b := Mod530Bench.new()
	b.cfg = Mod530Keys.resolve(raw)
	b.spec = p.duplicate(true)
	for k in ["edges", "routes", "fixed"]:
		if not b.spec.has(k):
			b.spec[k] = []
	if not b.spec.has("min_elites"):
		b.spec.min_elites = 1
	if not b.spec.has("min_search"):
		b.spec.min_search = 2
	return b


static func real_map(p_seed: int, p_rings: int = 5, raw: Variant = {}) -> Mod530Bench:
	var b := Mod530Bench.new()
	b.cfg = Mod530Keys.resolve(raw)
	b.real = true
	b.spec = {"seed": p_seed, "rings": p_rings}
	return b


#region 宿主
func host() -> Dictionary:
	return _host_real() if real else _host_small()


func _host_small() -> Dictionary:
	graph = MapGraph.new()
	for row in spec.nodes:
		var n := MapNode.new()
		n.id = int(row[0])
		n.layout = {"ring": int(row[1])}
		n.type = StringName(row[2])
		n.zone = int(row[3]) if row.size() > 3 else 0
		n.danger = int(row[4]) if row.size() > 4 else 0
		graph.add_node(n)
	for e in spec.edges:
		graph.connect_nodes(int(e[0]), int(e[1]))
	for ids in spec.routes:
		graph.routes.append({"node_ids": (ids as Array).duplicate(), "style": ""})
	for z in spec.zones:
		graph.zones[int(z)] = {"node_ids": (spec.zones[z].members as Array).duplicate(), "gate_ids": (spec.zones[z].gates as Array).duplicate()}
	conf = RingMapConfig.new()
	for i in 3:
		conf.rings.append(RingSpec.new())
	conf.zone_spec = DangerZoneSpec.new()
	conf.zone_spec.min_elites = int(spec.min_elites)
	conf.zone_spec.min_search = int(spec.min_search)
	typer = Mod530Typer.new()
	typer._g = graph
	typer._cfg = conf
	typer._rng = RandomNumberGenerator.new()
	typer._rng.seed = int(spec.seed)
	typer._fixed = {}
	typer._assigned = {}
	typer._haven = []
	typer._mandatory = []
	typer._index_routes()
	typer._by_ring = {}
	typer._counts = {}
	for id in graph.node_ids():
		var r := typer._ring(id)
		if not typer._by_ring.has(r):
			typer._by_ring[r] = [] as Array[int]
			typer._counts[r] = {}
		(typer._by_ring[r] as Array[int]).append(id)
		typer._bump(r, String(graph.get_node(id).type), 1)
	for id in spec.fixed:
		typer._fixed[int(id)] = true
	typer._assign_zone_content()
	graph.layout_meta["type_rules"] = {"zone_min": {"elite": int(spec.min_elites), "search": int(spec.min_search)}}
	var v := MapValidation.new()
	RingTypeAssigner.validate(graph, v)
	return {"types": typer.types_after, "fixed": typer.fixed_after, "fails": v.tally(), "text": v.to_text()}


func _host_real() -> Dictionary:
	var gen := RingMapGenerator.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = MapGenerator.derive_seed(int(spec.seed), 0)
	conf = RingMapConfig.sample(int(spec.rings))
	var built := gen.build(conf, rng)
	if built == null:
		return {"built": false, "note": gen.build_note}
	graph = MapGraph.from_dict(built.to_dict())
	for e in graph.edges.duplicate():
		if (e as MapEdge).is_portal():
			graph.remove_edge(e)
	for id in graph.node_ids():
		graph.get_node(id).type = &"battle"
	typer = Mod530Typer.new()
	var r2 := RandomNumberGenerator.new()
	r2.seed = int(spec.seed) * 7919 + 1
	typer.assign(graph, conf, r2)
	var final_types := {}
	for id in graph.node_ids():
		final_types[id] = String(graph.get_node(id).type)
	var v := MapValidation.new()
	RingTypeAssigner.validate(graph, v)
	var v2 := MapValidation.new()
	gen.validate(graph, v2)
	return {"built": true, "types": typer.types_after, "fixed": typer.fixed_after, "fixed_before": typer.fixed_before, "final": final_types,
		"fails": v.tally(), "gen_fails": v2.tally()}
#endregion


#region 独立账
func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	if graph == null or typer == null:
		return {"none": true}
	var min_e: int = int(spec.min_elites) if not real else conf.zone_spec.min_elites
	var min_s: int = int(spec.min_search) if not real else conf.zone_spec.min_search
	# 四张清单
	var on_route := {}
	for r in graph.routes:
		for id in r["node_ids"]:
			on_route[int(id)] = true
	var locked := {}
	if real:
		for id in graph.goal_ids:
			locked[int(id)] = true
		for id in graph.entry_ids:
			locked[int(id)] = true
	else:
		for id in spec.fixed:
			locked[int(id)] = true
	var zone_of := {}
	var danger_of := {}
	var types := {}
	for id in graph.node_ids():
		zone_of[id] = _zone_at_start(id)
		danger_of[id] = graph.get_node(id).danger
		types[id] = ("spawn" if graph.entry_ids.has(id) else "battle") if real else _type0(id)
	var start_locked: Array = locked.keys()
	start_locked.sort()
	var rng := RandomNumberGenerator.new()
	rng.state = typer.state_before
	var rows: Array = []
	var zids: Array = graph.zones.keys()
	zids.sort()
	for z in zids:
		var members: Array = graph.zones[z]["node_ids"]
		var gates: Array = graph.zones[z].get("gate_ids", [])
		var row := {"zone": int(z), "members": members.duplicate(), "gates": gates.duplicate()}
		if members.is_empty():
			row.skip = "empty"
			rows.append(row)
			continue
		if int(danger_of[int(members[0])]) < 2:
			row.skip = "not_danger"
			rows.append(row)
			continue
		var absorbed := func(id: int) -> bool: return on_route.has(id) and int(zone_of[id]) != 0
		var pool: Array = []
		var dropped: Array = []
		for id in gates + members:
			id = int(id)
			if pool.has(id) or dropped.any(func(d): return d[0] == id):
				continue
			if absorbed.call(id):
				dropped.append([id, "route"])
				continue
			if locked.has(id):
				dropped.append([id, "locked"])
				continue
			pool.append(id)
		row.elite_pool = pool
		row.elite_dropped = dropped
		row.elites = pool.slice(0, mini(min_e, pool.size()))
		for id in row.elites:
			types[id] = "elite"
			locked[id] = true
		var spool: Array = []
		for id in members:
			if not locked.has(int(id)):
				spool.append(int(id))
		# 自己洗牌（从后往前，每位与 [0, i] 里随机一位交换）
		for i in range(spool.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp: Variant = spool[i]
			spool[i] = spool[j]
			spool[j] = tmp
		row.search_pool = spool
		row.search = spool.slice(0, mini(min_s, spool.size()))
		for id in row.search:
			types[id] = "search"
			locked[id] = true
		row.short = {"elite": maxi(0, min_e - (row.elites as Array).size()), "search": maxi(0, min_s - (row.search as Array).size())}
		row.outside = (row.elites as Array).filter(func(x): return not members.has(x))
		rows.append(row)
	var lk: Array = locked.keys()
	lk.sort()
	return {"rows": rows, "types": types, "fixed": lk, "start_locked": start_locked}


func _zone_at_start(id: int) -> int:
	return graph.get_node(id).zone


func _type0(id: int) -> String:
	for row in spec.nodes:
		if int(row[0]) == id:
			return String(row[2])
	return ""
#endregion


## 实图：高危区内容放下的点，最终类型还是不是它（后续步骤有没有改型），以及每区最终的精英与搜索数
func after(o: Dictionary, h: Dictionary) -> Array:
	var out: Array = []
	for row in o.rows:
		if row.has("skip"):
			continue
		var changed: Array = []
		for id in row.elites + row.search:
			var want: String = "elite" if (row.elites as Array).has(id) else "search"
			if String(h.final[id]) != want:
				changed.append([id, want, h.final[id]])
		var n := {"elite": 0, "search": 0}
		for id in row.members:
			var ty := String(h.final[int(id)])
			if n.has(ty):
				n[ty] += 1
		out.append({"zone": row.zone, "changed": changed, "final": n})
	return out


## 独立进程用的小图（与测试同形）：第 1 区成员 1..4（危险 2），区外 5、6，路线 [5, 1, 6]
static func preset(name: String, p_seed: int) -> Dictionary:
	var p := {"seed": p_seed,
		"nodes": [[1, 2, "battle", 1, 2], [2, 2, "battle", 1, 2], [3, 2, "battle", 1, 2], [4, 2, "battle", 1, 2], [5, 1, "battle"], [6, 3, "battle"]],
		"edges": [[5, 1], [1, 2], [2, 3], [3, 4], [1, 6]], "routes": [[5, 1, 6]],
		"zones": {1: {"members": [1, 2, 3, 4], "gates": [2]}}}
	match name:
		"normal":
			pass
		"gate_route":
			p.zones[1].gates = [1]
		"gate_dup":
			p.zones[1].gates = [3, 2, 3]
		"gate_out":
			p.zones[1].gates = [5]
		"fixed":
			p.fixed = [2, 3]
		"overflow":
			p.min_elites = 2
			p.min_search = 3
		"empty":
			p.zones[1].members = []
		"adjacent":
			p.nodes.append_array([[7, 2, "battle", 2, 2], [8, 2, "battle", 2, 2], [9, 2, "battle", 2, 2]])
			p.edges.append_array([[4, 7], [7, 8], [8, 9]])
			p.zones[2] = {"members": [7, 8, 9], "gates": [7]}
		_:
			return {}
	return p
