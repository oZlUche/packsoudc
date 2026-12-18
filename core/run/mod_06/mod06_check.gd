## MOD-06：开局前拒绝与开局后去死按钮。
##
## 拒绝：预设图上，关掉的类型若有点是必经点（拿掉它，所有出生点都到不了任何撤离点 / 核心），
## 这张图的设计依赖它，过路点不是合法替代，开局前拒绝这个组合并说出点号与键。生成图的过路点是合法替代，不拒绝。
## 去死按钮：开着的玩法缺内容（宝箱点没写宝箱、商店没有经济规则、搜索没有搜索规则）时改成过路点，原因 no_content。
class_name Mod06Check
extends RefCounted


## 返回拒绝原因列表 [{id, type, key, reason}]；空 = 可以开
static func refuse(chapter: ChapterDef, cfg: Mod06Config, p_seed: int, scale: StringName = &"") -> Array:
	var out: Array = []
	if chapter == null or cfg == null or chapter.map_source == null:
		return out
	var src: MapSource = chapter.map_source
	if src is Mod06MapSource:
		src = (src as Mod06MapSource).inner
	if src == null or src.mode != MapSource.Mode.PRESET:
		return out
	var g := src.resolve(p_seed, scale)
	if g == null:
		return out
	for id in g.node_ids():
		var node := g.get_node(id)
		var key := Mod06Keys.key_of_type(node.type)
		if key != &"" and not cfg.on(key) and must_pass(g, id):
			out.append({"id": id, "type": String(node.type), "key": String(key), "reason": "must_pass"})
	return out


## 拿掉 [param id] 后，所有出生点都到不了任何终点（撤离 / 核心 / goal_ids）
static func must_pass(g: MapGraph, id: int) -> bool:
	if g.entry_ids.has(id):
		return false
	var goals := goals_of(g)
	goals.erase(id)
	if goals.is_empty():
		return false
	var seen := {id: true}
	var queue: Array[int] = []
	for e in g.entry_ids:
		if not seen.has(e):
			seen[e] = true
			queue.append(e)
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		if goals.has(cur):
			return false
		for nb in g.neighbors(cur):
			if not seen.has(nb):
				seen[nb] = true
				queue.append(nb)
	return true


static func goals_of(g: MapGraph) -> Array[int]:
	var out: Array[int] = []
	for id in g.node_ids():
		var t := g.get_node(id).type
		if (t == &"extract" or t == &"core" or g.goal_ids.has(id)) and not out.has(id):
			out.append(id)
	return out


## 开着的玩法缺内容的点改成过路点。返回改掉的点号
static func sweep_dead(run: RunState) -> Array[int]:
	var out: Array[int] = []
	if run == null or run.map == null:
		return out
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if node.content.has("resolved_type") or Mod06MapSource.is_pass_through(node):
			continue
		var dead := false
		match node.type:
			&"chest":
				dead = ChestPlacer.chest_of(node).is_empty()
			&"shop":
				dead = run.economy == null
			&"search":
				dead = run.node_rules == null or run.node_rules.search == null
		if dead:
			Mod06MapSource.pass_through(node, Mod06Keys.key_of_type(node.type), "no_content")
			out.append(id)
	return out
