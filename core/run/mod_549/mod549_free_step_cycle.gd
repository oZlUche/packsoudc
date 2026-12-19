## MOD-549：免费步周期与实际行动点扣费。沿真实入口（RunState.step_to / relocate、MapTravel.wait）逐步走，
## 每步前后对 MapTravel.quote / next_step_free / cost_of 与 ActionPreview 的副本取数，再用独立公式复算：
## 免费 = 周期 > 0 且已付步数 ≥ 周期；免费扣 0、计数回 0；否则扣 原价 × max(1, 倍数)、计数 +1。
## 两本账分开记：意图次数（每次移动请求，含被拒）和实际消耗（时钟增量）。只读，不改宿主。
class_name Mod549FreeStepCycle
extends RefCounted

const NO_COST := -999


## 独立公式：这一步该是什么样
static func expect(every: int, mult: int, paid: int, cost: int) -> Dictionary:
	var free := every > 0 and paid >= every
	return {"free": free, "actions": 0 if free else cost * maxi(1, mult), "paid": 0 if free else paid + 1}


## 来回走的一对点：脚下 a 与 id 最小、双向都解析得出的邻点 b。b 先标成走过（不触发点事件，只看扣费）
static func pair(s: RunState) -> Array:
	var a := s.travel.current_id
	var b := -1
	for id in s.travel.available_moves():
		if MapNavigator.resolve_step(s.map, id, a) != null and (b < 0 or id < b):
			b = id
	if b >= 0:
		s.travel.mark_visited(b)
	return [a, b]


## 不在 [param avoid] 里、也不与脚下相邻的点（id 从小到大取 [param n] 个）
static func others(s: RunState, avoid: Array, n: int) -> Array[int]:
	var near := s.travel.available_moves()
	var out: Array[int] = []
	for id in s.map.node_ids():
		if out.size() >= n:
			break
		if id != s.travel.current_id and not near.has(id) and not avoid.has(id):
			out.append(id)
	return out


static func _snap(s: RunState) -> Dictionary:
	var tv := s.travel
	return {"paid": tv.paid_steps, "clock": tv.clock.total, "last": tv.last_cost, "arrivals": tv.arrivals.size(),
		"distance": tv.distance, "exploration": tv.exploration, "at": tv.current_id, "history": tv.history.size()}


## 按计划走。计划每项是字典，"op" 取：
## step（来回点对里去另一头）/ far（走向不相邻点，应被拒）/ tp（传送到远点，"via" 途经几个点，"cost" 价）/ tp_home（传送回 a）/
## wait（"n" 点）/ path（预览 "k" 步来回再逐步实走）/ every、mult、edge（注入：周期、倍数、点对边价，"v"）/ refresh（宿主自己重算负重与周期）
static func run(s: RunState, plan: Array) -> Dictionary:
	var ends := pair(s)
	var far: Array[int] = others(s, ends, 1)
	var tv := s.travel
	var o := {"every": tv.free_step_every, "mult": tv.action_cost_mult, "paid": tv.paid_steps}
	var rows: Array[Dictionary] = []
	var led := {"intents": 0, "refused": 0, "spent": 0, "oracle": 0, "free": 0, "zeros": [] as Array[int]}
	for p in plan:
		var op := String(p["op"])
		if op == "path":
			_path(s, ends, int(p["k"]), o, rows, led)
			continue
		_put(_one(s, ends, far, p, o, led), rows, led)
	var diffs: Array[String] = []
	for r in rows:
		for d in r["diffs"]:
			diffs.append("#%d %s：%s" % [r["i"], r["op"], d])
	if int(led["spent"]) != int(led["oracle"]):
		diffs.append("实际消耗 %d 不等于 复算 %d" % [led["spent"], led["oracle"]])
	return {"rows": rows, "ledger": led, "pair": ends, "far": far, "diffs": diffs}


