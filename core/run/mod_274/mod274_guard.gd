## MOD-274 守卫布点服务：沿原 [method DifficultyMap.place_guard] 的候选核查与布点结果。
##
## [method look] 只读：逐个点说能不能当守卫、为什么（沿原条件：精英、带敌人、绕得开、联动道具、增援、道具定义），
## 每个候选去掉后每个出生点到每个首领点的可达表；整张图不设守卫的原因（no_def / no_cores / no_entries / no_picks）；
## 在图副本上跑一次原 place_guard 得出会挑谁。
## [method place] 已定的图（有守卫标记或首领带增援）读回不再选人；否则调原 place_guard 一次，核对：选中 = 副本算的、在候选里、
## 唯一守卫、每个首领的增援都指向它且联动 / 增援与表一致、边一条不动、别的点内容不动；不对就把这一组标记整组撤回（不留半组）。
## [method strip] 撤掉整组守卫标记（守卫键、联动键、首领增援），用于关掉后清图。
## 不碰战斗、战利品、休息点与出口留取。
class_name Mod274Guard
extends RefCounted

const GUARD_KEY := DifficultyMap.GUARD_KEY
const LINK_KEY := DifficultyMap.LINK_KEY
const REINFORCE_KEY := DifficultyMap.REINFORCE_KEY

var cfg: Mod274Config
## 本服务定下的图："seed@guard" → {seed, guard, link, buff, cores}
var book: Dictionary = {}


func _init(p_cfg: Mod274Config = null) -> void:
	cfg = p_cfg if p_cfg != null else Mod274Config.from({})


static func _cores(graph: MapGraph) -> Array[int]:
	var out: Array[int] = []
	for id in graph.node_ids():
		var n := graph.get_node(id)
		if n.type == &"core" and EnemyKit.has_enemy(n.content):
			out.append(id)
	return out


## 去掉 [param id] 后每个出生点能到的首领点：{entry: [core...]}（原 bypassable 只答是否，这里给明细）
static func reach_without(graph: MapGraph, id: int, cores: Array[int]) -> Dictionary:
	var out := {}
	for entry in graph.entry_ids:
		var seen := {entry: true, id: true}
		var queue: Array[int] = [entry]
		while not queue.is_empty():
			var cur: int = queue.pop_front()
			for nb in graph.neighbors(cur):
				if not seen.has(nb):
					seen[nb] = true
					queue.append(nb)
		var got: Array = []
		for c in cores:
			if seen.has(c) and c != id:
				got.append(c)
		out[entry] = got
	return out


## 只读：{why（整张图不设的原因，空 = 会设）, cores, entries, rows（逐个精英）, pick（副本上原 place_guard 挑的，-1 = 不设）, picks（候选 id）}
func look(graph: MapGraph, def: DifficultyDef, pool: EnemyPool, enemies: EnemyDatabase, items: ItemDatabase, p_seed: int) -> Dictionary:
	var out := {"why": "", "cores": [], "entries": [], "rows": [], "pick": -1, "picks": []}
	if graph == null:
		out["why"] = "no_graph"
		return out
	out["entries"] = Array(graph.entry_ids)
	if def == null or def.guard_core.is_empty():
		out["why"] = "no_def"
		return out
	var cores := _cores(graph)
	out["cores"] = Array(cores)
	for id in graph.node_ids():
		var n := graph.get_node(id)
		if n.type != &"elite":
			continue
		var row := {"id": id, "why": "", "enemy": String(n.content.get("enemy", "")), "link": "", "buff": "", "element": "", "reach": {}}
		var enemy := enemies.enemy(StringName(row["enemy"])) if enemies != null and row["enemy"] != "" else null
		row["element"] = String(DifficultyMap.element_of(enemy))
		row["link"] = String(DifficultyMap.link_of(def, pool, enemy))
		row["buff"] = String(DifficultyMap.reinforce_of(def, StringName(row["link"]), enemy))
		if not cores.is_empty():
			row["reach"] = reach_without(graph, id, cores)
		if not EnemyKit.has_enemy(n.content):
			row["why"] = "no_enemy"
		elif graph.entry_ids.has(id):
			row["why"] = "entry"
		elif cores.is_empty():
			row["why"] = "no_cores"
		elif graph.entry_ids.is_empty():
			row["why"] = "no_entries"
		elif not DifficultyMap.bypassable(graph, id, cores):
			row["why"] = "not_bypassable"
		elif row["link"] == "":
			row["why"] = "no_link"
		elif row["buff"] == "":
			row["why"] = "no_reinforce"
		elif items == null or items.get_def(StringName(row["link"])) == null:
			row["why"] = "no_item_def"
		else:
			(out["picks"] as Array).append(id)
		(out["rows"] as Array).append(row)
	if cores.is_empty():
		out["why"] = "no_cores"
	elif (out["picks"] as Array).is_empty():
		out["why"] = "no_entries" if graph.entry_ids.is_empty() else "no_picks"
	var copy := MapGraph.from_dict(graph.to_dict())
	strip(copy)
	out["pick"] = DifficultyMap.place_guard(copy, def, pool, enemies, items, p_seed)
	return out


