## MOD-503：格阵节点禁邻规则与实际改型。
## 原 LatticeTypeAssigner._enforce_adjacency 至多 3 轮按边表序扫：冲突边先改终点端、终点固定改起点端、两端固定跳过；
## 候选是洗过牌的自由类型，逐个试，只看这个点顺向能到的邻居；没有合法的就停在最后一个候选上。
## 这里自己按无序类型对扫原始边表，用另一个同种子随机数自己洗牌重放，与原入口逐点、逐边、随机状态对照；
## 分列已解决与残留的边、改了哪些点、每层配额前后，再交 LatticeTypeRules.validate 看最终校验 —— 分配跑完不等于校验通过。
## 配额与覆盖只作对照输入，不跑；固定点按原规则自己认。只读，不改宿主。
class_name Mod503Adjacency
extends RefCounted

const HOURGLASS := "res://data/chapters/clockwork_hourglass.tres"


static func rules_with(pairs: Array, weights: Dictionary = {}, quota: Dictionary = {}) -> LatticeTypeRules:
	var r := LatticeTypeRules.new()
	if not quota.is_empty():
		r.quota = quota
	r.no_adjacent = pairs
	if not weights.is_empty():
		r.type_weights = weights
	r.coverage = {}
	r.extract_rows = []
	return r


