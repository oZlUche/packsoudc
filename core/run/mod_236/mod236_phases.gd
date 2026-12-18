## MOD-236：长战加时与衰竭的只读阶段结果。只看原战报日志和 [OvertimeRules] 的时刻表，按原战斗时间定位：
## 预定时点（规则排到的）和实际触发（日志里真发生的）分开列；双方各自的加时层数、增伤、生命上限变化分开列。
## 不改规则、不改结算；关提示只是不出阶段表，战斗本身一样。
class_name Mod236Phases
extends RefCounted

const K := preload("res://core/run/mod_236/mod236_keys.gd")


## 规则在 [0, upto] 内排到的时点（定点）。同一刻加时在前、衰竭在后（与 BattleSim._resolve_system 的顺序一致）
static func planned(rules: OvertimeRules, upto: int) -> Array:
	var out: Array = []
	var i := 0
	while rules.overtime_at(i) <= upto:
		out.append({"kind": "overtime", "index": i, "at": rules.overtime_at(i)})
		i += 1
	var j := 0
	while rules.decay_at(j) <= upto:
		out.append({"kind": "decay", "index": j, "at": rules.decay_at(j)})
		j += 1
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["at"]) != int(b["at"]):
			return int(a["at"]) < int(b["at"])
		return String(a["kind"]) > String(b["kind"]))     # overtime > decay：同刻加时在前
	return out


## 结束：胜方、时长、原因（time_limit / both_down / decay / damage）
static func end_of(r: BattleResult) -> Dictionary:
	var died: Array = []
	for i in r.log.size():
		var e := r.log[i]
		if e.name == BattleEvent.DIED and e.side >= 0:
			died.append([e.side, e.time, i])
	var reason := "damage"
	if r.winner < 0:
		reason = "time_limit"
	elif died.is_empty():
		reason = "none"
	else:
		var sides := {}
		for d in died:
			sides[int(d[0])] = true
		if sides.size() > 1:
			reason = "both_down"
		else:
			var last: Array = died[died.size() - 1]
			reason = "decay" if _decay_kill(r, int(last[0]), int(last[1])) else "damage"
	return {"winner": r.winner, "duration": r.duration, "reason": reason,
		"died": died.map(func(d: Array) -> Dictionary: return {"side": d[0], "at": d[1], "event": d[2]})}


## 倒下那一刻：这一方吃了衰竭、同一刻没受到实际伤害 → 衰竭收的尾
static func _decay_kill(r: BattleResult, side: int, at: int) -> bool:
	var decayed := false
	for e in r.log:
		if e.time != at or e.side != side:
			continue
		if e.name == BattleEvent.DAMAGE and e.get_int(&"amount") > 0:
			return false
		if e.name == BattleEvent.STATUS_STACKED and String(e.payload.get("buff", "")) == String(OvertimeRules.DECAY_ID):
			decayed = true
	return decayed


static func _hp_pair(snap: Dictionary, side: int) -> Array:
	var sides: Array = snap.get("sides", [])
	if side >= sides.size():
		return [0, 0]
	var res: Dictionary = (sides[side] as Dictionary).get("resources", {})
	var p: Variant = res.get(String(BattleStats.RES_HP), res.get(BattleStats.RES_HP, [0, 0]))
	return [int(p[0]), int(p[1])] if p is Array and (p as Array).size() >= 2 else [0, 0]


static func _axis_system(snap: Dictionary, side: int) -> int:
	var sides: Array = snap.get("sides", [])
	if side >= sides.size():
		return 0
	var ax: Dictionary = (sides[side] as Dictionary).get("axes", {})
	var p: Variant = ax.get(String(StatAxes.DAMAGE_TAKEN), [0, 0])
	return int(p[1]) if p is Array and (p as Array).size() >= 2 else 0


