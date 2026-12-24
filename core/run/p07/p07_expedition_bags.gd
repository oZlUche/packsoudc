## P07-L1-19：三名基础角色每趟借包（本卡候选开关 [member GameSettings.expedition_bags] 开着才有）。
##
## 开局第二页按角色把三只借包摆在推荐位（安德烈乌斯 7×6、马库斯 8×6、布鲁图斯 9×6，见 [constant L.PLANS]）。借包是这一趟
## 借的：实例的 [member ItemInstance.state] 记 [constant KEY] = 「t<趟>:<槽>」，凭这个认，不凭定义（自有同款包不会被当成借包）。
## 开关开着时不再发首次赠包，也不从包架自动摆首赠（不叠发）；包架里原有的包（旧档领过的首赠、自己买的）仍是自有，
## 可以原位换下同款借包，也可以照常拖上棋盘。
##
## 预览、替换、卸下、放回、恢复推荐都走 L2-18 的摆放规则（[P07LoanLayout]）：把真实棋盘抄成一份状态，在状态上做这一步，
## 成了再按结果把同一批实例摆回真实棋盘；拒绝时真实棋盘一格不动。卸下的借包只留在这一页（[param off]），不进包架、仓库、地上。
class_name P07ExpeditionBags
extends RefCounted

const L := preload("res://core/run/faith/p07_loan_layout.gd")

const V := 1
## 借包实例上的标记：「t<趟>:<槽>」
const KEY := ItemInstance.LOAN_KEY
## 状态里自有包的槽名前缀（L2-18 的状态按槽认包）
const OWN_SLOT := "own:"

const ADVANCED := &"andreus"
## 账号里留最近几趟的出征记录（去重凭 run_id）
const RUNS_MAX := 20

const TEXT := {
	"title": ["每趟借包", "Loaned bags"],
	"room": ["可用 %d 格", "%d cells free"],
	"room_tip": ["包里没放东西的格子；随身之物站的底板不算", "Empty bag cells; a fixed item's own base does not count"],
	"loan": ["借", "Loan"],
	"own": ["自有", "Own"],
	"swap": ["换自有", "Use mine"],
	"swap_tip": ["包架里同款的自有包原位换上，里面的东西不动；借包留在这一页", "Your own bag of the same kind takes this spot; contents stay. The loan stays on this page"],
	"unload": ["卸下", "Take off"],
	"put_back": ["放回", "Put back"],
	"restore": ["恢复推荐", "Recommended"],
	"restore_tip": ["借包回推荐位，自有包回包架，随身之物不动；放不下就不改", "Loans back to their spots, own bags back to the rack, fixed items stay; refused if anything has no room"],
	"confirm": ["确认卸下", "Confirm"],
	"cancel": ["取消", "Cancel"],
	"moves": ["卸下后挪位：%s", "Moves: %s"],
	"no_moves": ["卸下后没有东西要挪", "Nothing has to move"],
	"stuck": ["放不下：%s", "No room for: %s"],
	"advanced": ["进阶", "Advanced"],
	"hearts": ["%d 颗心", "%d hearts"],
	"no_stack": ["首趟只借，不另送包", "Loans only; no gift bag on top"],
	"plan": ["推荐摆法", "Recommended layout"],
}
## 进阶角色的说明行：卡号 → 那一行。没接进这个版本的玩法不写（[method advanced_lines]）
const ADVANCED_TEXT := {
	"escape": ["未偷：逃跑免费必成", "Not yet stolen: escape is free and sure"],
	"slip": ["偷后溜走：耗一次随机应变", "Slipping away after a theft costs one wit"],
	"rest": ["休息补一次随机应变", "Resting gives back one wit"],
	"ransom": ["战败可求饶（无信）", "Can beg after a defeat (faithless)"],
}
## 这些说明行要的玩法在哪个文件里（这个版本没有那个文件 = 那一行不写）
const ADVANCED_NEEDS := {
	"escape": "res://core/run/p07/p07_encounter_actions.gd",
	"slip": "res://core/run/p07/p07_encounter_actions.gd",
	"rest": "res://core/run/p07/p07_encounter_actions.gd",
	"ransom": "res://core/run/p07/p07_faithless_run.gd",
}


