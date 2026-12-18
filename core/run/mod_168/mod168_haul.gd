## MOD-168：尸体掉落与搜索收获合并（候选层）。原入口 = RunState._offer_loot(container, fresh)。
##
## - [method batch]：入口区分新尸体批次（fresh：记来源 loot、打新词条、推进 loot_commits）与恢复已有物品（读档时开着的搜索收获：不重抽、不推进）
## - [method plan]：只读预演 —— 每件的来源（已有来源不改）、新词条（按原种子与摆放顺序复算）、并箱后的尺寸与落点朝向（在副本上照原规则走一遍）
## - [method offer]：凭据复核后调原入口一次，按预演逐 UID 核：UID 集合、来源、词条只打一次、批次推进、并箱尺寸与落点朝向、待取事件一次
## 本层不改原入口、不碰 MOD-157 的搜索投放与 MOD-140 的拾取。
class_name Mod168Haul
extends RefCounted

const KIND_CORPSE := "corpse"
const KIND_RESTORE := "restore"

const WHY_EMPTY := "empty"
const WHY_BAD := "bad_request"
const WHY_STALE := "stale"
const WHY_CHECK := "check"

const AFFIX_NEW := "new"         # 这次打上的
const AFFIX_KEPT := "kept"       # 原来就有，不动
const AFFIX_NONE := "none"       # 没有、也不打（关新词条 / 恢复 / 不能有词条）


static func _uids(g: GridInventory) -> Array:
	var out: Array = []
	if g != null:
		for raw in g.items():
			out.append((raw as ItemInstance).uid)
	out.sort()
	return out


static func _node_id(run: RunState) -> int:
	return run.travel.current_id if run.travel != null else -1


## 这一份是哪一批：档@局@来源种类@点@场次@稳定 UID 集合（补件：不单用已推进的 loot_commits）
## 新尸体 = corpse，场次 = 已结的战斗数:最后一场的点；恢复（读档时开着的搜索收获）= restore，无场次
static func batch(run: RunState, container: GridInventory, fresh: bool, slot: int = 0) -> Dictionary:
	var uids := _uids(container)
	var kind := KIND_CORPSE if fresh else KIND_RESTORE
	var fight := _fight_id(run) if fresh else "-"
	return {"kind": kind, "node": _node_id(run), "commit": run.loot_commits if fresh else -1, "uids": uids,
		"slot": slot, "run": run.run_id, "fight": fight,
		"key": "%d@%s@%s@%d@%s@%s" % [slot, run.run_id, kind, _node_id(run), fight, str(hash(JSON.stringify(uids)))]}


static func _fight_id(run: RunState) -> String:
	var n := int(run.tally.get("battles_won", 0)) + int(run.tally.get("battles_lost", 0))
	var at := -1
	if run.events != null and run.events.last_battle is Dictionary:
		at = int((run.events.last_battle as Dictionary).get("node", -1))
	return "%d:%d" % [n, at]


static func _copy(g: GridInventory, db: ItemDatabase) -> GridInventory:
	var counter := ItemInstance._next_uid
	var lost: Array = []
	var c := GridInventory.from_dict(g.to_dict(), db, Vector2i.ZERO, lost)
	ItemInstance._next_uid = counter
	return c


## 原并箱规则在副本上走一遍（与 _offer_loot 同样的起步尺寸、搬运顺序与逐格加高）
static func _merge_sim(run: RunState, pend: GridInventory, cont: GridInventory) -> GridInventory:
	var haul := run.node_rules.search.haul_board if run.node_rules != null and run.node_rules.search != null else Vector2i(6, 4)
	var w := maxi(maxi(pend.size.x, cont.size.x), haul.x)
	var merged := GridInventory.new(Vector2i(w, maxi(haul.y, 1)), 0, false)
	InventoryService.transfer_all(pend, merged)
	InventoryService.transfer_all(cont, merged)
	var guard := 0
	while (pend.item_count() > 0 or cont.item_count() > 0) and guard < 64:
		guard += 1
		var bigger := GridInventory.new(merged.size + Vector2i(0, 1), 0, false)
		InventoryService.transfer_all(merged, bigger)
		merged = bigger
		InventoryService.transfer_all(pend, merged)
		InventoryService.transfer_all(cont, merged)
	return merged