## 这张图已经定过守卫了吗：{placed, guard, link, cores: {id: 增援}}
static func read(graph: MapGraph) -> Dictionary:
	var out := {"placed": false, "guard": -1, "guards": [], "link": "", "cores": {}}
	if graph == null:
		return out
	for id in graph.node_ids():
		var c := graph.get_node(id).content
		if bool(c.get(GUARD_KEY, false)):
			(out["guards"] as Array).append(id)
			out["guard"] = id
			out["link"] = String(c.get(LINK_KEY, ""))
		if c.get(REINFORCE_KEY, null) is Dictionary:
			out["cores"][id] = (c[REINFORCE_KEY] as Dictionary).duplicate(true)
	out["placed"] = not (out["guards"] as Array).is_empty() or not (out["cores"] as Dictionary).is_empty()
	return out


## 布点：{ok, why, guard, kept, diff}
func place(graph: MapGraph, def: DifficultyDef, pool: EnemyPool, enemies: EnemyDatabase, items: ItemDatabase, p_seed: int) -> Dictionary:
	if graph == null:
		return {"ok": false, "why": "no_graph", "guard": -1, "kept": false, "diff": []}
	if cfg.why() != "":
		return {"ok": true, "why": "plain:" + cfg.why(), "guard": DifficultyMap.place_guard(graph, def, pool, enemies, items, p_seed), "kept": false, "diff": []}
	var have := read(graph)
	if bool(have["placed"]):
		return {"ok": true, "why": "kept", "guard": int(have["guard"]), "kept": true, "diff": []}
	var seen := look(graph, def, pool, enemies, items, p_seed)
	var edges_before := JSON.stringify(graph.to_dict().get("edges", []))
	var before := {}
	for id in graph.node_ids():
		before[id] = graph.get_node(id).content.duplicate(true)
	var got := DifficultyMap.place_guard(graph, def, pool, enemies, items, p_seed)
	var diff: Array = []
	if got != int(seen["pick"]):
		diff.append("pick:%d!=%d" % [got, int(seen["pick"])])
	if got >= 0 and not (seen["picks"] as Array).has(got):
		diff.append("not_candidate:%d" % got)
	if JSON.stringify(graph.to_dict().get("edges", [])) != edges_before:
		diff.append("edges")
	var touched := [got] + Array(seen["cores"]) if got >= 0 else []
	for id in graph.node_ids():
		var c := graph.get_node(id).content
		if not touched.has(id):
			if c != before[id]:
				diff.append("%d:touched" % id)
			continue
		var rest := c.duplicate(true)
		for k in [GUARD_KEY, LINK_KEY, REINFORCE_KEY]:
			rest.erase(k)
		var was: Dictionary = (before[id] as Dictionary).duplicate(true)
		for k in [GUARD_KEY, LINK_KEY, REINFORCE_KEY]:
			was.erase(k)
		if rest != was:
			diff.append("%d:other_keys" % id)
	if got >= 0:
		diff.append_array(check(graph, def, pool, enemies, items))
	if not diff.is_empty():
		for id in graph.node_ids():
			graph.get_node(id).content = (before[id] as Dictionary).duplicate(true)
		return {"ok": false, "why": "verify_failed", "guard": -1, "kept": false, "diff": diff}
	if got < 0:
		return {"ok": true, "why": String(seen["why"]) if String(seen["why"]) != "" else "none", "guard": -1, "kept": false, "diff": []}
	var g := graph.get_node(got)
	var buff := ""
	for cid in seen["cores"]:
		buff = String((graph.get_node(cid).content[REINFORCE_KEY] as Dictionary).get("buff", ""))
	book["%d@%d" % [p_seed, got]] = {"seed": p_seed, "guard": got, "link": String(g.content.get(LINK_KEY, "")), "buff": buff, "cores": Array(seen["cores"])}
	return {"ok": true, "why": "", "guard": got, "kept": false, "diff": []}


