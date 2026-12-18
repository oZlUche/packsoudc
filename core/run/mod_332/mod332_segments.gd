## MOD-332：格阵分段产物和材料点缺额（只读明细）。replay 在分段材料之前那张图的副本上，用同一主随机流位置照
## LatticeMapGenerator._assign_materials 逐段复演：段首尾层、写进每个点的产物倍率（小数）、原搜索点 / 普通战斗点 / 其他可改型点、
## 固定点与受保护类型（不在自由类型里的）、要几个材料点、先改战斗点再改其他点各改了谁、每个点落的 search_kind、没落的个数；
## 主随机流不动，派生流种子另记。只解释格阵自己的规则，不套用环图的外溢。
class_name Mod332Segments
extends RefCounted

const K := preload("res://core/run/mod_332/mod332_keys.gd")


static func replay(pre: Dictionary, rng_state: int, shape: LatticeShape, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	if shape == null:
		return {"on": true, "why": "no_shape"}
	var g := MapGraph.from_dict(pre)
	var rows: Array = []
	var out := {"on": true, "why": "ok", "segments": rows, "graph": g, "main_before": rng_state}
	if shape.segments.is_empty():
		out["why"] = "no_segments"
		return out
	var rules := shape.rules if shape.rules != null else LatticeTypeRules.new()
	var krng := RandomNumberGenerator.new()
	krng.seed = hash([rng_state, "material_kinds"])
	out["derived_seed"] = krng.seed
	var free := rules.free_types()
	for seg in shape.segments:
		var produce: Dictionary = seg.get("produce", {})
		var wants: Dictionary = seg.get("material_nodes", {})
		var pool: Array[int] = []
		var spare: Array[int] = []
		var other: Array[int] = []
		var fixed: Array = []
		var guarded: Array = []
		var touched: Array = []
		for id in g.node_ids():
			var n := g.get_node(id)
			var r := int(n.layout.get("row", -1))
			if r < int(seg["from"]) or r > int(seg["to"]):
				continue
			touched.append(id)
			for t in produce:
				n.produce[String(t)] = float(produce[t])
			if n.layout.has("fixed"):
				fixed.append(id)
				continue
			if n.type == &"search":
				pool.append(id)
			elif n.type == &"battle":
				spare.append(id)
			elif free.has(String(n.type)):
				other.append(id)
			else:
				guarded.append({"id": id, "type": String(n.type)})
		var row := {"from": int(seg["from"]), "to": int(seg["to"]), "produce": produce, "wants": wants, "nodes": touched,
			"search": pool.duplicate(), "battle": spare.duplicate(), "other": other.duplicate(), "fixed": fixed, "guarded": guarded,
			"wanted": [], "from_battle": [], "from_other": [], "kinds": [], "unplaced": 0}
		rows.append(row)
		if wants.is_empty():
			row["why"] = "produce_only"
			continue
		pool.assign(MapRng.shuffled(pool, krng))
		var keys: Array = wants.keys()
		keys.sort()
		var wanted: Array = []
		for kind in keys:
			for i in int(wants[kind]):
				wanted.append(String(kind))
		wanted = MapRng.shuffled(wanted, krng)
		row["wanted"] = wanted.duplicate()
		var a := MapRng.shuffled(spare, krng)
		var b := MapRng.shuffled(other, krng)
		for id in a + b:
			if pool.size() >= wanted.size():
				break
			var was := String(g.get_node(int(id)).type)
			g.get_node(int(id)).type = &"search"
			pool.append(int(id))
			(row["from_battle"] if a.has(id) else row["from_other"]).append({"id": int(id), "was": was})
		for i in mini(wanted.size(), pool.size()):
			g.get_node(pool[i]).content["search_kind"] = wanted[i]
			(row["kinds"] as Array).append({"id": pool[i], "kind": wanted[i]})
		row["unplaced"] = maxi(0, wanted.size() - pool.size())
		row["why"] = "short" if int(row["unplaced"]) > 0 else "ok"
	out["krng_after"] = krng.state
	return out


## 最终图上的材料点与产物：{rows: [{id, row, kind, type}], produce: {id: {tag: x}}, kinds_by_row}
static func read(g: MapGraph) -> Dictionary:
	var rows: Array = []
	var produce := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		var pr := {}
		for t in n.produce:
			pr[String(t)] = float(n.produce[t])
		produce[id] = pr
		var k := String(n.content.get("search_kind", ""))
		if k != "":
			rows.append({"id": id, "row": int(n.layout.get("row", -1)), "kind": k, "type": String(n.type)})
	return {"rows": rows, "produce": produce, "count": rows.size()}
