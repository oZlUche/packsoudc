## MOD-596：环图类型分配里，同一状态下三种查询的局部结果复用，在隔离副本里逐项对照原实现。
##
## 独立重放：[Capture] 照原生成器生成，每次尝试在拓扑齐了、类型还没填时（[method RingMapGenerator._fix_crossings] 之后）
## 存一份图和随机状态，填完类型（[method RingMapGenerator._add_portals] 之前）再存一份类型；
## [Probe] 继承 [RingTypeAssigner]，在副本上从同一份图、同一随机状态重放 assign，三项复用各自开关：
## - share：[method RingTypeAssigner._share_allows_leaving] 的「这条路线独占可换节点里有几个是 old」，键 = 路线 + old；
## - nearest：[method RingTypeAssigner._nearest_style]，键 = 节点；
## - pool：[method RingTypeAssigner._shared_pool]，键 = 路线对，交出去的是副本（不共享可写数组）。
## 只在能证明输入不变的地方复用：缓存只在 [constant WINDOWS] 这几步里开（这几步只经 _put_type 改类型、改固定点；
## 校准里临时改了又改回的那一下中间不查），每次 _put_type 一律清空 —— 不跨候选轮次、不跨改型。
## 材料补齐（_assign_material_kinds 直接写 _fixed）、高危区内容、路线两端不在窗口里，照原样每次现算。
class_name Mod596TypeReuse
extends RefCounted

const WINDOWS: Array[String] = ["_place_exit_shops", "_place_route_havens", "_assign_by_weights", "_enforce_quota",
	"_enforce_coverage", "_enforce_adjacency", "_place_extracts", "_calibrate_routes"]
const PHASES: Array[String] = ["_assign_zone_content", "_fix_route_ends", "_place_exit_shops", "_place_route_havens", "_assign_route_mix",
	"_assign_by_weights", "_enforce_quota", "_enforce_coverage", "_enforce_adjacency", "_place_extracts", "_assign_material_kinds", "_calibrate_routes"]
const MODES := {"base": [], "share": ["share"], "nearest": ["nearest"], "pool": ["pool"], "all": ["share", "nearest", "pool"]}


## 照原样生成，存下每次尝试类型分配前后的状态
class Capture extends RingMapGenerator:
	var shots: Array[Dictionary] = []

	func _fix_crossings() -> void:
		super()
		shots.append({"graph": _graph.to_dict(), "seed": _rng.seed, "state": _rng.state, "cfg": _cfg})

	func _add_portals() -> void:
		if not shots.is_empty():
			shots[-1]["types"] = Mod596TypeReuse.types_of(_graph)
			shots[-1]["rng_after"] = _rng.state
		super()


