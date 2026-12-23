## MOD-304 事件传送：选点明细与落地核对。只读原 Teleport.pick / blocked_reason / apply 与 NodeEvents.choose / _after_option；
## 人一步不由这里挪 —— 合法时由原 choose 造 MoveIntent.teleport 交给原旅程入口（RunState.relocate / MapTravel.apply）。
##
## 分两种模式列：
## - range（NEAREST / FARTHEST / RANDOM）：逐点列步数、类型、状态与没进候选的原因（self / unreachable / too_near / too_far / used / type），
##   最近 / 最远再列并列集；
## - fixed（FIXED）：只读节点 content.teleport_target，列 none / self / missing / ok，不看步数、类型、用过没有。
##
## 落点在原流程里怎么来：choose 先在一份新上下文上跑 locked_reason（传送的 blocked_reason 抽一次），apply 在同一份上下文上再抽一次 ——
## 所以真正落点是「同一条随机数的第二次」；option_state 用的是另一份新上下文、只抽一次（预览点）。这里两者都照原样在新上下文上算，
## 上下文是现造的，本局任何随机数都不动。
class_name Mod304Teleport
extends RefCounted

## 原流程里在传送之前会用 ctx.rng 的后果（排在传送前面时落点只能标「不确定」）
const RNG_USERS := ["LoseItem", "GiveRandomItem", "NextEventRandom", "RefillAmmo"]
## _after_option 在传送之前就 return 的旗子（有它们，传送意图根本不造）
const EARLY := {"NextEvent": "next_event", "NextEventRandom": "next_event", "RevisitLater": "revisit", "OpenSafe": "open_safe",
	"ExtractOutcome": "extract", "JimieAscend": "jimie_ascend"}
## 开会话 / 开战：传送那一步的条件（current_search / current_shop / pending_battle 为空）通不过
const SESSION := {"OpenSearch": "search", "OpenShop": "shop", "StartBattle": "battle", "FleeEncounter": "flee"}
const MODES := ["nearest", "farthest", "random", "fixed"]


static func _kind(o: Object) -> String:
	var sc: Script = o.get_script() if o != null else null
	return String(sc.get_global_name()) if sc != null else ""


## 逐点筛选（range 模式），照 Teleport.pick 的顺序给第一个不过的原因
static func rows(tp: Teleport, graph: MapGraph, from: MapNode) -> Array:
	var dist := MapNavigator.distance_map(graph, from.id)
	var out: Array = []
	var ids: Array = graph.node_ids()
	ids.sort()
	for id in ids:
		var n := graph.get_node(id)
		var why := ""
		var d := int(dist.get(id, -1))
		if id == from.id:
			why = "self"
		elif not dist.has(id):
			why = "unreachable"
		elif d < tp.min_steps:
			why = "too_near"
		elif tp.max_steps >= 0 and d > tp.max_steps:
			why = "too_far"
		elif tp.unvisited_only and n.state != MapNode.State.UNVISITED:
			why = "used"
		elif not tp.node_types.is_empty() and not tp.node_types.has(NodeEvents.effective_type(n)):
			why = "type"
		out.append({"id": id, "steps": d, "type": String(NodeEvents.effective_type(n)), "state": int(n.state), "why": why})
	return out


## 一条传送后果的明细：模式、候选、并列集、固定点原因
static func explain(tp: Teleport, graph: MapGraph, from: MapNode) -> Dictionary:
	var mode: String = MODES[int(tp.target)]
	var d := {"mode": mode, "cost": maxi(0, tp.action_cost), "min": tp.min_steps, "max": tp.max_steps,
		"unvisited_only": tp.unvisited_only, "types": Array(tp.node_types).map(func(x: StringName) -> String: return String(x))}
	if tp.target == Teleport.Target.FIXED:
		var raw: Variant = from.content.get(Teleport.CONTENT_KEY, null)
		var id := int(raw) if raw != null else -1
		var fw := "ok"
		if raw == null:
			fw = "none"
		elif id == from.id:
			fw = "self"
		elif not graph.has_node(id):
			fw = "missing"
		d["fixed"] = {"raw": raw, "id": id, "why": fw}
		d["candidates"] = [id] if fw == "ok" else []
		d["tie"] = d["candidates"].duplicate()
		return d
	var rs := rows(tp, graph, from)
	var cands: Array = []
	for r in rs:
		if String(r["why"]) == "":
			cands.append(int(r["id"]))
	d["rows"] = rs
	d["candidates"] = cands
	var tie: Array = cands.duplicate()
	if tp.target != Teleport.Target.RANDOM and not cands.is_empty():
		var best := -1
		for r in rs:
			if String(r["why"]) != "":
				continue
			var s := int(r["steps"])
			if best < 0 or (s < best if tp.target == Teleport.Target.NEAREST else s > best):
				best = s
		tie = []
		for r in rs:
			if String(r["why"]) == "" and int(r["steps"]) == best:
				tie.append(int(r["id"]))
		d["best_steps"] = best
	d["tie"] = tie
	return d


