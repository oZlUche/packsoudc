## MOD-268：稀有资源点名额与分环保留（只读）。
##
## 原版 [method RareNodes.roll]：每个稀有种类按难度取档（[method RareNodes.tier_of]），用种子派生的独立随机数
## 每个名额掷一次；候选（这一种的点，按 id 排序）用同一条随机数洗一遍，按洗后的次序留，名额满或同环已留的抹掉 search_kind。
## 缺环号的点按 "id<编号>" 自成一环。这里在地图副本上照同样的随机次序走一遍，逐点写出命运：
## kept / drop_ring（同环已留）/ drop_quota（名额已满）；已开局的地图（settled）直接读现状，不再掷。
class_name Mod268Rare
extends RefCounted

const K := preload("res://core/run/mod_268/mod268_keys.gd")


## [param graph]：没掷过的原图（不动它）；[param settled] = true 表示这张图已经掷过（开局后、再访、读档），只读现状
static func view(graph: MapGraph, rules: NodeRules, level: int, p_seed: int, settled: bool = false, raw: Variant = {}) -> Dictionary:
	var key := K.resolve(raw)
	var out := {"on": key["on"], "why": key["why"]}
	if not key["on"]:
		return out
	var kinds: Dictionary = {}
	for kind in RareNodes.rare_kinds(rules):
		kinds[kind] = _settled(graph, kind) if settled else _plan(graph, rules.search_kinds[kind], kind, level, p_seed)
	out["mode"] = "settled" if settled else "planned"
	out["kinds"] = kinds
	return out


static func _plan(graph: MapGraph, kind_rule: Dictionary, kind: String, level: int, p_seed: int) -> Dictionary:
	var tier := RareNodes.tier_of(kind_rule, level)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([p_seed, "rare_nodes", kind])
	var draws: Array = []
	var hits := 0
	var chance := float(tier.get("chance", 0.0))
	for i in int(tier.get("slots", 0)):
		var x := rng.randf()
		draws.append(x)
		if x < chance:
			hits += 1
	var cands: Array[int] = []
	for id in graph.node_ids():
		if String(graph.get_node(id).content.get("search_kind", "")) == kind:
			cands.append(id)
	cands.sort()
	var order: Array[int] = []
	order.assign(MapRng.shuffled(cands, rng))
	var rows: Array = []
	var kept: Array = []
	var rings := {}
	for id in order:
		var node := graph.get_node(id)
		var missing := not node.layout.has("ring")
		var ring: Variant = node.layout.get("ring", "id%d" % id)
		var fate := "kept"
		if kept.size() >= hits:
			fate = "drop_quota"
		elif rings.has(ring):
			fate = "drop_ring"
		else:
			rings[ring] = true
			kept.append(id)
		rows.append({"id": id, "ring": ring, "ring_missing": missing, "fate": fate})
	return {"tier": tier, "slots": int(tier.get("slots", 0)), "chance": chance, "draws": draws, "hits": hits,
		"candidates": cands.size(), "rows": rows, "kept": kept}


static func _settled(graph: MapGraph, kind: String) -> Dictionary:
	var kept: Array = []
	for id in graph.node_ids():
		if String(graph.get_node(id).content.get("search_kind", "")) == kind:
			kept.append(id)
	kept.sort()
	return {"kept": kept}
