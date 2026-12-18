## MOD-133 候选接线：一局的背包进食。预览、已生效读取只读；吃带请求号走一次（同号只回放回执，不再吃）；回执随本层存档。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。
class_name Mod133Run
extends RefCounted

const KEY := "mod133"
const BOOK_MAX := 32

const HOST_POINTS := {
	"look": "InventoryPanel eat button / item tooltip: Mod133Ration.look(run, uid) before eating (bag, mult, steps, stats, weight after)",
	"eat": "the eat button on confirm: Mod133Run.eat(rid, ticket) instead of FoodModule.eat(inst) directly",
	"active": "buff bar / map status card: Mod133Ration.active(run) (read-only entries + compiled view; ticking stays on RunState.stepped)",
	"save": "run save: to_dict under key mod133 next to modules.food; load via Mod133Run.attach(run, saved)",
}

var run: RunState = null
var book: Dictionary = {}
var order: Array = []


static func attach(p_run: RunState, saved: Variant = null) -> Mod133Run:
	var m := Mod133Run.new()
	m.run = p_run
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod133Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


func look(uid: int) -> Dictionary:
	return Mod133Ration.look(run, uid)


func active() -> Dictionary:
	return Mod133Ration.active(run)


## 吃。stale / 拒绝不记账；吃了（含核对不符）记账，同号只回放
func eat(rid: String, ticket: Dictionary) -> Dictionary:
	if rid == "":
		return {"ok": false, "why": Mod133Ration.WHY_BAD}
	if book.has(rid):
		var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var res := Mod133Ration.eat(run, ticket)
	if bool(res.get("ok", false)) or String(res.get("why", "")) == Mod133Ration.WHY_CHECK:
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
