## MOD-181：旧委托暂缓与放弃的独立提交。
## look = 在隔离副本上走原 Commissions.pause / abandon，列只读影响清单（改前、改后、钉位、纸条、手上单数）并发凭据；
## confirm = 复核凭据（档、委托、当前阶段）→ 原 GameFlow.pause_commission / abandon_commission 一次 → 按清单核对 → 落盘失败回退本次变动。
## 委托键（camp.commissions，MOD-05 OFF_KEEP）关或坏值：旧单的暂缓、放弃照常（合法旧单操作），原入口本就不补位、不自动接、不推进。
class_name Mod181Exit
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")

const PAUSE := "pause"
const ABANDON := "abandon"
const OPS: Array[String] = [PAUSE, ABANDON]

const WHY_NO_FLOW := "mod181:no_flow"
const WHY_BAD_OP := "mod181:bad_op"
const WHY_UNKNOWN := "mod181:unknown_commission"
const WHY_NOT_HELD := "mod181:not_held"          # 没接 / 已办成 / 已结案
const WHY_STORY := "mod181:story"                # 剧情单不暂缓、不放弃
const WHY_NOTE_PAUSE := "mod181:note_no_pause"   # 纸条不暂缓
const WHY_ALREADY := "mod181:already_paused"
const WHY_READ_ONLY := "mod181:read_only_slot"
const WHY_STALE := "mod181:stale"
const WHY_BAD_TICKET := "mod181:bad_ticket"
const WHY_WRITE_FAILED := "mod181:write_failed"
const WHY_WRITE_UNKNOWN := "mod181:write_unknown"     # 盘上既不是改前也不是这次的结果：先对账，不回退
const WHY_CHECK := "mod181:check"


## 委托键当前状态：on / off / invalid（坏值只停本项；本卡两种操作是旧单合法操作，三种状态都放行）
static func switch_of(flow: GameFlow) -> Dictionary:
	var snap := flow.camp_snapshot()
	var row: Dictionary = (snap.get("keys", {}) as Dictionary).get(K.COMMISSIONS, {})
	var raw: Variant = flow.module_switches.get(K.COMMISSIONS, null)
	var state := "on" if K.on(snap, K.COMMISSIONS) else "off"
	if raw != null and not (raw is bool):
		state = "invalid"
	return {"state": state, "why": String(row.get("why", "")), "allow": true}


static func _entry_of(book: CommissionBook, id: String) -> Dictionary:
	var e: Dictionary = book.entries.get(id, {})
	return {} if e.is_empty() else {"state": String(e.get("state", "")), "stage": int(e.get("stage", 0)),
		"progress": int(e.get("progress", 0)), "times": int(e.get("times", 0)), "pick": String(e.get("pick", "")),
		"seq": int(e.get("seq", 0)), "keys": (e.get("keys", []) as Array).size()}


static func _book_view(book: CommissionBook, id: String) -> Dictionary:
	return {"entry": _entry_of(book, id), "pin": book.pins.find(id), "note": book.notes.has(id),
		"taken": book.taken().size(), "in_hand": book.in_hand().size(), "posted": NoticeBoard.posted(book).size(),
		"pins": book.pins.duplicate(), "rep": JSON.stringify(book.to_dict()["rep"]), "receipts": book.receipts.size(),
		"grants": JSON.stringify(book.to_dict()["grants"]), "signed": JSON.stringify(book.to_dict()["signed"])}


## 原规则为什么不放行（与原 Commissions.pause / abandon 的判断同序；只为给玩家原因，放行与否仍以副本实跑为准）
static func _why(book: CommissionBook, id: StringName, op: String) -> String:
	var st := book.state_of(id)
	var d := Commissions.def(id)
	if d == null and st == "":
		return WHY_UNKNOWN
	if op == PAUSE:
		if st == CommissionBook.PAUSED:
			return WHY_ALREADY
		if st != CommissionBook.TAKEN:
			return WHY_NOT_HELD
		if Commissions.is_story(d):
			return WHY_STORY
		if NoticeBoard.is_note(id):
			return WHY_NOTE_PAUSE
		return ""
	if st != CommissionBook.TAKEN and st != CommissionBook.PAUSED:
		return WHY_NOT_HELD
	if Commissions.is_story(d):
		return WHY_STORY
	return ""


