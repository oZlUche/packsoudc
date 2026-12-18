## MOD-140：待拾取物品的单拿、全拿、搜索遇敌离屏落地与明确放弃（候选，不改宿主）。
##
## 原入口（[RunState]）：[method RunState.take_loot] 单拿一件到地上（拿空了顺手 discard）；[method RunState.take_all_loot] 全拿，
## 每件先试棋盘、放不下到地上，**两边都放不下的留在容器里、随后被 discard 一起丢掉**；[method RunState.drop_encounter_loot]
## 搜索里遇敌、战利品屏没拿完就关 —— 全落到这个点的地上（地面满时 admit 失败的那件也被丢）；[method RunState.discard_loot] 不要了。
## 这里在外面加：
## - 只读预览 [method look]：待拾取容器里每件（含包上的东西）的 UID、定义、是不是包；在副本上分别预演单拿（每件单独）、全拿、离屏落地，
##   逐件给去向（board / storage / 留下：原因）；容量不够的先报出来。附凭据（容器、棋盘、地面、搜索会话）。
## - 确认 [method take] / [method take_all] / [method drop] / [method discard]：凭据复核，变了 = stale；预演里有放不下的（原规则会静默丢）
##   = 拒绝、整份保留待处理；通过才调原入口一次，事后逐件核去向与清空事件。放弃必须走 [method discard]（明确放弃，回执列出放弃的 UID）。
## 本卡键：[constant Mod140Keys.TAKE_ALL] 关了只拦全拿（单拿照常）；[constant Mod140Keys.GIFT] 只给宿主的赠礼交付用（[method gift_ok]），这里的普通掉落从不看它。
## 不接离点暂存（[NodeStorageModule]）。
class_name Mod140Loot
extends RefCounted

const WHY_NONE := "no_loot"
const WHY_OVER := "over"
const WHY_OFF := "off"
const WHY_INVALID := "invalid"
const WHY_NOT_IN_LOOT := "not_in_loot"
const WHY_NO_ROOM := "no_room"           # 有件没去处（原规则会丢）
const WHY_NO_SEARCH := "no_search"       # 离屏落地只在开着的搜索里
const WHY_KEPT := "kept"                 # 扎根 / 随身：搬不走
const WHY_STALE := "stale"
const WHY_CHECK := "check"
const WHY_BAD := "bad_request"

const WHERE_BOARD := "board"
const WHERE_GROUND := "storage"
const WHERE_LEFT := "left"


static func status(run: RunState) -> String:
	if run == null or run.pending_loot == null or run.pending_loot.item_count() == 0:
		return WHY_NONE
	if run.is_over():
		return WHY_OVER
	return ""


## 事件赠礼能不能发（宿主在交付 items_given 前问）；普通掉落不走这里
static func gift_ok(cfg: Mod140Config) -> bool:
	return cfg == null or cfg.on(Mod140Keys.GIFT)


static func _uids(c: ItemContainer) -> Array:
	var out: Array = []
	if c != null:
		for it in c.items():
			out.append((it as ItemInstance).uid)
	out.sort()
	return out


static func _copies(run: RunState) -> Array:
	var loot := GridInventory.from_dict(run.pending_loot.to_dict(), run.items)
	loot.loose_cells = run.pending_loot.loose_cells
	var board := GridInventory.from_dict(run.board.to_dict(), run.items)
	var ground := ItemStash.from_dict(run.storage.to_dict(), run.items)
	ground.capacity = run.storage.capacity
	return [loot, board, ground]


static func _where_in(uid: int, loot: ItemContainer, board: ItemContainer, ground: ItemContainer) -> String:
	if board.has_item(uid):
		return WHERE_BOARD
	if ground.has_item(uid):
		return WHERE_GROUND
	if loot.has_item(uid):
		return WHERE_LEFT
	return "gone"


