## MOD-145：猎手打断后恢复原抵达。原 RunState（has_pending_arrival / has_held_after_hunter / resume_arrival）、
## MapTravel（held / finish_arrival / cancel_arrival）、HunterSystem 一律只读。
##
## - 挂起抵达与挂起选项分开：旅程挂着进点 = arrival；只有 events.held_option = option（交原 resume_held_option，本卡不接）。
## - watch() 之后每走完一步（RunState.stepped）看旅程挂没挂：挂了按「存档|本趟移动序次（history 长度）|目标点|首次」记一条；
##   驱逐取消（MapTravel.arrival_cancelled）把那一条标成 cancelled。
## - look() 只读：挂着哪一条、能不能接（原条件：没结束、在图上、没有待选 / 待打 / 求饶），不调原方法。
## - resume(req)：同号同条 = replay；号换条 = req_reused；走的那一下里再调 = busy；没挂 = none（选项挂着 = option，
##   上一条被驱逐取消 = cancelled）；人不在目标点或之后又走过 = moved；结束 = over；还有待选 / 待打 = pending；
##   过了才只调一次原 resume_arrival。回执：时钟、位置、移动序次、钱、体力、猎手位置与冷却前后（必须不变），进点次数、首访、点走过前后。
class_name Mod145Arrival
extends RefCounted

const X_NONE := "mod145:none"
const X_OPTION := "mod145:option"
const X_CANCELLED := "mod145:cancelled"
const X_MOVED := "mod145:moved"
const X_OVER := "mod145:over"
const X_PENDING := "mod145:pending"
const X_REFUSED := "mod145:refused"
const X_REPLAY := "mod145:replay"
const X_REQ_REUSED := "mod145:req_reused"
const X_BUSY := "mod145:busy"

var run: RunState = null
var save_id: String = ""
var book: Dictionary = {}
var _busy: bool = false
var _moved: Array = []


static func fresh_book() -> Dictionary:
	return {"holds": {}, "reqs": {}, "last": ""}


func _init(p_run: RunState, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	save_id = p_save
	book = p_book if not p_book.is_empty() else fresh_book()


func watch() -> void:
	if not run.stepped.is_connected(_on_stepped):
		run.stepped.connect(_on_stepped)
	if not run.travel.arrival_cancelled.is_connected(_on_cancelled):
		run.travel.arrival_cancelled.connect(_on_cancelled)
	if not run.travel.moved.is_connected(_on_moved):
		run.travel.moved.connect(_on_moved)
	_on_stepped(run.travel.current_id, &"watch")     # 读档后挂着的那条接上


func unwatch() -> void:
	for pair in [[run.stepped, _on_stepped], [run.travel.arrival_cancelled, _on_cancelled], [run.travel.moved, _on_moved]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])


## 挂着的那条的键；没挂 = 空
func key_now() -> String:
	var h := run.travel.held
	if h.is_empty():
		return ""
	var intent: MoveIntent = h["intent"]
	return "%s|%d|%d|%s" % [save_id, run.travel.history.size(), intent.to_id, bool(h["first"])]


func _on_stepped(_id: int, _why: StringName) -> void:
	var k := key_now()
	if k == "" or (book["holds"] as Dictionary).has(k):
		return
	var intent: MoveIntent = run.travel.held["intent"]
	(book["holds"] as Dictionary)[k] = {"to": intent.to_id, "from": intent.from_id, "first": bool(run.travel.held["first"]),
		"seq": run.travel.history.size(), "clock": run.travel.clock.total, "state": "held"}
	book["last"] = k


func _on_cancelled(_i: MoveIntent, _first: bool) -> void:
	var k := String(book["last"])
	if k != "" and (book["holds"] as Dictionary).has(k) and String(book["holds"][k]["state"]) == "held":
		book["holds"][k]["state"] = "cancelled"


func _on_moved(i: MoveIntent, first: bool) -> void:
	_moved.append([i.to_id, first])


func _hunters() -> Array:
	var hs := run.hunters
	if hs == null:
		return []
	return hs.hunters.map(func(h: Hunter) -> Array: return [h.uid, h.node_id, h.cooldown, h.alive])


func facts() -> Dictionary:
	var at := run.travel.current_id
	return {"clock": run.travel.clock.total, "at": at, "seq": run.travel.history.size(), "coins": run.wallet.balance if run.wallet != null else 0,
		"vit": run.vitality.current if run.vitality != null else 0, "hunters": _hunters(),
		"visited": run.map.get_node(at).is_visited() if run.map.has_node(at) else false, "holding": run.travel.is_holding(),
		"option": not run.events.held_option.is_empty()}


## 只读：挂着哪条、原条件下能不能接
func look() -> Dictionary:
	var k := key_now()
	var ev := run.events
	var why := ""
	if k == "":
		why = X_OPTION if not ev.held_option.is_empty() else X_NONE
		var last := String(book["last"])
		if why == X_NONE and last != "" and String((book["holds"] as Dictionary).get(last, {}).get("state", "")) == "cancelled":
			why = X_CANCELLED
	elif run.is_over():
		why = X_OVER
	elif not ev.pending.is_empty() or not ev.pending_battle.is_empty() or not ev.pending_ransom.is_empty():
		why = X_PENDING
	else:
		var rec: Dictionary = (book["holds"] as Dictionary).get(k, {})
		var intent: MoveIntent = run.travel.held["intent"]
		if rec.is_empty() or run.travel.current_id != intent.to_id or int(rec["seq"]) != run.travel.history.size():
			why = X_MOVED
	return {"why": why, "key": k, "hold": (book["holds"] as Dictionary).get(k, {}), "facts": facts()}


func resume(req: String) -> Dictionary:
	var reqs: Dictionary = book["reqs"]
	if reqs.has(req):
		var old: Dictionary = reqs[req]
		var k0 := key_now()
		if k0 == "" or k0 == String(old.get("key", "")):
			return {"ok": true, "why": X_REPLAY, "receipt": old}
		return {"ok": false, "why": X_REQ_REUSED}
	if _busy:
		return {"ok": false, "why": X_BUSY}
	var v := look()
	if String(v["why"]) != "":
		return {"ok": false, "why": v["why"]}
	var k := String(v["key"])
	var rec: Dictionary = v["hold"]
	var to := int(rec["to"])
	var before := facts()
	var node_before := run.map.get_node(to).is_visited()
	_busy = true
	_moved.clear()
	var ok := run.resume_arrival()
	_busy = false
	if not ok:
		return {"ok": false, "why": X_REFUSED}
	var after := facts()
	rec["state"] = "resumed"
	var rc := {"req": req, "save": save_id, "key": k, "to": to, "first": rec["first"], "entered": _moved.duplicate(),
		"visited_before": node_before, "visited_after": run.map.get_node(to).is_visited(), "before": before, "after": after,
		"same_walk": [before["clock"], before["at"], before["seq"], before["coins"], before["hunters"]] == [after["clock"], after["at"], after["seq"], after["coins"], after["hunters"]]}
	reqs[req] = rc
	return {"ok": true, "why": "", "receipt": rc}