## 阶段结果。[param rules] 为空 = 默认那份（与 BattleSim 一样）
static func read(r: BattleResult, rules: OvertimeRules = null, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	var out := {"on": k["on"], "why": k["why"], "end": end_of(r)}
	if not bool(k["on"]):
		return out
	rules = OvertimeRules.or_default(rules)
	var step := StatAxes.step_of(StatAxes.DAMAGE_TAKEN)
	var fired: Array = []
	var decay_times: Array = []
	var sides: Array = []
	for s in 2:
		var hp := _hp_pair(r.initial, s)
		sides.append({"side": s, "overtime": 0, "axis_stacks": 0, "percent": 0, "decay": 0,
			"max_hp_start": hp[1], "max_hp_end": _hp_pair(r.final, s)[1], "max_hp_lost": 0,
			"axis_start": _axis_system(r.initial, s), "axis_end": _axis_system(r.final, s), "rows": []})
	for i in r.log.size():
		var e := r.log[i]
		if e.name == BattleEvent.OVERTIME_STACKED:
			fired.append({"kind": "overtime", "index": e.get_int(&"count") - 1, "at": e.time, "event": i,
				"percent": e.get_int(&"count") * e.get_int(&"percent")})
		elif e.name == BattleEvent.AXIS_SHIFTED and bool(e.payload.get("system", false)) \
				and String(e.payload.get("axis", "")) == String(StatAxes.DAMAGE_TAKEN) and e.side >= 0 and e.side < 2:
			var sd: Dictionary = sides[e.side]
			sd["overtime"] = int(sd["overtime"]) + 1
			sd["axis_stacks"] = int(sd["axis_stacks"]) + e.get_int(&"delta")
			sd["percent"] = roundi(float(sd["axis_stacks"]) * step)
			(sd["rows"] as Array).append({"kind": "overtime", "at": e.time, "event": i,
				"count": sd["overtime"], "percent": sd["percent"]})
		elif e.name == BattleEvent.STATUS_STACKED and String(e.payload.get("buff", "")) == String(OvertimeRules.DECAY_ID) \
				and String(e.payload.get("reason", "")) == "system" and e.side >= 0 and e.side < 2:
			var sd2: Dictionary = sides[e.side]
			sd2["decay"] = e.get_int(&"stacks")
			sd2["max_hp_lost"] = roundi(float(sd2["decay"]) * rules.decay_amount)
			(sd2["rows"] as Array).append({"kind": "decay", "at": e.time, "event": i, "count": sd2["decay"],
				"max_hp": int(sd2["max_hp_start"]) - int(sd2["max_hp_lost"])})
			if not decay_times.has(e.time):
				decay_times.append(e.time)
				fired.append({"kind": "decay", "index": decay_times.size() - 1, "at": e.time, "event": i,
					"amount": roundi(rules.decay_amount)})
	var plan := planned(rules, r.duration)
	for p in plan:
		p["fired"] = fired.any(func(f: Dictionary) -> bool:
			return f["kind"] == p["kind"] and int(f["index"]) == int(p["index"]) and int(f["at"]) == int(p["at"]))
	var oi := 0
	while rules.overtime_at(oi) <= r.duration:
		oi += 1
	var di := 0
	while rules.decay_at(di) <= r.duration:
		di += 1
	out["planned"] = plan
	out["fired"] = fired
	out["unreached"] = [{"kind": "overtime", "index": oi, "at": rules.overtime_at(oi)},
		{"kind": "decay", "index": di, "at": rules.decay_at(di)}]
	out["sides"] = sides
	return out


## 玩家看的阶段提示（按原战斗时间；双方同时吃，所以一刻一条；关了就没有）
static func hints(view: Dictionary) -> Array:
	var out: Array = []
	if not bool(view.get("on", false)):
		return out
	for f in view["fired"]:
		var sec := floori(float(f["at"]) / StatMath.ONE)
		if f["kind"] == "overtime":
			out.append([int(f["event"]), "第%d秒 加时 受到伤害+%d%%" % [sec, int(f["percent"])]])
		else:
			out.append([int(f["event"]), "第%d秒 衰竭 生命上限-%d" % [sec, int(f["amount"])]])
	return out
