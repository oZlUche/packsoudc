## MOD-551：事件首访与新地点探索分开记。独立记下出发点、实际落点与点的事用没用过（点的状态），
## 每次经由原旅程的 apply / finish_arrival / cancel_arrival / wait 之后，与它的 moved 首访、arrivals、exploration、distance、history 对照。
## 记账时机分开：到点前扣时与路程（apply 当下）、挂起（不落地、不记首访与探索）、完成（这时才落地）、取消（不落地，位置与历史由调用方定）。
## 预览只在到过的点的副本上算。只读：不改结算、不改点的状态；局终得分与角色专属效果不在这里。
class_name Mod551Ledger
extends RefCounted

var on := true
var why := "default"
var travel: MapTravel = null
var seen := {}
var explore := 0
var dist := 0
var hist: Array = []
var held := {}
var rows: Array = []
var _emits: Array = []


static func watch(p_travel: MapTravel, raw: Variant = {}) -> Mod551Ledger:
	var l := Mod551Ledger.new()
	var cfg := Mod551Keys.resolve(raw)
	l.on = cfg.on
	l.why = cfg.why
	l.travel = p_travel
	if not l.on:
		return l
	l.seen = p_travel.arrivals.duplicate()
	l.explore = p_travel.exploration
	l.dist = p_travel.distance
	l.hist = Array(p_travel.history).duplicate()
	p_travel.moved.connect(l._on_moved)
	p_travel.arrival_cancelled.connect(l._on_cancelled)
	return l


func unbind() -> void:
	if travel != null and on:
		if travel.moved.is_connected(_on_moved):
			travel.moved.disconnect(_on_moved)
		if travel.arrival_cancelled.is_connected(_on_cancelled):
			travel.arrival_cancelled.disconnect(_on_cancelled)
	travel = null


func _on_moved(intent: MoveIntent, first_visit: bool) -> void:
	_emits.append(["moved", intent.to_id, first_visit])


func _on_cancelled(intent: MoveIntent, first_visit: bool) -> void:
	_emits.append(["cancelled", intent.to_id, first_visit])


func _unused(id: int) -> bool:
	var g := travel.graph
	return g != null and g.has_node(id) and g.get_node(id).state == MapNode.State.UNVISITED


## 独立判这一意图能不能走（不问 accepts）
func _own_refusal(intent: MoveIntent) -> String:
	if not held.is_empty():
		return "holding"
	if intent == null or travel.graph == null:
		return "no_node"
	if intent.kind != MoveIntent.STEP and intent.kind != MoveIntent.TELEPORT:
		return "kind"
	if intent.from_id != travel.current_id:
		return "stale"
	if not travel.graph.has_node(intent.to_id) or intent.to_id == intent.from_id:
		return "no_node"
	if intent.kind == MoveIntent.STEP:
		var edge := false
		for e in travel.graph.edges:
			if (e.from_id == intent.from_id and e.to_id == intent.to_id) or (not e.directed and e.to_id == intent.from_id and e.from_id == intent.to_id):
				edge = true
		if not edge:
			return "no_edge"
	if intent.action_cost < 0:
		return "cost"
	return ""


## 走一步（或传送）：经由原 apply
func go(intent: MoveIntent) -> Dictionary:
	if not on:
		return {"own": "off", "ok": travel.apply(intent)}
	var why_not := _own_refusal(intent)
	var first := _unused(intent.to_id)
	var clock0 := travel.clock.total
	_emits = []
	var ok := travel.apply(intent)
	var row := {"op": "go", "kind": String(intent.kind), "from": intent.from_id, "to": intent.to_id,
		"passes": Array(intent.passes_through), "refused": why_not, "ok": ok, "first": first, "held": false}
	if why_not != "":
		row.expect_ok = false
	else:
		row.expect_ok = true
		dist += 1 + intent.passes_through.size()
		hist.append(intent.to_id)
		if travel.is_holding():
			row.held = true
			held = {"to": intent.to_id, "kind": intent.kind, "first": first}
		else:
			_land(intent.to_id, intent.kind, row)
	row.spent = travel.clock.total - clock0
	return _close(row, first)


