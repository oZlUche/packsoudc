## MOD-140 候选接线：一局的待拾取处理。预览只读；单拿 / 全拿 / 离屏落地 / 放弃各带请求号走一次（同号只回放）；回执随本层存档。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。不接离点暂存。
class_name Mod140Run
extends RefCounted

const KEY := "mod140"
const BOOK_MAX := 32

const HOST_POINTS := {
	"look": "loot window open / refresh: Mod140Loot.look(run, cfg) (per-item destinations for take, take all, drop; reasons for what cannot move)",
	"take": "double click / drag to ground in the loot window: Mod140Run.take(rid, uid, ticket) instead of RunState.take_loot",
	"take_all": "take-all button: Mod140Run.take_all(rid, ticket) instead of RunState.take_all_loot; refused (no_room / off) keeps the loot pending",
	"drop": "closing the encounter loot inside an open search: Mod140Run.drop(rid, ticket) instead of RunState.drop_encounter_loot",
	"discard": "explicit give-up only: Mod140Run.discard(rid, ticket) instead of RunState.discard_loot",
	"gift": "event outcome hand-out of EventContext.items_given: ask Mod140Loot.gift_ok(cfg) first (normal drops never read loot.gift)",
	"save": "run save: to_dict under key mod140 (pending_loot itself stays in the original save); load via Mod140Run.attach(run, cfg, saved)",
}

var run: RunState = null
var cfg: Mod140Config = null
var book: Dictionary = {}
var order: Array = []


static func attach(p_run: RunState, p_cfg: Variant = null, saved: Variant = null) -> Mod140Run:
	var m := Mod140Run.new()
	m.run = p_run
	m.cfg = p_cfg if p_cfg is Mod140Config else Mod140Config.from(p_cfg)
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod140Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


func look() -> Dictionary:
	return Mod140Loot.look(run, cfg)


func take(rid: String, uid: int, ticket: Dictionary) -> Dictionary:
	return _once(rid, "take", func() -> Dictionary: return Mod140Loot.take(run, uid, ticket, cfg))


func take_all(rid: String, ticket: Dictionary) -> Dictionary:
	return _once(rid, "take_all", func() -> Dictionary: return Mod140Loot.take_all(run, ticket, cfg))


func drop(rid: String, ticket: Dictionary) -> Dictionary:
	return _once(rid, "drop", func() -> Dictionary: return Mod140Loot.drop(run, ticket, cfg))


func discard(rid: String, ticket: Dictionary) -> Dictionary:
	return _once(rid, "discard", func() -> Dictionary: return Mod140Loot.discard(run, ticket, cfg))


## stale 与拒绝不记账（整份保留待处理）；做了（含核对不符）记账，同号只回放
func _once(rid: String, op: String, fn: Callable) -> Dictionary:
	if rid == "":
		return {"ok": false, "why": Mod140Loot.WHY_BAD}
	if book.has(rid):
		var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
		if String(rec.get("op", "")) != op:
			return {"ok": false, "why": Mod140Loot.WHY_BAD}
		rec["replay"] = true
		return rec
	var res: Dictionary = fn.call()
	if bool(res.get("ok", false)) or String(res.get("why", "")) == Mod140Loot.WHY_CHECK:
		book[rid] = res.duplicate(true)
		order.append(rid)
		while order.size() > BOOK_MAX:
			book.erase(order.pop_front())
	return res


func to_dict() -> Dictionary:
	return {"book": book.duplicate(true), "order": order.duplicate(), "cfg": cfg.to_dict() if cfg != null else {}}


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
