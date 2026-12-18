## MOD-93：出发前逐入口核验可达路线。用同一张实际地图（章节原图源、同种子解出）的副本，按 [Mod06Config] 启用项与内容缺失
## 处理节点：预设图里关掉的类型 = 堵（设计依赖它，过路点不算合法替代）；生成图里关掉的类型、开着却缺内容的点 = 合法过路点。
## 再对每个出生点各自搜：撤离（extract）、核心（core）与章节 goal_ids 各给一条可复查的路线（点号序列，逐边可核），
## 都到不了就给受阻入口、挡在可达区边上的点号与原因，并分清「原图就断」（existing）与「关项引起」（off）。
## 不另设通关条件：到达任何一种原章终点即合法。只读：不改原图、不掷随机数、不碰行进状态与日志。
class_name Mod93Routes
extends RefCounted

const R_OFF := "off"                  # 关掉的类型（预设图：堵）
const R_PASS := "pass"                # 关掉的类型（生成图：合法过路）
const R_DEAD := "no_content"          # 开着但缺内容：合法过路
const C_EXISTING := "existing"
const C_OFF := "off"

const K_EXTRACT := "extract"
const K_CORE := "core"
const K_GOAL := "goal"


## 章节原图源（拆掉 MOD-06 外壳）同种子解出的图：{graph, preset}
static func graph_of(chapter: ChapterDef, p_seed: int, scale: StringName = &"") -> Dictionary:
	if chapter == null or chapter.map_source == null:
		return {"graph": null, "preset": false}
	var src: MapSource = chapter.map_source
	if src is Mod06MapSource:
		src = (src as Mod06MapSource).inner
	if src == null:
		return {"graph": null, "preset": false}
	return {"graph": src.resolve(p_seed, scale), "preset": src.mode == MapSource.Mode.PRESET}


## 章节在当下会缺内容的点类型（商店没有经济规则、搜索没有搜索规则）；宝箱要开局落箱后才知道，由宿主另传
static func missing_of(chapter: ChapterDef) -> Array:
	var out: Array = []
	if chapter == null:
		return out
	if chapter.economy_rules == &"" or ContentPaths.load_asset("economy_rules", String(chapter.economy_rules)) == null:
		out.append("shop")
	var nr := Mod06Run.load_node_rules(chapter)
	if nr == null or nr.search == null:
		out.append("search")
	return out


## 一个点在本次预检里怎么处理：{} = 原样；否则 {id, type, key, reason, blocks}
static func mark_of(node: MapNode, preset: bool, cfg: Mod06Config, missing: Array) -> Dictionary:
	var type := node.type
	var was := Mod06MapSource.original_type(node)
	if was != &"":
		type = was
		var off: Dictionary = node.content[Mod06MapSource.OFF_KEY]
		var why := String(off.get("reason", "disabled"))
		if why == R_DEAD:
			return {"id": node.id, "type": String(type), "key": String(off.get("key", "")), "reason": R_DEAD, "blocks": false}
		return {"id": node.id, "type": String(type), "key": String(off.get("key", "")), "reason": R_OFF if preset else R_PASS, "why": why, "blocks": preset}
	var key := Mod06Keys.key_of_type(type)
	if key != &"" and cfg != null and not cfg.on(key):
		return {"id": node.id, "type": String(type), "key": String(key), "reason": R_OFF if preset else R_PASS,
			"why": String(cfg.reasons.get(key, "disabled")), "blocks": preset}
	if missing.has(String(type)):
		return {"id": node.id, "type": String(type), "key": String(key), "reason": R_DEAD, "blocks": false}
	return {}


static func kind_of(g: MapGraph, id: int) -> String:
	var n := g.get_node(id)
	var t := Mod06MapSource.original_type(n)
	if t == &"":
		t = n.type
	if t == &"extract":
		return K_EXTRACT
	if t == &"core":
		return K_CORE
	if g.goal_ids.has(id):
		return K_GOAL
	return ""


## 从 [param start] 出发、不进 [param blocked] 的广度搜：{parent, seen}
static func _bfs(g: MapGraph, start: int, blocked: Dictionary) -> Dictionary:
	var parent := {start: -1}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		var nbs := g.neighbors(cur)
		nbs.sort()
		for nb in nbs:
			if parent.has(nb) or blocked.has(nb):
				continue
			parent[nb] = cur
			queue.append(nb)
	return parent


