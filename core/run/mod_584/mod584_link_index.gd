## MOD-584：环图候选连边（[method RingMapGenerator._link_candidates]）期间的两种查询加速，在隔离副本里对照。
##
## [Probe] 是 [RingMapGenerator] 的子类，只在 _link_candidates 执行期间（窗口内）换掉查询：
## - local：已有边的局部查边表（"小id:大id" → 边），代替 [method MapGraph.edge_between]；窗口里每次连边就地补表；
## - ring：径向边按外环号分桶（桶内保持原边序），代替 [method RingMapGenerator._crossers] 扫全部边；
## - both：两者合用；base：不换，只记录。
## 窗口外（骨架、高危区生长树、修补）一律走原实现。四岔、借道、回退分支原样照抄，只把查询换成本类的。
## 每次查边、查交叉、连边都记一行，比的是各模式之间逐行一致；建表、更新、回退的耗时都算进窗口耗时
class_name Mod584LinkIndex
extends RefCounted

const MODES: Array[StringName] = [&"base", &"local", &"ring", &"both"]


class Probe extends RingMapGenerator:
	var mode: StringName = &"base"
	var record := true
	var in_window := false
	## 每次 build（一次尝试）一份：{lookups, crossers, joins, links, rng, quads, detours, usec, table, index, stale}
	var attempts_log: Array[Dictionary] = []
	var cur: Dictionary = {}
	var table: Dictionary = {}
	var index: Dictionary = {}

	func use_table() -> bool:
		return mode == &"local" or mode == &"both"

	func use_index() -> bool:
		return mode == &"ring" or mode == &"both"

	func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
		cur = {"lookups": [], "crossers": [], "joins": [], "links": [], "rng": [], "quads": 0, "detours": 0, "usec": 0,
			"table": 0, "index": 0, "stale": [], "updates": 0, "reached": false}
		var g := super.build(cfg, rng)
		cur["ok"] = g != null
		cur["note"] = build_note
		if g != null:
			cur["edges"] = edge_list(g)
			cur["protected"] = _sorted_protected()
		attempts_log.append(cur)
		return g

	func _sorted_protected() -> Array:
		var keys := _protected_edges.keys()
		keys.sort()
		return keys

	static func edge_list(g: MapGraph) -> Array[String]:
		var out: Array[String] = []
		for e in g.edges:
			out.append("%d>%d:%s" % [e.from_id, e.to_id, e.kind])
		return out

	## 窗口：建表 / 分桶（计时含在内），跑原流程的照抄，最后核表是否还对得上图
	func _link_candidates() -> void:
		cur["reached"] = true
		var t0 := Time.get_ticks_usec()
		table = {}
		index = {}
		if use_table():
			for e in _graph.edges:
				var k := MapJunctions.edge_key(e.from_id, e.to_id)
				if not table.has(k):
					table[k] = e
			cur["table"] = table.size()
		if use_index():
			for e in _graph.edges:
				_index_add(e)
			cur["index"] = _index_size()
		in_window = true
		_link_candidates_copy()
		in_window = false
		cur["usec"] = Time.get_ticks_usec() - t0
		if use_table():
			cur["stale"] = _table_drift()
		table = {}
		index = {}

	func _index_add(e: MapEdge) -> void:
		if e == null or e.kind != &"radial":
			return
		var r1 := int(_graph.get_node(e.from_id).layout.get("ring", 0))
		var r2 := int(_graph.get_node(e.to_id).layout.get("ring", 0))
		var hi := maxi(r1, r2)
		if not index.has(hi):
			index[hi] = [] as Array[MapEdge]
		(index[hi] as Array[MapEdge]).append(e)

	func _index_size() -> int:
		var n := 0
		for k in index:
			n += (index[k] as Array).size()
		return n

	## 表和图对不上的键（窗口结束时核一次：表该和图上的边一一对应）
	func _table_drift() -> Array[String]:
		var out: Array[String] = []
		var seen := {}
		for e in _graph.edges:
			var k := MapJunctions.edge_key(e.from_id, e.to_id)
			seen[k] = true
			if not table.has(k):
				out.append("缺 " + k)
		for k in table:
			if not seen.has(k):
				out.append("多 " + String(k))
		return out

	func _edge(a: int, b: int) -> MapEdge:
		var e: MapEdge
		if in_window and use_table():
			e = table.get(MapJunctions.edge_key(a, b), null)
		else:
			e = _graph.edge_between(a, b)
		if in_window and record:
			(cur["lookups"] as Array).append("%d>%d=%s" % [a, b, "-" if e == null else MapJunctions.edge_key(e.from_id, e.to_id)])
		return e

	func _added(e: MapEdge) -> void:
		if e == null:
			return
		if use_table():
			var k := MapJunctions.edge_key(e.from_id, e.to_id)
			if not table.has(k):
				table[k] = e
			cur["updates"] = int(cur["updates"]) + 1
		if use_index():
			_index_add(e)

	## [method RingMapGenerator._link_candidates] 照抄：查边换成 [method _edge]，连上的边补进表 / 桶
	func _link_candidates_copy() -> void:
		var count := _cfg.ring_count()
		for r in range(1, count + 1):
			var slots := maxi(1, _cfg.slots_for_ring(r))
			var map: Dictionary = _ring_slots[r]
			for slot in _sorted_keys(map):
				var nxt := _ring_next(r, slot, 1)
				if slots > 1 and nxt >= 0 and slot != nxt \
						and _edge(int(map[slot]), int(map[nxt])) == null:
					var e := _graph.connect_nodes(int(map[slot]), int(map[nxt]), &"tangential")
					_added(e)
					if record:
						(cur["joins"] as Array).append("弧 %d-%d %s" % [int(map[slot]), int(map[nxt]), "新" if e != null else "拒"])
			for slot in _sorted_keys(map):
				var from_id := int(map[slot])
				var want := _rng.randi_range(maxi(1, _cfg.radial_links.x), maxi(1, _cfg.radial_links.y))
				if record:
					(cur["rng"] as Array).append(_rng.state)
				for target in _nearest_inward(from_id, r - 1, want):
					_link(from_id, target, false)

	func _link(p: int, t: int, protect: bool, may_reroute: bool = true) -> Array[int]:
		if not in_window:
			return super._link(p, t, protect, may_reroute)
		var res := _link_copy(p, t, protect, may_reroute)
		if record:
			(cur["links"] as Array).append("%d→%d %s %s" % [p, t, res[1], res[0]])
		return res[0]

	## [method RingMapGenerator._link] 照抄，多返回一个原因：同环/已有、直连、多条挡、不许借道、四岔、借道、让不开
	func _link_copy(p: int, t: int, protect: bool, may_reroute: bool) -> Array:
		var none: Array[int] = []
		if p == t:
			return [none, "同点"]
		var rp := int(_graph.get_node(p).layout.get("ring", 0))
		var rt := int(_graph.get_node(t).layout.get("ring", 0))
		if _edge(p, t) != null or rp == rt:
			_join(p, t, protect)
			return [[t] as Array[int], "已有或同环"]
		var blockers := _crossers(p, t, {})
		if blockers.is_empty():
			_join(p, t, protect)
			return [[t] as Array[int], "直连"]
		if blockers.size() > 1 or not may_reroute:
			return [none, "多条挡" if blockers.size() > 1 else "不许借道"]
		var e: MapEdge = blockers[0]
		var q := e.from_id if int(_graph.get_node(e.from_id).layout["ring"]) == rp else e.to_id
		var u := e.other(q)
		if _can_quad(p, t, q, u) and _graph.edges_of(q).size() < 3 and _graph.edges_of(u).size() < 3:
			for pair in [[p, t], [q, u], [p, q], [u, t], [p, u], [q, t]]:
				_join(int(pair[0]), int(pair[1]), true)
			for id in [q, u]:
				_protected_nodes[id] = true
			cur["quads"] = int(cur["quads"]) + 1
			return [[t] as Array[int], "四岔"]
		for x in [q, u]:
			if _graph.edges_of(x).size() >= 4 or not _zones_agree([p, t, x]):
				continue
			if not _within_limit(p, x) or not _within_limit(x, t):
				continue
			if not _crossers(p, x, {}).is_empty() or not _crossers(x, t, {}).is_empty():
				continue
			_join(p, x, protect)
			_join(x, t, protect)
			cur["detours"] = int(cur["detours"]) + 1
			return [[x, t] as Array[int], "借道 %d" % x]
		return [none, "让不开"]

	func _join(a: int, b: int, protect: bool) -> void:
		if not in_window:
			super._join(a, b, protect)
			return
		var tag := "重复"
		if _edge(a, b) == null:
			var same_ring: bool = _graph.get_node(a).layout["ring"] == _graph.get_node(b).layout["ring"]
			var e := _graph.connect_nodes(a, b, &"tangential" if same_ring else &"radial")
			_added(e)
			tag = "新" if e != null else "拒"
		if protect:
			_protected_edges[MapJunctions.edge_key(a, b)] = true
		if record:
			(cur["joins"] as Array).append("连 %d-%d %s%s" % [a, b, tag, " 保护" if protect else ""])

	func _crossers(a: int, b: int, ignore: Dictionary) -> Array[MapEdge]:
		var out: Array[MapEdge]
		if in_window and use_index():
			out = _crossers_index(a, b, ignore)
		else:
			out = super._crossers(a, b, ignore)
		if in_window and record:
			var keys: Array[String] = []
			for e in out:
				keys.append(MapJunctions.edge_key(e.from_id, e.to_id))
			var ig := ignore.keys()
			ig.sort()
			(cur["crossers"] as Array).append("%d-%d 忽略%s 挡%s" % [a, b, ig, keys])
		return out

	## 只看外环号为 hi 的那一桶（原实现的「起点在 hi 或 hi-1 环」里，能和 a–b 交叉的只有夹在同一对环之间的，外环号必是 hi）；桶内是原边序
	func _crossers_index(a: int, b: int, ignore: Dictionary) -> Array[MapEdge]:
		var out: Array[MapEdge] = []
		var ra := int(_graph.get_node(a).layout.get("ring", 0))
		var rb := int(_graph.get_node(b).layout.get("ring", 0))
		if ra == rb or mini(ra, rb) == 0:
			return out
		for e in index.get(maxi(ra, rb), []):
			if not ignore.has(MapJunctions.edge_key(e.from_id, e.to_id)) and edges_cross(_graph, a, b, e.from_id, e.to_id):
				out.append(e)
		return out


