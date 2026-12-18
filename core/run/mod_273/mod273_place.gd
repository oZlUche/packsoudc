## MOD-273 布箱服务：开局批量布箱与随机点首次揭成宝箱走同一步（原 [method ChestPlacer.roll_one]：节点 content_seed、档位、危险度、章节皮肤）。
##
## [method look] 只读：每个点现在是什么状态、要布的话会布成什么（在节点副本上跑原 roll_one 得出）。
## [method place_all] 开局批量：只碰类型就是宝箱、还没定的点，一点调一次原 roll_one；布完逐点核对与副本一致、别的点内容一字不动。
## [method reveal] 随机点揭成宝箱（或预设图里没定的宝箱点踩上去）：同一步，核对同上。
## 已经定了的（预设、已开、精英留箱）原样读回，不重抽；内容键写坏了（不是字典）的不布、报 bad_preset。
## 不碰开锁、出奖、精英战后留箱，不改揭晓概率；不用任何全局随机数。
class_name Mod273Place
extends RefCounted

const KEY := ChestPlacer.KEY

var cfg: Mod273Config
## 本服务布过的点："id@content_seed" → {id, seed, rarity, skin, via}
var book: Dictionary = {}


func _init(p_cfg: Mod273Config = null) -> void:
	cfg = p_cfg if p_cfg != null else Mod273Config.from({})


## 这个点现在的状态：no_node / kept / opened / elite / bad_preset / hidden（随机点还没揭）/ not_chest / new（宝箱点还没定）
static func state_of(node: MapNode) -> String:
	if node == null:
		return "no_node"
	var c: Variant = node.content.get(KEY, null)
	if c is Dictionary:
		if bool((c as Dictionary).get("elite", false)):
			return "elite"
		if bool((c as Dictionary).get("opened", false)):
			return "opened"
		return "kept"
	if c != null:
		return "bad_preset"
	if NodeEvents.effective_type(node) == &"chest":
		return "new"
	if node.type == &"random" and String(node.content.get("resolved_type", "")) == "":
		return "hidden"
	return "not_chest"


## 在节点副本上跑一次原 roll_one，得出这个点会布成什么（不碰原节点）
static func plan_one(node: MapNode, rules: ChestRules, skin: StringName) -> Dictionary:
	if node == null:
		return {}
	var copy := MapNode.from_dict(node.to_dict())
	copy.content.erase(KEY)
	ChestPlacer.roll_one(copy, rules, skin)
	return (copy.content.get(KEY, {}) as Dictionary).duplicate(true)


static func _key(node: MapNode) -> String:
	return "%d@%d" % [node.id, node.content_seed]


## 只读：每个点 {id, type, state, now（现有的宝箱）, would（new 时会布成什么）}，按 id 排
func look(graph: MapGraph, rules: ChestRules, skin: StringName) -> Array:
	var rows: Array = []
	if graph == null:
		return rows
	var ids := graph.node_ids()
	ids.sort()
	for id in ids:
		var node := graph.get_node(id)
		var st := state_of(node)
		rows.append({"id": id, "type": String(node.type), "state": st, "now": ChestPlacer.chest_of(node).duplicate(true),
			"would": plan_one(node, rules, skin) if st == "new" else {}})
	return rows