static func tx(key: String) -> String:
	var row: Array = TEXT.get(key, ["", ""])
	return String(row[1] if UiText.lang == "en" else row[0])


#region 归属
## 这一角色有没有借包（只有三名基础角色）
static func applies(ch: CharacterDef) -> bool:
	return ch != null and L.PLANS.has(String(ch.id))


## 这一页给不给借包：候选开关开着、不是教程章、是三名基础角色之一
static func on(trial: bool, ch: CharacterDef, tutorial: bool = false) -> bool:
	return trial and not tutorial and applies(ch)


static func is_loan(inst: ItemInstance) -> bool:
	return inst != null and inst.is_loan()


static func tag_of(inst: ItemInstance) -> String:
	return String(inst.state.get(KEY, "")) if inst != null else ""


static func slot_of(inst: ItemInstance) -> String:
	var t := tag_of(inst)
	var at := t.find(":")
	return t.substr(at + 1) if at >= 0 else ""


## 下一趟是第几趟（账号里这名角色已出发过几趟 + 1；出发时记账见 A2）
static func next_trip(meta: MetaState, ch: CharacterDef) -> int:
	if meta == null or ch == null:
		return 1
	var trips: Dictionary = meta.expedition_bags.get("trips", {})
	return int(trips.get(String(ch.id), 0)) + 1