## 这一刻的指纹：事件、选项、所在点、所有点状态、行动钟、固定目标、种子
static func stamp(events: NodeEvents, i: int) -> String:
	var node := events.pending_node()
	var def := events.pending_event()
	if node == null or def == null:
		return ""
	var states: Array = []
	var ids: Array = events.graph.node_ids()
	ids.sort()
	for id in ids:
		var n := events.graph.get_node(id)
		states.append("%d:%d:%s" % [id, int(n.state), String(NodeEvents.effective_type(n))])
	var t := events.travel
	return str(hash("%s|%d|%d|%d|%s|%d|%d|%s" % [String(def.id), i, node.id, node.content_seed, ",".join(states),
		t.clock.total if t != null and t.clock != null else -1, t.current_id if t != null else -1,
		str(node.content.get(Teleport.CONTENT_KEY, "")) ]))


## 挂起事件第 [param i] 个选项的传送明细。只读：上下文现造（原 _event_ctx），本局随机数不动
static func look(events: NodeEvents, i: int) -> Dictionary:
	var def := events.pending_event()
	var node := events.pending_node()
	if def == null or node == null or i < 0 or i >= def.options.size():
		return {"ok": false, "why": "no_pending"}
	var opt := def.options[i] as EventOption
	var tps: Array = []
	var early: Array = []
	var session: Array = []
	var notes: Array = []
	var wait := 0
	var exact := true
	var seen_tp := false
	for o in opt.outcomes:
		var k := _kind(o)
		if o is Teleport:
			tps.append(o)
			seen_tp = true
		elif o is PassTime:
			wait += maxi(0, (o as PassTime).actions)
		if RNG_USERS.has(k) and not seen_tp:
			exact = false
		if EARLY.has(k):
			early.append(EARLY[k])
		if SESSION.has(k):
			# 开战：战前停（pause_before_battle）= 挂战，挡；不停 = 当场打完，赢了没局终照传（记 notes）
			if k == "StartBattle" and not events.pause_before_battle:
				notes.append("battle_inline")
			else:
				session.append(SESSION[k])
	if tps.is_empty():
		return {"ok": false, "why": "no_teleport", "stamp": stamp(events, i)}
	var out := {"ok": true, "why": "", "event": String(def.id), "option": i, "node": node.id, "stamp": stamp(events, i),
		"teleports": [], "wait": wait, "early": early, "session": session, "notes": notes, "exact": exact}
	for tp in tps:
		out["teleports"].append(explain(tp, events.graph, node))
	# 预览：option_state 那份新上下文上抽一次（只用来判灰不灰）
	var pctx := events._event_ctx(node)
	var lr := opt.locked_reason(pctx)
	out["locked"] = lr
	var pv := events._event_ctx(node)
	out["preview"] = (tps[0] as Teleport).pick(pv)
	# 实落点：照 choose 的顺序 —— 同一份上下文先 locked_reason，再按后果顺序 apply（只算传送的那几次抽）
	var landing := -1
	var cost := 0
	if lr == "":
		var cctx := events._event_ctx(node)
		opt.locked_reason(cctx)
		for o in opt.outcomes:
			if o is Teleport:
				var to := (o as Teleport).pick(cctx)
				if to >= 0:
					landing = to
					cost = maxi(0, (o as Teleport).action_cost)
	out["landing"] = landing
	out["cost"] = cost
	out["same"] = landing == int(out["preview"])
	var blocks: Array = []
	if lr != "":
		blocks.append("locked")
	if events.over:
		blocks.append("over")
	if events.travel == null:
		blocks.append("no_travel")
	blocks.append_array(early)
	blocks.append_array(session)
	out["blocks"] = blocks
	out["moves"] = landing >= 0 and blocks.is_empty()
	var t := events.travel
	if out["moves"] and t != null:
		var bill := t.quote(MoveIntent.teleport(node.id, landing, cost), t.paid_steps)
		out["clock"] = wait + int(bill.actions)
		out["landing_first"] = events.graph.get_node(landing).state == MapNode.State.UNVISITED
	else:
		out["clock"] = wait if lr == "" else 0
		out["landing_first"] = false
	return out