## 保向对照（只读，不是正式规则）：同样的起步尺寸、搬运顺序与逐格加高，但每件先按自己原来的朝向找第一个空位，
## 原朝向放不下才退回原规则的找位（rot0 起）。用来列出原并箱哪些件被转了、保向能不能放下
static func _merge_keep(run: RunState, pend: GridInventory, cont: GridInventory) -> GridInventory:
	var haul := run.node_rules.search.haul_board if run.node_rules != null and run.node_rules.search != null else Vector2i(6, 4)
	var w := maxi(maxi(pend.size.x, cont.size.x), haul.x)
	var merged := GridInventory.new(Vector2i(w, maxi(haul.y, 1)), 0, false)
	_keep_all(pend, merged)
	_keep_all(cont, merged)
	var guard := 0
	while (pend.item_count() > 0 or cont.item_count() > 0) and guard < 64:
		guard += 1
		var bigger := GridInventory.new(merged.size + Vector2i(0, 1), 0, false)
		_keep_all(merged, bigger)
		merged = bigger
		_keep_all(pend, merged)
		_keep_all(cont, merged)
	return merged


static func _keep_all(from: GridInventory, to: GridInventory) -> void:
	for raw in InventoryService._take_order(from):
		var inst := raw as ItemInstance
		if from.get_item(inst.uid) == null:
			continue
		if from.is_bag_with_contents(inst.uid):
			InventoryService.transfer_auto(from, inst.uid, to)
			continue
		var rot := inst.rotation
		var spot := Vector2i(-1, -1)
		for y in to.size.y:
			for x in to.size.x:
				if spot.x < 0 and to.can_place_def(inst.def, Vector2i(x, y), rot):
					spot = Vector2i(x, y)
		if spot.x < 0:
			InventoryService.transfer_auto(from, inst.uid, to)
			continue
		var taken := from.remove(inst.uid)
		if taken != null and not to.place(taken, spot, rot):
			from.admit(taken)


static func _layout(g: GridInventory) -> Dictionary:
	var out := {}
	if g != null:
		for raw in g.items():
			var inst := raw as ItemInstance
			out[str(inst.uid)] = [inst.origin.x, inst.origin.y, inst.rotation]
	return out