## 情形：nodes [[id, 类型, 行, 列, 固定类型?]]；edges [[起, 止, 单向?]]；entries / goals；pairs 禁邻对
static func scenes() -> Array:
	return [
		{"name": "同型相邻", "nodes": [[1, "elite", 1, 0], [2, "elite", 1, 1], [3, "battle", 2, 0]], "edges": [[1, 2], [2, 3]],
			"pairs": [["elite", "elite"], ["shop", "shop"]], "seed": 5031},
		{"name": "禁邻对反写", "nodes": [[1, "shop", 1, 0], [2, "elite", 1, 1], [3, "elite", 2, 0], [4, "shop", 2, 1]], "edges": [[1, 2], [3, 4]],
			"pairs": [["shop", "elite"]], "seed": 5032},
		{"name": "两端固定", "nodes": [[1, "spawn", 0, 0], [2, "elite", 1, 0, "elite"], [3, "battle", 2, 0]], "edges": [[1, 2], [2, 3]],
			"entries": [1], "pairs": [["spawn", "elite"]], "seed": 5033},
		{"name": "终点端固定改起点", "nodes": [[1, "elite", 1, 0], [2, "elite", 2, 0, "elite"]], "edges": [[1, 2]],
			"pairs": [["elite", "elite"]], "seed": 5034},
		{"name": "只有一个合法替代", "nodes": [[1, "elite", 1, 0, "elite"], [2, "elite", 1, 1], [3, "battle", 2, 0]], "edges": [[1, 2], [2, 3]],
			"pairs": [["elite", "elite"], ["battle", "battle"], ["search", "battle"], ["event", "battle"]], "seed": 5035},
		{"name": "所有替代仍冲突", "nodes": [[1, "elite", 1, 0, "elite"], [2, "elite", 1, 1], [3, "battle", 2, 0, "battle"]], "edges": [[1, 2], [2, 3]],
			"pairs": [["elite", "elite"], ["battle", "battle"], ["search", "elite"], ["event", "elite"], ["random", "battle"]], "seed": 5036},
		{"name": "连续相邻链", "nodes": [[1, "elite", 1, 0], [2, "elite", 1, 1], [3, "elite", 1, 2], [4, "elite", 1, 3], [5, "shop", 2, 0], [6, "shop", 2, 1]],
			"edges": [[1, 2], [2, 3], [3, 4], [4, 5], [5, 6]], "pairs": [["elite", "elite"], ["shop", "shop"]], "seed": 5037},
		{"name": "单向边只查顺向邻居", "nodes": [[1, "elite", 1, 0, "elite"], [2, "elite", 2, 0]], "edges": [[1, 2, true]],
			"pairs": [["elite", "elite"], ["battle", "elite"]], "weights": {"battle": 1, "elite": 1}, "seed": 5038},
		{"name": "改型后配额不足", "nodes": [[1, "elite", 1, 0], [2, "elite", 1, 1], [3, "battle", 1, 2]], "edges": [[1, 2], [2, 3]],
			"pairs": [["elite", "elite"]], "quota": {"shop": [0, 1], "rest": [0, 2], "elite": [2, 2]}, "seed": 5041},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


static func build(s: Dictionary) -> MapGraph:
	var g := MapGraph.new()
	g.layout_kind = &"lattice"
	for row: Array in s["nodes"]:
		var n := MapNode.new()
		n.id = int(row[0])
		n.type = StringName(String(row[1]))
		n.layout = {"row": int(row[2]), "col": int(row[3])}
		if row.size() > 4:
			n.layout["fixed"] = String(row[4])
		g.add_node(n)
	for e: Array in s["edges"]:
		var me := g.connect_nodes(int(e[0]), int(e[1]))
		if e.size() > 2 and bool(e[2]):
			me.directed = true
	for id in s.get("entries", []):
		g.entry_ids.append(int(id))
	for id in s.get("goals", []):
		g.goal_ids.append(int(id))
	return g


#region 独立计算
static func _key(a: String, b: String) -> String:
	return a + "|" + b if a <= b else b + "|" + a


static func my_pairs(pairs: Array) -> Dictionary:
	var out := {}
	for p: Array in pairs:
		out[_key(String(p[0]), String(p[1]))] = true
	return out


static func my_free(r: LatticeTypeRules) -> Array:
	var out: Array = []
	for t in r.type_weights:
		var s := String(t)
		if r.quota.has(s) or r.coverage.has(s):
			continue
		var must := false
		for m in r.mandatory_types:
			if String(m) == s:
				must = true
		if not must:
			out.append(s)
	return out


## 固定点：出生点、终点、layout 写了 fixed 的
static func my_fixed(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.entry_ids:
		out[int(id)] = true
	for id in g.goal_ids:
		out[int(id)] = true
	for id in g.node_ids():
		if g.get_node(id).layout.has("fixed"):
			out[int(id)] = true
	return out


static func _types(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		out[int(id)] = String(g.get_node(id).type)
	return out


static func _edges(g: MapGraph) -> Array:
	var out: Array = []
	for e: MapEdge in g.edges:
		out.append([e.from_id, e.to_id, e.directed])
	return out


## 顺向邻居：无向边两头都算，单向边只算起点那头
static func _out(edges: Array, id: int) -> Array:
	var out: Array = []
	for e: Array in edges:
		var o := -1
		if int(e[0]) == id:
			o = int(e[1])
		elif int(e[1]) == id and not bool(e[2]):
			o = int(e[0])
		if o >= 0 and not out.has(o):
			out.append(o)
	return out


static func conflicts(types: Dictionary, edges: Array, pairs: Dictionary) -> Array:
	var out: Array = []
	for e: Array in edges:
		if pairs.has(_key(String(types[int(e[0])]), String(types[int(e[1])]))):
			out.append([int(e[0]), int(e[1])])
	return out


static func _shuffle(items: Array, rng: RandomNumberGenerator) -> Array:
	var out := items.duplicate()
	var i := out.size() - 1
	while i > 0:
		var j := rng.randi_range(0, i)
		var tmp: Variant = out[i]
		out[i] = out[j]
		out[j] = tmp
		i -= 1
	return out


## 自己重放：返回最终类型、每次改动、轮数
static func replay(types0: Dictionary, edges: Array, pairs: Dictionary, free: Array, fixed: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var types := types0.duplicate()
	var steps: Array = []
	var rounds := 0
	for _r in 3:
		rounds += 1
		var changed := false
		for e: Array in edges:
			var a := int(e[0])
			var b := int(e[1])
			if not pairs.has(_key(String(types[a]), String(types[b]))):
				continue
			var pick := b if not fixed.has(b) else a
			if fixed.has(pick):
				steps.append({"round": rounds, "edge": [a, b], "pick": -1, "why": "两端固定"})
				continue
			var tried: Array = []
			var hit := ""
			for t in _shuffle(free, rng):
				types[pick] = t
				tried.append(t)
				var ok := true
				for n in _out(edges, pick):
					if pairs.has(_key(String(t), String(types[n]))):
						ok = false
				if ok:
					hit = t
					changed = true
					break
			steps.append({"round": rounds, "edge": [a, b], "pick": pick, "tried": tried, "to": types[pick], "ok": hit != ""})
		if not changed:
			break
	return {"types": types, "steps": steps, "rounds": rounds}


## 每层配额类型的个数
static func quota_rows(types: Dictionary, g: MapGraph, quota: Dictionary) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		var t := String(types[int(id)])
		if quota.has(t):
			var k := "%d:%s" % [int(g.get_node(id).layout.get("row", -1)), t]
			out[k] = int(out.get(k, 0)) + 1
	return out
#endregion


static func _fails(g: MapGraph) -> Array:
	var v := MapValidation.new()
	LatticeTypeRules.validate(g, v)
	return v.failures.map(func(f: Dictionary) -> String: return "%s：%s" % [f["rule"], f["message"]])


## 一张图跑一次：原入口 _enforce_adjacency 与独立重放
static func run_graph(g: MapGraph, rules: LatticeTypeRules, sd: int) -> Dictionary:
	var edges := _edges(g)
	var pairs := my_pairs(rules.no_adjacent)
	var fixed := my_fixed(g)
	var before := _types(g)
	var free := my_free(rules)
	var bad: Array = []
	if str(free) != str(Array(rules.free_types())):
		bad.append("自由类型：原 %s，独立 %s" % [rules.free_types(), free])
	var mr := RandomNumberGenerator.new()
	mr.seed = sd
	var mine := replay(before, edges, pairs, free, fixed, mr)
	var la := LatticeTypeAssigner.new()
	la._g = g
	la._rules = rules
	var hr := RandomNumberGenerator.new()
	hr.seed = sd
	la._rng = hr
	la._fixed = fixed.duplicate()
	la._enforce_adjacency()
	g.layout_meta["type_rules"] = rules.to_meta()
	var after := _types(g)
	if str(after) != str(mine["types"]):
		bad.append("改型：原 %s，独立 %s" % [after, mine["types"]])
	if hr.state != mr.state:
		bad.append("随机消耗不同")
	var c0 := conflicts(before, edges, pairs)
	var c1 := conflicts(after, edges, pairs)
	var resolved: Array = c0.filter(func(e: Array) -> bool: return not c1.has(e))
	var changed: Array = []
	for id in before:
		if before[id] != after[id]:
			changed.append("%d：%s → %s" % [id, before[id], after[id]])
	var fails := _fails(g)
	var adj_fails: Array = fails.filter(func(s: String) -> bool: return s.begins_with("adjacent"))
	if adj_fails.size() != c1.size():
		bad.append("校验报禁邻 %d 条，独立残留 %d 条" % [adj_fails.size(), c1.size()])
	return {"before": before, "after": after, "conflicts": c0, "resolved": resolved, "residual": c1, "changed": changed, "steps": mine["steps"],
		"rounds": mine["rounds"], "quota_before": quota_rows(before, g, rules.quota), "quota_after": quota_rows(after, g, rules.quota),
		"fails": fails, "valid": fails.is_empty(), "fixed": fixed.keys(), "bad": bad}


static func run_scene(s: Dictionary) -> Dictionary:
	var g := build(s)
	var r := run_graph(g, rules_with(s["pairs"], s.get("weights", {}), s.get("quota", {})), int(s["seed"]))
	r["name"] = s["name"]
	# 存读：写成字典再读回，类型与校验不变
	var back := MapGraph.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	r["reload_same"] = str(_types(back)) == str(r["after"]) and str(_fails(back)) == str(r["fails"])
	if not bool(r["reload_same"]):
		(r["bad"] as Array).append("存读后类型或校验不同")
	return r


## 正式格阵：沙漏章节生成一张图，核固定点与禁邻；再把两对相邻的自由点改成同型精英，重放禁邻改型
static func real(sd: int) -> Dictionary:
	var src: Resource = load(HOURGLASS).map_source
	var gen := MapGeneratorRegistry.create(src.generator_id)
	var g := gen.generate(src.generator_config, sd)
	var bad: Array = []
	if g == null:
		return {"seed": sd, "bad": ["没有生成出图"]}
	var rules := LatticeTypeRules.new()
	var meta: Dictionary = g.layout_meta.get("type_rules", {})
	rules.no_adjacent = meta.get("no_adjacent", [])
	var shape_rules: LatticeTypeRules = _shape_rules(src.generator_config)
	if shape_rules != null:
		rules = shape_rules
	var fixed := my_fixed(g)
	var goal_types := {}
	for pair in g.layout_meta.get("goals", []):
		goal_types[int(pair[0])] = String(pair[1])
	for id in fixed:
		var n := g.get_node(id)
		var want: String = "spawn" if g.entry_ids.has(id) else (String(goal_types.get(int(n.layout.get("col", -1)), "core")) if g.goal_ids.has(id) else String(n.layout.get("fixed", "")))
		if String(n.type) != want:
			bad.append("固定点 %d：%s，应为 %s" % [id, n.type, want])
	var gen_residual := conflicts(_types(g), _edges(g), my_pairs(rules.no_adjacent))
	var gen_fails := _fails(g)
	# 注入：挑两条两端都是自由类型的边，两端改成精英
	var free := my_free(rules)
	var hit := 0
	var injected: Array = []
	for e: MapEdge in g.edges:
		if hit >= 2:
			break
		var a := g.get_node(e.from_id)
		var b := g.get_node(e.to_id)
		if fixed.has(e.from_id) or fixed.has(e.to_id) or not free.has(String(a.type)) or not free.has(String(b.type)):
			continue
		if injected.has(e.from_id) or injected.has(e.to_id):
			continue
		a.type = &"elite"
		b.type = &"elite"
		injected.append_array([e.from_id, e.to_id])
		hit += 1
	var r := run_graph(g, rules, sd)
	r["seed"] = sd
	r["injected"] = injected
	r["gen_residual"] = gen_residual
	r["gen_valid"] = gen_fails.is_empty()
	r["fixed_count"] = fixed.size()
	(r["bad"] as Array).append_array(bad)
	return r


static func _shape_rules(cfg: Resource) -> LatticeTypeRules:
	if cfg == null:
		return null
	for k in ["rules", "type_rules"]:
		if k in cfg and cfg.get(k) is LatticeTypeRules:
			return cfg.get(k)
	return null


static func look(cfg: Mod503Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod503Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	return {"rows": rows, "real": [real(5039), real(5040)]}
