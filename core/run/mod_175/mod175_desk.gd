## MOD-175：把场次账接到一个 GameFlow 的当前局上（候选；原 GameFlow 不改）。
## 接在 NodeEvents.battle_finished 上，按档位 + 局取账本（[member book]）；场次收据记在候选自己的 [Mod09Ledger] 里，
## 重复结算或重试拿同一个序号的键，只认一次。不抽随机数：种子从 battle_id 里读，没有就按原版 _rng_for 的公式算
## （新建一个 RandomNumberGenerator 只为读种子，本局随机数流不动）。
class_name Mod175Desk
extends RefCounted

var flow: GameFlow = null
var book := {}                         # "<档位>:<局>" → Mod175Order
var receipts := Mod09Ledger.new()      # 新收据
var last := {}                         # 最近一次 confirm 的结果 + 键
var _events: NodeEvents = null


static func make(p_flow: GameFlow) -> Mod175Desk:
	var d := Mod175Desk.new()
	d.flow = p_flow
	return d


func slot_key() -> String:
	var run_id := flow.run.run_id if flow != null and flow.run != null else ""
	return "%d:%s" % [flow.slot if flow != null else 0, run_id]


func order() -> Mod175Order:
	if flow == null or flow.run == null:
		return null
	var k := slot_key()
	if not book.has(k):
		book[k] = Mod175Order.begin(flow.run)
	return book[k]


func bind() -> bool:
	unbind()
	if flow == null or flow.run == null or flow.run.events == null:
		return false
	_events = flow.run.events
	_events.battle_finished.connect(_on_finished)
	order()
	return true


func unbind() -> void:
	if _events != null and _events.battle_finished.is_connected(_on_finished):
		_events.battle_finished.disconnect(_on_finished)
	_events = null


static func seed_of(node: MapNode, battle_id: String) -> int:
	var cut := battle_id.rfind(":")
	if cut >= 0 and battle_id.substr(cut + 1).is_valid_int():
		return int(battle_id.substr(cut + 1))
	return hash("%d:%s" % [node.content_seed, "battle"]) if node != null else 0


func _on_finished(node: MapNode, result: BattleResult, won: bool) -> void:
	var o := order()
	if o == null:
		return
	var lb: Dictionary = _events.last_battle if _events != null else {}
	var bid := String(lb.get("battle_id", ""))
	var info := {"step": flow.run.travel.history.size() if flow.run.travel != null else 0, "node": node.id if node != null else -1,
		"seed": seed_of(node, bid), "battle_id": bid, "won": won, "kind": "smite" if bool(lb.get("smite", false)) else "fight"}
	last = o.confirm(result, info)
	last["key"] = Mod175Order.key_of(o.run_id, int(last["seq"]))


## 结算一场（候选收据）：第一次 true，重试 / 重复 false
func settle(seq_: int) -> bool:
	var o := order()
	return o != null and receipts.claim(Mod175Order.key_of(o.run_id, seq_))


func save_of() -> Dictionary:
	var out := {}
	for k in book:
		out[k] = (book[k] as Mod175Order).to_dict()
	return {"mod175": {"book": out, "receipts": receipts.to_dict()}}


func load_into(saved: Dictionary) -> void:
	var s: Dictionary = saved.get("mod175", {})
	book.clear()
	var b: Dictionary = s.get("book", {})
	for k in b:
		book[String(k)] = Mod175Order.from_dict(b[k])
	receipts = Mod09Ledger.from_dict(s.get("receipts", {}))