## 账号记录读回：只认 {"trips": {角色: 非负整数}}；缺 / 坏 = 空
static func load_state(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {}
	var trips := {}
	var raw: Variant = (d as Dictionary).get("trips", {})
	if raw is Dictionary:
		for k in raw:
			var n: Variant = raw[k]
			if (n is int or n is float) and int(n) >= 0 and L.PLANS.has(String(k)):
				trips[String(k)] = int(n)
	var runs: Array = []
	var raw_runs: Variant = (d as Dictionary).get("runs", [])
	if raw_runs is Array:
		for r in raw_runs:
			var row := _run_row(r)
			if not row.is_empty():
				runs.append(row)
	var out := {}
	if not trips.is_empty():
		out["trips"] = trips
	if not runs.is_empty():
		out["runs"] = runs.slice(maxi(0, runs.size() - RUNS_MAX))
	return out


## 一条出征记录读回：{run 非空, ch 三角色之一, trip ≥ 1, slots 字符串数组}；坏的 = 空
static func _run_row(r: Variant) -> Dictionary:
	if not (r is Dictionary):
		return {}
	var row := r as Dictionary
	var n: Variant = row.get("trip", 0)
	if String(row.get("run", "")) == "" or not L.PLANS.has(String(row.get("ch", ""))) or not (n is int or n is float) or int(n) < 1:
		return {}
	var slots: Array = []
	var raw: Variant = row.get("slots", [])
	if raw is Array:
		for s in raw:
			slots.append(String(s))
	return {"run": String(row["run"]), "ch": String(row["ch"]), "trip": int(n), "slots": slots}


## 推荐摆法：[{slot, id, at, cells}]，cap = 原始可用格数（没算补给和预设）
static func plan_rows(ch: CharacterDef) -> Dictionary:
	var p := L.plan_of(String(ch.id)) if ch != null else {}
	var rows: Array = []
	for row in p.get("bags", []):
		rows.append({"slot": String(row[0]), "id": row[1], "at": row[2], "cells": int(row[4])})
	return {"rows": rows, "cap": int(p.get("cap", 0)), "cap_moved": int(p.get("cap_moved", p.get("cap", 0)))}
#endregion


#region 摆上真实棋盘
## 开局第二页：把这一趟的三只借包摆到推荐位（随身之物已由 [method CharacterDef.shape_board] 钉好）。[param alloc] 发局外 uid。
## 返回摆上的借包；推荐位被占了的那只不摆（留在 [param off] 里让玩家自己放）
static func lay(board: GridInventory, ch: CharacterDef, db: ItemDatabase, alloc: Callable, trip: int, off: Array) -> Array:
	var out: Array = []
	if board == null or not applies(ch) or db == null:
		return out
	board.begin_batch()
	for row in L.plan_of(String(ch.id))["bags"]:
		var d := db.get_def(row[1])
		if d == null:
			continue
		var inst := ItemInstance.new()
		inst.uid = int(alloc.call())
		inst.def = d
		inst.state[KEY] = L.loan_tag(trip, String(row[0]))
		if board.place(inst, row[2], 0):
			out.append(inst)
		else:
			off.append(inst)
	board.end_batch()
	return out


## 真实棋盘抄成 L2-18 的状态。[param rack] = 包架里能换的自有包；[param off] = 这一页卸下的借包
static func state_of(board: GridInventory, ch: CharacterDef, trip: int, rack: Array, off: Array) -> Dictionary:
	var mask: Array = []
	for y in board.size.y:
		for x in board.size.x:
			if board.is_blocked(Vector2i(x, y)):
				mask.append(Vector2i(x, y))
	var s := {"v": 1, "ch": String(ch.id), "trip": trip, "phase": L.PREP, "size": board.size, "mask": mask,
		"bags": [], "off": [], "own": [], "items": [], "hist": [], "own_seen": [], "next": L.LOAN_UID + 1}
	var homes := {}
	var movable := {}
	for f in ch.fixed_items:
		if f != null:
			homes[f.id] = f.origin
			movable[f.id] = f.movable
	var list := board.items()
	list.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	for it in list:
		var inst := it as ItemInstance
		if inst.def.is_bag and not inst.is_pinned():
			var loan := is_loan(inst) and not RackRental.is_rack(inst)     # RACK-01：租来的背架不占借包的槽
			(s["bags"] as Array).append({"uid": inst.uid, "id": inst.def.id, "at": inst.origin, "rot": inst.rotation,
				"slot": slot_of(inst) if loan else OWN_SLOT + str(inst.uid), "kind": L.LOAN if loan else L.OWN,
				"loan": tag_of(inst)})
			if not loan:
				(s["own_seen"] as Array).append(inst.uid)
		elif inst.is_pinned():
			(s["items"] as Array).append({"uid": inst.uid, "id": inst.def.id, "at": inst.origin, "rot": inst.rotation,
				"src": L.PIN, "movable": bool(movable.get(inst.def.id, false)), "home": homes.get(inst.def.id, inst.origin)})
		else:
			(s["items"] as Array).append({"uid": inst.uid, "id": inst.def.id, "at": inst.origin, "rot": inst.rotation,
				"src": L.SRC_OWN, "movable": true})
	for it in rack:
		var inst := it as ItemInstance
		(s["own"] as Array).append({"uid": inst.uid, "id": inst.def.id, "kind": L.OWN})
	for it in off:
		var inst := it as ItemInstance
		(s["off"] as Array).append({"uid": inst.uid, "id": inst.def.id, "slot": slot_of(inst), "kind": L.LOAN,
			"loan": tag_of(inst)})
	return s


## 按状态把同一批实例摆回真实棋盘。[param pool] = uid → 实例（棋盘上的、包架里的、卸下的）。
## 返回 {"to_rack": [自有包实例，离开了棋盘], "from_rack": [uid], "off": [借包实例]}
static func apply(board: GridInventory, s: Dictionary, pool: Dictionary) -> Dictionary:
	var before := {}
	for it in board.items():
		before[(it as ItemInstance).uid] = it
	var on_board := {}
	for list in ["bags", "items"]:
		for e in s[list]:
			on_board[int(e["uid"])] = e
	board.begin_batch()
	for bags_now in [false, true]:     # 先拿下包里的东西，包空了才能拿
		for uid in before:
			var inst: ItemInstance = before[uid]
			if not inst.is_pinned() and inst.def.is_bag == bags_now:
				board.remove(uid)
	for list in ["bags", "items"]:
		for e in s[list]:
			var inst: ItemInstance = pool.get(int(e["uid"]), null)
			if inst == null or inst.is_pinned():
				continue
			board.place(inst, e["at"], int(e["rot"]))
	board.end_batch()
	var to_rack: Array = []
	var from_rack: Array = []
	for uid in before:
		var inst: ItemInstance = before[uid]
		if not on_board.has(uid) and inst.def.is_bag and not is_loan(inst):
			to_rack.append(inst)
	for uid in on_board:
		if not before.has(uid):
			from_rack.append(uid)
	var off: Array = []
	for e in s["off"]:
		var inst: ItemInstance = pool.get(int(e["uid"]), null)
		if inst != null:
			off.append(inst)
	return {"to_rack": to_rack, "from_rack": from_rack, "off": off}
#endregion


#region 一步（换自有、卸下、放回、恢复推荐）
## 走一步。[param op] = swap（args [槽, 自有 uid]）、unload（[槽]）、put_back（[槽]）、restore、preview（[槽]，只看不动）。
## 成了：真实棋盘按结果摆好，离开棋盘的自有包回 [param meta] 的包架，从包架上来的从包架拿下，[param off] 换成新的卸下列表。
## 返回 {"ok", "why", "note"}；拒绝时什么都不动
static func step(board: GridInventory, ch: CharacterDef, meta: MetaState, db: ItemDatabase, off: Array, op: String,
		args: Array = []) -> Dictionary:
	if board == null or not applies(ch) or meta == null or db == null:
		return {"ok": false, "why": L.WHY_NOT_PREP, "note": {}}
	var trip := next_trip(meta, ch)
	var rack := rack_bags(meta)
	var s := state_of(board, ch, trip, rack, off)
	var r: Dictionary
	match op:
		"swap":
			r = L.swap_own(s, db, String(args[0]), int(args[1]))
		"unload":
			r = L.unload(s, db, String(args[0]))
		"put_back":
			r = L.put_back(s, db, String(args[0]))
		"restore":
			r = L.restore(s, db)
		"preview":
			var p := L.unload_preview(s, db, String(args[0]))
			return {"ok": p["ok"], "why": p["why"], "note": {"moves": p["moves"], "stuck": p["stuck"]}}
		_:
			return {"ok": false, "why": L.WHY_NOTHING, "note": {}}
	if not bool(r["ok"]):
		return {"ok": false, "why": String(r["why"]), "note": r["note"]}
	var pool := {}
	for it in board.items():
		pool[(it as ItemInstance).uid] = it
	for it in rack:
		pool[(it as ItemInstance).uid] = it
	for it in off:
		pool[(it as ItemInstance).uid] = it
	var res := apply(board, r["state"], pool)
	for uid in res["from_rack"]:
		if meta.rack.get_item(int(uid)) != null:
			meta.rack.remove(int(uid))
	for inst in res["to_rack"]:
		meta.put_bag(inst)
	off.clear()
	off.append_array(res["off"])
	return {"ok": true, "why": "", "note": r["note"]}


## 包架里的自有包（只这些能原位换）
static func rack_bags(meta: MetaState) -> Array:
	var out: Array = []
	if meta == null or meta.rack == null:
		return out
	for it in meta.rack.items():
		if not is_loan(it as ItemInstance):
			out.append(it)
	return out


## 某个借包槽能换的自有包（包架里同款的第一只；没有 = null）
static func own_for(meta: MetaState, board: GridInventory, slot: String) -> ItemInstance:
	var loan := loan_on(board, slot)
	if loan == null:
		return null
	for it in rack_bags(meta):
		if (it as ItemInstance).def.id == loan.def.id:
			return it
	return null


## 棋盘上这个槽的借包（没有 = null）
static func loan_on(board: GridInventory, slot: String) -> ItemInstance:
	if board == null:
		return null
	for it in board.items():
		var inst := it as ItemInstance
		if is_loan(inst) and slot_of(inst) == slot:
			return inst
	return null


## 棋盘上这个槽现在是什么：{"kind": loan | own | off | "", "inst"}
static func slot_now(board: GridInventory, ch: CharacterDef, off: Array, slot: String) -> Dictionary:
	var inst := loan_on(board, slot)
	if inst != null:
		return {"kind": L.LOAN, "inst": inst}
	# 换上去的自有包站在推荐位上
	var spot := L._plan_spot(String(ch.id), slot) if ch != null else Vector2i(-1, -1)
	for it in board.items():
		var o := it as ItemInstance
		if o.def.is_bag and not is_loan(o) and not o.is_pinned() and o.origin == spot:
			return {"kind": L.OWN, "inst": o}
	for it in off:
		if slot_of(it as ItemInstance) == slot:
			return {"kind": "off", "inst": it}
	return {"kind": "", "inst": null}
#endregion


#region 容量
## 包里现在能放东西的格子（包下面、没被占的；随身之物自己站的底板不算）。{"free", "raw", "used", "per_bag"}
static func room(board: GridInventory, ch: CharacterDef, meta: MetaState, db: ItemDatabase, off: Array) -> Dictionary:
	if board == null or not applies(ch):
		return {"free": 0, "raw": 0, "used": 0, "per_bag": {}}
	var r := L.room(state_of(board, ch, next_trip(meta, ch), [], off), db)
	return {"free": int(r["free"]), "raw": int(r["raw"]), "used": int(r["used"]), "per_bag": r["per_bag"], "real_free": int(r["real_free"])}
#endregion


#region 进阶角色说明
## 进阶角色（安德烈乌斯）选人处的几行：「进阶」、几颗心、这个版本接上了的玩法。不是进阶角色 = 空
static func advanced_lines(ch: CharacterDef) -> Array[String]:
	var out: Array[String] = []
	if ch == null or ch.id != ADVANCED:
		return out
	out.append(tx("advanced"))
	out.append(tx("hearts") % ch.vitality_max)
	for key in ["escape", "slip", "rest", "ransom"]:
		if ResourceLoader.exists(String(ADVANCED_NEEDS[key])):
			var row: Array = ADVANCED_TEXT[key]
			out.append(String(row[1] if UiText.lang == "en" else row[0]))
	return out
#endregion


#region A2 出征记账、离场回收、本体拒绝
## 正式出征这一刻记一趟：这名角色的趟数 +1，留一条 {run, ch, trip, slots}（棋盘上实际带走的借包槽）。
## 同一个 [param run_id] 再来不重记（返回原来那条）；取消准备、反复进出、换章、读档都不走这里，所以不多发。
## 写档失败由出发那一步整份退回（[method GameFlow.begin] 的 before）
static func depart(meta: MetaState, ch: CharacterDef, run_id: String, board: GridInventory) -> Dictionary:
	if meta == null or not applies(ch):
		return {}
	for r in meta.expedition_bags.get("runs", []):
		if run_id != "" and String((r as Dictionary).get("run", "")) == run_id:
			return r
	var slots: Array = []
	if board != null:
		for inst in board.items():
			if is_loan(inst as ItemInstance) and not RackRental.is_rack(inst as ItemInstance):
				slots.append(slot_of(inst as ItemInstance))
	slots.sort()
	var trip := next_trip(meta, ch)
	var rec := {"run": run_id, "ch": String(ch.id), "trip": trip, "slots": slots}
	var d := meta.expedition_bags.duplicate(true)
	var trips: Dictionary = d.get("trips", {})
	trips[String(ch.id)] = trip
	d["trips"] = trips
	var runs: Array = d.get("runs", [])
	runs.append(rec)
	d["runs"] = runs.slice(maxi(0, runs.size() - RUNS_MAX))
	meta.expedition_bags = d
	return rec


## 这一局的出征记录（没有 = 空）
static func record_of(meta: MetaState, run_id: String) -> Dictionary:
	if meta == null or run_id == "":
		return {}
	for r in meta.expedition_bags.get("runs", []):
		if String((r as Dictionary).get("run", "")) == run_id:
			return r
	return {}


## 收回空借包：[param board] 上没装东西的借包拿走（不进包架、仓库、图鉴）。装着东西的留着垫货，等货搬走再收。返回收了几只
static func sweep(board: GridInventory) -> int:
	if board == null:
		return 0
	var n := 0
	for inst in board.items():
		var it := inst as ItemInstance
		if is_loan(it) and not board.is_bag_with_contents(it.uid) and board.remove(it.uid) != null:
			n += 1
	return n


## 战败遗失、补图鉴这类「归玩家」的名单：借包本体去掉，包里的正常物照留（给 P06 遗失包按同一条用）
static func owned_only(items: Array) -> Array:
	return items.filter(func(i: Variant) -> bool: return not is_loan(i as ItemInstance))


## 出售、拆解、加工、交货、托付、变形碰到借包本体时给玩家看的那句（不是借包 = 空）
static func refuse(inst: ItemInstance) -> String:
	return UiText.t("act.loan") if is_loan(inst) else ""
#endregion