static func _one(s: RunState, ends: Array, far: Array[int], p: Dictionary, o: Dictionary, led: Dictionary) -> Dictionary:
	var tv := s.travel
	var op := String(p["op"])
	var row := {"op": op, "from": tv.current_id, "to": -1, "ok": true, "inject": false, "cost": NO_COST, "preview": NO_COST,
		"clean": true, "free0": tv.next_step_free(), "want": {}, "diffs": [] as Array[String],
		"every": tv.free_step_every, "mult": tv.action_cost_mult}
	match op:
		"every", "mult", "edge":
			row["inject"] = true
			var v := int(p["v"])
			if op == "every":
				tv.free_step_every = v
				o["every"] = v
			elif op == "mult":
				tv.action_cost_mult = v
				o["mult"] = v
			else:
				for pr in [[ends[0], ends[1]], [ends[1], ends[0]]]:
					var e := MapNavigator.edge_for_step(s.map, pr[0], pr[1])
					if e != null:
						e.action_cost = v
			row["v"] = v
			row["before"] = _snap(s)
			row["after"] = row["before"]
			return row
		"refresh":
			s.refresh_encumbrance()
			o["every"] = 0     # 通用角色、没有熟门熟路：宿主重算回 0
			o["mult"] = tv.action_cost_mult     # 负重倍数照宿主（通用开局轻装 = 1）
			row["v"] = tv.free_step_every
			row["before"] = _snap(s)
			row["after"] = row["before"]
			if tv.free_step_every != 0:
				(row["diffs"] as Array[String]).append("重算后周期 %d，通用角色应为 0" % tv.free_step_every)
			return row
	var b := _snap(s)
	row["before"] = b
	var intent: MoveIntent = null
	var pv := {}
	if op == "wait":
		var n := int(p["n"])
		row["to"] = tv.current_id
		pv = ActionPreview.waiting(s, n)
		_clean(s, b, row)
		tv.wait(n)
		row["want"] = {"free": false, "actions": n, "paid": int(o["paid"])}
	else:
		led["intents"] = int(led["intents"]) + 1
		var to := -1
		if op == "step":
			to = int(ends[1]) if tv.current_id == int(ends[0]) else int(ends[0])
			intent = MapNavigator.resolve_step(s.map, tv.current_id, to)
			pv = ActionPreview.of(s, [to] as Array[int])
		elif op == "far":
			to = far[0] if not far.is_empty() else -1
			intent = MapNavigator.resolve_step(s.map, tv.current_id, to)
			pv = ActionPreview.of(s, [to] as Array[int])
		else:
			to = int(ends[0]) if op == "tp_home" else (far[0] if not far.is_empty() else -1)
			intent = MoveIntent.teleport(tv.current_id, to, int(p.get("cost", 1)))
			if op == "tp":
				for id in others(s, [ends[0], ends[1], to], int(p.get("via", 0))):
					intent.passes_through.append(id)
				s.travel.mark_visited(to)
			pv = ActionPreview.relocation(s, intent)
		row["to"] = to
		row["cost"] = tv.cost_of(intent) if intent != null else NO_COST
		_clean(s, b, row)
		row["ok"] = s.step_to(to) if op == "step" or op == "far" else s.relocate(intent)
		if row["ok"]:
			row["want"] = expect(int(o["every"]), int(o["mult"]), int(o["paid"]), intent.action_cost)
		else:
			led["refused"] = int(led["refused"]) + 1
			row["want"] = {"free": false, "actions": 0, "paid": int(o["paid"])}
	row["preview"] = int(pv.get(ActionPreview.ACTIONS, NO_COST)) if not pv.is_empty() else NO_COST
	var a := _snap(s)
	row["after"] = a
	_settle(row, b, a, o, led)
	return row


## 预览不写回：取预览前后的快照必须一样
static func _clean(s: RunState, b: Dictionary, row: Dictionary) -> void:
	var now := _snap(s)
	if now != b:
		row["clean"] = false
		(row["diffs"] as Array[String]).append("预览写回了旅程：%s → %s" % [b, now])


