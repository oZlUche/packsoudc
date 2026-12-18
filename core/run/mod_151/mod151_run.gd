## MOD-151 候选接线：一局的试摆台与确认回执。确认带请求号走一次（同号只回放、连续确认只成一次）；读档后旧台作废，
## 旧请求号随本层存档回放、新号旧凭据 = stale。宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod151Run
extends RefCounted

const KEY := "mod151"
const BOOK_MAX := 32

const HOST_POINTS := {
	"open": "bag screen trial key: Mod151Run.open() instead of Mod09Assist.trial (null/disabled -> no trial bench, move real items as before)",
	"edit": "trial window drag / rotate / undo: session.preview / move / undo (draft only); details: session.look() + last measure (existing block fix, no new display)",
	"confirm": "trial window confirm key: Mod151Run.confirm(rid, ticket) with the current Mod09Config; demo layout keeps using sandbox and is always refused",
	"save": "run save: to_dict under key mod151 (receipts only; an open trial bench is not saved and becomes stale after load)",
}

var run: RunState = null
var cfg: Mod09Config = null
var session: Mod151Trial = null
var book: Dictionary = {}
var order: Array = []


static func attach(p_run: RunState, p_cfg: Variant = null, saved: Variant = null) -> Mod151Run:
	var m := Mod151Run.new()
	m.run = p_run
	m.cfg = p_cfg if p_cfg is Mod09Config else Mod09Config.from(p_cfg)
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod151Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


func set_config(p_cfg: Variant) -> void:
	cfg = p_cfg if p_cfg is Mod09Config else Mod09Config.from(p_cfg)


## 开台；关了返回原因字典，台子为空
func open(sandbox := false) -> Dictionary:
	var got: Variant = Mod151Trial.open(run, cfg, sandbox)
	if got is Mod151Trial:
		session = got
		return {"ok": true, "look": session.look()}
	session = null
	return {"ok": false, "why": String((got as Dictionary)["why"]), "reason": (got as Dictionary).get("reason", "")}


func confirm(rid: String, ticket: Dictionary) -> Dictionary:
	if rid == "":
		return {"ok": false, "why": Mod151Trial.WHY_BAD}
	if book.has(rid):
		var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	if session == null or session.run != run:
		return {"ok": false, "why": Mod151Trial.WHY_STALE, "reason": "no_bench"}
	var res := session.confirm(ticket, cfg)
	if bool(res.get("ok", false)) or String(res.get("why", "")) == Mod151Trial.WHY_CHECK:
		book[rid] = res.duplicate(true)
		order.append(rid)
		while order.size() > BOOK_MAX:
			book.erase(order.pop_front())
	return res


func to_dict() -> Dictionary:
	var keys := {}
	if cfg != null:
		for k in cfg.configured:
			keys[String(k)] = cfg.configured[k]
	return {"cfg": keys, "book": book.duplicate(true), "order": order.duplicate()}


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
