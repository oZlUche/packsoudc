## MOD-543：单步移动从预检到离点后的重新报价。
##
## 只读宿主：走真实入口 [method RunState.step_to]。预检时（[method MapNavigator.resolve_step] + accepts）记一份路与价，
## 离点（[signal RunState.leaving]）之后、真正提交前再按当时的图独立解析一次，推出提交会不会被拒、该扣几点；
## 同时按次序记 leaving / refused / moved / stepped，以及点上会话、地面物品、按点暂存、时钟、位置的前后。
## 故障注入（离点回调里改价、删边、改负）只用来区分「上层重取报价」与「底层信任旧意图」，不据此认定实局故障。
class_name Mod543StepRequote
extends RefCounted


## 走一步并记录。[param pre]：提交前对局面做的改动（可空）；[param inject]：离点回调里做的改动（可空）
static func step(s: RunState, to_id: int, pre: Callable = Callable(), inject: Callable = Callable()) -> Dictionary:
	if pre.is_valid():
		pre.call(s)
	var tv := s.travel
	var here := tv.current_id
	var seq: Array = []
	var rec := {"here": here, "to": to_id, "log": seq}
	var pre_intent := MapNavigator.resolve_step(s.map, here, to_id)
	rec["pre_cost"] = pre_intent.action_cost if pre_intent != null else -999
	rec["pre_code"] = _code(tv, pre_intent)
	rec["clock0"] = tv.clock.total
	rec["ground0"] = s.storage.item_count() if s.storage != null else 0
	rec["stored0"] = _stored(s, here)
	rec["handled0"] = s.events.last_handled_id if s.events != null else -1
	rec["history0"] = tv.history.size()
	var on_leave_inject := func(_id: int) -> void:
		if inject.is_valid():
			inject.call(s)
			seq.append("inject")
	var on_leave := func(id: int) -> void:
		seq.append("leaving")
		var sub := MapNavigator.resolve_step(s.map, id, to_id)
		rec["sub_cost"] = sub.action_cost if sub != null else -999
		rec["sub_code"] = _code(tv, sub)
		rec["sub_bill"] = int(tv.quote(sub, tv.paid_steps)["actions"]) if sub != null and rec["sub_code"] == "" else 0
		rec["ground_at_leave"] = s.storage.item_count() if s.storage != null else 0
	var on_ref := func(_i: MoveIntent, _why: String, code: StringName) -> void: seq.append("refused:" + String(code))
	var on_move := func(_i: MoveIntent, _first: bool) -> void: seq.append("moved")
	var on_step := func(_id: int, reason: StringName) -> void: seq.append("stepped:" + String(reason))
	s.leaving.connect(on_leave_inject)
	s.leaving.connect(on_leave)
	tv.refused.connect(on_ref)
	tv.moved.connect(on_move)
	s.stepped.connect(on_step)
	var ok := s.step_to(to_id)
	s.leaving.disconnect(on_leave_inject)
	s.leaving.disconnect(on_leave)
	tv.refused.disconnect(on_ref)
	tv.moved.disconnect(on_move)
	s.stepped.disconnect(on_step)
	rec["ok"] = ok
	rec["charged"] = tv.clock.total - int(rec["clock0"])
	rec["at"] = tv.current_id
	rec["ground1"] = s.storage.item_count() if s.storage != null else 0
	rec["stored1"] = _stored(s, here)
	rec["handled1"] = s.events.last_handled_id if s.events != null else -1
	rec["held"] = tv.is_holding()
	rec["history1"] = tv.history.size()
	rec["diffs"] = _judge(rec)
	return rec


## 独立判定一个意图会被怎样拒（与 MOD-505 同一套次序，这里只看单步）
static func _code(tv: MapTravel, intent: MoveIntent) -> String:
	if tv.is_holding():
		return "stale"
	if intent == null:
		return "not_adjacent"
	if intent.from_id != tv.current_id:
		return "stale"
	if not tv.graph.has_node(intent.to_id) or intent.to_id == intent.from_id:
		return "no_node"
	if intent.action_cost < 0:
		return "stale"
	return ""


static func _stored(s: RunState, id: int) -> int:
	var m := NodeStorageModule.of(s)
	if m == null:
		return -1
	var c: Variant = m.nodes.get(id, [])
	return (c as Array).size() if c is Array else 0


## 推算的次序与账：预检拒 = 只发 refused、什么都不动；预检过 = 先离点，再按离点后的图提交
static func _judge(rec: Dictionary) -> Array[String]:
	var d: Array[String] = []
	var seq: Array = rec["log"]
	if String(rec["pre_code"]) != "":
		if seq != ["refused:" + String(rec["pre_code"])]:
			d.append("预检拒：次序 %s" % str(seq))
		if int(rec["charged"]) != 0 or int(rec["at"]) != int(rec["here"]) or int(rec["ground1"]) != int(rec["ground0"]) or int(rec["stored1"]) != int(rec["stored0"]):
			d.append("预检拒却动了东西")
		if bool(rec["ok"]):
			d.append("预检拒却返回 true")
		return d
	var lead: Array = seq.filter(func(x: String) -> bool: return x != "inject")
	if lead.is_empty() or lead[0] != "leaving":
		d.append("没有先离点：%s" % str(seq))
		return d
	var sub := String(rec.get("sub_code", ""))
	if sub != "":
		if lead != ["leaving", "refused:" + sub]:
			d.append("提交拒：次序 %s" % str(seq))
		if int(rec["charged"]) != 0 or int(rec["at"]) != int(rec["here"]) or bool(rec["ok"]):
			d.append("提交拒却扣了 / 挪了")
	else:
		var want_tail: Array = ["leaving"]
		if not bool(rec["held"]):
			want_tail.append("moved")
		want_tail.append("stepped:step")
		if lead != want_tail:
			d.append("提交过：次序 %s，应为 %s" % [str(lead), str(want_tail)])
		if int(rec["charged"]) != int(rec["sub_bill"]):
			d.append("扣 %d，按提交时的路应扣 %d" % [int(rec["charged"]), int(rec["sub_bill"])])
		if int(rec["at"]) != int(rec["to"]) or not bool(rec["ok"]):
			d.append("没走到")
	return d


## 当前点的一个没走过的邻点（id 最小的）；没有 -1
static func neighbor(s: RunState) -> int:
	var best := -1
	for id in s.travel.available_moves():
		if not s.map.get_node(id).is_visited() and (best < 0 or id < best):
			best = id
	return best


## 不相邻的点（id 最小的）；没有 -1
static func far_node(s: RunState) -> int:
	var near := s.travel.available_moves()
	for id in s.map.node_ids():
		if id != s.travel.current_id and not near.has(id):
			return id
	return -1
