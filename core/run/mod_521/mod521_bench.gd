## MOD-521：路线休整点与出口商店的占位。台架按一张小表手搭环图（每点给环、类型、区、危险），写路线成员与出口后的换乘区 exit_ids，
## 配置只给环数、规模的 haven_at（类型 → 路线比例）、喘气型 coverage、各环配额与禁止相邻。宿主三份：整段跑
## RingTypeAssigner._place_exit_shops 与 _place_route_havens；按宿主同样的次序逐步问 _has_exit_shop、_can_become（逐步明细）；
## 独立账从路线内部点与比例自己算首选格、撞位后挪位与左右查找顺序、能不能放，逐次列占位与跳过原因，最后列每条路线能用的休息与购物点。
class_name Mod521Bench
extends RefCounted

const HAVENS := ["rest", "shop"]

var cfg: Dictionary
var spec: Dictionary


## p：{rings, nodes: [[id, ring, type, zone, danger]], edges: [[a, b]], routes: [{ids, exit}], at: {type: 比例},
## coverage（默认 rest、shop）, quota: {"环": {type: [min, max]}}, no_adjacent, fixed, mandatory（可选）}
static func make(p: Dictionary, raw: Variant = {}) -> Mod521Bench:
	var b := Mod521Bench.new()
	b.cfg = Mod521Keys.resolve(raw)
	b.spec = p.duplicate(true)
	var defaults := {"edges": [], "fixed": [], "quota": {}, "no_adjacent": [], "coverage": {"rest": 4, "shop": 6},
		"mandatory": ["elite", "shop", "rest"], "at": {"rest": 1.0 / 3.0, "shop": 2.0 / 3.0}}
	for k in defaults:
		if not b.spec.has(k):
			b.spec[k] = defaults[k]
	return b


func _graph() -> MapGraph:
	var g := MapGraph.new()
	for row in spec.nodes:
		var n := MapNode.new()
		n.id = int(row[0])
		n.layout = {"ring": int(row[1])}
		n.type = StringName(row[2])
		n.zone = int(row[3]) if row.size() > 3 else 0
		n.danger = int(row[4]) if row.size() > 4 else 0
		g.add_node(n)
	for e in spec.edges:
		g.connect_nodes(int(e[0]), int(e[1]))
	for r in spec.routes:
		g.routes.append({"node_ids": (r.ids as Array).duplicate(), "exit_ids": (r.get("exit", []) as Array).duplicate(), "style": ""})
	return g


func _conf() -> RingMapConfig:
	var c := RingMapConfig.new()
	var rc := int(spec.rings)
	for i in rc:
		var rs := RingSpec.new()
		var ring := rc - i
		rs.quota = (spec.quota as Dictionary).get(str(ring), {}).duplicate(true)
		c.rings.append(rs)
	c.mandatory_types.assign((spec.mandatory as Array).map(func(x): return StringName(x)))
	c.coverage = (spec.coverage as Dictionary).duplicate()
	c.no_adjacent = (spec.no_adjacent as Array).duplicate(true)
	var p := MapScaleProfile.new()
	p.rings = Vector2i(rc, rc)
	p.haven_at = (spec.at as Dictionary).duplicate()
	c.scales.append(p)
	return c


func _asg() -> RingTypeAssigner:
	var a := RingTypeAssigner.new()
	a._g = _graph()
	a._cfg = _conf()
	a._rng = RandomNumberGenerator.new()
	a._fixed = {}
	a._assigned = {}
	a._haven = RingTypeAssigner._sorted_keys(a._cfg.coverage)
	a._mandatory = []
	for t in a._cfg.mandatory_types:
		a._mandatory.append(String(t))
	a._index_routes()
	a._by_ring = {}
	a._counts = {}
	for id in a._g.node_ids():
		var r := a._ring(id)
		if not a._by_ring.has(r):
			a._by_ring[r] = [] as Array[int]
			a._counts[r] = {}
		(a._by_ring[r] as Array[int]).append(id)
		a._bump(r, String(a._g.get_node(id).type), 1)
	for id in spec.fixed:
		a._fixed[int(id)] = true
	return a


## 每条路线能用的休息与购物点（路线上的点 + 出口后第一格）、整图类型与锁定
static func usable(g: MapGraph, fixed: Dictionary, routes: Array) -> Dictionary:
	var per: Array = []
	for r in routes:
		var row := {"rest": [], "shop": []}
		var ids: Array = (r.ids as Array).duplicate()
		if not (r.get("exit", []) as Array).is_empty():
			ids.append(int(r.exit[0]))
		for id in ids:
			var ty := String(g.get_node(int(id)).type)
			if row.has(ty) and not (row[ty] as Array).has(int(id)):
				(row[ty] as Array).append(int(id))
		per.append(row)
	var types := {}
	var locked: Array = []
	for id in g.node_ids():
		types[id] = String(g.get_node(id).type)
		if fixed.has(id):
			locked.append(id)
	return {"routes": per, "types": types, "locked": locked}


