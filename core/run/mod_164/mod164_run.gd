## MOD-164 候选接线：出征时按局发一次任务物品；同一局（run_id）再进来 = 回放、不再给付；回执随本层存档。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod164Run
extends RefCounted

const BOOK_MAX := 16

const HOST_POINTS := {
	"snapshot": "GameFlow.begin module inputs: CommissionModule tracked = Mod164Start.snapshot(flow, chapter).tracked (same list as commission_snapshot, with per-commission reasons for the departure screen)",
	"issue": "GameFlow.begin after _adopt: Mod164Run.issue(flow, run) instead of _issue_commission_items; unplaced rows get a notice instead of vanishing",
	"save": "run save: to_dict under key mod164 (issued receipts per run_id); continue_run never issues again",
}

var book: Dictionary = {}
var order: Array = []


static func attach(saved: Variant = null) -> Mod164Run:
	var m := Mod164Run.new()
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod164Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


func issue(flow: GameFlow, run: RunState) -> Dictionary:
	if run == null or run.run_id == "":
		return {"ok": false, "why": Mod164Start.WHY_BAD}
	if book.has(run.run_id):
		var rec: Dictionary = (book[run.run_id] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var p := Mod164Start.plan(flow, run)
	if String(p["why"]) != "":
		return {"ok": false, "why": p["why"]}
	var res := Mod164Start.issue(flow, run, p["ticket"])
	if String(res.get("why", "")) != Mod164Start.WHY_STALE:
		book[run.run_id] = res.duplicate(true)
		order.append(run.run_id)
		while order.size() > BOOK_MAX:
			book.erase(order.pop_front())
	return res


func to_dict() -> Dictionary:
	return {"book": book.duplicate(true), "order": order.duplicate()}


static func _norm(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)) and absf(v) < 1e15:
		return int(v)
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = _norm(v[k])
		return o
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_norm(x))
		return a
	return v