static func _settle(row: Dictionary, b: Dictionary, a: Dictionary, o: Dictionary, led: Dictionary) -> void:
	var w: Dictionary = row["want"]
	var spent := int(a["clock"]) - int(b["clock"])
	row["spent"] = spent
	var d: Array[String] = row["diffs"]
	if spent != int(w["actions"]):
		d.append("时钟 +%d，复算 %d" % [spent, w["actions"]])
	if int(a["paid"]) != int(w["paid"]):
		d.append("已付步数 %d，复算 %d" % [a["paid"], w["paid"]])
	var op := String(row["op"])
	if op == "wait" or not row["ok"]:
		if int(a["last"]) != int(b["last"]):
			d.append("最近一次花费被改：%d → %d" % [b["last"], a["last"]])
	else:
		if int(a["last"]) != int(w["actions"]):
			d.append("last_cost %d，复算 %d" % [a["last"], w["actions"]])
		if bool(row["free0"]) != bool(w["free"]):
			d.append("next_step_free %s，复算 %s" % [row["free0"], w["free"]])
		if int(row["cost"]) != int(w["actions"]):
			d.append("cost_of %d，复算 %d" % [row["cost"], w["actions"]])
	if row["ok"] and int(row["preview"]) != int(w["actions"]):
		d.append("预览 %d，复算 %d" % [row["preview"], w["actions"]])
	if not row["ok"] and int(row["preview"]) != NO_COST:
		d.append("被拒的这一步预览却给了价 %d" % row["preview"])
	o["paid"] = int(w["paid"])
	led["spent"] = int(led["spent"]) + spent
	led["oracle"] = int(led["oracle"]) + int(w["actions"])
	if bool(w["free"]):
		led["free"] = int(led["free"]) + 1


## 预览 k 步来回（一份副本报一个总价），再逐步实走；总价 = 实走时钟增量 = 复算
static func _path(s: RunState, ends: Array, k: int, o: Dictionary, rows: Array[Dictionary], led: Dictionary) -> void:
	var tv := s.travel
	var route: Array[int] = []
	var at := tv.current_id
	for _j in k:
		at = int(ends[1]) if at == int(ends[0]) else int(ends[0])
		route.append(at)
	var b := _snap(s)
	var pv := ActionPreview.of(s, route)
	var head := {"op": "path", "from": tv.current_id, "to": route[-1], "ok": true, "inject": false, "cost": NO_COST, "clean": true,
		"free0": tv.next_step_free(), "want": {}, "diffs": [] as Array[String], "before": b, "k": k,
		"every": tv.free_step_every, "mult": tv.action_cost_mult,
		"preview": int(pv.get(ActionPreview.ACTIONS, NO_COST)) if not pv.is_empty() else NO_COST}
	_clean(s, b, head)
	var sim := {"paid": int(o["paid"]), "sum": 0}
	for _j in k:
		var w := expect(int(o["every"]), int(o["mult"]), int(sim["paid"]), MapNavigator.resolve_step(s.map, ends[0], ends[1]).action_cost)
		sim["paid"] = w["paid"]
		sim["sum"] = int(sim["sum"]) + int(w["actions"])
	head["want_sum"] = sim["sum"]
	if int(head["preview"]) != int(sim["sum"]):
		(head["diffs"] as Array[String]).append("整段预览 %d，复算 %d" % [head["preview"], sim["sum"]])
	head["i"] = rows.size()
	rows.append(head)
	var start := tv.clock.total
	for _j in k:
		_put(_one(s, ends, [] as Array[int], {"op": "step"}, o, led), rows, led)
	head["walked"] = tv.clock.total - start
	if int(head["walked"]) != int(head["preview"]):
		(head["diffs"] as Array[String]).append("整段实走 %d 不等于 预览 %d" % [head["walked"], head["preview"]])


## 编号入表；走成的移动把计数归 0 的，记进回零点
static func _put(row: Dictionary, rows: Array[Dictionary], led: Dictionary) -> void:
	row["i"] = rows.size()
	rows.append(row)
	var op := String(row["op"])
	if op != "wait" and row.has("spent") and row["ok"] and int(row["after"]["paid"]) == 0:
		(led["zeros"] as Array[int]).append(int(row["i"]))
