## MOD-164：出征委托快照与任务物品发放（候选，不改 GameFlow / 委托模块 / 委托簿 / 背包与地面 / 奖励 / 局终汇入）。
##
## 原链路：[method GameFlow.commission_snapshot] 在出征时从委托簿挑「接着的、章节对得上、不是纯营地单」的那几份
## （委托簿不露 = 教程没走完或切片、教程章，一份都不带），记 {id, stage, pick, done} 交给 [CommissionModule]；
## [method GameFlow._issue_commission_items] 再按每份当前这一步的 `item` 各新建一件：先 `board.try_add`（可转向），放不下
## `storage.insert` 到地上并记一句提示；**两处都放不下时这件静默丢掉**（既不算已发，也没有提示）。出征写盘失败整局作废、重来会再发一次。
## 这里在外面加：
## - [method snapshot]：逐份给带 / 不带与原因（hidden / tutorial / chapter / camp_only / no_def），带的那几份与原快照逐字一致；
## - [method plan]：按原顺序预演每件落点（board 格位与朝向 / ground / unplaced）与缺定义、步数越界等原因 —— 在棋盘副本上放占位件，
##   不分配 UID（物品编号计数前后不变）；
## - [method issue]：凭据复核后调原发放一次，核实际 = 预演（定义、落点、格位），两处都满的那件报 unplaced、不算已发。
class_name Mod164Start
extends RefCounted

const WHY_HIDDEN := "hidden"
const WHY_TUTORIAL := "tutorial"
const WHY_CHAPTER := "chapter"
const WHY_CAMP_ONLY := "camp_only"
const WHY_NO_DEF := "no_def"
const WHY_NO_ITEM := "no_item"
const WHY_STAGE := "stage_range"
const WHY_ITEM_DEF := "missing_item_def"
const WHY_NO_MODULE := "no_module"
const WHY_STALE := "stale"
const WHY_CHECK := "check"
const WHY_BAD := "bad_request"

const AT_BOARD := "board"
const AT_GROUND := "ground"
const AT_NONE := "unplaced"


## 出征快照逐份：带 / 不带与原因；tracked = 与原 commission_snapshot 同样的列表
static func snapshot(flow: GameFlow, chapter: ChapterDef) -> Dictionary:
	var rows: Array = []
	var tracked: Array = []
	if flow == null or flow.meta == null:
		return {"rows": rows, "tracked": tracked, "why": WHY_BAD}
	var visible := flow.commissions_visible()
	var tut := flow.tutorial_chapters().has(chapter)
	Commissions.active = flow.meta.commissions
	for cid in flow.meta.commissions.taken():
		var d := Commissions.def(cid)
		var why := ""
		if not visible:
			why = WHY_HIDDEN
		elif tut:
			why = WHY_TUTORIAL
		elif d == null:
			why = WHY_NO_DEF
		elif not d.chapters.is_empty() and chapter != null and not d.chapters.has(chapter.id):
			why = WHY_CHAPTER
		elif not d.stages.any(func(st: CommissionStage) -> bool: return st.where != CommissionStage.CAMP):
			why = WHY_CAMP_ONLY
		var e := flow.meta.commissions.entry(cid)
		var row := {"id": String(cid), "stage": int(e.get("stage", 0)), "pick": String(e.get("pick", "")), "done": int(e.get("progress", 0)),
			"take": why == "", "why": why}
		rows.append(row)
		if why == "":
			tracked.append({"id": row["id"], "stage": row["stage"], "pick": row["pick"], "done": row["done"]})
	return {"rows": rows, "tracked": tracked, "why": ""}