## 一种模式跑一个种子：返回 {graph 是否成, attempts（每次尝试的记录）, rng_end}
static func run(cfg: Resource, base_seed: int, mode: StringName, record: bool = true) -> Dictionary:
	var p := Probe.new()
	p.mode = mode
	p.record = record
	var g := p.generate(cfg, base_seed)
	return {"ok": g != null, "attempts": p.attempts_log, "used": p.attempts_used, "edges": Probe.edge_list(g) if g != null else []}


## 比两份记录（[param a] = base），返回第一处不同（没有 = 空）
static func first_diff(a: Dictionary, b: Dictionary) -> String:
	if int(a["used"]) != int(b["used"]):
		return "尝试次数 %d / %d" % [a["used"], b["used"]]
	for i in (a["attempts"] as Array).size():
		var x: Dictionary = a["attempts"][i]
		var y: Dictionary = b["attempts"][i]
		for key in ["lookups", "crossers", "joins", "links", "rng"]:
			var xs: Array = x[key]
			var ys: Array = y[key]
			for j in mini(xs.size(), ys.size()):
				if xs[j] != ys[j]:
					return "第 %d 次尝试 %s 第 %d 行：%s / %s" % [i + 1, key, j + 1, xs[j], ys[j]]
			if xs.size() != ys.size():
				return "第 %d 次尝试 %s 行数 %d / %d" % [i + 1, key, xs.size(), ys.size()]
		for key in ["ok", "note", "edges", "protected", "quads", "detours"]:
			if x.get(key) != y.get(key):
				return "第 %d 次尝试 %s 不同" % [i + 1, key]
	if a["edges"] != b["edges"]:
		return "成图边序不同"
	return ""
