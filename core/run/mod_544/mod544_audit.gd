## MOD-544：路线标注在删点、添点、连边、清路线之后的引用状态。只读图对象，不依赖任何界面。
## snap 记下编辑前的点（环、槽位、内容种子、类型、区）、边（不含传送）、路线（点序、出生点）、高危区（成员、出入口）、出生点与终点；
## audit 拿编辑前的快照对照现在的图：路线里每个点是原点、已删、同号新点在原槽位还是别的槽位；每一段路两端在不在、有没有路；
## 画面会给哪些边上路线色（两端相邻且有路就上色，不问点是不是原来那个）；路线的出生点还是不是出生点；
## 各区出入口按成员与边自己重算，对照图上记的与编辑前的。
class_name Mod544Audit
extends RefCounted


static func snap(g: MapGraph) -> Dictionary:
	var nodes := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		nodes[id] = {"ring": int(n.layout.get("ring", -1)), "order": int(n.layout.get("order", -1)), "seed": n.content_seed,
			"type": String(n.type), "zone": n.zone}
	var edges := {}
	for e in g.edges:
		if not (e as MapEdge).is_portal():
			edges[_key(e.from_id, e.to_id)] = true
	var routes: Array = []
	for r in g.routes:
		var ids: Array = []
		for id in r.get("node_ids", []):
			ids.append(int(id))
		routes.append({"node_ids": ids, "entry_id": int(r.get("entry_id", -1))})
	var zones := {}
	for z in g.zones:
		var m: Array = []
		for id in g.zones[z].get("node_ids", []):
			m.append(int(id))
		var gts: Array = []
		for id in g.zones[z].get("gate_ids", []):
			gts.append(int(id))
		m.sort()
		gts.sort()
		zones[int(z)] = {"node_ids": m, "gate_ids": gts}
	return {"nodes": nodes, "edges": edges, "routes": routes, "zones": zones, "entries": g.entry_ids.duplicate(), "goals": g.goal_ids.duplicate()}


static func _key(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


## 一个点现在的身份：original / missing / reborn_same_slot / reborn_other_slot / new（编辑前没有）
static func identity(before: Dictionary, now: Dictionary, id: int) -> String:
	var was: Variant = before.nodes.get(id)
	var cur: Variant = now.nodes.get(id)
	if cur == null:
		return "missing"
	if was == null:
		return "new"
	if was.seed == cur.seed and was.ring == cur.ring and was.order == cur.order:
		return "original"
	if was.ring == cur.ring and was.order == cur.order:
		return "reborn_same_slot"
	return "reborn_other_slot"


static func audit(before: Dictionary, g: MapGraph, checks: Dictionary = {}) -> Dictionary:
	var now := snap(g)
	var routes: Array = []
	for ri in now.routes.size():
		var r: Dictionary = now.routes[ri]
		var ids: Array = r.node_ids
		var refs: Array = ids.map(func(id): return [id, identity(before, now, id)])
		var legs: Array = []
		var drawn: Array = []
		for k in range(1, ids.size()):
			var a: int = ids[k - 1]
			var b: int = ids[k]
			var st := "ok"
			if not now.nodes.has(a) or not now.nodes.has(b):
				st = "missing_node"
			elif not now.edges.has(_key(a, b)):
				st = "no_edge"
			var via := identity(before, now, a).begins_with("reborn") or identity(before, now, b).begins_with("reborn")
			legs.append([a, b, st, via])
			if st == "ok":
				drawn.append([a, b, via])
		var eid: int = r.entry_id
		var entry := "none" if eid < 0 else ("entry" if (now.entries as Array).has(eid) else ("missing" if not now.nodes.has(eid) else "not_entry"))
		var stale: Array = refs.filter(func(x): return x[1] != "original")
		routes.append({"route": ri, "refs": refs, "legs": legs, "drawn": drawn, "entry": [eid, entry], "stale": stale,
			"legal": legs.all(func(l): return l[2] == "ok"),
			"through_new": drawn.filter(func(d): return d[2]).size()})
	var zones := {}
	for z in now.zones:
		var own := _gates(now, now.zones[z].node_ids)
		zones[z] = {"members": now.zones[z].node_ids, "gates": now.zones[z].gate_ids, "own_gates": own,
			"before": before.zones.get(z, {}).get("gate_ids", null), "match": own == now.zones[z].gate_ids}
	for z in before.zones:
		if not zones.has(z):
			zones[z] = {"gone": true, "before": before.zones[z].gate_ids}
	var blocking: Array = checks.get("blocking", [])
	var advisory: Array = checks.get("advisory", [])
	return {"routes": routes, "zones": zones, "blocking": blocking, "advisory": advisory,
		"stale_refs": routes.reduce(func(acc, r): return acc + (r.stale as Array).size(), 0),
		"through_new": routes.reduce(func(acc, r): return acc + int(r.through_new), 0)}


## 出入口：区内有边通到区外的成员（自己按边表算）
static func _gates(now: Dictionary, members: Array) -> Array:
	var inside := {}
	for id in members:
		inside[int(id)] = true
	var out: Array = []
	for k in now.edges:
		var p: PackedStringArray = String(k).split(":")
		var a := int(p[0])
		var b := int(p[1])
		if inside.has(a) and not inside.has(b) and not out.has(a):
			out.append(a)
		if inside.has(b) and not inside.has(a) and not out.has(b):
			out.append(b)
	out.sort()
	return out