## 发放预演（不分配 UID、不动实物）
static func plan(flow: GameFlow, run: RunState) -> Dictionary:
	if flow == null or run == null or flow.items == null:
		return {"why": WHY_BAD, "rows": [], "ticket": {}}
	var mod := CommissionModule.of(run)
	if mod == null:
		return {"why": WHY_NO_MODULE, "rows": [], "ticket": _ticket(run, [])}
	var counter := ItemInstance._next_uid
	var lost: Array = []
	var copy := GridInventory.from_dict(run.board.to_dict(), flow.items, Vector2i.ZERO, lost)
	ItemInstance._next_uid = counter
	var ground_used := 0
	var rows: Array = []
	var k := 0
	for t in mod.tracked:
		k += 1
		var row := {"id": String(t["id"]), "stage": int(t["stage"]), "item": "", "at": AT_NONE, "why": ""}
		var d := Commissions.def(StringName(String(t["id"])))
		var s := int(t["stage"])
		if d == null:
			row["why"] = WHY_NO_DEF
		elif s < 0 or s >= d.stages.size():
			row["why"] = WHY_STAGE
		elif d.stages[s].item == &"":
			row["why"] = WHY_NO_ITEM
		else:
			row["item"] = String(d.stages[s].item)
			var def := flow.items.get_def(d.stages[s].item)
			if def == null:
				row["why"] = WHY_ITEM_DEF
			else:
				var probe := ItemInstance.new()
				probe.def = def
				probe.uid = -k
				if copy != null and copy.try_add(probe, true):
					row["at"] = AT_BOARD
					row["origin"] = [probe.origin.x, probe.origin.y]
					row["rotation"] = probe.rotation
				elif run.storage != null and run.storage.can_admit(def) and run.storage.room_for(ground_used + 1):
					row["at"] = AT_GROUND
					ground_used += 1
				else:
					row["at"] = AT_NONE
		rows.append(row)
	return {"why": "", "rows": rows, "ticket": _ticket(run, rows), "uid_counter_kept": ItemInstance._next_uid == counter}


static func _ticket(run: RunState, rows: Array) -> Dictionary:
	var lay: Array = []
	for raw in run.board.items():
		var inst := raw as ItemInstance
		lay.append([inst.uid, String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
	lay.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	var ground: Array = []
	if run.storage != null:
		for raw in run.storage.items():
			ground.append((raw as ItemInstance).uid)
	ground.sort()
	return {"stamp": str(hash(JSON.stringify([run.run_id, lay, ground, run.storage.capacity if run.storage != null else 0, rows])))}


## 原发放一次 + 核对。note_sink：宿主的提示列表（原发放往里加「放在地上」）
static func issue(flow: GameFlow, run: RunState, ticket: Dictionary) -> Dictionary:
	if flow == null or run == null or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD}
	var p := plan(flow, run)
	if String((p["ticket"] as Dictionary)["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "plan": p}
	var board_before := {}
	for raw in run.board.items():
		board_before[(raw as ItemInstance).uid] = true
	var ground_before := {}
	if run.storage != null:
		for raw in run.storage.items():
			ground_before[(raw as ItemInstance).uid] = true
	var notes_before := flow._notes.size()
	flow._issue_commission_items(run)
	var new_board: Array = []
	for raw in run.board.items():
		if not board_before.has((raw as ItemInstance).uid):
			new_board.append(raw)
	new_board.sort_custom(func(a, b): return (a as ItemInstance).uid < (b as ItemInstance).uid)
	var new_ground: Array = []
	if run.storage != null:
		for raw in run.storage.items():
			if not ground_before.has((raw as ItemInstance).uid):
				new_ground.append(raw)
	new_ground.sort_custom(func(a, b): return (a as ItemInstance).uid < (b as ItemInstance).uid)
	var bad: Array = []
	var got: Array = []
	var bi := 0
	var gi := 0
	for r in p["rows"]:
		var row: Dictionary = (r as Dictionary).duplicate()
		match String(row["at"]):
			AT_BOARD:
				var inst: ItemInstance = new_board[bi] if bi < new_board.size() else null
				bi += 1
				if inst == null or String(inst.def.id) != String(row["item"]) or [inst.origin.x, inst.origin.y] != row["origin"] or inst.rotation != int(row["rotation"]):
					bad.append({"id": row["id"], "field": "board"})
				else:
					row["uid"] = inst.uid
			AT_GROUND:
				var inst2: ItemInstance = new_ground[gi] if gi < new_ground.size() else null
				gi += 1
				if inst2 == null or String(inst2.def.id) != String(row["item"]):
					bad.append({"id": row["id"], "field": "ground"})
				else:
					row["uid"] = inst2.uid
		got.append(row)
	if bi != new_board.size() or gi != new_ground.size():
		bad.append({"field": "extra_items", "board": new_board.size(), "ground": new_ground.size()})
	var unplaced: Array = []
	for row in got:
		if String(row["at"]) == AT_NONE and String(row["why"]) == "":
			unplaced.append(row["id"])
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "rows": got, "issued": new_board.size() + new_ground.size(),
		"on_board": new_board.size(), "on_ground": new_ground.size(), "unplaced": unplaced, "notes": flow._notes.size() - notes_before}
	if not bad.is_empty():
		res["check"] = bad
	return res
