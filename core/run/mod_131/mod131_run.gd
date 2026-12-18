## MOD-131 候选接线：一局的腰带收用。收取、使用带请求号走一次（同号只回放回执）；回执随本层存档。
## 腰带本身的存档仍是原 [method BeltModule.to_dict]。宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。
class_name Mod131Run
extends RefCounted

const KEY := "mod131"
const BOOK_MAX := 32

const HOST_POINTS := {
	"probe": "ShopSession quote (MOD-119 opts.belt_room <- Mod131Belt.room_probe) / event preview before grant_belt",
	"grant": "RunHooks.belt_grant callers: ShopSession.deal (belt row), GrantBelt.apply, earth perk _grant_belt — whole list through Mod131Belt.grant with the plan ticket",
	"use": "belt bar click -> RunHooks.belt_use; request id from the bar",
}

var run: RunState = null
var book: Dictionary = {}
var order: Array = []


static func attach(p_run: RunState, saved: Dictionary = {}) -> Mod131Run:
	var m := Mod131Run.new()
	m.run = p_run
	if saved.get("book", null) is Dictionary:
		m.book = Mod131Run._norm(saved["book"])
	if saved.get("order", null) is Array:
		m.order = (saved["order"] as Array).duplicate()
	return m


func plan(lines: Array) -> Dictionary:
	return Mod131Belt.plan(run, lines)


func grant(rid: String, lines: Array, ticket: Dictionary) -> Dictionary:
	if rid == "":
		return {"ok": false, "why": Mod131Belt.WHY_BAD}
	if book.has(rid):
		return _replay(rid, "grant")
	var res := Mod131Belt.grant(run, lines, ticket)
	if String(res.get("why", "")) != Mod131Belt.WHY_STALE:
		res["op"] = "grant"
		_write(rid, res)
	return res


func use(rid: String, skill_id: StringName, ticket: Dictionary) -> Dictionary:
	if rid == "":
		return {"ok": false, "why": Mod131Belt.WHY_BAD}
	if book.has(rid):
		return _replay(rid, "use")
	var res := Mod131Belt.use(run, skill_id, ticket)
	if bool(res.get("ok", false)) or String(res.get("why", "")) == Mod131Belt.WHY_CHECK:
		res["op"] = "use"
		_write(rid, res)
	return res


func _write(rid: String, rec: Dictionary) -> void:
	book[rid] = rec.duplicate(true)
	order.append(rid)
	while order.size() > BOOK_MAX:
		book.erase(order.pop_front())


func _replay(rid: String, op: String) -> Dictionary:
	var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
	if String(rec.get("op", "")) != op:
		return {"ok": false, "why": Mod131Belt.WHY_BAD}
	rec["replay"] = true
	return rec


func to_dict() -> Dictionary:
	return {"book": book.duplicate(true), "order": order.duplicate()}


static func _norm(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)) and absf(v) < 1e15:
		return int(v)
	if v is Dictionary:
		var d := {}
		for k in (v as Dictionary).keys():
			d[String(k)] = _norm(v[k])
		return d
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_norm(x))
		return a
	return v