func host() -> Dictionary:
	var a := _asg()
	a._place_exit_shops()
	a._place_route_havens()
	return usable(a._g, a._fixed, spec.routes)


## 宿主逐步：同样的次序，能不能放问宿主
func host_steps() -> Dictionary:
	var a := _asg()
	var steps: Array = []
	if a._haven.has("shop"):
		for ri in a._g.routes.size():
			var tail: Array = a._g.routes[ri].get("exit_ids", [])
			if tail.is_empty():
				continue
			var id := int(tail[0])
			var st := {"route": ri, "type": "exit_shop", "id": id}
			if a._g.get_node(id).type == &"shop":
				st.act = "same"
			elif a._can_become(id, &"shop"):
				st.act = "put"
			else:
				st.act = "refused"
			if st.act != "refused":
				a._put_type(id, &"shop", true)
			steps.append(st)
	var at := a._cfg.haven_at()
	for ri in a._g.routes.size():
		var route: Dictionary = a._g.routes[ri]
		var ids: Array = route["node_ids"]
		var inner: Array[int] = []
		for k in range(1, ids.size() - 1):
			inner.append(int(ids[k]))
		if inner.is_empty():
			steps.append({"route": ri, "act": "no_inner"})
			continue
		var used := {}
		for t in RingTypeAssigner._sorted_keys(at):
			var st := {"route": ri, "type": t}
			steps.append(st)
			if not a._haven.has(t):
				st.act = "not_haven"
				continue
			if t == "shop" and a._has_exit_shop(route):
				st.act = "exit_has_shop"
				continue
			var k := clampi(roundi(float(at[t]) * float(inner.size() - 1)), 0, inner.size() - 1)
			st.k0 = k
			while used.has(k) and k < inner.size() - 1:
				k += 1
			st.k = k
			st.tried = []
			st.act = "none"
			for step in inner.size():
				var done := false
				for j in ([k + step, k - step] if step > 0 else [k]):
					if j < 0 or j >= inner.size() or used.has(j):
						continue
					var id: int = inner[j]
					(st.tried as Array).append(id)
					if a._g.get_node(id).type == StringName(t):
						used[j] = true
						st.act = "reuse"
						st.id = id
						done = true
						break
					if a._can_become(id, StringName(t)):
						a._put_type(id, StringName(t), true)
						used[j] = true
						st.act = "put"
						st.id = id
						done = true
						break
				if done:
					break
	return {"steps": steps, "final": usable(a._g, a._fixed, spec.routes)}


#region 独立账
var _type := {}
var _ring := {}
var _zone := {}
var _danger := {}
var _adj := {}
var _locked := {}
var _on_route := {}


func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	_type = {}
	_ring = {}
	_zone = {}
	_danger = {}
	_adj = {}
	_locked = {}
	_on_route = {}
	for row in spec.nodes:
		var id := int(row[0])
		_ring[id] = int(row[1])
		_type[id] = String(row[2])
		_zone[id] = int(row[3]) if row.size() > 3 else 0
		_danger[id] = int(row[4]) if row.size() > 4 else 0
		_adj[id] = []
	for e in spec.edges:
		(_adj[int(e[0])] as Array).append(int(e[1]))
		(_adj[int(e[1])] as Array).append(int(e[0]))
	for r in spec.routes:
		for id in r.ids:
			_on_route[int(id)] = true
	for id in spec.fixed:
		_locked[int(id)] = true
	var haven: Array = (spec.coverage as Dictionary).keys()
	var steps: Array = []
	var routes: Array = spec.routes
	if haven.has("shop"):
		for ri in routes.size():
			var tail: Array = routes[ri].get("exit", [])
			if tail.is_empty():
				continue
			var id := int(tail[0])
			var st := {"route": ri, "type": "exit_shop", "id": id}
			if _type[id] == "shop":
				st.act = "same"
			elif _ok(id, "shop"):
				st.act = "put"
			else:
				st.act = "refused"
			if st.act != "refused":
				_type[id] = "shop"
				_locked[id] = true
			steps.append(st)
	var at: Dictionary = spec.at
	var keys: Array = at.keys()
	keys.sort()
	for ri in routes.size():
		var ids: Array = routes[ri].ids
		var inner: Array = ids.slice(1, ids.size() - 1)
		if inner.is_empty():
			steps.append({"route": ri, "act": "no_inner"})
			continue
		var taken := {}
		for t in keys:
			var st := {"route": ri, "type": t}
			steps.append(st)
			if not haven.has(t):
				st.act = "not_haven"
				continue
			var tail: Array = routes[ri].get("exit", [])
			if t == "shop" and not tail.is_empty() and _type[int(tail[0])] == "shop":
				st.act = "exit_has_shop"
				continue
			var n := inner.size()
			# 比例 × (内部点数 - 1)，四舍五入（半数进位），夹在 0..n-1
			var k := int(floor(float(at[t]) * float(n - 1) + 0.5))
			k = clampi(k, 0, n - 1)
			st.k0 = k
			while taken.has(k) and k < n - 1:
				k += 1
			st.k = k
			st.tried = []
			st.act = "none"
			var order: Array = [k]
			for d in range(1, n):
				order.append(k + d)
				order.append(k - d)
			for j in order:
				if j < 0 or j >= n or taken.has(j):
					continue
				var id := int(inner[j])
				(st.tried as Array).append(id)
				if _type[id] == t:
					taken[j] = true
					st.act = "reuse"
					st.id = id
					break
				if _ok(id, t):
					_type[id] = t
					_locked[id] = true
					taken[j] = true
					st.act = "put"
					st.id = id
					break
	return {"steps": steps, "final": _own_usable()}