class Probe extends RingTypeAssigner:
	var use: Array = []
	var record := true
	var win := ""
	var log_put: Array[String] = []
	var log_can: Array[String] = []
	var log_share: Array[String] = []
	var log_near: Array[String] = []
	var log_pool: Array[String] = []
	var phase_usec := {}
	var hits := {"share": 0, "nearest": 0, "pool": 0}
	var misses := {"share": 0, "nearest": 0, "pool": 0}
	var clears := 0
	var stale: Array[String] = []
	var _share_c := {}
	var _near_c := {}
	var _pool_c := {}

	func _enter(name: String) -> int:
		win = name if WINDOWS.has(name) else ""
		_clear()
		return Time.get_ticks_usec()

	func _leave(name: String, t0: int) -> void:
		win = ""
		_clear()
		phase_usec[name] = int(phase_usec.get(name, 0)) + Time.get_ticks_usec() - t0

	func _assign_zone_content() -> void:
		var t0 := _enter("_assign_zone_content")
		super()
		_leave("_assign_zone_content", t0)

	func _fix_route_ends() -> void:
		var t0 := _enter("_fix_route_ends")
		super()
		_leave("_fix_route_ends", t0)

	func _place_exit_shops() -> void:
		var t0 := _enter("_place_exit_shops")
		super()
		_leave("_place_exit_shops", t0)

	func _place_route_havens() -> void:
		var t0 := _enter("_place_route_havens")
		super()
		_leave("_place_route_havens", t0)

	func _assign_route_mix() -> void:
		var t0 := _enter("_assign_route_mix")
		super()
		_leave("_assign_route_mix", t0)

	func _assign_by_weights() -> void:
		var t0 := _enter("_assign_by_weights")
		super()
		_leave("_assign_by_weights", t0)

	func _enforce_quota() -> void:
		var t0 := _enter("_enforce_quota")
		super()
		_leave("_enforce_quota", t0)

	func _enforce_coverage() -> void:
		var t0 := _enter("_enforce_coverage")
		super()
		_leave("_enforce_coverage", t0)

	func _enforce_adjacency() -> void:
		var t0 := _enter("_enforce_adjacency")
		super()
		_leave("_enforce_adjacency", t0)

	func _place_extracts() -> void:
		var t0 := _enter("_place_extracts")
		super()
		_leave("_place_extracts", t0)

	func _assign_material_kinds() -> void:
		var t0 := _enter("_assign_material_kinds")
		super()
		_leave("_assign_material_kinds", t0)

	func _calibrate_routes() -> void:
		var t0 := _enter("_calibrate_routes")
		super()
		_leave("_calibrate_routes", t0)

	func _clear() -> void:
		if not (_share_c.is_empty() and _near_c.is_empty() and _pool_c.is_empty()):
			clears += 1
		_share_c.clear()
		_near_c.clear()
		_pool_c.clear()

	func _put_type(id: int, type: StringName, fix: bool) -> void:
		super(id, type, fix)
		_clear()
		if record:
			log_put.append("%s|%d|%s|%s|%d" % [win, id, type, fix, _rng.state])

	## [method RingTypeAssigner._can_become] 照抄，多记拒因
	func _can_become(id: int, type: StringName, from_mandatory: bool = false) -> bool:
		var why := _can_why(id, type, from_mandatory)
		if record:
			log_can.append("%d|%s|%s|%s" % [id, type, from_mandatory, why])
		return why == ""

	func _can_why(id: int, type: StringName, from_mandatory: bool) -> String:
		if _fixed.has(id):
			return "固定"
		var n := _g.get_node(id)
		if n.type == type:
			return ""
		if not from_mandatory and _mandatory.has(String(n.type)):
			return "必须型不动"
		var t := String(type)
		if type == &"extract" and (_mandatory.has(String(n.type)) or _haven.has(String(n.type))):
			return "出口不盖必须型"
		if type == &"extract" and n.zone != 0:
			return "出口不进高危"
		var r := _ring(id)
		if _count_in_ring(r, t) >= _quota(r, t).y:
			return "新类型配额满"
		var old := String(n.type)
		if _count_in_ring(r, old) <= _quota(r, old).x:
			return "旧类型到下限"
		if n.danger > _cfg.no_haven_in_danger_above and _haven.has(t):
			return "高危不放喘气"
		if _absorbed(id) and _mandatory.has(t):
			return "吸收点不当必须型"
		if not _share_allows_leaving(id, old):
			return "路线占比"
		for other in _g.neighbors(id):
			if MapNodeTypes.pair_forbidden(_cfg.no_adjacent, type, _g.get_node(other).type):
				return "禁邻"
		return ""

	func _share_allows_leaving(id: int, old: String) -> bool:
		var ok: bool
		if not _routes_of.has(id) or (_routes_of[id] as Array).size() != 1:
			ok = true
		else:
			var ri: int = (_routes_of[id] as Array)[0]
			var style := _cfg.style_by_id(StringName(_g.routes[ri].get("style", "")))
			if style == null or not style.min_share.has(old):
				ok = true
			else:
				var hp: Vector2i
				var key := "%d:%s" % [ri, old]
				if use.has("share") and win != "" and _share_c.has(key):
					hp = _share_c[key]
					hits["share"] += 1
					if record:
						var fresh := _have_pool(ri, old)
						if fresh != hp:
							stale.append("share %s %s/%s" % [key, hp, fresh])
				else:
					hp = _have_pool(ri, old)
					if use.has("share") and win != "":
						_share_c[key] = hp
						misses["share"] += 1
				ok = float(hp.x - 1) >= float(style.min_share[old]) * float(hp.y) - 1e-6
		if record:
			log_share.append("%d|%s|%s" % [id, old, ok])
		return ok

	## 这条路线独占、可换的节点里：(是 old 的个数, 总数)
	func _have_pool(ri: int, old: String) -> Vector2i:
		var have := 0
		var pool := 0
		for other in (_g.routes[ri]["node_ids"] as Array):
			if (_routes_of[int(other)] as Array).size() != 1 or _fixed.has(int(other)):
				continue
			var ty := String(_g.get_node(int(other)).type)
			if _haven.has(ty) or ty == "extract":
				continue
			pool += 1
			if ty == old:
				have += 1
		return Vector2i(have, pool)

	func _nearest_style(id: int) -> RouteStyle:
		var s: RouteStyle
		if use.has("nearest") and win != "" and _near_c.has(id):
			s = _near_c[id]
			hits["nearest"] += 1
			if record and super(id) != s:
				stale.append("nearest %d" % id)
		else:
			s = super(id)
			if use.has("nearest") and win != "":
				_near_c[id] = s
				misses["nearest"] += 1
		if record:
			log_near.append("%d|%s" % [id, String(s.id) if s != null else "-"])
		return s

	func _shared_pool(i: int, j: int) -> Array[int]:
		var out: Array[int]
		var key := "%d:%d" % [i, j]
		if use.has("pool") and win != "" and _pool_c.has(key):
			out = (_pool_c[key] as Array[int]).duplicate()
			hits["pool"] += 1
			if record and super(i, j) != out:
				stale.append("pool %s" % key)
		else:
			out = super(i, j)
			if use.has("pool") and win != "":
				_pool_c[key] = out.duplicate()
				misses["pool"] += 1
		if record:
			log_pool.append("%s|%s" % [key, str(out)])
		return out


