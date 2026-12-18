## MOD-105：备饭与出发共用一次提交。出发协调接口：先在真实食堂的副本上验单（照单把锅摆好、吃掉、记上次），
## 出发方接下这一锅的效果并回执成功后，才把同一份操作交给真实食堂、记账、写盘；任何一步不成就整份撤回：
## 原料留着、出发方撤掉未付的效果。请求号 = 存档|趟号|方案摘要：同号重放回原结果，同趟换一份饭拒绝。
##
## 出发方 recv（宿主给的可控回调，不改正式 begin）：
##   "ready": Callable(ticket) -> bool          接收方还能不能收（不可用 / 过期 = false）
##   "depart": Callable(effect, ticket) -> {ok, trip}   出发；effect = 本趟这一锅（空 = 空腹）
##   "revoke": Callable(effect, ticket) -> void  提交没成时撤掉刚给的效果
## writer：Callable() -> bool，默认 flow.save_meta
class_name Mod105Launch
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const R := preload("res://core/meta/mod_05/mod05_camp_rules.gd")
const M := preload("res://core/run/mod_98/mod98_meal.gd")

const X_OK := ""
const X_BAD := "bad"
const X_DONE := "done"               # 同号请求已交过：回原结果，不再吃
const X_TRIP_TAKEN := "trip_taken"   # 这一趟已交过另一份饭
const X_SAVE := "save"               # 不是这个存档的单
const X_STALE := "stale"             # 报价后锅、菜单、设施或开关变了：重新报价
const X_SHORT := "short"             # 副本上照格摆缺料
const X_RECEIVER := "receiver"       # 接收方不可用或过期：原料留着，可重新报价或空腹出发
const X_FAILED := "failed"           # 出发失败
const X_TRIP := "trip"               # 回执不是这一趟
const X_WRITE := "write"             # 写盘失败：食堂退回、效果撤回


static func fresh_book() -> Dictionary:
	return {"v": 1, "reqs": {}, "trips": {}}


static func request_id(save: String, trip: String, digest: String) -> String:
	return "%s|%s|%s" % [save, trip, digest]


## 报价（只读）。[param hungry] = 沿原规则空腹出发（不吃这锅；锅留着）
static func quote(flow: GameFlow, snap: Dictionary, chapter: ChapterDef, save: String, trip: String, hungry: bool = false) -> Dictionary:
	var t := M.quote(flow, snap, chapter, trip)
	if hungry:
		var plan := R.depart_meal(snap, {"canteen_open": flow.canteen_open(), "tutorial": bool(t["tutorial"]), "has_meal": false, "cells_mode": false})
		t["has_meal"] = false
		t["meal"] = {}
		t["cells"] = []
		t["ops"] = Array(plan["ops"])
		t["why"] = String(plan["why"])
		t["digest"] = M.digest(flow, snap, chapter)
	t["hungry"] = hungry
	t["save"] = save
	t["req"] = request_id(save, trip, String(t["digest"]) + ("|h" if hungry else ""))
	return t


## 出发前复核（只读）：单仍对
static func verify_ok(flow: GameFlow, snap: Dictionary, chapter: ChapterDef, ticket: Dictionary) -> bool:
	return M.verify(flow, snap, chapter, ticket) == M.X_OK


## 在副本上照单执行（只读真实食堂）：{why, canteen, ops, effect}
static func stage(flow: GameFlow, ticket: Dictionary) -> Dictionary:
	var copy := Canteen.from_dict(JSON.parse_string(JSON.stringify(flow.meta.canteen.to_dict())), flow.items)
	var gaps := _run_ops(copy, ticket)
	if not gaps.is_empty():
		return {"why": X_SHORT, "canteen": {}, "ops": [], "effect": {}}
	return {"why": X_OK, "canteen": copy.to_dict(), "ops": Array(ticket["ops"]), "effect": (ticket["meal"] as Dictionary).duplicate(true)}