static func _path(parent: Dictionary, end: int) -> Array:
	var out: Array = []
	var cur := end
	while cur != -1:
		out.push_front(cur)
		cur = int(parent[cur])
	return out


## 每种终点最近的一条（点号最小者优先，结果稳定）
static func _routes(g: MapGraph, parent: Dictionary) -> Dictionary:
	var best := {}
	var ids := parent.keys()
	ids.sort()
	for id in ids:
		var k := kind_of(g, int(id))
		if k == "":
			continue
		var p := _path(parent, int(id))
		if not best.has(k) or p.size() < (best[k] as Array).size():
			best[k] = p
	return best


## 预检：{preset, entries: [{entry, ok, routes {extract|core|goal: [点号]}, end, kind, cause, blocked [mark…]}], marks, ok}
static func check(g0: MapGraph, preset: bool, cfg: Mod06Config, missing: Array = []) -> Dictionary:
	var out := {"preset": preset, "entries": [], "marks": [], "ok": false}
	if g0 == null:
		return out
	var g := MapGraph.from_dict(g0.to_dict())
	var blocked := {}
	var ids := g.node_ids()
	ids.sort()
	for id in ids:
		var m := mark_of(g.get_node(id), preset, cfg, missing)
		if m.is_empty():
			continue
		(out["marks"] as Array).append(m)
		if bool(m["blocks"]):
			blocked[id] = m
	var all_ok := not g.entry_ids.is_empty()
	var entries := Array(g.entry_ids)
	entries.sort()
	for e in entries:
		var row := {"entry": e, "ok": false, "routes": {}, "end": -1, "kind": "", "cause": "", "blocked": []}
		var parent := _bfs(g, e, blocked)
		var routes := _routes(g, parent)
		row["routes"] = routes
		if not routes.is_empty():
			row["ok"] = true
			for k in [K_EXTRACT, K_CORE, K_GOAL]:
				if routes.has(k):
					var p: Array = routes[k]
					if row["kind"] == "" or p.size() < (routes[row["kind"]] as Array).size():
						row["kind"] = k
						row["end"] = int(p[p.size() - 1])
		else:
			all_ok = false
			row["cause"] = C_OFF if not _routes(g, _bfs(g, e, {})).is_empty() else C_EXISTING
			var edge := {}
			for id in parent:
				for nb in g.neighbors(int(id)):
					if blocked.has(nb):
						edge[nb] = blocked[nb]
			var keys := edge.keys()
			keys.sort()
			for k in keys:
				(row["blocked"] as Array).append(edge[k])
		(out["entries"] as Array).append(row)
	out["ok"] = all_ok
	return out


## 章节 + 种子一次预检（同一张原图）
static func check_chapter(chapter: ChapterDef, cfg: Mod06Config, p_seed: int, scale: StringName = &"", extra_missing: Array = []) -> Dictionary:
	var got := graph_of(chapter, p_seed, scale)
	var missing := missing_of(chapter)
	for t in extra_missing:
		if not missing.has(String(t)):
			missing.append(String(t))
	var out := check(got["graph"], bool(got["preset"]), cfg, missing)
	out["seed"] = p_seed
	return out


## 开局后的实图（已有 MOD-06 过路点）复查：照它记的原类型与原因
static func check_run(run: RunState, preset: bool, cfg: Mod06Config) -> Dictionary:
	return check(run.map if run != null else null, preset, cfg, [])


## 逐边核一条路线：每对相邻点在原图上有边、路上没有被堵的点。"" = 合法
static func verify(g: MapGraph, report: Dictionary, path: Array) -> String:
	if path.is_empty():
		return "empty"
	var blocked := {}
	for m in report.get("marks", []):
		if bool(m["blocks"]):
			blocked[int(m["id"])] = true
	for i in path.size():
		if not g.has_node(int(path[i])):
			return "node:%d" % int(path[i])
		if blocked.has(int(path[i])):
			return "blocked:%d" % int(path[i])
		if i > 0 and g.edge_between(int(path[i - 1]), int(path[i])) == null:
			return "edge:%d-%d" % [int(path[i - 1]), int(path[i])]
	if not g.entry_ids.has(int(path[0])):
		return "not_entry"
	if kind_of(g, int(path[path.size() - 1])) == "":
		return "not_goal"
	return ""
