## MOD-69：拾荒返程「能不能判定」与「这一章还剩几次成功」分开，给判定前的只读查询和每一步的移动回执。
## MOD-19 原做法（Mod19Return._step_unjudged）在发现关时把本章成功次数临时记满、让原规则自己不判，走完再放回；
## 本层改为：
## - [method query]（只读）：原规则 P07ScavengerReturn.judge_why 拆成两问——资格（起点、走路、特殊点、首访、本章判过；
##   成功次数按 0 问）与上限（本章成功次数 ≥ 3）；再加开关闸门 return.judge。三者都过才会判；
## - [method step]：闸门开着、或这一步本来就不判 = 原演练 step_to（与 MOD-19 同路）；闸门关着且这一步本要判 = 本层的
##   「不判一步」：用原演练自己的寻路、行走、回访、首访战斗、记录（MapNavigator / MapTravel / _returned / _fight / _log），
##   只是不调 _judge——不掷骰、不收口袋那一步、不造批次，成功次数与判定记录一个字都不写；
## - 回执：闸门、资格原因、上限、走前走后成功次数、这一步调没调判定（以原演练记录里的 judge 行为准）、用时、落地、
##   待处理、返程盾（只读 Mod19Carry.shield）、口袋是否备着；
## - [method gate_of]：交一线的 judge_gate(id) -> bool（false = 走过不判），接到原演练 _move 之后即可删掉本层的不判一步。
## 连走、续走与 MOD-19 同一个停法；续走只看下一步是否合法，不合法就收起余下路线。
class_name Mod69Gate
extends RefCounted

const R := preload("res://core/run/faith/p07_scavenger_return.gd")

const OFF := Mod19Return.OFF
const G_OPEN := "open"
const G_CLOSED := "closed"
const X_NO_WALK := "no_walk"

const BLOCKED := [
	{"at": "P07ScavengerReturnPractice._move calls _judge whenever judge_why is J_OK (core/run/faith/p07_scavenger_return_practice.gd)",
		"need": "judge_gate(id) -> bool checked before _judge (Mod69Gate.gate_of gives it); until then Mod69Gate.step walks the closed case itself without _judge"},
]