static func types_of(g: MapGraph) -> Array[String]:
	var out: Array[String] = []
	for id in g.node_ids():
		var n := g.get_node(id)
		out.append("%d:%s:%s" % [id, n.type, String(n.layout.get("near_style", ""))])
	return out


## 原版生成：每次尝试类型分配前的图和随机状态、分配后的类型。{ok, shots}
static func capture(cfg: Resource, base_seed: int) -> Dictionary:
	var c := Capture.new()
	var g := c.generate(cfg, base_seed)
	return {"ok": g != null, "used": c.attempts_used, "shots": c.shots, "final": types_of(g) if g != null else []}


## 一份快照用 [param mode] 重放一次 assign：{types, rng, put, can, share, near, pool, phases, usec, hits, misses, clears, stale}
static func replay(shot: Dictionary, mode: String, record: bool = true) -> Dictionary:
	var g := MapGraph.from_dict(shot["graph"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(shot["seed"])
	rng.state = int(shot["state"])
	var p := Probe.new()
	p.use = MODES[mode]
	p.record = record
	var t0 := Time.get_ticks_usec()
	p.assign(g, shot["cfg"], rng)
	var usec := Time.get_ticks_usec() - t0
	return {"types": types_of(g), "rng": rng.state, "put": p.log_put, "can": p.log_can, "share": p.log_share, "near": p.log_near,
		"pool": p.log_pool, "phases": p.phase_usec, "usec": usec, "hits": p.hits, "misses": p.misses, "clears": p.clears, "stale": p.stale,
		"scores": g.routes.map(func(r: Dictionary) -> String: return "%s/%s" % [r.get("risk_x100", ""), r.get("reward_x100", "")])}


## 第一处不同（[param a] = base）；没有 = 空
static func first_diff(a: Dictionary, b: Dictionary) -> String:
	for key in ["put", "can", "share", "near", "pool"]:
		var xs: Array = a[key]
		var ys: Array = b[key]
		for j in mini(xs.size(), ys.size()):
			if xs[j] != ys[j]:
				return "%s 第 %d 行：%s / %s" % [key, j + 1, xs[j], ys[j]]
		if xs.size() != ys.size():
			return "%s 行数 %d / %d" % [key, xs.size(), ys.size()]
	for key in ["types", "rng", "scores"]:
		if str(a[key]) != str(b[key]):
			return "%s 不同" % key
	if not (b["stale"] as Array).is_empty():
		return "缓存过期 %s" % str(b["stale"][0])
	return ""


## 记录里的几种局面：共享出口（撤离那步路线对查询命中）、同环异路（同一步里同一环两条路线都问了占比）、
## 配额刚满（拒因 = 新类型配额满）、禁邻改变（同一 (点, 类型) 先因禁邻被拒、后来答应了，或反过来）
static func situations(r: Dictionary, g: MapGraph) -> Dictionary:
	var shared_exit := 0
	for row in r["pool"]:
		shared_exit += 1
	var quota_full := 0
	var adj := {}
	var adj_flip := 0
	for row in r["can"]:
		var parts := String(row).split("|")
		if parts[3] == "新类型配额满":
			quota_full += 1
		var key := parts[0] + "|" + parts[1]
		var was_adj := parts[3] == "禁邻"
		if adj.has(key) and bool(adj[key]) != was_adj:
			adj_flip += 1
		adj[key] = was_adj
	var ring_routes := {}
	for row in r["share"]:
		var id := int(String(row).split("|")[0])
		var n := g.get_node(id)
		if n == null:
			continue
		var ring := int(n.layout.get("ring", 0))
		var rset: Dictionary = ring_routes.get_or_add(ring, {})
		for ri in _routes_with(g, id):
			rset[ri] = true
	var same_ring := 0
	for ring in ring_routes:
		if (ring_routes[ring] as Dictionary).size() >= 2:
			same_ring += 1
	return {"shared_exit": shared_exit, "same_ring": same_ring, "quota_full": quota_full, "adj_flip": adj_flip}


static func _routes_with(g: MapGraph, id: int) -> Array[int]:
	var out: Array[int] = []
	for i in g.routes.size():
		if (g.routes[i]["node_ids"] as Array).has(id):
			out.append(i)
	return out
