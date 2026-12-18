## MOD-306：战前退回（看得见的普通 / 精英敌点，没开打先退一步）的资格、来路、报价和提交。
## 资格照 GameFlow.retreat_reason → NodeEvents.retreat_reason 的顺序；来路照 retreat_pending_battle：反向边优先（MapNavigator.resolve_step），
## 没有反向路才用成本 1 的传送。和开战后的逃跑分开（搜索遭遇、伏击、猎手走逃跑，不走这里）。
## 原函数先清掉等着的一场、发信号，再挪人：挪不成时这一场就丢了。本卡提交前先用旅程自己的校验问一次挪得动挪不动，挪不动不清战斗；
## 万一挪人失败，把那一场原样放回。同一请求号重复提交照回执答复，不再退第二次、不再多算一步。
class_name Mod306Retreat
extends RefCounted

const KEY := &"battle.prebattle_retreat"

## 拒绝码，顺序照原判断
const NO_RUN := &"no_run"
const PROLOGUE := &"prologue"
const NO_BATTLE := &"no_battle"
const NOT_NODE_KIND := &"not_node_kind"     # 搜索遭遇等：走逃跑
const NOT_BATTLE_TYPE := &"not_battle_type"     # 核心点、事件点上开的一场（伏击、事件强制开打）
const NOT_HERE := &"not_here"
const NO_BACK := &"no_back"     # 没有上一步
const SAME_SPOT := &"same_spot"     # 上一步就是这个点（原地历史）
const MOVE_REFUSED := &"move_refused"     # 本卡加的：旅程不收这一步（如进点挂起中），原函数会先清战斗
const STALE := &"stale"
const DUPLICATE := &"duplicate"


var run: RunState = null
var flow: GameFlow = null
var receipts: Dictionary = {}


static func make(p_run: RunState, p_flow: GameFlow = null) -> Mod306Retreat:
	var m := Mod306Retreat.new()
	m.run = p_run
	m.flow = p_flow
	return m


## 等着的一场的指纹（判断退前退后、回踩是不是同一场）
static func battle_sig(pb: Dictionary) -> String:
	return JSON.stringify(pb).md5_text() if not pb.is_empty() else ""


## 此刻的位置、时间、侵蚀、猎手（逐个 uid / 位置 / 冷却）
func snapshot() -> Dictionary:
	var tr_ := run.travel
	var hs: Array = []
	if run.hunters != null:
		for h in run.hunters.hunters:
			var hh := h as Hunter
			hs.append([hh.uid, hh.node_id, hh.cooldown, hh.alive])
	return {"at": tr_.current_id, "history": tr_.history.size(), "clock": tr_.clock.total, "paid": tr_.paid_steps,
		"distance": tr_.distance, "erosion": tr_.erosion.to_dict() if tr_.erosion != null else {}, "hunters": hs,
		"battle": battle_sig(run.events.pending_battle)}


## 原判断（不含本卡的挪动校验），返回拒绝码；空 = 原函数会放行
func reason_code() -> StringName:
	if run == null or run.events == null:
		return NO_RUN
	if run.chapter != null and run.chapter.skip_setup:
		return PROLOGUE
	var ev := run.events
	var node := ev.pending_battle_node()
	if node == null:
		return NO_BATTLE
	if String(ev.pending_battle.get("kind", "node")) != "node":
		return NOT_NODE_KIND
	if not NodeEvents.effective_type(node) in [&"battle", &"elite"]:
		return NOT_BATTLE_TYPE
	var tr_ := ev.travel
	if tr_ == null or tr_.current_id != node.id:
		return NOT_HERE
	if tr_.history.size() < 2:
		return NO_BACK
	if tr_.history[tr_.history.size() - 2] == node.id:
		return SAME_SPOT
	return &""


## 退回的意图（照原函数：反向边优先，没有就成本 1 的传送）
func intent_of() -> MoveIntent:
	var ev := run.events
	var node := ev.pending_battle_node()
	var back := ev.travel.history[ev.travel.history.size() - 2]
	var intent := MapNavigator.resolve_step(run.map, node.id, back)
	return intent if intent != null else MoveIntent.teleport(node.id, back, 1)


## 看一眼：能不能退、退到哪、走哪种路、要花几个行动点、提交凭据
func look() -> Dictionary:
	var code := reason_code()
	var out := {"ok": false, "code": code, "original_ok": code == &"", "node": -1, "back": -1, "route": "", "cost": 0, "ticket": {}}
	if code != &"":
		return out
	var ev := run.events
	var node := ev.pending_battle_node()
	var intent := intent_of()
	var edge := MapNavigator.edge_for_step(run.map, node.id, intent.to_id)
	out["node"] = node.id
	out["back"] = intent.to_id
	out["route"] = "edge" if edge != null and not edge.is_portal() else ("portal" if edge != null else "teleport")
	out["kind"] = intent.kind
	out["cost"] = int(run.travel.quote(intent, run.travel.paid_steps)["actions"])
	var phase_ok := run.phase == RunState.Phase.ON_MAP
	if not phase_ok or not run.travel.accepts(intent):
		out["code"] = MOVE_REFUSED
		return out
	out["ok"] = true
	out["ticket"] = {"node": node.id, "back": intent.to_id, "route": out["route"], "battle": battle_sig(ev.pending_battle),
		"clock": run.travel.clock.total, "history": run.travel.history.size()}
	return out


## 提交：凭据要和现在一致；挪不动不清战斗；同一请求号照回执。返回 {ok, code, before, after, signals}
func submit(ticket: Dictionary, req: String = "") -> Dictionary:
	if req != "" and receipts.has(req):
		var r: Dictionary = (receipts[req] as Dictionary).duplicate(true)
		r["replayed"] = true
		return r
	var before := snapshot()
	var l := look()
	var res := {"ok": false, "code": l["code"], "before": before, "after": before, "signals": [], "replayed": false}
	if bool(l["ok"]) and JSON.stringify(l["ticket"]) != JSON.stringify(ticket):
		res["code"] = STALE
	if bool(l["ok"]) and res["code"] == &"":
		var saved := run.events.pending_battle.duplicate(true)
		var sig: Array = []
		var on_ret := func(n: MapNode): sig.append(["battle_retreated", n.id])
		var on_moved := func(i: MoveIntent, first: bool): sig.append(["moved", i.kind, i.from_id, i.to_id, first])
		run.events.battle_retreated.connect(on_ret)
		run.travel.moved.connect(on_moved)
		var done: bool
		if flow != null:
			done = flow.retreat_battle() == ""
		else:
			done = run.events.retreat_pending_battle()
		run.events.battle_retreated.disconnect(on_ret)
		run.travel.moved.disconnect(on_moved)
		res["signals"] = sig
		if not done and run.travel.current_id == int(ticket["node"]) and run.events.pending_battle.is_empty():
			run.events.pending_battle = saved     # 挪人失败：那一场原样放回
			res["code"] = MOVE_REFUSED
		else:
			res["ok"] = done
			res["code"] = &"" if done else MOVE_REFUSED
	res["after"] = snapshot()
	if req != "" and bool(res["ok"]):
		receipts[req] = res.duplicate(true)
	return res


## 原样走原函数（对照用）：先清战斗再挪；返回 {done, after}
static func original(p_run: RunState) -> Dictionary:
	var done := p_run.events.retreat_pending_battle()
	return {"done": done, "after": make(p_run).snapshot()}
