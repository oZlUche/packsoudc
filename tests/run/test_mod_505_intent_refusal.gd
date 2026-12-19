## MOD-505：移动意图先解析、再改图 / 改价 / 改出发点，直接提交时的拒绝码、扣费与状态
extends RefCounted

const M := preload("res://core/run/mod_505/mod505_intent_refusal.gd")


## 场景表（工具也用）：[名, Callable(tv) -> MoveIntent（可先改图）, 预期码, 预期扣费（放行时）]
static func cases() -> Array:
	return [
		["基线：1→2 一点", func(tv: MapTravel) -> MoveIntent: return MapNavigator.resolve_step(tv.graph, 1, 2), "", 1],
		["目标删除", func(tv: MapTravel) -> MoveIntent:
			var i := MapNavigator.resolve_step(tv.graph, 1, 2)
			tv.graph.remove_node(2)
			return i, "no_node", 0],
		["原路撤下", func(tv: MapTravel) -> MoveIntent:
			var i := MapNavigator.resolve_step(tv.graph, 1, 2)
			tv.graph.remove_edge(tv.graph.edge_between(1, 2))
			return i, "not_adjacent", 0],
		["原价上调 1→3：仍按旧价", func(tv: MapTravel) -> MoveIntent:
			var i := MapNavigator.resolve_step(tv.graph, 1, 2)
			tv.graph.edge_between(1, 2).action_cost = 3
			return i, "", 1],
		["原价下调 1→0：仍按旧价", func(tv: MapTravel) -> MoveIntent:
			var i := MapNavigator.resolve_step(tv.graph, 1, 2)
			tv.graph.edge_between(1, 2).action_cost = 0
			return i, "", 1],
		["路价改负、意图旧价 1：放行", func(tv: MapTravel) -> MoveIntent:
			var i := MapNavigator.resolve_step(tv.graph, 1, 2)
			tv.graph.edge_between(1, 2).action_cost = -2
			return i, "", 1],
		["重取报价得负费", func(tv: MapTravel) -> MoveIntent:
			tv.graph.edge_between(1, 2).action_cost = -2
			return MapNavigator.resolve_step(tv.graph, 1, 2), "stale", 0],
		["负费传送", func(_tv: MapTravel) -> MoveIntent: return MoveIntent.teleport(1, 3, -1), "stale", 0],
		["出发点已变（先走到 4）", func(tv: MapTravel) -> MoveIntent:
			var i := MapNavigator.resolve_step(tv.graph, 1, 2)
			tv.step_to(4)
			return i, "stale", 0],
		["同点", func(_tv: MapTravel) -> MoveIntent: return MoveIntent.step(1, 1, 1), "no_node", 0],
		["未知类型 waypoint", func(tv: MapTravel) -> MoveIntent:
			var i := MapNavigator.resolve_step(tv.graph, 1, 2)
			i.kind = &"waypoint"
			return i, "stale", 0],
		["无边走一步 1→3", func(_tv: MapTravel) -> MoveIntent: return MoveIntent.step(1, 3, 1), "not_adjacent", 0],
		["无边传送 1→3（信任输入）", func(_tv: MapTravel) -> MoveIntent: return MoveIntent.teleport(1, 3, 2), "", 2],
		["空意图", func(_tv: MapTravel) -> MoveIntent: return null, "no_node", 0],
		["负重 ×2：旧价 1 扣 2", func(tv: MapTravel) -> MoveIntent:
			var i := MapNavigator.resolve_step(tv.graph, 1, 2)
			tv.action_cost_mult = 2
			tv.graph.edge_between(1, 2).action_cost = 5
			return i, "", 2],
	]


static func run_cases(t: TestCase) -> void:
	t.begin("MOD-505 · 先解析再改：拒绝码 / 次数、时钟、所在点、走过、已访、moved 与独立推断一致；放行扣意图里的旧价")
	for c in cases():
		var tv := M.small_graph()
		var intent: MoveIntent = (c[1] as Callable).call(tv)
		var res := M.submit(tv, intent)
		t.eq(res["diffs"], [] as Array[String], "%s：与独立推断一致" % c[0])
		t.eq(res["code"], c[2], "%s：拒绝码「%s」" % [c[0], c[2]])
		if c[2] == "":
			t.eq(res["charged"], c[3], "%s：扣 %d" % [c[0], c[3]])
		else:
			t.eq([res["refusals"].size(), res["charged"]], [1, 0], "%s：refused 一次、不扣" % c[0])


static func run_holding(t: TestCase) -> void:
	t.begin("MOD-505 · 进点挂起：挂起中任何意图都 stale 且不扣；解除后同一意图（出发点已是新点）按新点重取才能走")
	var tv := M.small_graph()
	var gate_on := [true]
	tv.arrival_gate = func(_i: MoveIntent, _first: bool) -> bool: return gate_on[0]
	var first := M.submit(tv, MapNavigator.resolve_step(tv.graph, 1, 2))
	t.eq([first["diffs"], first["held"], first["moves"].size(), first["charged"]], [[] as Array[String], true, 0, 1], "进 2 挂起：扣 1、不发 moved")
	t.eq(tv.current_id, 2, "人已在 2")
	t.eq(tv.graph.get_node(2).state, MapNode.State.UNVISITED, "挂起：2 未标已访")
	var held_try := M.submit(tv, MapNavigator.resolve_step(tv.graph, 2, 3))
	t.eq([held_try["code"], held_try["diffs"], held_try["charged"]], ["stale", [] as Array[String], 0], "挂起中 2→3：stale、不扣")
	gate_on[0] = false
	t.check(tv.finish_arrival(), "解除挂起")
	t.eq(tv.graph.get_node(2).state, MapNode.State.VISITED, "解除后 2 已访")
	var after := M.submit(tv, MapNavigator.resolve_step(tv.graph, 2, 3))
	t.eq([after["code"], after["diffs"], after["charged"]], ["", [] as Array[String], 2], "解除后 2→3：放行、扣 2")
	var stale := M.submit(tv, MapNavigator.resolve_step(M.small_graph().graph, 1, 2))
	t.eq(stale["code"], "stale", "旧出发点 1 的意图：stale")


static func run_arrival_signals(t: TestCase) -> void:
	t.begin("MOD-505 · 抵达信号：头一回 first=true、回头 first=false；拒绝时 moved 0 次、已访与探索不变")
	var tv := M.small_graph()
	var a := M.submit(tv, MapNavigator.resolve_step(tv.graph, 1, 2))
	var b := M.submit(tv, MapNavigator.resolve_step(tv.graph, 2, 1))
	t.eq([a["moves"], b["moves"]], [[true], [false]], "first 标记")
	t.eq(tv.exploration, 1, "回到出生点不算探索")
	var r := M.submit(tv, MoveIntent.step(1, 3, 1))
	t.eq([r["moves"], r["refusals"], tv.exploration, tv.history.size()], [[], ["not_adjacent"], 1, 3], "拒绝：都不变")