## 交一线的闸门：开关开着（且原资格成立）才判
static func gate_of(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Callable:
	return func(_id: int) -> bool: return cfg.ok(p, Mod19Keys.JUDGE)


## 判定前只读查询：{why（路）, walked, eligible（资格原因，"" = 有资格）, cap {hits, max, full}, gate, rule（原规则原因）,
## will_judge, judge（显示：原因 / off / ""）, pocket（这一判会收口袋那一步）}
static func query(p: P07ScavengerReturnPractice, cfg: Mod19Config, id: int) -> Dictionary:
	var intent := MapNavigator.resolve_step(p.graph(), p.here(), id)
	var hits := p.hits()
	var cap := {"hits": hits, "max": R.MAX_HITS, "full": hits >= R.MAX_HITS}
	var gate := G_OPEN if cfg.ok(p, Mod19Keys.JUDGE) else G_CLOSED
	if intent == null:
		return {"why": P07ScavengerReturnPractice.X_NO_ROAD, "walked": false, "eligible": "", "cap": cap, "gate": gate, "rule": "",
			"will_judge": false, "judge": "", "pocket": false}
	var walked := intent.kind == MoveIntent.STEP
	var seen := p.travel().arrivals.has(id)
	var judged := not p.judged_of(id).is_empty()
	var start := id == P07ScavengerReturnMaps.start_id()
	var eligible := R.judge_why(p.origin_of(id), walked, seen, judged, 0, start)
	var rule := R.judge_why(p.origin_of(id), walked, seen, judged, hits, start)
	var will := rule == R.J_OK and gate == G_OPEN
	var shown := rule
	if rule == R.J_OK and gate == G_CLOSED:
		shown = OFF
	return {"why": P07ScavengerReturnPractice.X_OK, "walked": walked, "eligible": eligible, "cap": cap, "gate": gate, "rule": rule,
		"will_judge": will, "judge": shown, "pocket": will and bool(p.record["pocket"]) and p.holds(P07ScavengerReturnCards.S4)}


static func _judge_rows(p: P07ScavengerReturnPractice) -> int:
	var n := 0
	for line in p.record["log"]:
		if String((line as Dictionary).get("act", "")) == "judge":
			n += 1
	return n


## 一步。[param opts] pocket = 这一判用 07S4（同 MOD-19：预备关着不用）。回执见类说明
static func step(p: P07ScavengerReturnPractice, cfg: Mod19Config, id: int, opts: Dictionary = {}) -> Dictionary:
	var q := query(p, cfg, id)
	var hits0 := p.hits()
	var rows0 := _judge_rows(p)
	var out: Dictionary
	if String(q["gate"]) == G_CLOSED and String(q["rule"]) == R.J_OK:
		out = _step_closed(p, cfg, id, opts)
	else:
		out = Mod19Return.step_to(p, id, cfg, opts)
	out["gate"] = String(q["gate"])
	out["rule"] = String(q["rule"])
	out["eligible"] = String(q["eligible"])
	out["cap"] = q["cap"]
	out["hits_before"] = hits0
	out["hits_after"] = p.hits()
	out["judged"] = _judge_rows(p) > rows0
	out["shield"] = Mod19Carry.shield(p, cfg)
	out["pocket_armed"] = bool(p.record["pocket"])
	return out


## 闸门关着、这一步本要判：原演练的寻路、行走、回访、首访战斗与记录照走，不调 _judge
static func _step_closed(p: P07ScavengerReturnPractice, cfg: Mod19Config, id: int, opts: Dictionary) -> Dictionary:
	var pre := Mod19Return._before(p, cfg)
	var out := {"why": p.busy_why(), "id": id, "time": 0, "judge": "", "landed": 0, "pending": false, "held": false}
	for k in pre:
		out["before_" + String(k)] = pre[k]
	if String(out["why"]) != P07ScavengerReturnPractice.X_OK:
		return out
	var intent := MapNavigator.resolve_step(p.graph(), p.here(), id)
	if intent == null:
		out["why"] = P07ScavengerReturnPractice.X_NO_ROAD
		return out
	if bool(opts.get("pocket", false)):
		if cfg.ok(p, Mod19Keys.POCKET):
			var pw := p.arm_pocket(true)     # 不判就不付：口袋按原规则备着，留给下一判
			if pw != P07ScavengerReturnPractice.X_OK:
				out["why"] = pw
				return out
		else:
			out["pocket_why"] = String(cfg.allowed(p, Mod19Keys.POCKET)["reason"])
	var seen := p.travel().arrivals.has(id)
	var was_new := p.graph().get_node(id).state == MapNode.State.UNVISITED
	var t0 := p.clock()
	p.travel().apply(intent)
	var walked := intent.kind == MoveIntent.STEP
	p._log({"act": "step", "from": intent.from_id, "to": id, "kind": String(intent.kind), "time": p.clock() - t0})
	if walked and seen and p.origin_of(id) == "pool":
		p._returned(id)
	if was_new:
		p.graph().get_node(id).state = MapNode.State.VISITED
		if P07ScavengerReturnPractice.FIGHTS.has(p.graph().get_node(id).type) and not p.travel().is_holding():
			p._fight(id)
	p._log({"act": "pass", "id": id, "why": OFF, "gate": G_CLOSED})
	out["judge"] = OFF
	out["time"] = p.clock() - t0
	out["pending"] = not p.pending().is_empty()
	out["held"] = p.travel().is_holding()
	Mod19Return._after(p, cfg, out)
	return out


## 连走（与 MOD-19 同一个停法：落了东西、等待、遭遇就停；余下路线留着）
static func walk_to(p: P07ScavengerReturnPractice, cfg: Mod19Config, to: int, stop: bool = true) -> Dictionary:
	Mod19Return._before(p, cfg)
	var why := p.busy_why()
	if why != P07ScavengerReturnPractice.X_OK:
		return {"why": why}
	var route := p.walk_path(to)
	if route.is_empty():
		return {"why": P07ScavengerReturnPractice.X_NO_ROAD}
	p.record["walk"] = {"route": route.duplicate(), "stop": stop, "to": to}
	p._log({"act": "walk", "to": to, "route": route.duplicate(), "stop": stop})
	return walk_on(p, cfg)


## 续走：只看下一步是否合法；不合法 = 收起余下路线，不走
static func walk_on(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Dictionary:
	var w: Dictionary = p.record.get("walk", {})
	var route: Array = w.get("route", [])
	if route.is_empty():
		return {"why": X_NO_WALK}
	var nx := query(p, cfg, int(route[0]))
	if String(nx["why"]) != P07ScavengerReturnPractice.X_OK:
		route.clear()
		return {"why": String(nx["why"]), "steps": [], "left": [], "at": p.here()}
	var steps: Array = []
	while not route.is_empty():
		var r := step(p, cfg, int(route.pop_front()))
		steps.append(r)
		if String(r["why"]) != P07ScavengerReturnPractice.X_OK:
			route.clear()
			break
		if bool(r["pending"]) or bool(r["held"]) or (bool(w["stop"]) and int(r["landed"]) > 0):
			break
	return {"why": P07ScavengerReturnPractice.X_OK, "steps": steps, "left": route.duplicate(), "at": p.here()}


## 可比事实
static func facts(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Dictionary:
	return {"at": p.here(), "clock": p.clock(), "hits": p.record["hits"].duplicate(true), "judged": (p.record["judged"] as Dictionary).keys(),
		"batches": (p.record["batches"] as Array).size(), "judge_rows": _judge_rows(p), "p4": p.record["p4"].duplicate(true),
		"battles": (p.record["battles"] as Array).size(), "pocket": bool(p.record["pocket"]), "shield": Mod19Carry.shield(p, cfg),
		"pending": p.pending().duplicate(true), "walk": (p.record.get("walk", {}) as Dictionary).duplicate(true)}