## 一次提交：{ok, why, book, ops, effect, receipt}
static func launch(flow: GameFlow, snap: Dictionary, chapter: ChapterDef, save: String, book0: Dictionary, ticket: Dictionary,
		recv: Dictionary, writer: Callable = Callable()) -> Dictionary:
	var req := String(ticket.get("req", ""))
	var trip := String(ticket.get("trip", ""))
	if req == "" or trip == "" or flow == null:
		return _no(X_BAD, book0)
	var reqs: Dictionary = book0["reqs"]
	if reqs.has(req):
		var old: Dictionary = reqs[req]
		return {"ok": false, "why": X_DONE, "book": book0, "ops": (old["ops"] as Array).duplicate(), "effect": {}, "receipt": old.duplicate(true)}
	if (book0["trips"] as Dictionary).has(trip):
		return _no(X_TRIP_TAKEN, book0)
	if String(ticket.get("save", "")) != save:
		return _no(X_SAVE, book0)
	if M.verify(flow, snap, chapter, ticket) != M.X_OK:
		return _no(X_STALE, book0)
	var staged := stage(flow, ticket)
	if String(staged["why"]) != X_OK:
		return _no(String(staged["why"]), book0)
	var ready: Callable = recv.get("ready", Callable())
	var depart: Callable = recv.get("depart", Callable())
	var revoke: Callable = recv.get("revoke", Callable())
	if not ready.is_valid() or not depart.is_valid() or not bool(ready.call(ticket)):
		return _no(X_RECEIVER, book0)
	var effect: Dictionary = staged["effect"]
	var got: Variant = depart.call(effect, ticket)
	var r: Dictionary = got if got is Dictionary else {}
	if not bool(r.get("ok", false)):
		return _no(X_FAILED, book0)
	var undo := func() -> void:
		if revoke.is_valid():
			revoke.call(effect, ticket)
	if String(r.get("trip", "")) != trip:
		undo.call()
		return _no(X_TRIP, book0)
	# 出发回调期间开关或锅变了：撤回
	if M.verify(flow, snap, chapter, ticket) != M.X_OK:
		undo.call()
		return _no(X_STALE, book0)
	var backup := flow.meta.canteen.to_dict()
	_run_ops(flow.meta.canteen, ticket)
	var receipt := {"req": req, "trip": trip, "save": save, "ops": Array(ticket["ops"]), "meal": int(effect.get("count", 0)),
		"effect": JSON.stringify(effect).sha256_text()}
	var book := book0.duplicate(true)
	(book["reqs"] as Dictionary)[req] = receipt
	(book["trips"] as Dictionary)[trip] = req
	var w: Callable = writer if writer.is_valid() else flow.save_meta
	if not bool(w.call()):
		flow.meta.canteen = Canteen.from_dict(JSON.parse_string(JSON.stringify(backup)), flow.items)
		undo.call()
		return _no(X_WRITE, book0)
	return {"ok": true, "why": X_OK, "book": book, "ops": Array(ticket["ops"]), "effect": effect, "receipt": receipt}


static func _no(why: String, book: Dictionary) -> Dictionary:
	return {"ok": false, "why": why, "book": book, "ops": [], "effect": {}, "receipt": {}}


## 同 [method Mod05CampHost.depart_meal] 的四步（含照格摆后的菜单标记），作用在给定食堂上。返回缺料格
static func _run_ops(c: Canteen, ticket: Dictionary) -> Array:
	var gaps: Array = []
	for op in ticket["ops"]:
		match String(op):
			"load_cells":
				gaps = c.load_cells(ticket["cells"])
				c.active = c.menu_index(String(ticket["menu"])) if String(ticket["menu"]) != "" else -1
			"record_eaten":
				c.record_eaten()
			"clear_last":
				c.last.clear()
			"clear_pot":
				c.pot.clear()
				c.eaten = false
	return gaps