static func look(run: RunState, cfg: Mod140Config = null) -> Dictionary:
	var out := {"why": status(run), "rows": [], "take_all": {}, "drop": {}}
	if String(out["why"]) == WHY_NONE:
		out["ticket"] = _ticket(run, out, cfg)
		return out
	var session: SearchSession = run.events.current_search if run.events != null else null
	out["search"] = session != null and session.active
	out["node"] = run.travel.current_id if run.travel != null else -1
	var loot := run.pending_loot
	var all: Array = _uids(loot)
	# 单拿：每件单独在副本上试
	for uid in all:
		var inst := loot.get_item(uid)
		var row := {"uid": uid, "def": String(inst.def.id), "bag": inst.def.is_bag,
			"source": String((run.item_sources[str(uid)] as Dictionary).get("source", "")) if run.item_sources.get(str(uid), null) is Dictionary else ""}
		var cp := _copies(run)
		var ok := InventoryService.transfer_auto(cp[0], uid, cp[2])
		row["take"] = WHERE_GROUND if ok else WHERE_LEFT
		row["left_after"] = _uids(cp[0])     # 拿一个带东西的包，包上的东西跟着走
		row["with"] = []
		for other in all:
			if other != uid and not cp[0].has_item(other) and cp[2].has_item(other):
				(row["with"] as Array).append(other)
		if not ok:
			row["why"] = WHY_KEPT if loot.keeps(uid) else WHY_NO_ROOM
		(out["rows"] as Array).append(row)
	# 全拿
	var ca := _copies(run)
	InventoryService.transfer_all_prefer(ca[0], ca[1], ca[2])
	var plan_all := {}
	var left_all := 0
	for uid in all:
		var w := _where_in(uid, ca[0], ca[1], ca[2])
		plan_all[str(uid)] = w
		if w == WHERE_LEFT or w == "gone":
			left_all += 1
	out["take_all"] = {"plan": plan_all, "left": left_all, "board": ca[1].item_count() - run.board.item_count(), "ground": ca[2].item_count() - run.storage.item_count()}
	# 离屏落地（只在开着的搜索里；照原规则包最后、一件件进地面）
	var cd := _copies(run)
	var plan_drop := {}
	var left_drop := 0
	for inst in RunState._bags_last(cd[0]):
		cd[0].remove(inst.uid)
		var ok := (cd[2] as ItemStash).admit(inst)
		plan_drop[str(inst.uid)] = WHERE_GROUND if ok else WHERE_LEFT
		if not ok:
			left_drop += 1
	out["drop"] = {"plan": plan_drop, "left": left_drop}
	out["ticket"] = _ticket(run, out, cfg)
	return out


## 单拿一件
static func take(run: RunState, uid: int, ticket: Dictionary, cfg: Mod140Config = null) -> Dictionary:
	var now := _recheck(run, ticket, cfg)
	if not now.has("rows"):
		return now
	var row: Dictionary = {}
	for r in now["rows"]:
		if int((r as Dictionary)["uid"]) == uid:
			row = r
	if row.is_empty():
		return {"ok": false, "why": WHY_NOT_IN_LOOT, "look": now}
	if String(row["take"]) != WHERE_GROUND:
		return {"ok": false, "why": String(row.get("why", WHY_NO_ROOM)), "look": now}
	var before := _uids(run.pending_loot)
	var cleared := _count_cleared(run, func() -> Variant: return run.take_loot(uid))
	var bad: Array = []
	if not bool(cleared["ret"]):
		bad.append("refused")
	var moved := {str(uid): WHERE_GROUND}
	for w in row["with"]:
		moved[str(w)] = WHERE_GROUND if run.storage.has_item(int(w)) else "gone"
	for k in moved:
		if not run.storage.has_item(int(k)):
			bad.append("not on ground %s" % k)
	var left: Array = row["left_after"]
	if before.size() != left.size() + moved.size():
		bad.append("plan")
	if left.is_empty():
		if run.pending_loot != null or int(cleared["events"]) != 1:
			bad.append("clear")
	elif run.pending_loot == null or _uids(run.pending_loot) != left or int(cleared["events"]) != 0:
		bad.append("rest")
	return _receipt("take", bad, {"moved": moved, "left": left, "cleared": int(cleared["events"])})