## 原 choose 走一次，前后量：位置、行动钟、侵蚀、起点用过、落地首访（moved 带 first）、传送意图几次。
## [param ticket] 非空时先对指纹；[param cfg] 关 / 非布尔：直接原 choose，不量
static func choose(events: NodeEvents, i: int, ticket: String = "", cfg: Mod304Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": events.choose(i), "why": cw, "detail": false}
	var lk := look(events, i)
	if ticket != "" and String(lk.get("stamp", "")) != ticket:
		return {"ok": false, "why": "stale", "look": lk}
	var t := events.travel
	var node := events.pending_node()
	var from := node.id if node != null else -1
	var c0 := t.clock.total if t != null and t.clock != null else 0
	var er := t.erosion if t != null else null
	var b0 := er.eroded_bands if er != null else 0
	var n0 := er.next_at_action if er != null else 0
	var moves: Array = []
	var cb := func(intent: MoveIntent, first: bool) -> void: moves.append([String(intent.kind), intent.from_id, intent.to_id, intent.action_cost, first])
	if t != null:
		t.moved.connect(cb)
	var ok := events.choose(i)
	if t != null:
		t.moved.disconnect(cb)
	var c1 := t.clock.total if t != null and t.clock != null else 0
	var r := {"ok": ok, "why": "", "look": lk, "moves": moves, "clock": c1 - c0, "at": t.current_id if t != null else -1, "diff": []}
	var diff: Array = r["diff"]
	if not bool(lk.get("ok", false)):
		r["why"] = String(lk.get("why", ""))
		return r
	if String(lk["locked"]) != "":
		if ok:
			diff.append("禁选却选上了")
		if c1 != c0:
			diff.append("禁选却扣了 %d 点" % (c1 - c0))
		if t != null and t.current_id != from:
			diff.append("禁选却挪了人")
		r["why"] = "locked"
		return r
	var tele: Array = moves.filter(func(m: Array) -> bool: return m[0] == String(MoveIntent.TELEPORT))
	r["over_after"] = events.over
	if bool(lk["moves"]) and events.over and (lk["notes"] as Array).has("battle_inline"):
		# 当场那一场打输了：局终，原流程不挪
		if not tele.is_empty():
			diff.append("打输局终却传了")
	elif bool(lk["moves"]):
		var held := t != null and t.is_holding()
		if t != null and t.current_id != int(lk["landing"]):
			diff.append("落点 %d != 明细 %d" % [t.current_id, int(lk["landing"])])
		if c1 - c0 != int(lk["clock"]):
			diff.append("行动钟 %d != 明细 %d" % [c1 - c0, int(lk["clock"])])
		if not held and tele.size() != 1:
			diff.append("传送意图 %d 次" % tele.size())
		if not held and tele.size() == 1 and bool(tele[0][4]) != bool(lk["landing_first"]):
			diff.append("首访标记 %s != 明细" % str(tele[0][4]))
		if node != null and not node.is_visited():
			diff.append("起点没标用过")
		r["held"] = held
	else:
		if not tele.is_empty():
			diff.append("明细说不挪，却传了 %d 次" % tele.size())
	if er != null and not er.paused() and er.mechanic != null:
		var bands := b0
		var nxt := n0
		var total := c1
		if er.run != null:
			total = er.run.module_actions(&"erosion", c1)
		while bands < er.max_band and total >= nxt:
			bands += 1
			nxt += maxi(1, er.mechanic.interval_actions)
		if er.eroded_bands != bands:
			diff.append("侵蚀 %d != 照行动钟推的 %d" % [er.eroded_bands, bands])
		r["erosion"] = [b0, er.eroded_bands]
	return r
