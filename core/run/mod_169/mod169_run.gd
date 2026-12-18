## MOD-169 候选接线：仓库面板「一键置入」改走本层（预演 → 原 store_all 一次 → 核对）；同一请求号再来 = 回放，不再搬、不再记动作。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod169Run
extends RefCounted

const BOOK_MAX := 32

const HOST_POINTS := {
	"look": "WarehousePanel store key: show Mod169Store.look rows (per UID destination and stuck reason) instead of composing text from the result after the fact",
	"confirm": "WarehousePanel store key: Mod169Run.confirm(rid, ticket) instead of GameFlow.store_all (stage on copy, write, then move + note_action; write failure leaves the live meta untouched)",
	"param": "formal wiring: MetaState.store_all(split) / GameFlow.store_all(split) parameter = Mod169Store.store_on; no temporary removal of the canteen grant",
	"config": "module settings: store.canteen_split (default on; non-bool stops only this item)",
}

var flow: GameFlow = null
var cfg: Mod169Config = null
var book: Dictionary = {}
var order: Array = []


static func attach(p_flow: GameFlow, raw_cfg: Variant = null, saved: Variant = null) -> Mod169Run:
	var m := Mod169Run.new()
	m.flow = p_flow
	m.cfg = Mod169Config.parse(raw_cfg)
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod169Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


func look() -> Dictionary:
	return Mod169Store.look(flow, cfg)


func confirm(rid: String, ticket: Dictionary) -> Dictionary:
	if rid == "":
		return {"ok": false, "why": Mod169Store.WHY_BAD}
	if book.has(rid):
		var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var res := Mod169Store.confirm(flow, cfg, ticket)
	if String(res.get("why", "")) != Mod169Store.WHY_STALE:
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