## 只读预演
static func plan(run: RunState, container: GridInventory, fresh: bool, slot: int = 0) -> Dictionary:
	if run == null or container == null:
		return {"why": WHY_BAD, "rows": [], "ticket": {}}
	var b := batch(run, container, fresh, slot)
	if container.item_count() == 0:
		return {"why": WHY_EMPTY, "batch": b, "rows": [], "ticket": _ticket(run, container, fresh)}
	var counter := ItemInstance._next_uid
	var stamping := fresh and run.build_sample and run.items != null and run.item_on(Mod08ItemKeys.AFFIX_NEW)
	var order: Array = container.items().duplicate()
	order.sort_custom(func(a: ItemInstance, c: ItemInstance) -> bool:
		if a.origin.y != c.origin.y:
			return a.origin.y < c.origin.y
		if a.origin.x != c.origin.x:
			return a.origin.x < c.origin.x
		return String(a.def.id) < String(c.def.id))
	var rows: Array = []
	for i in order.size():
		var inst := order[i] as ItemInstance
		var had := inst.state.has(ItemAffixes.KEY)
		var src_before := String((run.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", ""))
		var row := {"uid": inst.uid, "def": String(inst.def.id), "from": "new", "source_before": src_before,
			"source_after": src_before if src_before != "" else "loot", "rot": inst.rotation}
		if had:
			row["affix"] = AFFIX_KEPT
			row["affix_value"] = JSON.stringify(inst.state[ItemAffixes.KEY])
		elif stamping:
			var sd := ItemAffixes.seed_of(run.run_seed, "loot", _node_id(run), run.loot_commits, i)
			var got := ItemAffixes.roll(inst.def, sd, "loot", run.items)
			row["seed"] = sd
			row["affix"] = AFFIX_NEW if not got.is_empty() else AFFIX_NONE
			row["affix_value"] = JSON.stringify(got) if not got.is_empty() else ""
		else:
			row["affix"] = AFFIX_NONE
			row["affix_value"] = ""
		rows.append(row)
	if run.pending_loot != null:
		for raw in run.pending_loot.items():
			var p := raw as ItemInstance
			rows.append({"uid": p.uid, "def": String(p.def.id), "from": "pending",
				"source_before": String((run.item_sources.get(str(p.uid), {}) as Dictionary).get("source", "")),
				"source_after": String((run.item_sources.get(str(p.uid), {}) as Dictionary).get("source", "")),
				"rot": p.rotation, "affix": AFFIX_KEPT if p.state.has(ItemAffixes.KEY) else AFFIX_NONE,
				"affix_value": JSON.stringify(p.state[ItemAffixes.KEY]) if p.state.has(ItemAffixes.KEY) else ""})
	var merged: Dictionary
	if run.pending_loot != null:
		var sim := _merge_sim(run, _copy(run.pending_loot, run.items), _copy(container, run.items))
		merged = {"merge": true, "size": [sim.size.x, sim.size.y], "at": _layout(sim), "grew": sim.size.y > maxi(1, (run.node_rules.search.haul_board.y if run.node_rules != null and run.node_rules.search != null else 4))}
		var ks := _merge_keep(run, _copy(run.pending_loot, run.items), _copy(container, run.items))
		merged["keep"] = {"size": [ks.size.x, ks.size.y], "at": _layout(ks)}
	else:
		merged = {"merge": false, "size": [container.size.x, container.size.y], "at": _layout(container), "grew": false,
			"keep": {"size": [container.size.x, container.size.y], "at": _layout(container)}}
	ItemInstance._next_uid = counter
	var rotated: Array = []
	for r in rows:
		var at: Array = (merged["at"] as Dictionary).get(str(r["uid"]), [])
		if not at.is_empty() and int(at[2]) != int(r["rot"]):
			rotated.append(r["uid"])
	merged["rotated"] = rotated
	# 朝向差异表：原并箱转了的件逐件列出（原朝向 / 原并箱 / 保向对照），不把「记了 rotated」当通过
	var diff: Array = []
	var keep_at: Dictionary = (merged["keep"] as Dictionary)["at"]
	for r in rows:
		var at2: Array = (merged["at"] as Dictionary).get(str(r["uid"]), [])
		var ka: Array = keep_at.get(str(r["uid"]), [])
		if at2.is_empty() or int(at2[2]) == int(r["rot"]):
			continue
		diff.append({"uid": r["uid"], "def": r["def"], "from": r["from"], "source": r["source_after"], "rot_before": int(r["rot"]),
			"rot_merge": int(at2[2]), "rot_keep": int(ka[2]) if not ka.is_empty() else -1,
			"keep_ok": not ka.is_empty() and int(ka[2]) == int(r["rot"])})
	merged["rot_diff"] = diff
	return {"why": "", "batch": b, "fresh": fresh, "stamping": stamping, "rows": rows, "merged": merged,
		"commit_after": run.loot_commits + (1 if fresh else 0), "ticket": _ticket(run, container, fresh), "uid_counter_kept": ItemInstance._next_uid == counter}


static func _ticket(run: RunState, container: GridInventory, fresh: bool) -> Dictionary:
	var pend: Variant = null
	if run.pending_loot != null:
		pend = [run.pending_loot.size.x, run.pending_loot.size.y, _layout(run.pending_loot)]
	return {"stamp": str(hash(JSON.stringify([run.run_id, fresh, run.loot_commits, _layout(container), pend, run.item_on(Mod08ItemKeys.AFFIX_NEW)])))}


## 原入口一次 + 逐 UID 核对
static func offer(run: RunState, container: GridInventory, fresh: bool, ticket: Dictionary, slot: int = 0) -> Dictionary:
	if run == null or container == null or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD}
	var p := plan(run, container, fresh, slot)
	if String((p["ticket"] as Dictionary).get("stamp", "")) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "plan": p}
	if String(p["why"]) == WHY_EMPTY:
		var before := run.loot_commits
		run._offer_loot(container, fresh)
		return {"ok": run.loot_commits == before, "why": WHY_EMPTY, "events": 0, "rows": []}
	var box := {"events": 0}
	var on_pending := func(_c: GridInventory) -> void:
		box["events"] = int(box["events"]) + 1
	run.loot_pending.connect(on_pending)
	run._offer_loot(container, fresh)
	run.loot_pending.disconnect(on_pending)
	var bad: Array = []
	var got := _layout(run.pending_loot)
	var want_uids: Array = []
	for r in p["rows"]:
		want_uids.append(int(r["uid"]))
	want_uids.sort()
	if _uids(run.pending_loot) != want_uids:
		bad.append({"field": "uids", "want": want_uids, "got": _uids(run.pending_loot)})
	if run.loot_commits != int(p["commit_after"]):
		bad.append({"field": "loot_commits", "want": p["commit_after"], "got": run.loot_commits})
	if int(box["events"]) != 1:
		bad.append({"field": "events", "got": box["events"]})
	var m: Dictionary = p["merged"]
	if run.pending_loot != null and [run.pending_loot.size.x, run.pending_loot.size.y] != m["size"]:
		bad.append({"field": "size", "want": m["size"], "got": [run.pending_loot.size.x, run.pending_loot.size.y]})
	if JSON.stringify(got) != JSON.stringify(m["at"]):
		bad.append({"field": "layout"})
	var out_rows: Array = []
	var stamped := 0
	for r in p["rows"]:
		var row: Dictionary = (r as Dictionary).duplicate()
		var inst := run.pending_loot.get_item(int(r["uid"])) if run.pending_loot != null else null
		if inst == null:
			out_rows.append(row)
			continue
		var now := JSON.stringify(inst.state[ItemAffixes.KEY]) if inst.state.has(ItemAffixes.KEY) else ""
		if now != String(r["affix_value"]):
			bad.append({"field": "affix", "uid": r["uid"]})
		if String(r["affix"]) == AFFIX_NEW:
			stamped += 1
		var src := String((run.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", ""))
		if src != String(r["source_after"]):
			bad.append({"field": "source", "uid": r["uid"], "got": src})
		# 补件：搜索件保留 search、尸体件保留 loot —— 原来是什么就还是什么，新尸体件才记 loot
		var src0 := String(r["source_before"])
		if src0 != "" and src != src0:
			bad.append({"field": "source_kind", "uid": r["uid"], "want": src0, "got": src})
		if src0 == "" and String(r["from"]) == "new" and src != "loot":
			bad.append({"field": "source_kind", "uid": r["uid"], "want": "loot", "got": src})
		row["at"] = got.get(str(inst.uid), [])
		out_rows.append(row)
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "batch": p["batch"], "rows": out_rows, "stamped": stamped,
		"merged": m["merge"], "size": m["size"], "grew": m["grew"], "rotated": m["rotated"], "rot_diff": m["rot_diff"],
		"keep_size": (m["keep"] as Dictionary)["size"], "events": box["events"], "commit": run.loot_commits}
	if not bad.is_empty():
		res["check"] = bad
	return res
