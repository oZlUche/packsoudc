## MOD-139 候选接线：一局的主动技能请求。预览只读；发动 / 代扣带请求号走一次（同号只回放）；
## 已支付的开战标记按请求号记账，兑现后标明（原 prepare_battle 兑现一次）。回执随本层存档。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。不加战前确认、不开放藏着的入口（[constant RunSkills.ACTIVE_HIDDEN] 照旧）。
class_name Mod139Run
extends RefCounted

const KEY := "mod139"
const BOOK_MAX := 32

const HOST_POINTS := {
	"activate": "GameFlow.use_skill / RunState.use_skill (map button, prebattle key for show_prebattle skills): Mod139Run.charge(rid, look(id, activate).ticket)",
	"consume": "HunterSystem.flee (ctx.flee_skill -> RunSkills.consume): Mod139Run.charge(rid, look(id, consume).ticket); the escape itself stays in flee",
	"fighting": "battle screen open/close: set_fighting(true/false); new charges are refused while set",
	"marks": "buff bar / save: marks() lists paid battle flags by request id and whether prepare_battle already redeemed them",
	"save": "run save: to_dict under key mod139 next to skills; load via Mod139Run.attach(run, saved)",
}

var run: RunState = null
var book: Dictionary = {}
var order: Array = []
## 已支付的开战标记：[{rid, id, redeemed}]
var paid: Array = []
var fighting := false


static func attach(p_run: RunState, saved: Variant = null) -> Mod139Run:
	var m := Mod139Run.new()
	m.run = p_run
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod139Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	if d.get("paid", null) is Array:
		for p in d["paid"]:
			if p is Dictionary and (p as Dictionary).get("rid", null) is String:
				m.paid.append({"rid": String(p["rid"]), "id": String(p.get("id", "")), "redeemed": bool(p.get("redeemed", false))})
	return m


func set_fighting(on: bool) -> void:
	fighting = on


func look(id: StringName, mode: String = Mod139Charge.MODE_ACTIVATE) -> Dictionary:
	return Mod139Charge.look(run, id, mode, fighting)


## 发动 / 代扣。stale 与拒绝不记账；成了（含核对不符）记账，同号只回放
func charge(rid: String, ticket: Dictionary) -> Dictionary:
	if rid == "":
		return {"ok": false, "why": Mod139Charge.WHY_BAD}
	if book.has(rid):
		var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	marks()
	var res := Mod139Charge.charge(run, ticket, fighting)
	if bool(res.get("ok", false)) or String(res.get("why", "")) == Mod139Charge.WHY_CHECK:
		book[rid] = res.duplicate(true)
		order.append(rid)
		while order.size() > BOOK_MAX:
			book.erase(order.pop_front())
		if bool(res.get("armed", false)):
			paid.append({"rid": rid, "id": String(res["id"]), "redeemed": false})
	return res


## 已支付的开战标记：原旗子撤了（prepare_battle 兑现）= redeemed。按请求号列
func marks() -> Array:
	var armed: Array = run.skills.armed if run != null and run.skills != null else []
	for p in paid:
		if not bool(p["redeemed"]) and not armed.has(String(p["id"])):
			p["redeemed"] = true
	return paid.duplicate(true)


func to_dict() -> Dictionary:
	marks()
	return {"book": book.duplicate(true), "order": order.duplicate(), "paid": paid.duplicate(true)}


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
