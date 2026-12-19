## MOD-510：环图跨环道路交叉与四岔不算。
## 独立判法：两条边夹在同一对环之间、不共端点、不碰中心时，以第一条边的外环端点为基准把第二条边沿接缝展开（环序差取最近的一圈），
## 外环上的先后与内环上的先后相反才算交叉；先后为 0（正对面同角）记「说不清」。另用自写的线段叉积求交做旁证。
## 与原 edges_cross / is_full_quad / bad_crossings 对照；再用自写的连通（单向边只顺着走）独立重放 _fix_crossings，比拆后的路网。
## 正式环图用记录用生成器抓拆前路网、保护边和交叉对，核残余交叉、保护边状态和入口到核心连通，保留种子。只读，不改宿主。
class_name Mod510Cross
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"


#region 小工具
static func key(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


static func ring_of(g: MapGraph, id: int) -> int:
	return int(g.get_node(id).layout.get("ring", 0))


static func slots_at(g: MapGraph, r: int) -> int:
	var t: Dictionary = g.layout_meta.get("ring_slots", {})
	var v: Variant = t.get(r, t.get(str(r), 1))
	return maxi(1, int(v))


static func frac(g: MapGraph, id: int) -> float:
	return float(int(g.get_node(id).layout.get("order", 0))) / float(slots_at(g, ring_of(g, id)))


## 环序差折到 [-0.5, 0.5)
static func fold(x: float) -> float:
	return x - floorf(x + 0.5)


static func edges_of(g: MapGraph) -> Array:
	var out: Array = []
	for e in g.edges:
		out.append(key(e.from_id, e.to_id))
	out.sort()
	return out


## 原 bad_crossings 的对，写成边键
static func host_pairs(g: MapGraph) -> Array:
	return RingMapGenerator.bad_crossings(g).map(func(p: Array) -> Array: return [key(p[0].from_id, p[0].to_id), key(p[1].from_id, p[1].to_id)])
#endregion


#region 独立判法
## 外环端点在前
static func _ends(g: MapGraph, a: int, b: int) -> Array:
	return [a, b] if ring_of(g, a) > ring_of(g, b) else [b, a]


## "cross" / "none" / "tie"（正对面同角，先后说不清）/ "skip:原因"
static func my_cross(g: MapGraph, a1: int, b1: int, a2: int, b2: int) -> String:
	if a1 == a2 or a1 == b2 or b1 == a2 or b1 == b2:
		return "skip:共享端点"
	var r1 := [ring_of(g, a1), ring_of(g, b1)]
	var r2 := [ring_of(g, a2), ring_of(g, b2)]
	if r1[0] == r1[1] or r2[0] == r2[1]:
		return "skip:同环"
	if mini(r1[0], r1[1]) == 0 or mini(r2[0], r2[1]) == 0:
		return "skip:中心"
	if maxi(r1[0], r1[1]) != maxi(r2[0], r2[1]) or mini(r1[0], r1[1]) != mini(r2[0], r2[1]):
		return "skip:环对不同"
	var e1 := _ends(g, a1, b1)
	var e2 := _ends(g, a2, b2)
	var o1 := frac(g, e1[0])
	var i1 := o1 + fold(frac(g, e1[1]) - o1)
	var o2 := o1 + fold(frac(g, e2[0]) - o1)
	var i2 := o2 + fold(frac(g, e2[1]) - o2)
	var d_out := o2 - o1
	var d_in := i2 - i1
	if is_zero_approx(d_out) or is_zero_approx(d_in) or is_equal_approx(absf(fold(frac(g, e2[0]) - o1)), 0.5):
		return "tie"
	return "cross" if d_out * d_in < 0.0 else "none"


static func _pt(g: MapGraph, id: int) -> Vector2:
	var t := TAU * frac(g, id)
	return Vector2(cos(t), sin(t)) * float(ring_of(g, id))


static func _side(p: Vector2, q: Vector2, r: Vector2) -> float:
	return (q - p).cross(r - p)


## 旁证：自写叉积判两条线段严格相交（端点落在另一条上也算）
static func my_geom(g: MapGraph, a1: int, b1: int, a2: int, b2: int) -> bool:
	var p1 := _pt(g, a1)
	var p2 := _pt(g, b1)
	var q1 := _pt(g, a2)
	var q2 := _pt(g, b2)
	var d1 := _side(q1, q2, p1)
	var d2 := _side(q1, q2, p2)
	var d3 := _side(p1, p2, q1)
	var d4 := _side(p1, p2, q2)
	return d1 * d2 <= 0.0 and d3 * d4 <= 0.0 and not (is_zero_approx(d1) and is_zero_approx(d2))


static func _has(g: MapGraph, a: int, b: int) -> bool:
	for e in g.edges:
		if (e.from_id == a and e.to_id == b) or (e.from_id == b and e.to_id == a):
			return true
	return false


static func my_quad(g: MapGraph, ids: Array) -> bool:
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if not _has(g, int(ids[i]), int(ids[j])):
				return false
	return true


## 全部交叉对：外环号升序，同号内按边在表里的先后两两比
static func my_pairs(g: MapGraph) -> Array:
	var by := {}
	for i in g.edges.size():
		var e: MapEdge = g.edges[i]
		var ra := ring_of(g, e.from_id)
		var rb := ring_of(g, e.to_id)
		if ra == rb or mini(ra, rb) == 0:
			continue
		(by.get_or_add(maxi(ra, rb), []) as Array).append(i)
	var ks: Array = by.keys()
	ks.sort()
	var out: Array = []
	for k in ks:
		var idx: Array = by[k]
		for x in idx.size():
			for y in range(x + 1, idx.size()):
				var e: MapEdge = g.edges[int(idx[x])]
				var f: MapEdge = g.edges[int(idx[y])]
				if not my_cross(g, e.from_id, e.to_id, f.from_id, f.to_id).begins_with("skip") \
						and my_geom(g, e.from_id, e.to_id, f.from_id, f.to_id) \
						and not my_quad(g, [e.from_id, e.to_id, f.from_id, f.to_id]):
					out.append([key(e.from_id, e.to_id), key(f.from_id, f.to_id)])
	return out


## 单向边只顺着走
static func my_reach(g: MapGraph, from: Array) -> Dictionary:
	var seen := {}
	var q: Array = []
	for id in from:
		if g.has_node(int(id)) and not seen.has(int(id)):
			seen[int(id)] = true
			q.append(int(id))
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
			if n >= 0 and not seen.has(n):
				seen[n] = true
				q.append(n)
	return seen


static func _edge(g: MapGraph, k: String) -> MapEdge:
	for e in g.edges:
		if key(e.from_id, e.to_id) == k:
			return e
	return null


## 独立重放：对表在开头算好；逐对先试第一条，跳过不在图上和受保护的；拆了两端不连就装回试第二条。
## 判读（dispatch526）：轮到时两条边已不都在图上的对记「失效」，失效对上仍拆了边记「多拆」；
## 拆边两端是否连通与各入口能否到核心分开核（core < 0 不核入口）
static func my_fix(g: MapGraph, guard: Dictionary, entries: Array = [], core: int = -1) -> Dictionary:
	var pairs := my_pairs(g)
	var steps: Array = []
	var stale: Array = []
	var extra: Array = []
	for p: Array in pairs:
		var done := false
		var live := _edge(g, String(p[0])) != null and _edge(g, String(p[1])) != null
		var row := {"pair": p, "tried": [], "removed": "", "already_gone": [], "live": live, "ends_ok": true, "entries_cut": []}
		if not live:
			stale.append(p)
		for k: String in p:
			if done:
				continue
			var e := _edge(g, k)
			if e == null:
				row["already_gone"].append(k)
				continue
			if guard.has(k):
				row["tried"].append(k + " 保护")
				continue
			g.remove_edge(e)
			if my_reach(g, [e.from_id]).has(e.to_id):
				done = true
				row["removed"] = k
				row["tried"].append(k + " 拆")
			else:
				g.add_edge(e)
				row["tried"].append(k + " 断连装回")
		if not live and String(row["removed"]) != "":
			extra.append(row["removed"])
		if core >= 0:
			for id in entries:
				if not my_reach(g, [int(id)]).has(core):
					(row["entries_cut"] as Array).append(int(id))
		steps.append(row)
	return {"pairs": pairs, "steps": steps, "stale": stale, "extra": extra}
#endregion


#region 情形
const TWO := {1: 6, 2: 6}

## 判定情形：probe 是要比的两条边
static func judge_scenes() -> Array:
	return [
		{"name": "普通交叉", "slots": TWO, "nodes": [[1, 2, 1], [2, 1, 2], [3, 2, 2], [4, 1, 1]], "probe": [[1, 2], [3, 4]]},
		{"name": "跨零槽交叉", "slots": TWO, "nodes": [[1, 2, 0], [2, 1, 5], [3, 2, 5], [4, 1, 0]], "probe": [[1, 2], [3, 4]]},
		{"name": "跨零槽不交叉", "slots": TWO, "nodes": [[1, 2, 0], [2, 1, 0], [3, 2, 5], [4, 1, 5]], "probe": [[1, 2], [3, 4]]},
		{"name": "共享端点", "slots": TWO, "nodes": [[1, 2, 1], [2, 1, 2], [3, 2, 2]], "probe": [[1, 2], [3, 2]]},
		{"name": "同环", "slots": TWO, "nodes": [[1, 2, 1], [3, 2, 3], [2, 1, 1], [4, 2, 2]], "probe": [[1, 3], [2, 4]]},
		{"name": "中心", "slots": TWO, "nodes": [[0, 0, 0], [1, 1, 0], [2, 2, 1], [3, 1, 3]], "probe": [[1, 0], [2, 3]]},
		{"name": "环对不同", "slots": {1: 6, 2: 6, 3: 6}, "nodes": [[1, 3, 1], [2, 2, 2], [3, 2, 2], [4, 1, 1]], "probe": [[1, 2], [3, 4]]},
		{"name": "槽数不同的交叉", "slots": {1: 6, 2: 8}, "nodes": [[1, 2, 1], [2, 1, 2], [3, 2, 2], [4, 1, 1]], "probe": [[1, 2], [3, 4]]},
		{"name": "长跨度交叉", "slots": TWO, "nodes": [[1, 2, 0], [2, 1, 2], [3, 2, 1], [4, 1, 5]], "probe": [[1, 2], [3, 4]]},
		{"name": "正对面重合", "slots": TWO, "nodes": [[1, 2, 0], [2, 1, 3], [3, 2, 3], [4, 1, 0]], "probe": [[1, 2], [3, 4]]},
		{"name": "长弦环序相反但不相交", "slots": TWO, "nodes": [[1, 2, 1], [2, 1, 3], [5, 2, 3], [6, 1, 2]], "probe": [[1, 2], [5, 6]]},
	]


## 四岔与修正情形：A=1(2,1) B=2(1,2) C=3(2,2) D=4(1,1)，对角线 A-B、C-D 交叉
const QUAD_NODES := [[1, 2, 1], [2, 1, 2], [3, 2, 2], [4, 1, 1]]

static func fix_scenes() -> Array:
	return [
		{"name": "完整四岔", "edges": [[1, 2], [3, 4], [1, 3], [2, 4], [1, 4], [3, 2]]},
		{"name": "四岔缺一边", "edges": [[1, 2], [3, 4], [2, 4], [1, 4], [3, 2]]},
		{"name": "拆第一条", "edges": [[1, 2], [3, 4], [1, 3], [2, 4], [1, 4]]},
		{"name": "第一条受保护", "edges": [[1, 2], [3, 4], [1, 3], [2, 4], [1, 4]], "guard": [[1, 2]]},
		{"name": "两条都受保护", "edges": [[1, 2], [3, 4], [1, 3], [2, 4], [1, 4]], "guard": [[1, 2], [3, 4]]},
		{"name": "拆第一条会断连", "edges": [[1, 2], [3, 4], [2, 4], [3, 2]]},
		{"name": "两条拆了都断连", "edges": [[1, 2], [3, 4], [2, 4]]},
		{"name": "单向边只顺着连", "edges": [[1, 2, true], [3, 4], [3, 1, true], [4, 2]]},
		{"name": "一条边两对交叉", "slots": {1: 8, 2: 8}, "nodes": [[1, 2, 1], [2, 1, 3], [3, 2, 0], [4, 1, 2], [5, 2, 2], [6, 1, 1]],
			"edges": [[1, 2], [3, 4], [5, 6], [3, 1], [1, 5], [6, 4], [4, 2]], "entries": [1, 3, 5], "core": 4},
	]


static func build(slots: Dictionary, nodes: Array, edges: Array) -> MapGraph:
	var g := MapGraph.new()
	g.layout_meta = {"ring_slots": slots.duplicate()}
	for n: Array in nodes:
		var m := MapNode.new()
		m.id = int(n[0])
		m.layout = {"ring": int(n[1]), "order": int(n[2])}
		g.add_node(m)
	for e: Array in edges:
		var same := ring_of(g, int(e[0])) == ring_of(g, int(e[1]))
		var ed := g.connect_nodes(int(e[0]), int(e[1]), &"tangential" if same else &"radial")
		if e.size() > 2 and bool(e[2]):
			ed.directed = true
	return g


static func run_judge(s: Dictionary) -> Dictionary:
	var pr: Array = s["probe"]
	var g := build(s["slots"], s["nodes"], pr)
	var a1 := int(pr[0][0])
	var b1 := int(pr[0][1])
	var a2 := int(pr[1][0])
	var b2 := int(pr[1][1])
	var host := RingMapGenerator.edges_cross(g, a1, b1, a2, b2)
	var swapped := RingMapGenerator.edges_cross(g, a2, b2, a1, b1)
	var mine := my_cross(g, a1, b1, a2, b2)
	var geom := my_geom(g, a1, b1, a2, b2) if not mine.begins_with("skip") else false
	var bad: Array = []
	if host != geom:
		bad.append("原 %s，独立几何 %s" % [host, geom])
	if host != swapped:
		bad.append("换序结果不同")
	var order_agrees := mine.begins_with("skip") or (mine == "cross") == host
	return {"name": s["name"], "host": host, "mine": mine, "geom": geom, "order_agrees": order_agrees, "bad": bad}


static func run_fix(s: Dictionary) -> Dictionary:
	var nodes: Array = s.get("nodes", QUAD_NODES)
	var sl: Dictionary = s.get("slots", TWO)
	var g := build(sl, nodes, s["edges"])
	var guard := {}
	var hguard := {}
	for p: Array in s.get("guard", []):
		guard[key(int(p[0]), int(p[1]))] = true
		hguard[MapJunctions.edge_key(int(p[0]), int(p[1]))] = true
	var host_pairs_before := host_pairs(g)
	var before := edges_of(g)
	var mg := build(sl, nodes, s["edges"])
	var mine := my_fix(mg, guard, s.get("entries", []), int(s.get("core", -1)))
	var gen := RingMapGenerator.new()
	gen._graph = g
	gen._protected_edges = hguard
	gen._fix_crossings()
	var bad: Array = []
	if str(host_pairs_before) != str(mine["pairs"]):
		bad.append("交叉对：原 %s，独立 %s" % [host_pairs_before, mine["pairs"]])
	if str(edges_of(g)) != str(edges_of(mg)):
		bad.append("拆后：原 %s，独立 %s" % [edges_of(g), edges_of(mg)])
	var removed: Array = before.filter(func(k: String) -> bool: return not edges_of(g).has(k))
	var guard_ok := true
	for k in guard:
		if not edges_of(g).has(k):
			guard_ok = false
	if not guard_ok:
		bad.append("保护边被拆")
	return {"name": s["name"], "pairs": host_pairs_before, "steps": mine["steps"], "stale": mine["stale"], "extra": mine["extra"], "removed": removed,
		"residual": host_pairs(g), "my_residual": my_pairs(mg), "guard_kept": guard_ok,
		"connected": my_reach(g, [nodes[0][0]]).size() == my_reach(mg, [nodes[0][0]]).size(), "bad": bad}
#endregion


#region 正式环图
## 规模按开局路径套：深拷贝后 apply_scale(编号, 最小环数)；空 = 章节原配置
static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	if scale == "":
		return cfg
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


static func real(sd: int, scale: String = "") -> Dictionary:
	var cfg := config(scale)
	var gen := Mod510Gen.new()
	var g := gen.generate(cfg, sd)
	if gen.fixes.is_empty():
		return {"seed": sd, "made": false, "bad": ["没跑到修交叉"]}
	var f: Dictionary = gen.fixes.back()
	var pre := MapGraph.from_dict(f["pre"])
	var guard := {}
	for k: String in f["guard"]:
		guard[k] = true
	var mine := my_fix(pre, guard, f["entries"], RingMapGenerator.CORE_ID)
	var post := MapGraph.from_dict(f["post"])
	var bad: Array = []
	if str(mine["pairs"]) != str(f["pairs"]):
		bad.append("交叉对：原 %s，独立 %s" % [f["pairs"], mine["pairs"]])
	if str(edges_of(pre)) != str(f["after"]):
		bad.append("拆后路网不同")
	var residual := my_pairs(post)
	var host_res := host_pairs(post)
	if str(residual) != str(host_res):
		bad.append("残余：原 %s，独立 %s" % [host_res, residual])
	var guard_lost: Array = (f["guard"] as Array).filter(func(k: String) -> bool: return not (f["after"] as Array).has(k))
	var cut: Array = []
	for id in f["entries"]:
		if not my_reach(post, [int(id)]).has(RingMapGenerator.CORE_ID):
			cut.append(int(id))
	var removed: Array = (f["before"] as Array).filter(func(k: String) -> bool: return not (f["after"] as Array).has(k))
	return {"seed": sd, "scale": scale, "made": g != null, "attempts": gen.attempts_used, "calls": gen.fixes.size(), "edges": (f["before"] as Array).size(),
		"pairs": f["pairs"], "removed": removed, "steps": mine["steps"], "stale": mine["stale"], "extra": mine["extra"], "residual": host_res, "guard_lost": guard_lost,
		"cut": cut, "bad": bad}


## 每档规模扫 span 个种子：修交叉前的交叉对总数、残余、保护边丢失、入口断开、对照不一致
static func scan(scale: String, start: int, span: int) -> Dictionary:
	var out := {"scale": scale, "maps": 0, "pairs": 0, "stale": 0, "extra": 0, "residual": 0, "guard_lost": 0, "cut": 0, "bad": 0}
	for sd in range(start, start + span):
		var r := real(sd, scale)
		if not r["made"]:
			continue
		out["maps"] += 1
		out["pairs"] += (r["pairs"] as Array).size()
		out["stale"] += (r["stale"] as Array).size()
		out["extra"] += (r["extra"] as Array).size()
		out["residual"] += (r["residual"] as Array).size()
		out["guard_lost"] += (r["guard_lost"] as Array).size()
		out["cut"] += (r["cut"] as Array).size()
		out["bad"] += (r["bad"] as Array).size()
	return out


## 在成图上补一条会交叉的径向边（种子定了就定了：按点号升序找第一条），再交原 _fix_crossings 与独立重放
static func injected(sd: int, scale: String = "") -> Dictionary:
	var gen := Mod510Gen.new()
	var made := gen.generate(config(scale), sd)
	if made == null or gen.fixes.is_empty():
		return {"seed": sd, "scale": scale, "bad": ["没出图"]}
	var f: Dictionary = gen.fixes.back()
	var g := MapGraph.from_dict(f["post"])
	var ids := g.node_ids()
	ids.sort()
	var add: Array = []
	for a in ids:
		for b in ids:
			if not add.is_empty() or a >= b or ring_of(g, a) != ring_of(g, b) + 1 or ring_of(g, b) == 0 or _has(g, a, b):
				continue
			var crosses := 0
			for e in g.edges:
				if my_geom(g, a, b, e.from_id, e.to_id) and not my_cross(g, a, b, e.from_id, e.to_id).begins_with("skip"):
					crosses += 1
			if crosses == 1:
				add = [a, b]
	if add.is_empty():
		return {"seed": sd, "scale": scale, "bad": ["找不到可补的交叉边"]}
	var guard := {}
	for k: String in f["guard"]:
		guard[k] = true
	var hg := MapGraph.from_dict(f["post"])
	hg.connect_nodes(int(add[0]), int(add[1]), &"radial")
	var mg := MapGraph.from_dict(f["post"])
	mg.connect_nodes(int(add[0]), int(add[1]), &"radial")
	var pairs := host_pairs(hg)
	var host := RingMapGenerator.new()
	host._graph = hg
	host._protected_edges = guard.duplicate()
	host._fix_crossings()
	var mine := my_fix(mg, guard, f["entries"], RingMapGenerator.CORE_ID)
	var bad: Array = []
	if str(pairs) != str(mine["pairs"]):
		bad.append("交叉对：原 %s，独立 %s" % [pairs, mine["pairs"]])
	if str(edges_of(hg)) != str(edges_of(mg)):
		bad.append("拆后路网不同")
	var cut: Array = []
	for id in f["entries"]:
		if not my_reach(hg, [int(id)]).has(RingMapGenerator.CORE_ID):
			cut.append(int(id))
	var before := edges_of(MapGraph.from_dict(f["post"]))
	return {"seed": sd, "scale": scale, "added": key(int(add[0]), int(add[1])), "pairs": pairs, "steps": mine["steps"], "stale": mine["stale"], "extra": mine["extra"],
		"removed": (before + [key(int(add[0]), int(add[1]))]).filter(func(k: String) -> bool: return not edges_of(hg).has(k)),
		"residual": host_pairs(hg), "guard_lost": (f["guard"] as Array).filter(func(k: String) -> bool: return not edges_of(hg).has(k)),
		"cut": cut, "bad": bad}
#endregion


static func look(cfg: Mod510Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod510Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var judge: Array = []
	for s: Dictionary in judge_scenes():
		judge.append(run_judge(s))
	var fix: Array = []
	for s: Dictionary in fix_scenes():
		fix.append(run_fix(s))
	var real_rows: Array = []
	var inj: Array = []
	for p: Array in REAL:
		real_rows.append(real(int(p[0]), String(p[1])))
		inj.append(injected(int(p[0]), String(p[1])))
	return {"judge": judge, "fix": fix, "real": real_rows, "injected": inj}


## [种子, 规模]：章节原配置与三档开局
const REAL := [[5101, ""], [5102, "small"], [5103, "medium"], [5104, "large"]]
