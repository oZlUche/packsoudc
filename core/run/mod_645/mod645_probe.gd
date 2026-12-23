## MOD-645：同一份形状、同一个种子，跑原入口或隔离副本，按坐标记下附加点的声明、落位、边、可走方向与最终校验
class_name Mod645Probe
extends RefCounted

const ORIGINAL := &"original"
const TWO_PASS := &"two_pass"


static func key_of(n: MapNode) -> String:
	return "%d:%d" % [int(n.layout.get("row", -1)), int(n.layout.get("col", -1))]


## 跑一次：返回 {ok, note, graph, gen, rng_state, extras_before, extras_after}
static func build(base: LatticeShape, extras: Array, seed_v: int, entry: StringName) -> Dictionary:
	var s := Mod645Cases.copy_shape(base, extras)
	var before := var_to_str(s.extras)
	var gen: Mod645ShapeGen = Mod645TwoPassGen.new(s) if entry == TWO_PASS else Mod645ShapeGen.new(s)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var g := gen.build(null, rng)
	return {"ok": g != null, "note": gen.build_note, "graph": g, "gen": gen, "rng_state": rng.state,
		"extras_before": before, "extras_after": var_to_str(s.extras)}


## 按坐标的整张图：节点 {坐标: {id, seed, type, axis, event}}，边 [「坐标|坐标」（小的在前）]，平行边数
static func snapshot(g: MapGraph) -> Dictionary:
	var nodes := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		nodes[key_of(n)] = {"id": id, "seed": n.content_seed, "type": String(n.type),
			"axis": bool(n.layout.get("axis", false)), "event": String(n.content.get("event", ""))}
	var edges: Array[String] = []
	var seen := {}
	var parallel := 0
	for e in g.edges:
		var a := key_of(g.get_node(e.from_id))
		var b := key_of(g.get_node(e.to_id))
		var k := (a + "|" + b) if a < b else (b + "|" + a)
		if e.directed:
			k += ">" if a < b else "<"
		if seen.has(k):
			parallel += 1
		seen[k] = true
		edges.append(k)
	edges.sort()
	return {"nodes": nodes, "edges": edges, "parallel": parallel}


## 参与对照的每个附加点：声明、落位、每条声明的去向、实际边数与可走方向、能否从出生点走到、能否走到终点
static func extra_rows(g: MapGraph, extras: Array, study: Array) -> Array:
	var by_key := {}
	for id in g.node_ids():
		by_key[key_of(g.get_node(id))] = id
	var from_entry := MapGenerator.reachable_from(g, g.entry_ids)
	var to_goal := LatticeMapGenerator._reaches_goal(g)
	var out: Array = []
	for i in study:
		var x: Dictionary = extras[int(i)]
		var r := int(x["row"])
		var k := "%d:%d" % [r, int(x["col"])]
		var owner := _owner(extras, int(i), k)
		var id := int(by_key.get(k, -1))
		if owner == -1 and id >= 0 and not bool(g.get_node(id).layout.get("axis", false)):
			owner = -2
		var place := "落位"
		if owner < -1:
			place = "占格跳过"
		elif owner >= 0:
			place = "重复格跳过（前面第 %d 点已占）" % owner
		var links: Array = []
		for lc in x.get("links", []):
			var tk := "%d:%d" % [r, int(lc)]
			var tid := int(by_key.get(tk, -1))
			var what := "缺失列"
			if tk == k:
				what = "自指"
			elif tid >= 0:
				what = "附加点" if bool(g.get_node(tid).layout.get("axis", false)) else "既有格"
			var n_edges := 0
			var fwd := false
			var back := false
			if place == "落位" and tid >= 0 and tid != id:
				for e in g.edges_of(id):
					if e.other(id) == tid:
						n_edges += 1
						fwd = fwd or e.passable_from(id)
						back = back or e.passable_from(tid)
			links.append({"col": int(lc), "target": tk, "what": what, "edges": n_edges, "go": fwd, "back": back})
		out.append({"index": int(i), "key": k, "type": String(x["type"]), "place": place, "links": links,
			"degree": g.edges_of(id).size() if place == "落位" else -1,
			"from_entry": from_entry.has(id), "to_goal": to_goal.has(id)})
	return out


## 这一格先被前面哪个附加点占了：-1 = 没有；≥0 = 那个附加点的下标（既有格由调用处另认）
static func _owner(extras: Array, i: int, k: String) -> int:
	for j in i:
		var y: Dictionary = extras[j]
		if "%d:%d" % [int(y["row"]), int(y["col"])] == k:
			return j
	return -1


## 最终校验：{ok, rules}
static func verdict(gen: LatticeMapGenerator, g: MapGraph) -> Dictionary:
	var v := MapValidation.new()
	gen.validate(g, v)
	var rules: Array[String] = []
	for r in v.rules():
		rules.append(String(r))
	return {"ok": v.ok(), "rules": rules}


## 两份快照按坐标比（平行边按条数算）：只在一边的边、编号变了的格、内容种子变了的格、非附加点类型变了的格
static func diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var ca := _counts(a["edges"])
	var cb := _counts(b["edges"])
	var only_a: Array[String] = []
	var only_b: Array[String] = []
	for k in ca:
		for _i in maxi(0, int(ca[k]) - int(cb.get(k, 0))):
			only_a.append(k)
	for k in cb:
		for _i in maxi(0, int(cb[k]) - int(ca.get(k, 0))):
			only_b.append(k)
	only_a.sort()
	only_b.sort()
	var id_moved: Array[String] = []
	var seed_moved: Array[String] = []
	var type_moved: Array[String] = []
	var na: Dictionary = a["nodes"]
	var nb: Dictionary = b["nodes"]
	var keys: Array = na.keys()
	for k in nb:
		if not keys.has(k):
			keys.append(k)
	keys.sort()
	for k in keys:
		if not na.has(k) or not nb.has(k):
			type_moved.append(k)
			continue
		if na[k]["id"] != nb[k]["id"]:
			id_moved.append(k)
		if na[k]["seed"] != nb[k]["seed"]:
			seed_moved.append(k)
		if na[k]["type"] != nb[k]["type"] or na[k]["event"] != nb[k]["event"]:
			type_moved.append(k)
	return {"only_a": only_a, "only_b": only_b, "id_moved": id_moved, "seed_moved": seed_moved, "type_moved": type_moved}


static func _counts(edges: Array) -> Dictionary:
	var out := {}
	for k in edges:
		out[k] = int(out.get(k, 0)) + 1
	return out