## 开局批量。只布类型就是宝箱、状态 new 的点（原 roll 的范围）。{ok, why, placed, skipped（id → 状态）, diff}
func place_all(graph: MapGraph, rules: ChestRules, skin: StringName) -> Dictionary:
	if graph == null:
		return {"ok": false, "why": "no_graph", "placed": [], "skipped": {}, "diff": []}
	if cfg.why() != "":
		var rolled := ChestPlacer.roll(graph, rules, skin)
		return {"ok": true, "why": "plain:" + cfg.why(), "placed": Array(rolled), "skipped": {}, "diff": []}
	var before := {}
	for id in graph.node_ids():
		before[id] = JSON.stringify(graph.get_node(id).content, "", true)
	var plans := {}
	var skipped := {}
	var placed: Array = []
	var ids := graph.node_ids()
	for id in ids:
		var node := graph.get_node(id)
		if node.type != &"chest":
			continue
		var st := state_of(node)
		if st != "new":
			skipped[id] = st
			continue
		plans[id] = plan_one(node, rules, skin)
		if ChestPlacer.roll_one(node, rules, skin):
			placed.append(id)
	var diff: Array = []
	for id in graph.node_ids():
		var node := graph.get_node(id)
		if plans.has(id):
			if ChestPlacer.chest_of(node) != plans[id]:
				diff.append("%d:not_plan" % id)
			var rest := node.content.duplicate(true)
			rest.erase(KEY)
			if JSON.stringify(rest, "", true) != _without_key(String(before.get(id, ""))):
				diff.append("%d:other_keys" % id)
		elif JSON.stringify(node.content, "", true) != String(before.get(id, "")):
			diff.append("%d:touched" % id)
	for id in placed:
		_note(graph.get_node(id), "batch")
	return {"ok": diff.is_empty(), "why": "" if diff.is_empty() else "verify_failed", "placed": placed, "skipped": skipped, "diff": diff}


static func _without_key(text: String) -> String:
	var d: Variant = JSON.parse_string(text)
	if not (d is Dictionary):
		return text
	(d as Dictionary).erase(KEY)
	return JSON.stringify(d, "", true)


## 随机点揭成宝箱 / 踩上没定的宝箱点：{ok, why, state, chest}。已定的读回不重抽（why = state）
func reveal(node: MapNode, rules: ChestRules, skin: StringName) -> Dictionary:
	var st := state_of(node)
	if cfg.why() != "":
		if node != null:
			ChestPlacer.roll_one(node, rules, skin)
		return {"ok": node != null, "why": "plain:" + cfg.why(), "state": st, "chest": ChestPlacer.chest_of(node).duplicate(true)}
	if st in ["kept", "opened", "elite"]:
		return {"ok": true, "why": st, "state": st, "chest": ChestPlacer.chest_of(node).duplicate(true)}
	if st != "new":
		return {"ok": false, "why": st, "state": st, "chest": {}}
	var plan := plan_one(node, rules, skin)
	var rest := node.content.duplicate(true)
	ChestPlacer.roll_one(node, rules, skin)
	var now := ChestPlacer.chest_of(node)
	var after := node.content.duplicate(true)
	after.erase(KEY)
	if now != plan or after != rest:
		return {"ok": false, "why": "verify_failed", "state": st, "chest": now.duplicate(true)}
	_note(node, "reveal")
	return {"ok": true, "why": "", "state": st, "chest": now.duplicate(true)}


## 读回：现有的宝箱（不是宝箱 / 没定 = 空）
static func read(node: MapNode) -> Dictionary:
	return ChestPlacer.chest_of(node).duplicate(true)


func _note(node: MapNode, via: String) -> void:
	var c := ChestPlacer.chest_of(node)
	book[_key(node)] = {"id": node.id, "seed": node.content_seed, "rarity": int(c.get("rarity", 0)), "skin": String(c.get("skin", "")), "via": via}


## 对账：本服务布过的点仍在、档与皮肤没变、副本重算一致；类型宝箱的点不能空着
func check(graph: MapGraph, rules: ChestRules, skin: StringName) -> Array[String]:
	var out: Array[String] = []
	if graph == null:
		return out
	for k in book:
		var row: Dictionary = book[k]
		var id := int(row["id"])
		if not graph.has_node(id) or graph.get_node(id).content_seed != int(row["seed"]):
			out.append("%s:gone" % k)
			continue
		var node := graph.get_node(id)
		var c := ChestPlacer.chest_of(node)
		if int(c.get("rarity", -1)) != int(row["rarity"]) or String(c.get("skin", "")) != String(row["skin"]):
			out.append("%s:changed" % k)
		var again := plan_one(node, rules, skin)
		if int(again.get("rarity", -1)) != int(row["rarity"]) or String(again.get("skin", "")) != String(row["skin"]):
			out.append("%s:not_same_roll" % k)
	for id in graph.node_ids():
		var node := graph.get_node(id)
		if node.type == &"chest" and state_of(node) == "new":
			out.append("%d:empty_chest" % id)
	return out
