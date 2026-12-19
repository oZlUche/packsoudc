## MOD-505：移动意图失效后能否落地及扣费的核对。
##
## 只读宿主：在 [method MapTravel.apply] 前记下提交瞬间的图和意图（出发点、目标在不在、那条路在不在、现价、挂起），
## 按 [method MapTravel._refusal] 的次序独立推出该给的拒绝码；再走一次真实的直接提交，
## 对照 accepts、apply 返回、refused 次数与码、时钟、所在点、走过、已访、moved 次数。
## 只看单次直接提交：不碰路标、多步报价、平行边选路。
class_name Mod505IntentRefusal
extends RefCounted


## 提交瞬间的图与意图
static func snap(tv: MapTravel, intent: MoveIntent) -> Dictionary:
	var s := {"holding": not tv.held.is_empty(), "null": intent == null, "here": tv.current_id}
	if intent == null:
		return s
	s["kind"] = String(intent.kind)
	s["from"] = intent.from_id
	s["to"] = intent.to_id
	s["cost"] = intent.action_cost
	s["to_exists"] = tv.graph != null and tv.graph.nodes.has(intent.to_id)
	var edge: MapEdge = null
	if tv.graph != null and intent.from_id != intent.to_id:
		for e in tv.graph.edges:
			var other := e.to_id if e.from_id == intent.from_id else (e.from_id if e.to_id == intent.from_id else -1)
			if other == intent.to_id and (not e.directed or e.from_id == intent.from_id):
				edge = e
				break
	s["edge"] = edge != null
	s["edge_cost"] = edge.action_cost if edge != null else -999
	s["price_drift"] = edge != null and edge.action_cost != intent.action_cost
	s["dest_unvisited"] = bool(s["to_exists"]) and tv.graph.get_node(intent.to_id).state == MapNode.State.UNVISITED
	return s


## 独立推出的拒绝码（"" = 该放行）
static func want_code(s: Dictionary) -> String:
	if bool(s["holding"]):
		return "stale"
	if bool(s["null"]):
		return "no_node"
	if s["kind"] != "step" and s["kind"] != "teleport":
		return "stale"
	if int(s["from"]) != int(s["here"]):
		return "stale"
	if not bool(s["to_exists"]) or int(s["to"]) == int(s["from"]):
		return "no_node"
	if s["kind"] == "step" and not bool(s["edge"]):
		return "not_adjacent"
	if int(s["cost"]) < 0:
		return "stale"
	return ""


## 走一次真实的直接提交并对照
static func submit(tv: MapTravel, intent: MoveIntent) -> Dictionary:
	var s := snap(tv, intent)
	var code := want_code(s)
	var bill := tv.quote(intent, tv.paid_steps) if intent != null and code == "" else {}
	var refusals: Array = []
	var moves: Array = []
	var on_ref := func(_i: MoveIntent, _why: String, c: StringName) -> void: refusals.append(String(c))
	var on_move := func(_i: MoveIntent, first: bool) -> void: moves.append(first)
	tv.refused.connect(on_ref)
	tv.moved.connect(on_move)
	var before := {"clock": tv.clock.total, "here": tv.current_id, "history": tv.history.size(), "arrivals": tv.arrivals.size(),
		"exploration": tv.exploration, "distance": tv.distance, "paid": tv.paid_steps}
	var dest_state := tv.graph.get_node(intent.to_id).state if intent != null and tv.graph.nodes.has(intent.to_id) else -1
	var accepted := tv.accepts(intent)
	var ok := tv.apply(intent)
	tv.refused.disconnect(on_ref)
	tv.moved.disconnect(on_move)
	var after := {"clock": tv.clock.total, "here": tv.current_id, "history": tv.history.size(), "arrivals": tv.arrivals.size(),
		"exploration": tv.exploration, "distance": tv.distance, "paid": tv.paid_steps}
	var diffs: Array[String] = []
	if accepted != (code == ""):
		diffs.append("accepts %s" % accepted)
	if ok != (code == ""):
		diffs.append("apply %s" % ok)
	if code != "":
		if refusals != [code]:
			diffs.append("refused %s，应为 [%s]" % [str(refusals), code])
		if after != before or not moves.is_empty():
			diffs.append("拒绝后状态变了")
		if intent != null and tv.graph.nodes.has(intent.to_id) and tv.graph.get_node(intent.to_id).state != dest_state:
			diffs.append("拒绝后目标已访变了")
	else:
		if not refusals.is_empty():
			diffs.append("放行却发了 refused")
		if int(after["clock"]) - int(before["clock"]) != int(bill["actions"]):
			diffs.append("时钟 +%d，应为 +%d" % [int(after["clock"]) - int(before["clock"]), int(bill["actions"])])
		if int(after["here"]) != intent.to_id or int(after["history"]) != int(before["history"]) + 1:
			diffs.append("所在点 / 走过不对")
		var held := not tv.held.is_empty()
		if moves.size() != (0 if held else 1):
			diffs.append("moved %d 次" % moves.size())
	return {"snap": s, "code": code, "accepted": accepted, "ok": ok, "refusals": refusals, "moves": moves,
		"charged": int(after["clock"]) - int(before["clock"]), "diffs": diffs, "held": not tv.held.is_empty()}


## 通用小图：1—2（1 点）、2—3（2 点）、1—4（1 点）、3 与 4 不相连；人站在 1
static func small_graph() -> MapTravel:
	var g := MapGraph.new()
	for id in [1, 2, 3, 4]:
		var n := MapNode.new()
		n.id = id
		n.type = &"search"
		g.add_node(n)
	g.connect_nodes(1, 2, &"", 1)
	g.connect_nodes(2, 3, &"", 2)
	g.connect_nodes(1, 4, &"", 1)
	var tv := MapTravel.new(g)
	tv.start_at(1)
	return tv
