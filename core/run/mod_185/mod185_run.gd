## MOD-185 候选接线：开局、换档、开关「全部解锁」都走本层（预演 → 原 apply_item_locks / toggle_unlock_all 一次 → 核对），
## 回执按档记最近一次；换档后立刻按新档重算，不留上一档的锁集。宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。
class_name Mod185Run
extends RefCounted

const BOOK_MAX := 16

const HOST_POINTS := {
	"begin": "GameFlow.begin: Mod185Run.apply() instead of apply_item_locks() (pools of this run come from the current slot's eligibility)",
	"slot": "GameFlow.use_slot end: Mod185Run.apply() (original leaves the previous slot's lock set in the item db until the next begin)",
	"toggle": "settings unlock-all key: Mod185Run.toggle() instead of GameFlow.toggle_unlock_all() (settings write + apply, verified)",
	"codex": "meta codex page: list Mod185Eligibility.codex(flow) (display only; never feeds a pool)",
}

var flow: GameFlow = null
var book: Dictionary = {}     # "档" → 最近一次回执
var order: Array = []


static func attach(p_flow: GameFlow) -> Mod185Run:
	var m := Mod185Run.new()
	m.flow = p_flow
	return m


func look() -> Dictionary:
	return Mod185Eligibility.plan(flow)


func apply() -> Dictionary:
	var p := Mod185Eligibility.plan(flow)
	if String(p.get("why", "")) != "":
		return {"ok": false, "why": p["why"]}
	var r := Mod185Eligibility.apply(flow, p["ticket"])
	_keep(r)
	return r


## 「全部解锁」开关：原 toggle_unlock_all 一次（存设置 + 重设锁），按开关后的状态核锁集与各池
func toggle() -> Dictionary:
	if flow == null or flow.settings == null:
		return {"ok": false, "why": Mod185Eligibility.PREFIX + Mod185Eligibility.X_NO_FLOW}
	var g0 := Mod185Eligibility.guard(flow)
	flow.settings.unlock_all = not flow.settings.unlock_all
	var p := Mod185Eligibility.plan(flow)     # 开关之后该是什么样（只读）
	flow.settings.unlock_all = not flow.settings.unlock_all
	var on := flow.toggle_unlock_all()
	var r := Mod185Eligibility.verify(flow, p, g0)
	r["unlock_all"] = on
	_keep(r)
	return r


func _keep(r: Dictionary) -> void:
	var k := str(flow.slot)
	book[k] = r.duplicate(true)
	order.erase(k)
	order.append(k)
	while order.size() > BOOK_MAX:
		book.erase(order.pop_front())
