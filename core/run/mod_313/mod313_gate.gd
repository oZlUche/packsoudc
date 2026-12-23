## MOD-313 门禁事件：暂离与回到原点再选。只读原 RevisitLater.apply、NodeEvents.choose / _after_option / handle / _event_for 与
## RunState.step_to / _leave_current / _after_move / _on_arrive / _arrived_again；与原地收起界面（GameFlow.reopen_node）、商店重开分开，不改宿主。
##
## 原流程：选「先回地图」→ ctx.revisit → _after_option 写 content.revisit_event = true、不标用过（点还是没踩过），挂起清掉。
## 回来有两条路：
## - 点没踩过（暂离后一直没通过）：旅程按首访进点 → _on_arrive → handle → 同一个事件（content.event 留着）再挂起；记号不清；
## - 点已踩过且有记号：_after_move → _arrived_again → 清记号 → handle → 同一个事件再挂起。
## 门禁选项每次挂起都按当下的物品、钱重新判（locked_reason）。
class_name Mod313Gate
extends RefCounted

## _after_option 里排在先回地图前面、会提前 return 的
const EARLY := {"FleeEncounter": "flee", "JimieAscend": "jimie_ascend", "ExtractOutcome": "extract", "OpenSafe": "open_safe"}


static func _kind(o: Object) -> String:
	var sc: Script = o.get_script() if o != null else null
	return String(sc.get_global_name()) if sc != null else ""


## 一个点现在的样子：类型、踩没踩过、记号、事件身份、回来会走哪条路
static func state(events: NodeEvents, node: MapNode) -> Dictionary:
	if node == null:
		return {"ok": false, "why": "no_node"}
	var flag := bool(node.content.get("revisit_event", false))
	var visited := node.is_visited()
	var route := "none"
	if not visited:
		route = "first_visit"
	elif flag:
		route = "arrived_again"
	elif NodeEvents.effective_type(node) == &"shop":
		route = "shop_reopen"
	elif ChestPlacer.is_elite(node):
		route = "chest"
	var pend := events.pending_node() == node
	return {"ok": true, "node": node.id, "type": String(NodeEvents.effective_type(node)), "visited": visited, "flag": flag,
		"event": String(node.content.get("event", "")), "pending_here": pend, "route": route,
		"pops": route == "first_visit" or route == "arrived_again"}


## 这个点的事件在当下（物品、钱、旗子）每个选项能不能选 —— 新上下文现判，不挂起、不写节点
static func options(events: NodeEvents, node: MapNode) -> Array:
	var id := StringName(String(node.content.get("event", "")))
	var def := events.def_by_id(id) if id != &"" else null
	var out: Array = []
	if def == null:
		return out
	for i in def.options.size():
		var opt := def.options[i] as EventOption
		var why := opt.locked_reason(events._event_ctx(node))
		out.append({"i": i, "ok": why == "", "why": why, "gate": not opt.requires.is_empty(),
			"revisit": opt.outcomes.any(func(o: Variant) -> bool: return o is RevisitLater)})
	return out


## 挂起事件第 [param i] 个选项：会不会暂离（先回地图有没有被前面的旗子截走）
static func look(events: NodeEvents, i: int) -> Dictionary:
	var def := events.pending_event() if events != null else null
	var node := events.pending_node() if events != null else null
	if def == null or node == null or i < 0 or i >= def.options.size():
		return {"ok": false, "why": "no_pending"}
	var opt := def.options[i] as EventOption
	var early: Array = []
	var has_revisit := false
	for o in opt.outcomes:
		var k := _kind(o)
		if o is RevisitLater:
			has_revisit = true
		if EARLY.has(k):
			early.append(EARLY[k])
	var lr := opt.locked_reason(events._event_ctx(node))
	var leaves := has_revisit and early.is_empty() and lr == "" and not bool(events.pending.get("search_stage", false))
	return {"ok": true, "why": "", "event": String(def.id), "option": i, "node": node.id, "locked": lr, "revisit": has_revisit,
		"early": early, "leaves": leaves, "options": options(events, node), "state": state(events, node),
		"stamp": str(hash("%s|%d|%s|%d" % [JSON.stringify(events.pending), i, JSON.stringify(node.content), int(node.state)]))}


