## MOD-135 候选接线：一局的拖拽合成。悬停预览只读；放手确认带请求号走一次（同号只回放回执，不再合）；回执随本层存档。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。
class_name Mod135Run
extends RefCounted

const KEY := "mod135"
const BOOK_MAX := 32

const HOST_POINTS := {
	"hover": "InventoryPanel drag over a partner (board or ground): Mod135Fusion.look(run, a, b) for the hammer mark / result card only; move == normal -> plain placement",
	"drop": "release on the partner after the confirm window: Mod135Run.drop(rid, ticket) instead of CraftingModule.fuse(a, b, expect); refused -> plain placement, nothing consumed",
	"save": "run save: to_dict under key mod135; load via Mod135Run.attach(run, saved)",
}

var run: RunState = null
var book: Dictionary = {}
var order: Array = []


static func attach(p_run: RunState, saved: Variant = null) -> Mod135Run:
	var m := Mod135Run.new()
	m.run = p_run
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod135Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


func look(a_uid: int, b_uid: int) -> Dictionary:
	return Mod135Fusion.look(run, a_uid, b_uid)


## 放手确认。stale / 拒绝不记账；合了（含核对不符）记账，同号只回放、不再合
func drop(rid: String, ticket: Dictionary) -> Dictionary:
	if rid == "":
		return {"ok": false, "why": Mod135Fusion.WHY_BAD, "move": Mod135Fusion.MOVE_NORMAL}
	if book.has(rid):
		var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var res := Mod135Fusion.drop(run, ticket)
	if bool(res.get("ok", false)) or String(res.get("why", "")) == Mod135Fusion.WHY_CHECK:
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
