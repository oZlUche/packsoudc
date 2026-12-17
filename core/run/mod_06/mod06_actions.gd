## MOD-06 交互与耗时：每个点能做什么、要付什么（给 MOD-07 的点位、可交互命令及代价对照表）。
##
## 只读：看图、节点事件的规则副本、旅程倍数和倒计时模块，不改任何状态，不掷随机数。
## 过路点（关掉的玩法或缺内容）没有命令，只能走过。随机点揭开前列「揭开」，可揭成的类型已去掉关掉的。
class_name Mod06Actions
extends RefCounted


## 一个点的行。{id, type, original, off_key, off_reason, enter_steps, commands: [{cmd, steps, coins, risk}]}
static func row(run: RunState, id: int) -> Dictionary:
	var node := run.map.get_node(id) if run != null and run.map != null else null
	if node == null:
		return {}
	var type := NodeEvents.effective_type(node)
	var off: Dictionary = node.content.get(Mod06MapSource.OFF_KEY, {}) if node.content.get(Mod06MapSource.OFF_KEY) is Dictionary else {}
	var cmds: Array = []
	var rules := run.node_rules
	match type:
		&"battle", &"elite", &"core":
			if EnemyKit.has_enemy(node.content):
				cmds.append({"cmd": "fight", "steps": 0, "coins": 0,
					"risk": int(rules.loss_cost.get(String(type), rules.loss_cost.get("battle", 1))) if rules != null else 1})
		&"search":
			if rules != null and rules.search != null:
				cmds.append({"cmd": "search", "steps": 0, "coins": 0,
					"risk": rules.search.encounter_curve[0] if not rules.search.encounter_curve.is_empty() else 0.0,
					"kinds": ResourceNodes.kinds_of(node) if ResourceNodes.is_resource(node) else []})
		&"shop":
			if run.economy != null:
				cmds.append({"cmd": "trade", "steps": 0, "coins": -1, "risk": 0})
		&"chest":
			if not ChestPlacer.chest_of(node).is_empty():
				cmds.append({"cmd": "unlock", "steps": 0, "coins": 0, "risk": 0, "rarity": ChestPlacer.rarity_of(node)})
		&"rest":
			cmds.append({"cmd": "rest", "steps": 0, "coins": 0, "risk": 0})
		&"event":
			cmds.append({"cmd": "event", "steps": 0, "coins": 0, "risk": 0, "event": String(node.content.get("event", ""))})
		&"extract":
			cmds.append({"cmd": "extract", "steps": 0, "coins": PaidExtracts.fee_of(node), "risk": 0,
				"closes_at": PaidExtracts.closes_at(node)})
		&"random":
			cmds.append({"cmd": "reveal", "steps": 0, "coins": 0, "risk": 0,
				"can_be": (rules.random_weights.keys() if rules != null else []).map(func(k: Variant) -> String: return String(k))})
	if String(node.content.get("event", "")) != "" and type != &"event":
		cmds.append({"cmd": "event", "steps": 0, "coins": 0, "risk": 0, "event": String(node.content["event"])})
	return {"id": id, "type": String(type), "original": String(off.get("type", "")), "off_key": String(off.get("key", "")),
		"off_reason": String(off.get("reason", "")), "enter_steps": enter_steps(run, id), "commands": cmds}


## 走进这个点最少要付的行动点（相邻边里最便宜的 × 负重倍数）
static func enter_steps(run: RunState, id: int) -> int:
	var best := -1
	for e in run.map.edges_of(id):
		if best < 0 or e.action_cost < best:
			best = e.action_cost
	var mult := run.travel.action_cost_mult if run.travel != null else 1
	return maxi(0, best) * maxi(1, mult)


static func table(run: RunState) -> Array:
	var out: Array = []
	if run == null or run.map == null:
		return out
	for id in run.map.node_ids():
		out.append(row(run, id))
	return out


## 耗时一段：{limit, budget, penalty, closing_extract, time_out, clock, travel_mult, encumbrance, hunters, erosion}
static func clock(run: RunState) -> Dictionary:
	var cd := CountdownModule.of(run)
	return {
		"limit": cd.limit() if cd != null else 0,
		"budget": cd.budget() if cd != null else 0,
		"penalty": cd.penalty_steps() if cd != null else 0,
		"closing_extract": cd.closing_extract_id() if cd != null else -1,
		"time_out": cd != null and cd.has_countdown(),
		"clock": run.travel.clock.total if run.travel != null and run.travel.clock != null else 0,
		"travel_mult": run.travel.action_cost_mult if run.travel != null else 1,
		"encumbrance": run.encumbrance != null,
		"hunters": run.hunters != null,
		"erosion": run.travel != null and run.travel.erosion != null,
	}