static func _purse(events: NodeEvents) -> Dictionary:
	return {"money": events.wallet.balance if events.wallet != null else 0,
		"items": (events.board.item_count() if events.board != null else 0) + (events.storage.item_count() if events.storage != null else 0)}


## 原 choose 走一次，核：暂离 → 记号写上、点不标用过、挂起清掉；不暂离 → 记号不动
static func choose(events: NodeEvents, i: int, ticket: String = "", cfg: Mod313Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": events.choose(i), "why": cw, "detail": false}
	var lk := look(events, i)
	if not bool(lk["ok"]):
		return {"ok": false, "why": String(lk["why"]), "look": lk, "diff": []}
	if ticket != "" and String(lk["stamp"]) != ticket:
		return {"ok": false, "why": "stale", "look": lk, "diff": []}
	var node := events.pending_node()
	var flag0 := bool(node.content.get("revisit_event", false))
	var st0 := int(node.state)
	var p0 := _purse(events)
	var ok := events.choose(i)
	var p1 := _purse(events)
	var r := {"ok": ok, "why": "", "look": lk, "flag": bool(node.content.get("revisit_event", false)), "visited": node.is_visited(),
		"delta": {"money": p1["money"] - p0["money"], "items": p1["items"] - p0["items"]}, "diff": []}
	var diff: Array = r["diff"]
	if String(lk["locked"]) != "":
		if ok:
			diff.append("禁选却选上了")
		if p1 != p0:
			diff.append("禁选却动了钱物")
		r["why"] = "locked"
		return r
	if bool(lk["leaves"]):
		if not bool(r["flag"]):
			diff.append("暂离却没写记号")
		if int(node.state) != st0:
			diff.append("暂离却改了点状态")
		if events.pending_node() == node:
			diff.append("暂离却还挂着")
	elif bool(r["flag"]) != flag0 and not (lk["early"] as Array).has("open_safe") and not (lk["early"] as Array).has("extract"):
		diff.append("没暂离却动了记号")
	return r


## 回到 [param node] 之前预告：会走哪条路、弹哪个事件、记号会不会清、门禁选项按现在的物品能不能选
static func back(events: NodeEvents, node: MapNode) -> Dictionary:
	var st := state(events, node)
	st["options"] = options(events, node) if bool(st.get("pops", false)) else []
	st["clears_flag"] = String(st.get("route", "")) == "arrived_again"
	return st


## 原 step_to 走一次，前后量：走的是首访还是再访、记号清没清、挂起的事件是不是同一个
static func step(run: RunState, to: int, cfg: Mod313Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": run.step_to(to), "why": cw, "detail": false}
	var node := run.map.get_node(to) if run.map.has_node(to) else null
	if node == null:
		return {"ok": false, "why": "no_node", "diff": []}
	var pv := back(run.events, node)
	var shown: Array = []
	var cb := func(_n: MapNode, d: EventDef) -> void: shown.append(String(d.id))
	run.events.event_pending.connect(cb)
	var ok := run.step_to(to)
	run.events.event_pending.disconnect(cb)
	var r := {"ok": ok, "why": "", "preview": pv, "shown": shown, "flag": bool(node.content.get("revisit_event", false)),
		"pending": String(run.events.pending.get("event", "")), "diff": []}
	var diff: Array = r["diff"]
	if not ok:
		r["why"] = "refused"
		return r
	if run.has_pending_arrival():
		r["why"] = "held"     # 猎手在进点前追上：这个点的事挂起
		return r
	if bool(pv["pops"]):
		if shown.size() != 1 or String(shown[0]) != String(pv["event"]):
			diff.append("弹 %s != 预告 %s" % [str(shown), String(pv["event"])])
	elif String(pv["route"]) == "none" and not shown.is_empty():
		diff.append("预告不弹，却弹了 %s" % str(shown))
	if bool(pv["clears_flag"]) and bool(r["flag"]):
		diff.append("再访却没清记号")
	if not bool(pv["clears_flag"]) and bool(pv["flag"]) != bool(r["flag"]):
		diff.append("首访路动了记号")
	return r
