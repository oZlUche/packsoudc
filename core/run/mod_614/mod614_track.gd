## MOD-614 读数：搜索会话（开着没有、哪一个、搜了几次、遭遇、收获箱里待取的编号）、总账（已收的搜索次数）、点的访问状态、
## 等着开打的一场、等着选的事件、背包与地上的编号、自然赠物次数（gift_n）与上一件（talk_last）。只读，不改宿主。
class_name Mod614Track
extends RefCounted


## [param flow] 给了就记搜索屏里亮过没有（seen_loot）；[param node_id] 记这个点的状态
static func snap(run: RunState, flow: GameFlow, node_id: int) -> Dictionary:
	var ev := run.events
	var s: SearchSession = ev.current_search
	var haul: Array[int] = []
	var unseen: Array[int] = []
	if s != null and s.haul_box != null:
		for it in s.haul_box.items():
			var u := (it as ItemInstance).uid
			haul.append(u)
			if flow != null and not flow.seen_loot.has(u):
				unseen.append(u)
	var node: MapNode = run.map.get_node(node_id) if node_id >= 0 and run.map.has_node(node_id) else null
	var lv := LevelModule.of(run)
	var pe := ev.pending_event()
	var pb: Dictionary = ev.pending_battle
	return {
		"session": s != null, "session_id": s.get_instance_id() if s != null else 0, "active": s != null and s.active,
		"session_node": s.node.id if s != null and s.node != null else -1, "done": s.searches_done if s != null else 0,
		"encounter": String((s.encounter if s != null else {}).get("enemy", "")), "haul": haul, "unseen": unseen,
		"closed": ev.searches_closed, "total": ev.searches_total(),
		"visited": node != null and node.is_visited(), "node_searches": int(node.content.get("searches", 0)) if node != null else 0,
		"battle": not pb.is_empty(), "battle_kind": String(pb.get("kind", "")), "battle_type": String(pb.get("type", "")),
		"battle_enemy": String((pb.get("content", {}) as Dictionary).get("enemy", "")) if not pb.is_empty() else "",
		"event": String(pe.id) if pe != null else "", "search_stage": bool(ev.pending.get("search_stage", false)),
		"search_encounter": bool(ev.pending.get("search_encounter", false)),
		"ground": uids(run.storage), "bag": uids(run.board),
		"gift_n": int(lv.god_state.get("gift_n", 0)) if lv != null else -1, "talk_last": String(lv.god_state.get("talk_last", "")) if lv != null else "",
		"here": run.current_node().id if run.current_node() != null else -1,
	}


static func uids(box: Object) -> Array[int]:
	var out: Array[int] = []
	if box == null:
		return out
	for it in box.call("items"):
		out.append((it as ItemInstance).uid)
	return out


static func _minus(b: Array, a: Array) -> Array[int]:
	var out: Array[int] = []
	for u in b:
		if not a.has(u):
			out.append(int(u))
	return out


## 两次读数之间：搜索次数、总账、会话换没换、地上 / 背包多了哪些、收获箱少了哪些、gift_n
static func delta(a: Dictionary, b: Dictionary) -> Dictionary:
	return {
		"done": int(b["done"]) - int(a["done"]), "closed": int(b["closed"]) - int(a["closed"]), "total": int(b["total"]) - int(a["total"]),
		"session_same": int(a["session_id"]) != 0 and int(a["session_id"]) == int(b["session_id"]),
		"new_ground": _minus(b["ground"], a["ground"]), "new_bag": _minus(b["bag"], a["bag"]),
		"haul_out": _minus(a["haul"], b["haul"]), "haul_in": _minus(b["haul"], a["haul"]),
		"gift_n": int(b["gift_n"]) - int(a["gift_n"]), "talk_last": b["talk_last"] if b["talk_last"] != a["talk_last"] else "",
		"visited": "%s→%s" % [a["visited"], b["visited"]],
	}


## 一批编号各在哪：地上（站的这个点）/ 别的点地上（点存放模块记着的）/ 背包 / 收获箱 / 都不在（消失）
static func where(run: RunState, ids: Array) -> Dictionary:
	var ground := uids(run.storage)
	var kept := {}
	var ns := NodeStorageModule.of(run)
	if ns != null:
		for nid in run.map.nodes:
			for it in ns.stored_at(int(nid)):
				if it is ItemInstance:
					kept[(it as ItemInstance).uid] = int(nid)
	var bag := uids(run.board)
	var s: SearchSession = run.events.current_search
	var haul := uids(s.haul_box) if s != null else ([] as Array[int])
	var out := {}
	for u in ids:
		var k := int(u)
		out[k] = "ground" if ground.has(k) else ("bag" if bag.has(k) else ("haul" if haul.has(k) else ("node:%d" % kept[k] if kept.has(k) else "gone")))
	return out
