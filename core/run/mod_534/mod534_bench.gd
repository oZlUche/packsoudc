## MOD-534：同环道路抽断（_break_tangentials）的抽中清单、逐条断边与复原。
## 实图：真实生成器（RingMapConfig.sample(N)）原样生成，记录版（Mod534Gen）在这一步前后记下边表、受保护的边、随机数状态与概率；
## 之后的跨环交叉修正、类型分配不归本卡，只另报整图校验。
## 构造图：按小表手搭（点、边：两端、种类、单向），写受保护的边、概率与种子，宿主实例摆好后只跑 _break_tangentials。
## 独立账只用这一步之前的边表、受保护的边、概率与随机数状态：先按边序给每条不受保护的同环道路抽一次，列完整抽中清单；
## 再在副本上按清单逐条断边，从这条边的起点（单向路只顺着走）遍历，终点到得了就保留删除、到不了就把它接回边表末尾；
## 对照宿主之后的边序、复原位置与随机数状态，并核每个入口在前后各能到几个点、能不能到终点。
class_name Mod534Bench
extends RefCounted

var cfg: Dictionary
var spec: Dictionary = {}
var real := false
var graph: MapGraph = null
var built: MapGraph = null
var gen: Mod534Gen = null
var conf: RingMapConfig = null


static func small(p: Dictionary, raw: Variant = {}) -> Mod534Bench:
	var b := Mod534Bench.new()
	b.cfg = Mod534Keys.resolve(raw)
	b.spec = p.duplicate(true)
	for k in ["protected", "entries", "goals"]:
		if not b.spec.has(k):
			b.spec[k] = []
	if not b.spec.has("seed"):
		b.spec.seed = 1
	return b


static func real_map(p_seed: int, p_rings: int = 5, raw: Variant = {}) -> Mod534Bench:
	var b := Mod534Bench.new()
	b.cfg = Mod534Keys.resolve(raw)
	b.real = true
	b.spec = {"seed": p_seed, "rings": p_rings}
	return b


#region 宿主
func host() -> Dictionary:
	return _host_real() if real else _host_small()


func _host_small() -> Dictionary:
	graph = MapGraph.new()
	for id in spec.nodes:
		var n := MapNode.new()
		n.id = int(id)
		graph.add_node(n)
	for e in spec.edges:
		var me := graph.connect_nodes(int(e[0]), int(e[1]), StringName(e[2]))
		if e.size() > 3 and bool(e[3]):
			me.directed = true
	for id in spec.entries:
		graph.entry_ids.append(int(id))
	for id in spec.goals:
		graph.goal_ids.append(int(id))
	conf = RingMapConfig.new()
	conf.tangential_break_chance = float(spec.chance)
	gen = Mod534Gen.new()
	gen._graph = graph
	gen._cfg = conf
	gen._rng = RandomNumberGenerator.new()
	gen._rng.seed = int(spec.seed)
	gen._protected_edges = {}
	for pr in spec.protected:
		gen._protected_edges[MapJunctions.edge_key(int(pr[0]), int(pr[1]))] = true
	gen._break_tangentials()
	return {"before": gen.before_edges, "after": gen.after_edges, "s0": gen.before_state, "s1": gen.after_state}


func _host_real() -> Dictionary:
	gen = Mod534Gen.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = MapGenerator.derive_seed(int(spec.seed), 0)
	conf = RingMapConfig.sample(int(spec.rings))
	built = gen.build(conf, rng)
	if not gen.ran:
		return {"built": false, "note": gen.build_note}
	graph = built
	var out := {"built": built != null, "before": gen.before_edges, "after": gen.after_edges, "s0": gen.before_state, "s1": gen.after_state}
	if built != null:
		var v := MapValidation.new()
		gen.validate(built, v)
		out.gen_fails = v.tally()
		out.final_edges = Mod534Gen.edge_rows(built).filter(func(e): return e[2] != "portal").size()
	return out
#endregion