## 全拿（关了 loot.take_all 拒绝，单拿照常）
static func take_all(run: RunState, ticket: Dictionary, cfg: Mod140Config = null) -> Dictionary:
	if cfg != null and not cfg.on(Mod140Keys.TAKE_ALL):
		return {"ok": false, "why": WHY_INVALID if cfg.reason(Mod140Keys.TAKE_ALL) == "invalid" else WHY_OFF}
	var now := _recheck(run, ticket, cfg)
	if not now.has("rows"):
		return now
	var plan: Dictionary = (now["take_all"] as Dictionary)["plan"]
	if int((now["take_all"] as Dictionary)["left"]) > 0:
		return {"ok": false, "why": WHY_NO_ROOM, "look": now}
	var cleared := _count_cleared(run, func() -> Variant: return run.take_all_loot())
	var bad: Array = []
	var moved := {}
	for k in plan:
		var w := _where_in(int(k), ItemStash.new(), run.board, run.storage)
		moved[k] = w
		if w != String(plan[k]):
			bad.append("uid %s %s/%s" % [k, w, String(plan[k])])
	if run.pending_loot != null or int(cleared["events"]) != 1:
		bad.append("clear")
	if int(cleared["ret"]) != plan.size():
		bad.append("count %d/%d" % [int(cleared["ret"]), plan.size()])
	return _receipt("take_all", bad, {"moved": moved, "left": [], "cleared": int(cleared["events"])})


## 搜索里遇敌、没拿完就关：全落地（地面放不下 = 拒绝，整份保留）
static func drop(run: RunState, ticket: Dictionary, cfg: Mod140Config = null) -> Dictionary:
	var now := _recheck(run, ticket, cfg)
	if not now.has("rows"):
		return now
	if not bool(now.get("search", false)):
		return {"ok": false, "why": WHY_NO_SEARCH, "look": now}
	var plan: Dictionary = (now["drop"] as Dictionary)["plan"]
	if int((now["drop"] as Dictionary)["left"]) > 0:
		return {"ok": false, "why": WHY_NO_ROOM, "look": now}
	var cleared := _count_cleared(run, func() -> Variant: return run.drop_encounter_loot())
	var bad: Array = []
	var moved := {}
	for k in plan:
		moved[k] = WHERE_GROUND if run.storage.has_item(int(k)) else "gone"
		if String(moved[k]) != WHERE_GROUND:
			bad.append("uid %s" % k)
	if not bool(cleared["ret"]) or run.pending_loot != null or int(cleared["events"]) != 1:
		bad.append("clear")
	return _receipt("drop", bad, {"moved": moved, "left": [], "cleared": int(cleared["events"])})


## 明确放弃：回执列出放弃的 UID
static func discard(run: RunState, ticket: Dictionary, cfg: Mod140Config = null) -> Dictionary:
	var now := _recheck(run, ticket, cfg)
	if not now.has("rows"):
		return now
	var gone := _uids(run.pending_loot)
	var cleared := _count_cleared(run, func() -> Variant: run.discard_loot(); return true)
	var bad: Array = []
	if run.pending_loot != null or int(cleared["events"]) != 1:
		bad.append("clear")
	return _receipt("discard", bad, {"discarded": gone, "moved": {}, "left": [], "cleared": int(cleared["events"])})


static func _recheck(run: RunState, ticket: Dictionary, cfg: Mod140Config) -> Dictionary:
	if run == null or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD}
	var now := look(run, cfg)
	if String((now["ticket"] as Dictionary)["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "look": now}
	if String(now["why"]) != "":
		return {"ok": false, "why": String(now["why"]), "look": now}
	return now


static func _count_cleared(run: RunState, fn: Callable) -> Dictionary:
	var box := {"n": 0}
	var hook := func() -> void: box["n"] = int(box["n"]) + 1
	run.loot_cleared.connect(hook)
	var ret: Variant = fn.call()
	run.loot_cleared.disconnect(hook)
	return {"ret": ret, "events": int(box["n"])}


static func _receipt(op: String, bad: Array, extra: Dictionary) -> Dictionary:
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "op": op}
	res.merge(extra)
	if not bad.is_empty():
		res["check"] = bad
	return res


## 凭据：待拾取容器（逐件 UID / 定义 / 位置）、棋盘摆放、地面件数与容量、搜索会话开没开、当前点、开关
static func _ticket(run: RunState, lk: Dictionary, cfg: Mod140Config) -> Dictionary:
	var key: Array = [lk["why"]]
	if run != null:
		key.append(JSON.stringify(run.pending_loot.to_dict()) if run.pending_loot != null else "")
		var lay: Array = []
		for it in run.board.items():
			var inst := it as ItemInstance
			lay.append([inst.uid, String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
		lay.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
		key.append_array([lay, _uids(run.storage), run.storage.capacity, lk.get("search", false), lk.get("node", -1)])
	key.append(cfg.effective if cfg != null else {})
	return {"stamp": str(hash(JSON.stringify(key)))}
