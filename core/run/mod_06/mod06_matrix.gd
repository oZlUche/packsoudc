## MOD-06 A2：同种子对照。原版（宿主 [method RunState.start]）与候选（[Mod06Run]）各开一局，逐点比图、比耗时、
## 比不相干的流（道具实例号、局内随机流、事件数、钱包）。测试与工具共用，不写任何文件。
class_name Mod06Matrix
extends RefCounted

## 场景：名字、开关、额外参数键（budget = 章节副本带预算并带超额；heavy = 角色副本负重上限 1，随身东西就超重；
## a0 = 不带难度，看付费撤离和精英箱本来的样子）
const SCENES := [
	{"name": "default", "raw": {}},
	{"name": "chest_off", "raw": {"map.chest": false}},
	{"name": "elite_chest_off", "raw": {"map.elite_chest": false}, "a0": true},
	{"name": "paid_extract_off", "raw": {"map.paid_extract": false}, "a0": true},
	{"name": "resource_merge_off", "raw": {"map.resource_merge": false}},
	{"name": "rare_off", "raw": {"map.rare": false}},
	{"name": "search_off", "raw": {"map.search": false}},
	{"name": "search_risk_off", "raw": {"map.search_risk": false}},
	{"name": "events_off", "raw": {"map.events": false}},
	{"name": "trials_off", "raw": {"map.trials": false}},
	{"name": "shop_off", "raw": {"map.shop": false}},
	{"name": "hunters_off", "raw": {"map.hunters": false}},
	{"name": "erosion_off", "raw": {"map.erosion": false}},
	{"name": "encumbrance_off", "raw": {"map.encumbrance": false}, "heavy": true},
	{"name": "budget_off", "raw": {"map.budget": false}, "budget": true},
	{"name": "countdown_off", "raw": {"map.countdown": false}, "budget": true},
	{"name": "all_off", "raw": {"map.rare": false, "map.resource_merge": false, "map.events": false, "map.trials": false,
		"map.chest": false, "map.elite_chest": false, "map.search": false, "map.search_risk": false, "map.shop": false,
		"map.paid_extract": false, "map.hunters": false, "map.erosion": false, "map.encumbrance": false, "map.countdown": false,
		"map.budget": false}, "heavy": true, "budget": true},
	{"name": "all_off_keep_search", "raw": {"map.rare": false, "map.resource_merge": false, "map.events": false, "map.trials": false,
		"map.chest": false, "map.elite_chest": false, "map.search_risk": false, "map.shop": false,
		"map.paid_extract": false, "map.hunters": false, "map.erosion": false, "map.encumbrance": false, "map.countdown": false,
		"map.budget": false}, "heavy": true, "budget": true},
]

const CARRY_VALUE := 300


## content = {items, enemies, sets}；返回 {base, cand, rejected, diff, clock_base, clock_cand, streams_base, streams_cand}
static func run_scene(content: Dictionary, chapter: ChapterDef, p_seed: int, scene: Dictionary, difficulty: DifficultyDef,
		character: CharacterDef) -> Dictionary:
	var ch := chapter
	var inputs := {}
	if bool(scene.get("budget", false)):
		ch = chapter.duplicate(false) as ChapterDef
		ch.carry_budget = 100
		ch.carry_over_cost = 50
		if ch.step_limit <= 0:
			ch.step_limit = 30
		inputs[CountdownModule.ID] = {"carry_value": CARRY_VALUE}
	if bool(scene.get("a0", false)):
		difficulty = null
	if bool(scene.get("heavy", false)) and character != null:
		character = character.duplicate(false) as CharacterDef
		character.weight_capacity = 1
	var args := {"difficulty": difficulty, "character": character, "module_inputs": inputs}
	ItemInstance.reset_uid_counter()
	var base := RunState.start(ch, p_seed, content.items, content.enemies, content.sets, [] as Array[StringName], {},
		[] as Array[StringName], character, [], difficulty, {}, &"", inputs)
	var base_uid := ItemInstance._next_uid
	var res := Mod06Run.start(ch, p_seed, content.items, content.enemies, content.sets, Mod06Config.from(scene.raw), args)
	var cand: RunState = res.run
	var cand_uid := ItemInstance._next_uid
	var out := {"base": base, "cand": cand, "rejected": res.rejected, "report": res.report}
	if base == null or cand == null:
		return out
	out["diff"] = diff(base.map, cand.map)
	out["clock_base"] = Mod06Actions.clock(base)
	out["clock_cand"] = Mod06Actions.clock(cand)
	out["streams_base"] = streams(base, base_uid)
	out["streams_cand"] = streams(cand, cand_uid)
	out["enc_base"] = base.encumbrance_level()
	out["enc_cand"] = cand.encumbrance_level()
	return out