## 对账：唯一守卫；守卫是带敌人的精英、仍绕得开；每个带敌人的首领都有增援且指向它，联动 / 增援与表一致；守卫的联动道具有定义
func check(graph: MapGraph, def: DifficultyDef, pool: EnemyPool, enemies: EnemyDatabase, items: ItemDatabase) -> Array[String]:
	var out: Array[String] = []
	var have := read(graph)
	var guards: Array = have["guards"]
	if guards.is_empty():
		if not (have["cores"] as Dictionary).is_empty():
			out.append("half:reinforce_without_guard")
		return out
	if guards.size() > 1:
		out.append("guards:%d" % guards.size())
	var gid := int(guards[0])
	var g := graph.get_node(gid)
	var cores := _cores(graph)
	if g.type != &"elite" or not EnemyKit.has_enemy(g.content):
		out.append("guard_not_elite")
	if not DifficultyMap.bypassable(graph, gid, cores):
		out.append("guard_not_bypassable")
	var enemy := enemies.enemy(StringName(String(g.content.get("enemy", "")))) if enemies != null else null
	var link := String(DifficultyMap.link_of(def, pool, enemy)) if def != null else String(have["link"])
	var buff := String(DifficultyMap.reinforce_of(def, StringName(link), enemy)) if def != null else ""
	if String(have["link"]) != link:
		out.append("link:%s!=%s" % [String(have["link"]), link])
	if items != null and items.get_def(StringName(String(have["link"]))) == null:
		out.append("link_no_def")
	for cid in cores:
		var r: Variant = graph.get_node(cid).content.get(REINFORCE_KEY, null)
		if not (r is Dictionary):
			out.append("%d:core_no_reinforce" % cid)
			continue
		if int((r as Dictionary).get("guard", -1)) != gid:
			out.append("%d:core_points_elsewhere" % cid)
		if String((r as Dictionary).get("link", "")) != String(have["link"]):
			out.append("%d:core_link" % cid)
		if def != null and String((r as Dictionary).get("buff", "")) != buff:
			out.append("%d:core_buff" % cid)
	for cid in have["cores"]:
		if not cores.has(int(cid)):
			out.append("%d:reinforce_on_non_core" % int(cid))
	return out


## 撤掉整组守卫标记（守卫键、联动键、所有增援）。返回撤了几个点
static func strip(graph: MapGraph) -> int:
	var n := 0
	if graph == null:
		return n
	for id in graph.node_ids():
		var c := graph.get_node(id).content
		var hit := false
		for k in [GUARD_KEY, LINK_KEY, REINFORCE_KEY]:
			if c.has(k):
				c.erase(k)
				hit = true
		if hit:
			n += 1
	return n
