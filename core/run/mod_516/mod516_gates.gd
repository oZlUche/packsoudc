## MOD-516：高危区隔离时保留哪些道路。
## 独立从隔离前的跨界边和保护边标记推导：两区之间不受保护的边先删；按区内端点归口，带保护边的口必留；
## 抽目标口数（同一随机状态、同一抽法），不够时逐轮按「只走区内的路、离已留口最近几步」挑最远的（并列取小号）；
## 没选上的口的跨界边全删，留下的口的跨界边全标保护。与原 _isolate_zones / _gate_spread 的实际删边、保护标记、口表和随机状态逐项比。
## 隔离之后的补边（_repair_inward / _rescue_stranded / _reconnect_islands）另列，不算本步结果；成图门数校验见 MOD-280。只读，不改宿主。
class_name Mod516Gates
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const FAR := 1 << 20


#region 小工具
static func key(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


static func edges_of(g: MapGraph) -> Array:
	var out: Array = []
	for e in g.edges:
		out.append(key(e.from_id, e.to_id))
	out.sort()
	return out


static func cap_of(gates_by_size: Dictionary, size: int) -> int:
	var ks: Array = gates_by_size.keys().map(func(k: Variant) -> int: return int(k))
	ks.sort()
	for k in ks:
		if size <= k:
			return int(gates_by_size.get(str(k), gates_by_size.get(k, 1)))
	return int(gates_by_size.get(str(ks.back()), gates_by_size.get(ks.back(), 1))) if not ks.is_empty() else 1


## 只走区内的路，单向边只顺着走
static func inner_dist(g: MapGraph, from: int, inside: Dictionary) -> Dictionary:
	var dist := {from: 0}
	var q: Array = [from]
	var h := 0
	while h < q.size():
		var id: int = q[h]
		h += 1
		for e in g.edges:
			var n := -1
			if e.from_id == id:
				n = e.to_id
			elif e.to_id == id and not e.directed:
				n = e.from_id
			if n >= 0 and inside.has(n) and not dist.has(n):
				dist[n] = int(dist[id]) + 1
				q.append(n)
	return dist


static func spread(g: MapGraph, gate: int, kept: Array, inside: Dictionary) -> int:
	if kept.is_empty():
		return FAR
	var d := inner_dist(g, gate, inside)
	var best := FAR
	for k in kept:
		best = mini(best, int(d.get(int(k), FAR)))
	return best
#endregion


#region 独立推导
## 在 g 上就地做一遍；guard 是保护边键集合（会被补上留下的口）；rng 已摆到原随机状态
static func my_isolate(g: MapGraph, guard: Dictionary, rng: RandomNumberGenerator, gates_by_size: Dictionary) -> Array:
	var rows: Array = []
	var zids: Array = g.zones.keys().map(func(z: Variant) -> int: return int(z))
	zids.sort()
	for zid in zids:
		var members: Array = g.zones[zid]["node_ids"]
		var inside := {}
		for id in members:
			inside[int(id)] = true
		var cut_between: Array = []
		var by_gate := {}
		var forced := {}
		for e: MapEdge in g.edges.duplicate():
			if inside.has(e.from_id) == inside.has(e.to_id):
				continue
			var gate := e.from_id if inside.has(e.from_id) else e.to_id
			var other := e.to_id if gate == e.from_id else e.from_id
			var k := key(e.from_id, e.to_id)
			if g.get_node(other).zone != 0 and not guard.has(k):
				g.remove_edge(e)
				cut_between.append(k)
				continue
			(by_gate.get_or_add(gate, []) as Array).append(e)
			if guard.has(k):
				forced[gate] = true
		var keep: Array = forced.keys().map(func(x: Variant) -> int: return int(x))
		keep.sort()
		var spare: Array = by_gate.keys().map(func(x: Variant) -> int: return int(x)).filter(func(x: int) -> bool: return not forced.has(x))
		spare.sort()
		var cap := cap_of(gates_by_size, members.size())
		var want := rng.randi_range(1, maxi(1, cap))
		var rounds: Array = []
		var unreach_kept: Array = []
		while keep.size() < want and not spare.is_empty():
			var dists: Array = spare.map(func(s: int) -> int: return spread(g, s, keep, inside))
			var best := 0
			for i in dists.size():
				if int(dists[i]) > int(dists[best]):
					best = i
			var tied: Array = []
			for i in dists.size():
				if int(dists[i]) == int(dists[best]):
					tied.append(spare[i])
			# dispatch526：已有口时区内走不到的候选单列，不当作「分布更远」
			var unreach: Array = []
			if not keep.is_empty():
				for i in dists.size():
					if int(dists[i]) == FAR:
						unreach.append(spare[i])
			rounds.append({"cands": spare.duplicate(), "dists": dists, "pick": spare[best], "tied": tied, "first": keep.is_empty(),
				"unreach": unreach, "pick_unreach": unreach.has(spare[best])})
			if unreach.has(spare[best]):
				unreach_kept.append(spare[best])
			keep.append(spare[best])
			spare.remove_at(best)
		var removed: Array = []
		for gate in spare:
			for e: MapEdge in by_gate[gate]:
				g.remove_edge(e)
				removed.append(key(e.from_id, e.to_id))
		var why := {}
		for gate in keep:
			why[gate] = "保护边" if forced.has(gate) else ("区内走不到" if unreach_kept.has(gate) else ("首口取小号" if not rounds.is_empty() and int(rounds[0]["pick"]) == int(gate) and bool(rounds[0]["first"]) else "最远"))
			for e: MapEdge in by_gate[gate]:
				guard[key(e.from_id, e.to_id)] = true
		var lanes := {}
		for gate in by_gate:
			lanes[int(gate)] = (by_gate[gate] as Array).size()
		removed.sort()
		cut_between.sort()
		var gates := keep.duplicate()
		gates.sort()
		rows.append({"zone": zid, "size": members.size(), "cap": cap, "want": want, "forced": forced.keys(), "lanes": lanes,
			"rounds": rounds, "unreach_kept": unreach_kept, "keep": keep, "why": why, "dropped": spare, "removed": removed, "cut_between": cut_between, "gates": gates})
	return rows
#endregion


#region 情形
## 点：[id, 区]；区：{区号: [点]}；边 [a, b]；保护 [a, b]；口数表；种子
static func scenes() -> Array:
	return [
		{"name": "三口抽目标", "nodes": [[1, 1], [2, 1], [3, 1], [4, 1], [10, 0], [11, 0], [12, 0]],
			"edges": [[1, 2], [2, 3], [3, 4], [1, 10], [3, 11], [4, 12], [10, 11], [11, 12]], "gates": {"4": 2}, "seed": 5163},
		{"name": "候选等距取小号", "nodes": [[1, 1], [2, 1], [3, 1], [4, 1], [10, 0], [11, 0], [12, 0]],
			"edges": [[1, 2], [1, 3], [1, 4], [2, 10], [3, 11], [4, 12], [10, 11], [11, 12]], "gates": {"4": 3}, "seed": 5165},
		{"name": "相邻两区", "nodes": [[1, 1], [2, 1], [5, 2], [6, 2], [10, 0], [11, 0]],
			"edges": [[1, 2], [5, 6], [2, 5], [1, 10], [6, 11], [10, 11]], "gates": {"4": 2}, "seed": 5163},
		{"name": "保护边跨区", "nodes": [[1, 1], [2, 1], [5, 2], [6, 2], [10, 0], [11, 0]],
			"edges": [[1, 2], [5, 6], [2, 5], [1, 10], [6, 11], [10, 11]], "guard": [[2, 5]], "gates": {"4": 2}, "seed": 5163},
		{"name": "强制口超过目标", "nodes": [[1, 1], [2, 1], [3, 1], [10, 0], [11, 0], [12, 0]],
			"edges": [[1, 2], [2, 3], [1, 10], [2, 11], [3, 12], [10, 11], [11, 12]], "guard": [[1, 10], [3, 12]], "gates": {"9": 1}, "seed": 5164},
		{"name": "空保留集", "nodes": [[1, 1], [2, 1], [3, 1], [10, 0]], "edges": [[1, 2], [2, 3]], "gates": {"4": 2}, "seed": 5165},
		{"name": "一口多路", "nodes": [[1, 1], [2, 1], [3, 1], [10, 0], [11, 0], [12, 0]],
			"edges": [[1, 2], [2, 3], [1, 10], [1, 11], [3, 12], [10, 11], [11, 12]], "gates": {"9": 1}, "seed": 5166},
		{"name": "内部绕行", "nodes": [[1, 1], [2, 1], [3, 1], [4, 1], [5, 1], [10, 0], [11, 0], [12, 0]],
			"edges": [[1, 2], [2, 3], [3, 4], [4, 5], [1, 10], [2, 11], [5, 12], [10, 12], [10, 11]], "gates": {"9": 2}, "seed": 5167},
		{"name": "区内走不到", "nodes": [[1, 1], [2, 1], [3, 1], [10, 0], [11, 0], [12, 0]],
			"edges": [[1, 2], [1, 10], [2, 11], [3, 12], [10, 11], [11, 12]], "gates": {"9": 2}, "seed": 5166},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


static func build(s: Dictionary) -> MapGraph:
	var g := MapGraph.new()
	var zones := {}
	for n: Array in s["nodes"]:
		var m := MapNode.new()
		m.id = int(n[0])
		m.zone = int(n[1])
		g.add_node(m)
		if m.zone != 0:
			(zones.get_or_add(m.zone, []) as Array).append(m.id)
	for z in zones:
		g.zones[z] = {"node_ids": zones[z], "gate_ids": [] as Array[int]}
	for e: Array in s["edges"]:
		g.connect_nodes(int(e[0]), int(e[1]))
	return g


static func run_scene(s: Dictionary) -> Dictionary:
	var gates: Dictionary = s["gates"]
	var guard := {}
	for p: Array in s.get("guard", []):
		guard[key(int(p[0]), int(p[1]))] = true
	var hg := build(s)
	var before := edges_of(hg)
	var gen := RingMapGenerator.new()
	var cfg := RingMapConfig.new()
	cfg.zone_rules = ZoneRules.new()
	cfg.zone_rules.max_gates_by_size = gates.duplicate()
	gen._cfg = cfg
	gen._graph = hg
	var hguard := {}
	for k in guard:
		hguard[k] = true
	gen._protected_edges = hguard
	var hr := RandomNumberGenerator.new()
	hr.seed = int(s["seed"])
	gen._rng = hr
	gen._isolate_zones()
	var mg := build(s)
	var mguard := guard.duplicate()
	var mr := RandomNumberGenerator.new()
	mr.seed = int(s["seed"])
	var rows := my_isolate(mg, mguard, mr, gates)
	var bad := _compare(hg, hguard, hr.state, mg, mguard, mr.state)
	var hk: Array = hguard.keys()
	hk.sort()
	return {"name": s["name"], "rows": rows, "removed": before.filter(func(k: String) -> bool: return not edges_of(hg).has(k)),
		"guard_after": hk, "rng_same": hr.state == mr.state, "bad": bad}


static func _compare(hg: MapGraph, hguard: Dictionary, hst: int, mg: MapGraph, mguard: Dictionary, mst: int) -> Array:
	var bad: Array = []
	if str(edges_of(hg)) != str(edges_of(mg)):
		bad.append("路网：原 %s，独立 %s" % [edges_of(hg), edges_of(mg)])
	var a: Array = hguard.keys()
	a.sort()
	var b: Array = mguard.keys()
	b.sort()
	if str(a) != str(b):
		bad.append("保护边：原 %s，独立 %s" % [a, b])
	if hst != mst:
		bad.append("随机状态不同")
	for z in hg.zones:
		var hgates := Array(hg.zones[z]["gate_ids"])
		var mine := Array(ZoneRules.gate_ids(mg, mg.zones[z]["node_ids"]))
		if str(hgates) != str(mine):
			bad.append("区 %d 口：原 %s，独立 %s" % [int(z), hgates, mine])
	return bad
#endregion


#region 正式环图
static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	if scale == "":
		return cfg
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


static func real(sd: int, scale: String = "") -> Dictionary:
	var gen := Mod516Gen.new()
	var made := gen.generate(config(scale), sd)
	if gen.calls.is_empty():
		return {"seed": sd, "scale": scale, "made": false, "bad": ["没跑到隔离"]}
	var c: Dictionary = gen.calls.back()
	var pre := MapGraph.from_dict(c["pre"])
	var post := MapGraph.from_dict(c["post"])
	var guard := {}
	for k: String in c["guard"]:
		guard[k] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = int(c["rng"]["seed"])
	rng.state = int(c["rng"]["state"])
	var gates_by: Dictionary = c["rules"]["max_gates_by_size"]
	var rows := my_isolate(pre, guard, rng, gates_by)
	var hguard := {}
	for k: String in c["guard_after"]:
		hguard[k] = true
	var bad := _compare(post, hguard, int(c["rng_after"]), pre, guard, rng.state)
	# 本步之后的补边：成图的口与本步的口
	var later := {}
	if made != null:
		for z in made.zones:
			var now := Array(ZoneRules.gate_ids(made, made.zones[z]["node_ids"]))
			var step: Array = c["gates"].get(int(z), [])
			if str(now) != str(step):
				later[int(z)] = {"step": step, "final": now}
	var removed := edges_of(MapGraph.from_dict(c["pre"])).filter(func(k: String) -> bool: return not edges_of(post).has(k))
	return {"seed": sd, "scale": scale, "made": made != null, "attempts": gen.attempts_used, "calls": gen.calls.size(),
		"rows": rows, "removed": removed, "later": later, "bad": bad}
#endregion


## 每档扫 span 个种子：区数、口数、对照不一致、成图与本步口表不同的区（后续补边）
static func scan(scale: String, start: int, span: int) -> Dictionary:
	var out := {"scale": scale, "maps": 0, "zones": 0, "forced_over": 0, "ties": 0, "unreach_rounds": 0, "unreach_kept": 0, "cut_between": 0, "later": 0, "bad": 0}
	for sd in range(start, start + span):
		var r := real(sd, scale)
		if not r.get("made", false):
			continue
		out["maps"] += 1
		out["bad"] += (r["bad"] as Array).size()
		out["later"] += (r["later"] as Dictionary).size()
		for z: Dictionary in r["rows"]:
			out["zones"] += 1
			if (z["forced"] as Array).size() > int(z["want"]):
				out["forced_over"] += 1
			out["cut_between"] += (z["cut_between"] as Array).size()
			out["unreach_kept"] += (z["unreach_kept"] as Array).size()
			for rd: Dictionary in z["rounds"]:
				if (rd["tied"] as Array).size() > 1 and not bool(rd["first"]) and not bool(rd["pick_unreach"]):
					out["ties"] += 1
				if not (rd["unreach"] as Array).is_empty():
					out["unreach_rounds"] += 1
	return out


static func look(cfg: Mod516Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod516Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	var real_rows: Array = []
	for p: Array in REAL:
		real_rows.append(real(int(p[0]), String(p[1])))
	return {"rows": rows, "real": real_rows}


const REAL := [[5101, ""], [5102, "small"], [5103, "medium"], [5104, "large"]]
