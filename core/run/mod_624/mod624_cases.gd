## MOD-624：手摆的小图（都在第 1 环；配置取 RingMapConfig.sample(1)，只改这一环的配额）。
## 每例给出：图、配额、补缺前的类型；外加暴力全列举（不剪枝的逐步序列、所有终态组合）做交叉验证。
class_name Mod624Cases
extends RefCounted


## [名字, 说明, 节点 [[id, 类型]...], 边 [[a, b]...], 路线 [[风格, [ids]]...], 配额 {类型: [下, 上]}]
const SPECS := [
	["只换顺序", "三点一条线，要两个精英、精英不许相邻：先挑中间就补不齐，先挑一头就行",
		[[1, "battle"], [2, "battle"], [3, "battle"]], [[1, 2], [2, 3]], [], {"elite": [2, 2]}],
	["占比单独受限", "四个点都在偏搜索路线上，搜索点要占八成：换走任何一个都掉到八成以下",
		[[1, "search"], [2, "search"], [3, "search"], [4, "search"]], [[1, 2], [2, 3], [3, 4]], [["search", [1, 2, 3, 4]]], {"elite": [1, 1]}],
	["必须型单独受限", "环上只剩休息区与商店（必须型），要一个精英",
		[[1, "rest"], [2, "shop"], [3, "rest"]], [[1, 2], [2, 3]], [], {"elite": [1, 1]}],
	["叠加受限", "两个搜索路线点挨着（放宽占比也只能换一个，另一个撞精英相邻），加一个休息区；要两个精英",
		[[1, "search"], [2, "search"], [3, "rest"]], [[1, 2]], [["search", [1, 2]]], {"elite": [2, 2]}],
	["放宽也无解", "只有一个点，却要两个精英",
		[[1, "battle"]], [], [], {"elite": [2, 2]}],
	["原补缺会卡住", "已有一个精英，另一个点是商店；要两个：候选只剩那个精英自己",
		[[1, "elite"], [2, "shop"]], [], [], {"elite": [2, 2]}],
]


static func names() -> Array:
	return SPECS.map(func(s): return String(s[0]))


static func spec(name_: String) -> Array:
	for s in SPECS:
		if String(s[0]) == name_:
			return s
	return []


## 造一例：{typer, ring, types（补缺前）, note}
static func build(name_: String, seed_v: int = 1) -> Dictionary:
	var s := spec(name_)
	var g := MapGraph.new()
	g.layout_kind = &"ring"
	for row in s[2]:
		var n := MapNode.new()
		n.id = int(row[0])
		n.type = StringName(row[1])
		n.layout = {"ring": 1}
		g.add_node(n)
	for e in s[3]:
		g.connect_nodes(int(e[0]), int(e[1]))
	var routes: Array[Dictionary] = []
	for rt in s[4]:
		routes.append({"style": String(rt[0]), "node_ids": (rt[1] as Array).duplicate()})
	g.routes = routes
	var cfg := RingMapConfig.sample(1)
	var spec_r := cfg.spec_for_ring(1)
	spec_r.quota = (s[5] as Dictionary).duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var typ := Mod624Typer.new()
	typ.prime(g, cfg, rng)
	var types := {}
	for id in typ.ring_ids(1):
		types[id] = g.get_node(id).type
	return {"typer": typ, "ring": 1, "types": types, "note": String(s[1])}


## 原补缺在这一例上跑 seeds 个种子：{ok, short, stall}
static func fill_rate(name_: String, seeds: int) -> Dictionary:
	var out := {"ok": 0, "short": 0, "stall": 0}
	for sd in range(1, seeds + 1):
		var c := build(name_, sd)
		var typ: Mod624Typer = c["typer"]
		typ.quota_steps()
		if typ.stalled:
			out["stall"] = int(out["stall"]) + 1
		elif typ.short.is_empty():
			out["ok"] = int(out["ok"]) + 1
		else:
			out["short"] = int(out["short"]) + 1
	return out


## 暴力：不剪枝、不记已见，逐步枚举所有改法（每步都问 _can_become），任一条走到配额满足就算有
static func brute_sequence(typ: Mod624Typer, r: int, depth: int) -> bool:
	if Mod624Witness.quota_met(typ, r):
		return true
	if depth <= 0:
		return false
	for t in Mod624Witness.deficits(typ, r):
		for id in typ.ring_ids(r):
			if typ.graph().get_node(id).type == StringName(t) or not typ.can(id, StringName(t)):
				continue
			var old: StringName = typ.graph().get_node(id).type
			typ.put(id, StringName(t))
			var ok := brute_sequence(typ, r, depth - 1)
			typ.put(id, old)
			if ok:
				return true
	return false


## 暴力：每个可改点要么不动、要么改成任一缺的类型，枚举全部组合，逐个查终态
static func brute_terminal(typ: Mod624Typer, r: int) -> bool:
	var ids: Array = Array(typ.ring_ids(r))
	var targets: Array = Mod624Witness.deficits(typ, r)
	var orig := {}
	for id in ids:
		orig[id] = String(typ.graph().get_node(id).type)
	return _all(typ, r, ids, 0, targets, orig, {})


static func _all(typ: Mod624Typer, r: int, ids: Array, i: int, targets: Array, orig: Dictionary, pick: Dictionary) -> bool:
	if i >= ids.size():
		for id in pick:
			typ.put(int(id), StringName(pick[id]))
		var ok := Mod624Witness.quota_met(typ, r) and typ.adjacency_ok(pick.keys()) and typ.shares_ok(pick.keys())
		for id in pick:
			if not typ.static_ok(int(id), orig[id], StringName(pick[id])):
				ok = false
		for id in pick:
			typ.put(int(id), StringName(orig[id]))
		return ok
	if _all(typ, r, ids, i + 1, targets, orig, pick):
		return true
	for t in targets:
		if orig[ids[i]] == t:
			continue
		pick[ids[i]] = t
		var ok := _all(typ, r, ids, i + 1, targets, orig, pick)
		pick.erase(ids[i])
		if ok:
			return true
	return false
