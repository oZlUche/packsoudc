## MOD-168 候选接线：掉落入口改走本层（预演 → 原 _offer_loot 一次 → 核对）；同一批再来 = 回放、不再并箱、不再推进批次；回执随本层存档。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod168Run
extends RefCounted

const KEY := "mod168"
const BOOK_MAX := 64

const HOST_POINTS := {
	"corpse": "RunState loot_ready handler: Mod168Run.offer(corpse, true) instead of _offer_loot(corpse) (new corpse batch: source loot, new affixes once, loot_commits +1)",
	"restore": "RunState.from_dict open search haul: Mod168Run.offer(haul_grid, false) instead of _offer_loot(haul_grid, false) (no reroll, no commit, search source kept)",
	"save": "run save: to_dict under key mod168 (receipts per batch key slot@run@kind@node@fight@uid-set; attach(run, saved, flow.slot))",
}

var run: RunState = null
var book: Dictionary = {}
var order: Array = []
var replays: int = 0
var slot: int = 0     # 档位（宿主正式接线时由 GameFlow.slot 给）
var _taken: Array = []


static func attach(p_run: RunState, saved: Variant = null, p_slot: int = 0) -> Mod168Run:
	var m := Mod168Run.new()
	m.run = p_run
	m.slot = p_slot
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod168Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


## 候选接线演示：把原 loot_ready → _offer_loot 的直连换成本层（正式接线由一线改调用点）
func take_over() -> int:
	if run == null or run.events == null:
		return 0
	for c in run.events.loot_ready.get_connections():
		var cb: Callable = c["callable"]
		if cb.get_object() == run:
			run.events.loot_ready.disconnect(cb)
			_taken.append(cb)
	run.events.loot_ready.connect(_on_loot)
	return _taken.size()


func give_back() -> void:
	if run == null or run.events == null:
		return
	if run.events.loot_ready.is_connected(_on_loot):
		run.events.loot_ready.disconnect(_on_loot)
	for cb in _taken:
		run.events.loot_ready.connect(cb)
	_taken.clear()


func _on_loot(_n: MapNode, corpse: GridInventory) -> void:
	offer(corpse, true)


func offer(container: GridInventory, fresh: bool) -> Dictionary:
	if run == null or container == null:
		return {"ok": false, "why": Mod168Haul.WHY_BAD}
	var b := Mod168Haul.batch(run, container, fresh, slot)
	var key := String(b["key"])
	if book.has(key) and container.item_count() > 0:
		replays += 1
		var rec: Dictionary = (book[key] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var p := Mod168Haul.plan(run, container, fresh, slot)
	if String(p["why"]) == Mod168Haul.WHY_BAD:
		return {"ok": false, "why": p["why"]}
	var res := Mod168Haul.offer(run, container, fresh, p["ticket"], slot)
	if String(res.get("why", "")) != Mod168Haul.WHY_STALE and String(res.get("why", "")) != Mod168Haul.WHY_EMPTY:
		res["key"] = key
		book[key] = res.duplicate(true)
		order.append(key)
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
