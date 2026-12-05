## 414：稀有资源点 —— 不保底的材料点（现在只有符文堆）。
## 生成器照旧按章节配置把这一种放到它该在的位置（魔法废墟：深处及更里面的环；发条沙漏：颈部），那些位置就是候选；
## 开局时按这一局的难度查 [member NodeRules.search_kinds] 里这一种的 `rare` 表：几个名额、每个名额的概率，每个名额各掷一次，
## 掷中几个就留几个（候选不够就少留，一环最多一个），其余的抹掉 `search_kind` 变回普通搜索点（产物表不动）。
## 随机数另起一条（由种子派生），不消耗地图与开局的随机数；地图规模不再决定个数。
class_name RareNodes
extends RefCounted


## 这一种在这个难度下的 `{"slots", "chance"}`；不是稀有类 = 空。`rare` 表按 `from_level` 取不超过 [param level] 的最后一档
static func tier_of(kind_rule: Dictionary, level: int) -> Dictionary:
	var table: Array = kind_rule.get("rare", [])
	var best := {}
	var best_from := -1
	for row in table:
		var r := row as Dictionary
		var from := int(r.get("from_level", 0))
		if from <= level and from > best_from:
			best_from = from
			best = r
	return best


## 稀有类的种类 id（排好序）
static func rare_kinds(rules: NodeRules) -> Array[String]:
	var out: Array[String] = []
	if rules == null:
		return out
	for k in rules.search_kinds:
		if not ((rules.search_kinds[k] as Dictionary).get("rare", []) as Array).is_empty():
			out.append(String(k))
	out.sort()
	return out


## 掷名额、留点。返回 {种类: 留下几个}
## [param bonus]（作者 12-05，材料倾向挑了这一种）：`{种类: 几个}`，掷完再多留这么多（候选不够就少留）
static func roll(graph: MapGraph, rules: NodeRules, level: int, p_seed: int, bonus: Dictionary = {}) -> Dictionary:
	var out := {}
	if graph == null:
		return out
	for kind in rare_kinds(rules):
		var tier := tier_of(rules.search_kinds[kind], level)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([p_seed, "rare_nodes", kind])
		var hits := 0
		for i in int(tier.get("slots", 0)):
			if rng.randf() < float(tier.get("chance", 0.0)):
				hits += 1
		hits += int(bonus.get(kind, 0))
		var cands: Array[int] = []
		for id in graph.node_ids():
			if String(graph.get_node(id).content.get("search_kind", "")) == kind:
				cands.append(id)
		cands.sort()
		cands.assign(MapRng.shuffled(cands, rng))
		var kept := 0
		var rings := {}
		for id in cands:
			var node := graph.get_node(id)
			var ring: Variant = node.layout.get("ring", "id%d" % id)
			if kept < hits and not rings.has(ring):
				rings[ring] = true
				kept += 1
			else:
				node.content.erase("search_kind")
		out[kind] = kept
	return out