## 委托页该不该出这两个键：剧情、纸条不出不可用的暂缓（Codex 答复），普通模板单按原资格；放弃只看原资格
static func buttons(flow: GameFlow, id: StringName) -> Dictionary:
	if flow == null or flow.meta == null:
		return {"pause": false, "abandon": false}
	var d := Commissions.def(id)
	var never_pause := Commissions.is_story(d) or NoticeBoard.is_note(id)
	return {"pause": not never_pause and bool(look(flow, id, PAUSE)["ok"]), "abandon": bool(look(flow, id, ABANDON)["ok"])}


## 隔离副本：走原规则一次，Commissions.active 用完还原
static func _simulate(flow: GameFlow, id: StringName, op: String) -> Dictionary:
	var prev: CommissionBook = Commissions.active
	var copy := CommissionBook.from_dict(flow.meta.commissions.to_dict())
	Commissions.active = copy
	var before := _book_view(copy, String(id))
	var why := _why(copy, id, op)
	var ok := Commissions.pause(copy, id) if op == PAUSE else Commissions.abandon(copy, id)
	var after := _book_view(copy, String(id))
	Commissions.active = prev
	if ok:
		why = ""
	elif why == "":
		why = WHY_NOT_HELD
	return {"ok": ok, "why": why, "before": before, "after": after}


static func meta_file(flow: GameFlow) -> String:
	return FileAccess.get_file_as_string(flow.meta_path) if FileAccess.file_exists(flow.meta_path) else ""


## 凭据：档（路径 + 局外实例）+ 委托 + 当前阶段（状态/步/进度/接单序/完成次数/选的）+ 钉位 + 操作
static func _stamp(flow: GameFlow, id: StringName, op: String) -> String:
	var book := flow.meta.commissions
	var e := _entry_of(book, String(id))
	return "%s@%d@%s@%s@%s@%d@%s" % [flow.meta_path, flow.meta.get_instance_id(), String(id), op,
		JSON.stringify(e), book.pins.find(String(id)), "w" if flow.writable() else "r"]


## 只读影响清单
static func look(flow: GameFlow, id: StringName, op: String) -> Dictionary:
	if flow == null or flow.meta == null:
		return {"ok": false, "why": WHY_NO_FLOW}
	if not OPS.has(op):
		return {"ok": false, "why": WHY_BAD_OP}
	var sw := switch_of(flow)
	var sim := _simulate(flow, id, op)
	var why := String(sim["why"])
	if bool(sim["ok"]) and not flow.writable():
		why = WHY_READ_ONLY
	var b: Dictionary = sim["before"]
	var a: Dictionary = sim["after"]
	var rows: Array = []
	if why == "":
		var ea: Dictionary = a["entry"]
		rows.append({"what": "state", "from": (b["entry"] as Dictionary).get("state", ""), "to": ea.get("state", "") if not ea.is_empty() else "(gone)"})
		if op == ABANDON:
			rows.append({"what": "progress", "from": "%d/%d" % [int((b["entry"] as Dictionary).get("stage", 0)), int((b["entry"] as Dictionary).get("progress", 0))], "to": "cleared"})
			rows.append({"what": "times", "from": int((b["entry"] as Dictionary).get("times", 0)), "to": int(ea.get("times", 0))})
		if bool(b["note"]) != bool(a["note"]):
			rows.append({"what": "note", "from": "kept", "to": "discarded (not back on board)"})
		rows.append({"what": "in_hand", "from": b["in_hand"], "to": a["in_hand"]})
		rows.append({"what": "posted", "from": b["posted"], "to": a["posted"]})
	return {"ok": why == "", "why": why, "id": String(id), "op": op, "switch": sw, "rows": rows,
		"before": b, "after": a, "no_refill": true, "no_reward": true,
		"ticket": {"id": String(id), "op": op, "stamp": _stamp(flow, id, op)}}


## 这一次动到的三处：本条、它的纸条、它的钉位（深拷）
static func _touched(book: CommissionBook, id: String) -> Dictionary:
	var out := {"entry": null, "note": null, "pins": book.pins.duplicate()}
	if book.entries.has(id):
		out["entry"] = (book.entries[id] as Dictionary).duplicate(true)
	if book.notes.has(id):
		out["note"] = (book.notes[id] as Dictionary).duplicate(true)
	return out


