## 修复线 12-16（一线报）：战前确认的分标绑在「这一场」的标识上（点 + 对手内容）。
## 存读后对手内容里的整数变成浮点（1 → 1.0），标识变了 → 读档后已定的分标认不出（丢了）。
## 现在算标识前先按存读同样走一遍 JSON：存前存后同一个标识，换了对手仍然不算。
extends RefCounted

const T := preload("res://tests/run/test_p07_hunt_run.gd")


## 图上第一个能分标的战斗点（对手至少两种本领）
static func _battle(run: RunState) -> MapNode:
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type in [&"battle", &"elite"] and EnemyKit.has_enemy(n.content):
			run.events.pending_battle = {"node": n.id, "type": String(n.type), "content": n.content.duplicate(true), "kind": "node", "loss_cost": 0}
			var opts: Array = P07HuntRun.plan(P07HuntRun.foe_of(run))["options"]
			run.events.pending_battle = {}
			if not opts.is_empty():
				return n
	return null


static func _back(run: RunState) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)


static func run_plan_survives_reload(t: TestCase) -> void:
	t.begin("QA-Hunt-Pending-Key · 战前定好的分标存读后还在、开战照锁；读档后换了对手仍不算")
	var run: RunState = null
	var node: MapNode = null
	for seed_ in [38, 143, 7, 11, 23, 57]:     # 找一局图上有能分标的对手（不靠单个种子碰巧）
		run = T._hunt_run(seed_)
		if run == null:
			continue
		P07HuntRun.start(run)
		run.hunt_run["trial_run"] = run.run_id
		node = _battle(run)
		if node != null:
			break
		run.dispose()
		run = null
	if run == null:
		t.check(false, "开局，图上有能分标的战斗点")
		return
	var content: Dictionary = node.content.duplicate(true)
	content["qa_int"] = 1     # 保证内容里有整数（读档后变 1.0），不靠种子碰巧
	run.events.pending_battle = {"node": node.id, "type": String(node.type), "content": content, "kind": "node", "loss_cost": 0}
	var p := P07HuntRun.plan(P07HuntRun.foe_of(run))
	var second := String(p["options"][0]) if not (p["options"] as Array).is_empty() else ""
	if second == "":
		t.check(false, "这名对手能分标（%s）" % p["reason"])
		run.events.pending_battle = {}
		run.dispose()
		return
	t.eq(P07HuntRun.submit(run, second), P07HuntRun.REASON_SET, "确认")
	var back := _back(run)
	t.check(typeof(back.events.pending_battle["content"]["qa_int"]) == TYPE_FLOAT, "前提：读档后对手内容里的整数是浮点")
	t.eq(P07HuntRun.pending_key(back), P07HuntRun.pending_key(run), "存前存后同一场的标识一样")
	t.eq(P07HuntRun.plan_now(back).get("secondary", ""), second, "读档后已定的分标还在")
	t.eq(P07HuntRun.arm(back).get("secondary", ""), second, "读档后开战照样锁定")
	back.dispose()
	var again := _back(run)
	var twice := _back(again)
	t.eq(P07HuntRun.plan_now(twice).get("secondary", ""), second, "存读两次：还在")
	twice.dispose()
	again.events.pending_battle["content"] = {"enemy": "someone_else", "qa_int": 1.0}
	t.eq(P07HuntRun.plan_now(again), {}, "读档后换了对手：不算")
	t.eq(P07HuntRun.arm(again), {}, "读档后换了对手：开战清掉")
	again.dispose()
	run.events.pending_battle = {}
	run.dispose()