func _count(ring: int, t: String) -> int:
	var c := 0
	for id in _type:
		if _ring[id] == ring and _type[id] == t:
			c += 1
	return c


func _ok(id: int, t: String) -> bool:
	if _locked.has(id):
		return false
	if _type[id] == t:
		return true
	var mand: Array = spec.mandatory
	if mand.has(_type[id]):
		return false
	var q: Dictionary = (spec.quota as Dictionary).get(str(_ring[id]), {})
	if q.has(t) and _count(_ring[id], t) >= int(q[t][1]):
		return false
	var old: String = _type[id]
	if q.has(old) and _count(_ring[id], old) <= int(q[old][0]):
		return false
	if _danger[id] > 1 and (spec.coverage as Dictionary).has(t):
		return false
	if _on_route.has(id) and _zone[id] != 0 and mand.has(t):
		return false
	for nb in _adj[id]:
		for pair in spec.no_adjacent:
			if (pair[0] == t and pair[1] == _type[nb]) or (pair[1] == t and pair[0] == _type[nb]):
				return false
	return true


func _own_usable() -> Dictionary:
	var per: Array = []
	for r in spec.routes:
		var row := {"rest": [], "shop": []}
		var ids: Array = (r.ids as Array).duplicate()
		if not (r.get("exit", []) as Array).is_empty():
			ids.append(int(r.exit[0]))
		for id in ids:
			var ty: String = _type[int(id)]
			if row.has(ty) and not (row[ty] as Array).has(int(id)):
				(row[ty] as Array).append(int(id))
		per.append(row)
	var types := {}
	var locked: Array = []
	var all: Array = _type.keys()
	all.sort()
	for id in all:
		types[id] = _type[id]
		if _locked.has(id):
			locked.append(id)
	return {"routes": per, "types": types, "locked": locked}
#endregion


## 独立进程与测试共用的几张图：一条主路 1-2-3-4-5-6-7（第 2 环，1 = 出生、7 = 尽头），按名字改出各例
static func preset(name: String) -> Dictionary:
	var nodes := [[1, 3, "spawn"], [2, 2, "battle"], [3, 2, "battle"], [4, 2, "battle"], [5, 2, "battle"], [6, 2, "battle"], [7, 1, "extract"], [8, 1, "battle"]]
	var p := {"rings": 3, "nodes": nodes, "edges": [[1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 8]],
		"routes": [{"ids": [1, 2, 3, 4, 5, 6, 7]}], "fixed": [1, 7]}
	match name:
		"basic":
			pass
		"single":
			p.routes = [{"ids": [1, 2, 7]}]
		"overlap":
			p.at = {"rest": 0.5, "shop": 0.5}
		"exit_shop":
			p.routes = [{"ids": [1, 2, 3, 4, 5, 6, 7], "exit": [8]}]
		"exit_has":
			p.nodes[7] = [8, 1, "shop"]
			p.routes = [{"ids": [1, 2, 3, 4, 5, 6, 7], "exit": [8]}]
		"exit_full":
			p.nodes[7] = [8, 1, "battle"]
			p.quota = {"1": {"shop": [0, 0]}}
			p.routes = [{"ids": [1, 2, 3, 4, 5, 6, 7], "exit": [8]}]
		"quota":
			p.quota = {"2": {"shop": [0, 1]}}
			p.nodes[2] = [3, 2, "shop"]
			p.fixed = [1, 3, 7]
		"shared":
			p.nodes.append([9, 3, "spawn"])
			p.nodes.append([10, 2, "battle"])
			p.edges.append_array([[9, 10], [10, 4]])
			p.routes = [{"ids": [1, 2, 3, 4, 5, 6, 7]}, {"ids": [9, 10, 4, 5, 6, 7]}]
			p.fixed = [1, 7, 9]
		"blocked":
			p.nodes[1] = [2, 2, "elite"]
			p.nodes[2] = [3, 2, "battle", 1, 2]
			p.nodes[3] = [4, 2, "battle", 1, 0]
			p.nodes[4] = [5, 2, "battle"]
			p.nodes[5] = [6, 2, "battle"]
			p.fixed = [1, 5, 6, 7]
		"adjacent":
			p.no_adjacent = [["rest", "shop"]]
			p.at = {"rest": 0.5, "shop": 0.5}
		"reuse_free":
			p.nodes[4] = [5, 2, "shop"]
		"no_shop":
			p.coverage = {"rest": 4}
		_:
			return {}
	return p
