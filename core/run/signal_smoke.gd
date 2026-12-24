## EXTRACT-01 信号烟（设计稿 docs/plans/2026-12-24-ways-out.md 第二节）：在走过的点上点着，原地等人来接，算成功撤离，东西全带走。
##
## 等 4 点倒计时（没有猎手的图 6 点）。点着以后猎手知道人在哪，每 1 点朝这儿走一步；追上了照常打，打完人还在原地就接着等，
## 走开（自己走、被打退、被事件挪走）就作废。一趟只能点一次。
## 账是 [member RunState.smoke]：{"node", "left"}，left = 0 是等到了，−1 是作废；没点过为空
class_name SignalSmoke
extends RefCounted

const ITEM := &"signal_smoke"
const WAIT := 4
const WAIT_QUIET := 6
const CORE_GAP := 2
const REASON := &"smoke"


#region 查
## 点着了、还在等（等满了还没走的也算）
static func burning(run: RunState) -> bool:
	return run != null and not run.smoke.is_empty() and int(run.smoke["left"]) >= 0 and not run.is_over() \
		and run.travel != null and run.travel.current_id == int(run.smoke["node"])


static func carried(run: RunState) -> ItemInstance:
	if run != null and run.board != null:
		for inst: ItemInstance in run.board.items():
			if inst.def.id == ITEM:
				return inst
	return null


static func wait_for(run: RunState) -> int:
	return WAIT if run.hunters != null and not run.hunters.paused() else WAIT_QUIET


## 现在能不能点。返回 {"shown": 要不要给那颗键, "why": 点不着的原因（空 = 能点）, "wait": 等几点, "left", "after": 倒计时}
static func preview(run: RunState) -> Dictionary:
	var out := {"shown": false, "why": "", "wait": 0, "left": -1, "after": -1}
	if run == null or not run.smoke.is_empty() or FieldRest.is_tutorial(run) or carried(run) == null or not StillLoft.settled(run) or run.in_hideout():
		return out
	var node := run.current_node()
	if node == null or not node.is_visited() or NodeEvents.effective_type(node) in [&"extract", &"core"]:
		return out
	out["shown"] = true
	out["wait"] = wait_for(run)
	var cd := CountdownModule.of(run)
	if cd != null and cd.has_countdown():
		out["left"] = cd.left()
		out["after"] = maxi(0, cd.limit() - cd.spent_at(run.travel.clock.total + int(out["wait"])))
	if near_core(run, node.id):
		out["why"] = "core"
	elif int(out["left"]) >= 0 and int(out["after"]) <= 0:
		out["why"] = "time"
	return out


## 离首领两步以内（不管路是不是单向）
static func near_core(run: RunState, from: int) -> bool:
	var ways := {}
	for id in run.map.node_ids():
		for to in run.map.neighbors(id):
			(ways.get_or_add(id, []) as Array).append(to)
			(ways.get_or_add(to, []) as Array).append(id)
	var ring := [from]
	var seen := {from: true}
	for step in CORE_GAP + 1:
		var next := []
		for id: int in ring:
			if NodeEvents.effective_type(run.map.get_node(id)) == &"core":
				return true
			for to: int in ways.get(id, []):
				if not seen.has(to):
					seen[to] = true
					next.append(to)
		ring = next
	return false
#endregion


#region 点着、等
static func light(run: RunState) -> bool:
	var p := preview(run)
	if not p["shown"] or p["why"] != "":
		return false
	run.reconcile_owned()
	run.board.remove(carried(run).uid)
	run.smoke = {"node": run.travel.current_id, "left": int(p["wait"])}
	if run.hunters != null:
		run.hunters.see_player()
	return true


## 能不能接着等：点着、手头没有别的事
static func can_wait(run: RunState) -> bool:
	return burning(run) and int(run.smoke["left"]) > 0 and StillLoft.idle(run)


## 一点一点等，直到等满、有事找上门、人不在原地或这一局结束。返回等了几点
static func wait(run: RunState) -> int:
	var n := 0
	while can_wait(run):
		run.smoke["left"] = int(run.smoke["left"]) - 1
		run.wait_in_place(1, REASON)
		n += 1
	return n


## 等满了、猎手也打完了：走人
static func finish(run: RunState) -> bool:
	return burning(run) and int(run.smoke["left"]) == 0 and StillLoft.idle(run) and run.leave_early(REASON)


## 离开这个点：还在等的作废
static func put_out(run: RunState) -> void:
	if burning(run):
		run.smoke["left"] = -1
#endregion


static func read(run: RunState, raw: Variant) -> Dictionary:
	if not raw is Dictionary or run.map == null:
		return {}
	var d := raw as Dictionary
	for key: String in ["node", "left"]:
		if not (d.get(key) is int or d.get(key) is float) or float(d[key]) != floorf(float(d[key])):
			return {}
	if not run.map.has_node(int(d.node)) or int(d.left) < -1 or int(d.left) > WAIT_QUIET:
		return {}
	return {"node": int(d.node), "left": int(d.left)}
