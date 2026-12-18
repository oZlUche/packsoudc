## MOD-181 候选接线：委托页「暂缓」「放弃」改走本层（先看影响清单，再凭据提交）。
## 同一请求号重复提交 = 回放旧结果，不再调原入口（重复通知、重启后读回的账本都不会误删重接后的新单）。
## 过期、拒绝、写失败也记账（不算成功，同号回放，重看后用新请求号）；只有写入不明不记，同号再交先对账。
class_name Mod181Run
extends RefCounted

const HOST_POINTS := {
	"buttons": "commission page: Mod181Run.buttons(id) decides which keys show (story / note: no pause key)",
	"pause": "commission page pause key: Mod181Run.look(id, \"pause\") then confirm(ticket, rid) instead of GameFlow.pause_commission",
	"abandon": "commission page abandon key: Mod181Run.look(id, \"abandon\") then confirm(ticket, rid) instead of GameFlow.abandon_commission",
	"config": "camp.commissions (MOD-05 OFF_KEEP): off / non-bool keep these two old-order actions; take / sync / board stay with MOD-05",
	"save": "book rows ride along with the caller's own save (to_dict / from_dict); keyed slot@rid",
}

var flow: GameFlow = null
var book: Dictionary = {}     # slot@rid → 结果


static func attach(p_flow: GameFlow) -> Mod181Run:
	var m := Mod181Run.new()
	m.flow = p_flow
	return m


func look(id: StringName, op: String) -> Dictionary:
	return Mod181Exit.look(flow, id, op)


func buttons(id: StringName) -> Dictionary:
	return Mod181Exit.buttons(flow, id)


func key_of(rid: String) -> String:
	return "%s@%s" % [flow.meta_path if flow != null else "", rid]


func confirm(ticket: Dictionary, rid: String) -> Dictionary:
	var k := key_of(rid)
	if rid != "" and book.has(k):
		var rec: Dictionary = (book[k] as Dictionary).duplicate(true)
		rec["replay"] = true
		rec["calls"] = 0
		return rec
	var r := Mod181Exit.confirm(flow, ticket)
	if rid != "" and String(r.get("why", "")) != Mod181Exit.WHY_WRITE_UNKNOWN:
		book[k] = r.duplicate(true)
	return r


func to_dict() -> Dictionary:
	return {"v": 1, "book": book.duplicate(true)}


static func from_dict(p_flow: GameFlow, d: Variant) -> Mod181Run:
	var m := attach(p_flow)
	if d is Dictionary and (d as Dictionary).get("book", null) is Dictionary:
		for k in d["book"]:
			if d["book"][k] is Dictionary:
				m.book[String(k)] = _norm(d["book"][k])
	return m


static func _norm(v: Variant) -> Variant:
	if v is float and v == floorf(v):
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
