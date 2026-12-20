## MOD-636 读数：屏、站的点、体力（现 / 上限）、钱、地图 buff、等着的天平；搜索会话（哪一个、开没开、搜了几次、上限、搜满没有、遭遇）、
## 总账（已收 / 合计）、点的访问状态与点上记的搜索次数；等着开打的一场；等着选的事件与它的选项（文字、锁没锁）；
## 收获箱、地上、背包、战利品箱（run.pending_loot）里的编号；局结束没有。只读，不改宿主。
class_name Mod636Track
extends RefCounted


static func snap(run: RunState, node_id: int) -> Dictionary:
	var ev := run.events
	var s: SearchSession = ev.current_search
	var node: MapNode = run.map.get_node(node_id) if node_id >= 0 and run.map.has_node(node_id) else null
	var pe := ev.pending_event()
	var pb: Dictionary = ev.pending_battle
	var opts: Array[String] = []
	if pe != null:
		var ctx := ev._event_ctx(ev.pending_node()) if ev.pending_node() != null else null
		for o in pe.options:
			var op := o as EventOption
			var why := op.locked_reason(ctx) if ctx != null else ""
			opts.append(op.label_for() + ("（锁：%s）" % why if why != "" else ""))
	var buffs: Array[String] = []
	for e in BuffModule.entries_of(run):
		buffs.append("%s:%d" % [String(e["id"]), int(e["left"])])
	return {
		"here": run.current_node().id if run.current_node() != null else -1, "over": run.is_over(),
		"vit": run.vitality.current if run.vitality != null else -1, "vit_max": run.vitality.maximum if run.vitality != null else -1,
		"funds": run.wallet.balance if run.wallet != null else -1, "buffs": buffs,
		"ransom": int(ev.pending_ransom.get("price", -1)) if not ev.pending_ransom.is_empty() else -1,
		"session": s != null, "session_id": s.get_instance_id() if s != null else 0, "active": s != null and s.active,
		"done": s.searches_done if s != null else 0, "max": s.max_total() if s != null else 0, "exhausted": s != null and s.is_exhausted(),
		"encounter": String((s.encounter if s != null else {}).get("enemy", "")),
		"closed": ev.searches_closed, "total": ev.searches_total(),
		"visited": node != null and node.is_visited(), "node_searches": int(node.content.get("searches", 0)) if node != null else 0,
		"battle": not pb.is_empty(), "battle_kind": String(pb.get("kind", "")),
		"battle_enemy": String((pb.get("content", {}) as Dictionary).get("enemy", "")) if not pb.is_empty() else "",
		"event": String(pe.id) if pe != null else "", "options": opts,
		"search_stage": bool(ev.pending.get("search_stage", false)), "search_encounter": bool(ev.pending.get("search_encounter", false)),
		"haul": uids(s.haul_box if s != null else null), "ground": uids(run.storage), "bag": uids(run.board), "loot": uids(run.pending_loot),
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


## 两次读数之间：体力、钱、搜索次数、总账、会话换没换、各处多了 / 少了哪些编号、buff
static func delta(a: Dictionary, b: Dictionary) -> Dictionary:
	return {
		"vit": int(b["vit"]) - int(a["vit"]), "funds": int(b["funds"]) - int(a["funds"]),
		"done": int(b["done"]) - int(a["done"]), "closed": int(b["closed"]) - int(a["closed"]), "total": int(b["total"]) - int(a["total"]),
		"session_same": int(a["session_id"]) != 0 and int(a["session_id"]) == int(b["session_id"]),
		"new_ground": _minus(b["ground"], a["ground"]), "new_bag": _minus(b["bag"], a["bag"]),
		"haul_in": _minus(b["haul"], a["haul"]), "haul_out": _minus(a["haul"], b["haul"]),
		"loot_in": _minus(b["loot"], a["loot"]), "loot_out": _minus(a["loot"], b["loot"]),
		"buffs_in": _minus_s(b["buffs"], a["buffs"]),
		"visited": "%s→%s" % [a["visited"], b["visited"]],
	}


static func _minus_s(b: Array, a: Array) -> Array[String]:
	var out: Array[String] = []
	for x in b:
		if not a.has(x):
			out.append(String(x))
	return out


## 一批编号各在哪：地上 / 背包 / 收获箱 / 战利品箱 / 别的点地上 / 都不在（消失）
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
	var loot := uids(run.pending_loot)
	var out := {}
	for u in ids:
		var k := int(u)
		out[k] = "ground" if ground.has(k) else ("bag" if bag.has(k) else ("haul" if haul.has(k) else ("loot" if loot.has(k) else ("node:%d" % kept[k] if kept.has(k) else "gone"))))
	return out
