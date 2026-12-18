## MOD-164 候选接线：出征时按局发一次任务物品；同一局（run_id）再进来 = 回放、不再给付；回执随本层存档。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod164Run
extends RefCounted

const BOOK_MAX := 16

const HOST_POINTS := {
	"snapshot": "GameFlow.begin module inputs: CommissionModule tracked = Mod164Start.snapshot(flow, chapter).tracked (same list as commission_snapshot, with per-commission reasons for the departure screen)",
	"issue": "GameFlow.begin after _adopt: Mod164Run.issue(flow, run) instead of _issue_commission_items; receipts per slot@run (rows slot@run@commission@stage#n); unplaced rows get a not-received notice, stage unchanged, next run re-judged",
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
	var bk := key_of(flow, run)
	if book.has(bk):
		var rec: Dictionary = (book[bk] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var p := Mod164Start.plan(flow, run)
	if String(p["why"]) != "":
		return {"ok": false, "why": p["why"]}
	var res := Mod164Start.issue(flow, run, p["ticket"])
	var seen := {}
	for row in res.get("rows", []):
		var base := "%s@%s@%d" % [bk, String(row["id"]), int(row["stage"])]
		seen[base] = int(seen.get(base, 0)) + 1
		row["key"] = "%s#%d" % [base, seen[base]]     # 档位@局@委托@阶段#同定义第几单
	if String(res.get("why", "")) != Mod164Start.WHY_STALE:
		book[bk] = res.duplicate(true)
		order.append(bk)
		while order.size() > BOOK_MAX:
			book.erase(order.pop_front())
	return res


## 档位@局：同一档同一局再进来 = 回放；未安置的不算已发、委托阶段不动，下一局按当时资格重判
static func key_of(flow: GameFlow, run: RunState) -> String:
	return "%d@%s" % [flow.slot if flow != null else 0, run.run_id]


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