## 只撤本次：把这一条、它的纸条、它占过的钉位放回改前；簿上别的写入不动
static func _revert(book: CommissionBook, id: String, before: Dictionary) -> void:
	if before["entry"] == null:
		book.entries.erase(id)
	else:
		book.entries[id] = (before["entry"] as Dictionary).duplicate(true)
	if before["note"] == null:
		book.notes.erase(id)
	else:
		book.notes[id] = (before["note"] as Dictionary).duplicate(true)
	var pins: Array = before["pins"]
	for i in pins.size():
		if String(pins[i]) == id and i < book.pins.size() and String(book.pins[i]) == "":
			book.pins[i] = id


## 对账：盘上这一条是改前、改后还是都不是（unknown）
static func reconcile(flow: GameFlow, id: String, before_view: Dictionary, after_view: Dictionary) -> String:
	var text := meta_file(flow)
	var json := JSON.new()
	if text == "" or json.parse(text) != OK or not (json.data is Dictionary):
		return "unknown"
	var parsed: Dictionary = json.data
	var prev: CommissionBook = Commissions.active
	var disk := CommissionBook.from_dict((parsed as Dictionary).get("commissions", {}))
	Commissions.active = prev
	var v := _book_view(disk, id)
	var keys := ["entry", "note", "pins"]
	var same_after := keys.all(func(k: String) -> bool: return JSON.stringify(v[k]) == JSON.stringify(after_view[k]))
	var same_before := keys.all(func(k: String) -> bool: return JSON.stringify(v[k]) == JSON.stringify(before_view[k]))
	if same_after:
		return "after"
	if same_before:
		return "before"
	return "unknown"


## 提交：复核 → 原入口一次 → 核对 → 落盘失败回退
static func confirm(flow: GameFlow, ticket: Dictionary) -> Dictionary:
	if flow == null or flow.meta == null:
		return {"ok": false, "why": WHY_NO_FLOW, "calls": 0}
	if not (ticket.get("stamp", null) is String) or not OPS.has(String(ticket.get("op", ""))):
		return {"ok": false, "why": WHY_BAD_TICKET, "calls": 0}
	var id := StringName(String(ticket["id"]))
	var op := String(ticket["op"])
	if _stamp(flow, id, op) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "calls": 0, "wrote": false}
	var lk := look(flow, id, op)
	if not bool(lk["ok"]):
		return {"ok": false, "why": lk["why"], "calls": 0, "wrote": false}
	var book := flow.meta.commissions
	var touched := _touched(book, String(id))
	var funds := flow.meta.funds
	var file_before := meta_file(flow)
	var done := flow.pause_commission(id) if op == PAUSE else flow.abandon_commission(id)
	var file_after := meta_file(flow)
	var saved := file_after != "" and file_after == MetaSave.to_text(flow.meta)
	var now := _book_view(flow.meta.commissions, String(id))
	var want: Dictionary = lk["after"]
	var bad: Array = []
	if not done:
		bad.append({"field": "done", "got": false})
	for f in ["entry", "pin", "note", "taken", "in_hand", "posted", "pins", "rep", "receipts", "grants", "signed"]:
		if JSON.stringify(now[f]) != JSON.stringify(want[f]):
			bad.append({"field": f, "want": want[f], "got": now[f]})
	if flow.meta.funds != funds:
		bad.append({"field": "funds", "want": funds, "got": flow.meta.funds})
	var reconciled := ""
	if done and not saved:
		# 写入不明先对账：盘上没动 / 是改前 = 没写成，只撤本次；盘上已是这次的结果 = 写成；都不是 = 不回退，报 unknown
		reconciled = "before" if file_after == file_before else reconcile(flow, String(id), lk["before"], want)
		if reconciled == "after":
			saved = true
		elif reconciled == "before":
			_revert(flow.meta.commissions, String(id), touched)
			flow.meta.changed.emit()
			return {"ok": false, "why": WHY_WRITE_FAILED, "calls": 1, "wrote": false, "rolled_back": true,
				"file_same": meta_file(flow) == file_before}
		else:
			return {"ok": false, "why": WHY_WRITE_UNKNOWN, "calls": 1, "wrote": false, "rolled_back": false, "reconcile": reconciled}
	if not bad.is_empty():
		return {"ok": false, "why": WHY_CHECK, "calls": 1, "wrote": saved, "bad": bad}
	return {"ok": true, "why": "", "calls": 1, "wrote": saved, "reconciled": reconciled, "id": String(id), "op": op,
		"entry": now["entry"], "switch": lk["switch"]["state"]}
