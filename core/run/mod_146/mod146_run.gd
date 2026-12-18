## MOD-146 候选接线：一局的首次取得登记。差异只读；登记带请求号走一次（同号只回放）；开着时把每件新对上的实例记一行通知
## （UID、定义、最初来源、定义首见），同一 UID 只记一次。回执随本层存档。宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod146Run
extends RefCounted

const KEY := "mod146"
const BOOK_MAX := 32

const HOST_POINTS := {
	"diff": "acquisition ledger / debug panel: Mod146Owned.diff(run) (per-instance status owned/new/merchant, first source, first-seen def, gone, trades read-only)",
	"register": "where RunState.reconcile_owned is called today (leaving a node, step): Mod146Run.register(rid, ticket) instead; trades stay with ShopSession.deal -> _trade_committed",
	"notices": "first-acquisition notices: read Mod146Run.notices (one row per UID, only while stats.first_acquired is on)",
	"save": "run save: to_dict under key mod146 (cfg + receipts + notices); on load attach(run, cfg, saved)",
}

var run: RunState = null
var cfg: Mod146Config = null
var book: Dictionary = {}
var order: Array = []
## 通知行 [{uid, def, source, first_def, n}]（开着时才写；同一 UID 只一行）
var notices: Array = []


static func attach(p_run: RunState, p_cfg: Variant = null, saved: Variant = null) -> Mod146Run:
	var m := Mod146Run.new()
	m.run = p_run
	m.cfg = p_cfg if p_cfg is Mod146Config else Mod146Config.from(p_cfg)
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod146Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	if d.get("notices", null) is Array:
		m.notices = Mod146Run._norm(d["notices"])
	return m


func diff() -> Dictionary:
	return Mod146Owned.diff(run)


func set_config(p_cfg: Variant) -> void:
	cfg = p_cfg if p_cfg is Mod146Config else Mod146Config.from(p_cfg)


func noticed(uid: int) -> bool:
	for r in notices:
		if int((r as Dictionary).get("uid", -1)) == uid:
			return true
	return false


func register(rid: String, ticket: Dictionary) -> Dictionary:
	if rid == "":
		return {"ok": false, "why": Mod146Owned.WHY_BAD}
	if book.has(rid):
		var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var res := Mod146Owned.register(run, ticket)
	var why := String(res.get("why", ""))
	if not (bool(res.get("ok", false)) or why == Mod146Owned.WHY_CHECK):
		return res
	var added := 0
	if cfg == null or cfg.enabled:
		for r in res["fresh"]:
			if noticed(int(r["uid"])):
				continue
			var row: Dictionary = (r as Dictionary).duplicate()
			row["n"] = notices.size() + 1
			notices.append(row)
			added += 1
	res["notices"] = added
	book[rid] = res.duplicate(true)
	order.append(rid)
	while order.size() > BOOK_MAX:
		book.erase(order.pop_front())
	return res


func to_dict() -> Dictionary:
	return {"cfg": cfg.to_dict() if cfg != null else {}, "book": book.duplicate(true), "order": order.duplicate(), "notices": notices.duplicate(true)}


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