## 落地：首访跟点的事用没用过走，探索跟到过的点走（只有步行首次落地才加）
func _land(to: int, kind: StringName, row: Dictionary) -> void:
	row.new_place = not seen.has(to)
	if row.new_place:
		seen[to] = true
		if kind == MoveIntent.STEP:
			explore += 1
			row.explore_add = 1
	row.landed = true


func finish() -> Dictionary:
	if not on:
		return {"own": "off", "ok": travel.finish_arrival()}
	_emits = []
	var row := {"op": "finish", "expect_ok": not held.is_empty()}
	var first := false
	if not held.is_empty():
		first = bool(held.first) and _unused(int(held.to))
		row.to = held.to
		row.first = first
		_land(int(held.to), held.kind, row)
		held = {}
	row.ok = travel.finish_arrival()
	return _close(row, first)


func cancel() -> Dictionary:
	if not on:
		return {"own": "off", "ok": travel.cancel_arrival()}
	_emits = []
	var row := {"op": "cancel", "expect_ok": not held.is_empty()}
	var first := false
	if not held.is_empty():
		first = bool(held.first)
		row.to = held.to
		row.first = first
		held = {}
	row.ok = travel.cancel_arrival()
	return _close(row, first)


func wait(actions: int) -> Dictionary:
	if not on:
		travel.wait(actions)
		return {"own": "off"}
	_emits = []
	var clock0 := travel.clock.total
	travel.wait(actions)
	var row := {"op": "wait", "actions": actions, "expect_ok": true, "ok": true}
	row.spent = travel.clock.total - clock0
	return _close(row, false)


## 调用方把人退回去之后（猎手驱逐那种）：位置变、历史多一格，路程与到过的点不变
func after_back() -> Dictionary:
	if not on:
		return {"own": "off"}
	_emits = []
	hist.append(travel.current_id)
	var row := {"op": "back", "to": travel.current_id, "expect_ok": true, "ok": true}
	return _close(row, false)


## 预览：只在到过的点的副本上登记，实走账不动
func preview(intent: MoveIntent) -> Dictionary:
	var before := var_to_str(travel.to_dict())
	var copy := travel.arrivals.duplicate()
	var bill := travel.quote(intent, travel.paid_steps)
	var add := MapTravel.register_arrival(intent, copy)
	var own_add := int(not seen.has(intent.to_id) and intent.kind == MoveIntent.STEP) if on else -1
	return {"op": "preview", "bill": bill, "add": add, "own_add": own_add, "untouched": var_to_str(travel.to_dict()) == before,
		"copy_has": copy.has(intent.to_id), "real_has": travel.arrivals.has(intent.to_id)}


func _close(row: Dictionary, first: bool) -> Dictionary:
	row.emits = _emits.duplicate()
	var diffs: Array = []
	if bool(row.ok) != bool(row.expect_ok):
		diffs.append("ok")
	var want: Array = []
	if row.get("landed", false) and bool(row.ok):
		want.append(["moved", int(row.to), first])
	if row.op == "cancel" and bool(row.ok):
		want.append(["cancelled", int(row.to), first])
	if row.emits != want:
		diffs.append("emits")
	var keys: Array = travel.arrivals.keys()
	keys.sort()
	var mine: Array = seen.keys()
	mine.sort()
	if keys != mine:
		diffs.append("arrivals")
	if travel.exploration != explore:
		diffs.append("exploration")
	if travel.distance != dist:
		diffs.append("distance")
	if Array(travel.history) != hist:
		diffs.append("history")
	if travel.is_holding() != (not held.is_empty()):
		diffs.append("holding")
	row.state = {"at": travel.current_id, "arrivals": mine.size(), "exploration": explore, "distance": dist, "history": hist.size()}
	row.diffs = diffs
	rows.append(row)
	return row
