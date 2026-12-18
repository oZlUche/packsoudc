## MOD-189 候选接线：打赢精英 / 首领的结算走本层（预演 → 原 _settle_won 一次 → 核去向）；同一场次再报 = 回放，不再投、不再抽；回执随本层存档。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod189Run
extends RefCounted

const KEY := "mod189"
const BOOK_MAX := 64

const HOST_POINTS := {
	"settle": "NodeEvents._settle_won call sites (node battle win, search ambush win, hunter win, smite): Mod189Run.settle(node, type, content, ctx) (bounty eligibility / own stream / single route; replay per fight)",
	"config": "run start and load: Mod189Run.cfg = Mod189Config.from(switches) (loot.bounty, default on, bad value = off for this item only)",
	"save": "run save: to_dict under key mod189 (receipts per slot@run@node@type@fight)",
}

var run: RunState = null
var cfg: Mod189Config = Mod189Config.from({})
var slot: int = 0
var book: Dictionary = {}
var order: Array = []
var replays: int = 0


static func attach(p_run: RunState, saved: Variant = null, p_slot: int = 0) -> Mod189Run:
	var m := Mod189Run.new()
	m.run = p_run
	m.slot = p_slot
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = (d["book"] as Dictionary).duplicate(true)
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


## 这一场：档@局@点@类型@场次（场次 = 已结战斗数；同一场结算前后不变）
func fight_key(node: MapNode, type: StringName) -> String:
	var n := int(run.tally.get("battles_won", 0)) + int(run.tally.get("battles_lost", 0))
	return "%d@%s@%d@%s@%d" % [slot, run.run_id, node.id if node != null else -1, String(type), n]


func look(node: MapNode, type: StringName, ctx: LootContext = null) -> Dictionary:
	return Mod189Bounty.look(run.events, node, type, ctx, cfg)


func settle(node: MapNode, type: StringName, content: Dictionary, ctx: LootContext = null) -> Dictionary:
	if run == null or run.events == null or node == null:
		return {"ok": false, "why": Mod189Bounty.PREFIX + Mod189Bounty.X_BAD}
	var key := fight_key(node, type)
	if book.has(key):
		replays += 1
		var rec: Dictionary = (book[key] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var p := Mod189Bounty.look(run.events, node, type, ctx, cfg)
	if String(p.get("why", "")) != "":
		return {"ok": false, "why": p["why"]}
	var res := Mod189Bounty.settle(run.events, node, type, content, ctx, cfg, p["ticket"])
	if String(res.get("why", "")) != Mod189Bounty.PREFIX + Mod189Bounty.X_STALE:
		res["key"] = key
		book[key] = res.duplicate(true)
		order.append(key)
		while order.size() > BOOK_MAX:
			book.erase(order.pop_front())
	return res


func to_dict() -> Dictionary:
	return {"book": book.duplicate(true), "order": order.duplicate(), "cfg": cfg.to_dict()}
