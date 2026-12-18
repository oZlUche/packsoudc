## MOD-132 候选接线：一局的篝火烤肉。预览只读；确认带请求号走一次（同号只回放回执，不再烤）；回执随本层存档。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。
class_name Mod132Run
extends RefCounted

const KEY := "mod132"
const BOOK_MAX := 32

const HOST_POINTS := {
	"look": "InventoryPanel roast / roast-all buttons at a rest node: show Mod132Roast.look before acting (fire, raw UIDs, skipped + why, product, landing)",
	"roast": "the same buttons on confirm: Mod132Run.roast(rid, ticket) instead of calling Roast.roast_on_board / roast_all_on_board directly",
	"save": "run save: to_dict under key mod132 next to the run; load via Mod132Run.attach(run, saved)",
}

var run: RunState = null
var book: Dictionary = {}
var order: Array = []


static func attach(p_run: RunState, saved: Variant = null) -> Mod132Run:
	var m := Mod132Run.new()
	m.run = p_run
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod132Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


func look(uids: Array = []) -> Dictionary:
	return Mod132Roast.look(run, uids)


## 确认。stale / 拒绝不记账（重开后可再试）；烤了（含核对不符）记账，同号只回放
func roast(rid: String, ticket: Dictionary) -> Dictionary:
	if rid == "":
		return {"ok": false, "why": Mod132Roast.WHY_BAD}
	if book.has(rid):
		var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var res := Mod132Roast.roast(run, ticket)
	if bool(res.get("ok", false)) or String(res.get("why", "")) == Mod132Roast.WHY_CHECK:
		book[rid] = res.duplicate(true)
		order.append(rid)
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
