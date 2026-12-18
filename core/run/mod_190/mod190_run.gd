## MOD-190 候选接线：核心首领的结算走本层授券（按来源一次，同一来源再报 = 回放）；一局结算时预演券夹增量 → 原 absorb 一次 → 核。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod190Run
extends RefCounted

const KEY := "mod190"
const BOOK_MAX := 64

const HOST_POINTS := {
	"settle": "NodeEvents._settle_won call for core wins: Mod190Run.settle(node, type, content, ctx) (one credit per slot@run@boss@node; off = later grants stop, credited tally kept)",
	"absorb": "GameFlow._settle_run around MetaState.absorb: Mod190Ticket.preview(result, meta) before, Mod190Ticket.check(meta, preview) after (credited vs carried split, no ticket cell, duplicate settle adds nothing)",
	"notice": "map screen ticket_won notice: show Mod190Run.rows (credited / skipped per source); notices never count",
	"save": "run save: to_dict under key mod190 (rows per source)",
}

var run: RunState = null
var cfg: Mod190Config = Mod190Config.from({})
var slot: int = 0
var book: Dictionary = {}
var order: Array = []
var replays: int = 0


static func attach(p_run: RunState, saved: Variant = null, p_slot: int = 0) -> Mod190Run:
	var m := Mod190Run.new()
	m.run = p_run
	m.slot = p_slot
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = (d["book"] as Dictionary).duplicate(true)
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


func key_of(node: MapNode) -> String:
	return "%d@%s@%s" % [slot, run.run_id, Mod190Ticket.source_of(node)]


func settle(node: MapNode, type: StringName, content: Dictionary, ctx: LootContext = null) -> Dictionary:
	if run == null or run.events == null or node == null:
		return {"ok": false, "why": Mod190Ticket.PREFIX + Mod190Ticket.X_BAD}
	var k := key_of(node)
	if type == &"core" and book.has(k):
		replays += 1
		var rec: Dictionary = (book[k] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var p := Mod190Ticket.look(run.events, node, type, cfg)
	if String(p.get("why", "")) != "":
		return {"ok": false, "why": p["why"]}
	var res := Mod190Ticket.settle(run, node, type, content, ctx, cfg, p["ticket"])
	if type == &"core" and String(res.get("why", "")) != Mod190Ticket.PREFIX + Mod190Ticket.X_STALE:
		res["key"] = k
		book[k] = res.duplicate(true)
		order.append(k)
		while order.size() > BOOK_MAX:
			book.erase(order.pop_front())
	return res


## 按来源的账（提示分列：授了 / 没授及原因）
func rows() -> Array:
	var out: Array = []
	for k in order:
		var r: Dictionary = book[k]
		out.append({"source": r.get("source", ""), "id": r.get("id", ""), "granted": int(r.get("granted", 0)), "skip": r.get("skip", "")})
	return out


func to_dict() -> Dictionary:
	return {"book": book.duplicate(true), "order": order.duplicate(), "cfg": cfg.to_dict()}