## 逐点比：{same_ids, same_edges, changed: [点号], changed_types: {点号: [原类型, 候选类型]}}
static func diff(a: MapGraph, b: MapGraph) -> Dictionary:
	var ids_a := a.node_ids()
	var ids_b := b.node_ids()
	var changed: Array[int] = []
	var types := {}
	for id in ids_a:
		if not b.has_node(id):
			continue
		var na := a.get_node(id).to_dict()
		var nb := b.get_node(id).to_dict()
		if na != nb:
			changed.append(id)
			types[id] = [String(na.get("type", "")), String(nb.get("type", ""))]
	var ea: Array = a.to_dict().get("edges", [])
	var eb: Array = b.to_dict().get("edges", [])
	return {"same_ids": ids_a == ids_b, "same_edges": ea == eb, "changed": changed, "changed_types": types}


## 不相干的流：开局后道具实例号走到哪、局内随机流、带事件的点数、钱、棋盘道具号
static func streams(run: RunState, next_uid: int) -> Dictionary:
	var events := 0
	for id in run.map.node_ids():
		if String(run.map.get_node(id).content.get("event", "")) != "":
			events += 1
	var uids: Array = run.board.items().map(func(i: ItemInstance) -> int: return i.uid)
	uids.sort()
	return {"next_uid": next_uid, "rng": run.rng.to_dict(), "events": events, "coins": run.wallet.balance if run.wallet != null else 0,
		"board_uids": uids}


## 预期会变的点：这一组开关下候选应当改动的点（以原版的图判断）。
## 关倒计时时宿主不标「过半关闭」的撤离点，A5 起的「只留一个撤离点」（[method DifficultyMap.keep_one_extract]）
## 会留下另一个撤离点：给了 [param cand] 就把两边任一是撤离点的点算进预期（宿主既有的连带关系，旧键 countdown 同样如此）
static func expected_changes(base: RunState, cfg: Mod06Config, cand: RunState = null) -> Array[int]:
	var out: Array[int] = []
	var rare := RareNodes.rare_kinds(base.node_rules)
	for id in base.map.node_ids():
		var n := base.map.get_node(id)
		var key := Mod06Keys.key_of_type(n.type)
		var hit := key != &"" and not cfg.on(key)
		if not cfg.on(Mod06Keys.PAID_EXTRACT) and n.content.has("fee"):
			hit = true
		if not cfg.on(Mod06Keys.RESOURCE_MERGE) and ResourceNodes.is_resource(n) and (ResourceNodes.kinds_of(n) as Array).size() > 1:
			hit = true
		if not cfg.on(Mod06Keys.EVENTS) and (n.content.has("event") or n.content.has("event_group")):
			hit = true
		if not cfg.on(Mod06Keys.RARE) and rare.has(String(n.content.get("search_kind", ""))):
			hit = true
		if not cfg.on(Mod06Keys.BUDGET) and n.content.has("closes_at"):
			hit = true
		if not cfg.on(Mod06Keys.COUNTDOWN) and cand != null and cand.map.has_node(id) \
				and (n.type == &"extract" or cand.map.get_node(id).type == &"extract"):
			hit = true
		if hit:
			out.append(id)
	return out
