## MOD-543：单步移动从预检到离点后的重新报价（真实 RunState.step_to；离点回调里的故障注入只作对照）
extends RefCounted

const Q := preload("res://core/run/mod_543/mod543_step_requote.gd")


static func fresh(p_seed: int) -> RunState:
	var c := TestSupport.load_content("free_mode", ["loadouts"])
	var kit: LoadoutDef = c.loadouts[0]
	for l in c.loadouts:
		if l.id == &"standard":
			kit = l
	var s := RunState.start(c.chapter, p_seed, c.items, c.enemies, c.sets, kit.items)
	s.pick_spawn(s.map.entry_ids[0])
	if s.storage != null:
		s.storage.insert(ItemInstance.create(c.items.get_def(&"knife")))     # 出生点地上一件：看离点时它去哪
	return s


static func _edge(s: RunState, to_id: int) -> MapEdge:
	return MapNavigator.edge_for_step(s.map, s.travel.current_id, to_id)


## 样例（工具也用）：[名, 目标("near"/"far"), pre(s, to), inject(s, to), 预期结局]
## 结局：ok / pre_refused / sub_refused
static func cases() -> Array:
	return [
		["原图不变", "near", null, null, "ok"],
		["首次即拒（不相邻）", "far", null, null, "pre_refused"],
		["离点回调里涨价 +2", "near", null, func(s: RunState, to: int) -> void: _edge(s, to).action_cost += 2, "ok"],
		["离点回调里降价到 0", "near", null, func(s: RunState, to: int) -> void: _edge(s, to).action_cost = 0, "ok"],
		["离点回调里删边", "near", null, func(s: RunState, to: int) -> void: s.map.remove_edge(_edge(s, to)), "sub_refused"],
		["离点回调里改负费", "near", null, func(s: RunState, to: int) -> void: _edge(s, to).action_cost = -1, "sub_refused"],
		["提交前已是负费", "near", func(s: RunState, to: int) -> void: _edge(s, to).action_cost = -1, null, "pre_refused"],
		["提交前已挂起", "near", func(s: RunState, to: int) -> void: s.travel.held = {"intent": MoveIntent.step(s.travel.current_id, to, 1), "first": true}, null, "pre_refused"],
		["负重 ×2 + 离点涨价", "near", func(s: RunState, _to: int) -> void: s.travel.action_cost_mult = 2, func(s: RunState, to: int) -> void: _edge(s, to).action_cost += 1, "ok"],
	]


static func run_case(c: Array, p_seed: int) -> Dictionary:
	var s := fresh(p_seed)
	var to := Q.neighbor(s) if c[1] == "near" else Q.far_node(s)
	var pre := Callable()
	var inj := Callable()
	if c[2] != null:
		pre = func(st: RunState) -> void: (c[2] as Callable).call(st, to)
	if c[3] != null:
		inj = func(st: RunState) -> void: (c[3] as Callable).call(st, to)
	var rec := Q.step(s, to, pre, inj)
	var outcome := "ok"
	if String(rec["pre_code"]) != "":
		outcome = "pre_refused"
	elif String(rec.get("sub_code", "")) != "":
		outcome = "sub_refused"
	rec["outcome"] = outcome
	return rec


static func run_cases(t: TestCase) -> void:
	t.begin("MOD-543 · 真实单步入口：预检与提交各解析一次；离点后改价按新价扣，删边 / 负费第二次拒绝且离点副作用已发生、不扣；预检拒什么都不动")
	for p_seed in [21, 33]:
		for c in cases():
			var rec := run_case(c, p_seed)
			t.eq(rec["diffs"], [] as Array[String], "种子 %d %s：与推算一致（%s）" % [p_seed, c[0], str(rec["log"])])
			t.eq(rec["outcome"], c[4], "种子 %d %s：结局 %s" % [p_seed, c[0], c[4]])
			if c[4] == "sub_refused":
				t.eq([rec["charged"], rec["at"] == rec["here"], int(rec["ground1"]) < int(rec["ground0"]) or int(rec["stored1"]) > int(rec["stored0"])],
					[0, true, true], "种子 %d %s：不扣不动，但地上的东西已交给按点暂存" % [p_seed, c[0]])


static func run_requote(t: TestCase) -> void:
	t.begin("MOD-543 · 重新报价：涨价按提交时的价扣（不是预检价）；对照副本（不注入）扣预检价")
	var base := run_case(cases()[0], 21)
	var up := run_case(cases()[2], 21)
	var down := run_case(cases()[3], 21)
	var mult := run_case(cases()[8], 21)
	t.eq([base["charged"], base["pre_cost"]], [base["pre_cost"], base["pre_cost"]], "对照：扣预检价")
	t.eq(up["charged"], int(up["pre_cost"]) + 2, "涨价：扣 %d（预检 %d）" % [up["charged"], up["pre_cost"]])
	t.eq(down["charged"], 0, "降到 0：扣 0")
	t.eq(mult["charged"], (int(mult["pre_cost"]) + 1) * 2, "负重 ×2 + 涨 1：扣 %d" % mult["charged"])


static func run_replay(t: TestCase) -> void:
	t.begin("MOD-543 · 两轮隔离重放：同种子同样例的次序、扣费、位置相同")
	for c in cases():
		var a := run_case(c, 21)
		var b := run_case(c, 21)
		t.eq([a["log"], a["charged"], a["at"]], [b["log"], b["charged"], b["at"]], c[0])