#region 独立账
func own(h: Dictionary) -> Dictionary:
	if not bool(cfg.on):
		return {}
	if not h.has("before"):
		return {"none": true}
	var protected := {}
	for k in gen.protected_keys:
		protected[String(k)] = true
	var rows: Array = []
	for i in h.before.size():
		var e: Array = h.before[i]
		rows.append({"uid": i, "f": int(e[0]), "t": int(e[1]), "kind": String(e[2]), "dir": bool(e[3])})
	var rng := RandomNumberGenerator.new()
	rng.state = int(h.s0)
	var doomed: Array = []
	var draws := 0
	var skipped_protected: Array = []
	for r in rows:
		if r.kind != "tangential":
			continue
		var key := "%d:%d" % [mini(r.f, r.t), maxi(r.f, r.t)]
		if protected.has(key):
			skipped_protected.append([r.f, r.t])
			continue
		draws += 1
		if rng.randf() < gen.chance:
			doomed.append(r)
	var cur: Array = rows.duplicate()
	var steps: Array = []
	for r in doomed:
		cur.erase(r)
		if _reach(cur, [r.f]).has(r.t):
			steps.append([r.f, r.t, "cut"])
		else:
			cur.append(r)
			steps.append([r.f, r.t, "back", cur.size() - 1, r.uid])
	var after: Array = cur.map(func(r): return [r.f, r.t, r.kind, r.dir])
	var nodes: Array = []
	for r in rows:
		for id in [r.f, r.t]:
			if not nodes.has(id):
				nodes.append(id)
	for id in graph.node_ids():
		if not nodes.has(id):
			nodes.append(id)
	var entries: Array = []
	for id in graph.entry_ids:
		var a := _reach(rows, [id])
		var b := _reach(cur, [id])
		var goals_before := graph.goal_ids.all(func(g): return a.has(g))
		var goals_after := graph.goal_ids.all(func(g): return b.has(g))
		entries.append({"entry": id, "before": a.size(), "after": b.size(), "goals_before": goals_before, "goals_after": goals_after})
	# 断开后反向走不回来的（只在有单向路时可能）
	var one_way: Array = []
	for l in steps:
		if l[2] == "cut" and not _reach(cur, [l[1]]).has(l[0]):
			one_way.append([l[0], l[1]])
	return {"doomed": doomed.map(func(r): return [r.f, r.t]), "draws": draws, "protected": skipped_protected, "log": steps, "after": after,
		"state": rng.state, "entries": entries, "one_way": one_way, "nodes": nodes.size()}


## 从 src 出发顺着路走（单向路只从 f 走到 t）
static func _reach(rows: Array, src: Array) -> Dictionary:
	var adj := {}
	for r in rows:
		(adj.get_or_add(r.f, []) as Array).append(r.t)
		if not r.dir:
			(adj.get_or_add(r.t, []) as Array).append(r.f)
	var seen := {}
	var q: Array = []
	for s in src:
		seen[s] = true
		q.append(s)
	var head := 0
	while head < q.size():
		var u: int = q[head]
		head += 1
		for w in adj.get(u, []):
			if not seen.has(w):
				seen[w] = true
				q.append(w)
	return seen
#endregion


## 构造图（与测试同形）。点 1..8；同环道路（tangential）：1-2、2-3、3-4、5-6、6-7、7-8；径向（radial）：1-5、4-8；
## 入口 1、终点 8。概率与受保护的边、单向路按名字改。
static func preset(name: String, p_seed: int = 1) -> Dictionary:
	var p := {"seed": p_seed, "nodes": [1, 2, 3, 4, 5, 6, 7, 8],
		"edges": [[1, 2, "tangential"], [2, 3, "tangential"], [3, 4, "tangential"], [5, 6, "tangential"], [6, 7, "tangential"], [7, 8, "tangential"],
			[1, 5, "radial"], [4, 8, "radial"]],
		"entries": [1], "goals": [8], "chance": 0.5}
	match name:
		"half":
			pass
		"p0":
			p.chance = 0.0
		"p1":
			p.chance = 1.0
		"protected":
			p.chance = 1.0
			p.protected = [[1, 2], [5, 6], [3, 4]]
		"radial_only":
			p.chance = 1.0
			for e in p.edges:
				e[2] = "radial"
		"bridge":
			# 9 只挂在 4 上：唯一通道
			p.chance = 1.0
			p.nodes.append(9)
			p.edges.append([4, 9, "tangential"])
			p.protected = [[1, 2], [2, 3], [3, 4], [5, 6], [6, 7], [7, 8]]
		"pair_one":
			# 四边形 1-2-6-5-1：1-2、5-6 同环，1-5、2-6 径向。只抽 1-2
			p.nodes = [1, 2, 5, 6]
			p.edges = [[1, 2, "tangential"], [2, 6, "radial"], [6, 5, "tangential"], [5, 1, "radial"]]
			p.chance = 1.0
			p.protected = [[5, 6]]
			p.goals = [6]
		"pair_two":
			# 同一个四边形再加一条只连 2 的岔路 2-3：两条同环一起抽，单拆都通，连拆第二条要接回
			p.nodes = [1, 2, 5, 6]
			p.edges = [[1, 2, "tangential"], [2, 6, "radial"], [6, 5, "tangential"], [5, 1, "radial"]]
			p.chance = 1.0
			p.goals = [6]
		"oneway":
			# 1-2 同环被抽；另有 1-3 与单向 3→2：从 1 还到得了 2，所以删掉；但 2 从此回不到 1
			p.nodes = [1, 2, 3]
			p.edges = [[1, 2, "tangential"], [1, 3, "radial"], [3, 2, "radial", true]]
			p.chance = 1.0
			p.entries = [2]
			p.goals = [1]
		_:
			return {}
	return p
