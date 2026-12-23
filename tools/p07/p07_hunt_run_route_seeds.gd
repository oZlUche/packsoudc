extends SceneTree
## P07-L1-03 第三段：找一条不抬高数值的分标生效路线（受控身份：测试开局奉狩猎、两把长剑，同 tests/run/test_p07_hunt_run.gd 的 _hunt_run）。
## 每个种子、每个有两样本领以上对手的普通 / 精英点：接受试用、按默认确认分标（主目标原推荐、副目标第一个）、开战锁定，
## 走真实的 fight_content 打一场，打印第二档改落副目标且真拆掉东西的点。生命、伤害、对手都不改。
##     godot --headless --path . --script res://tools/p07/p07_hunt_run_route_seeds.gd -- [from] [to]
const H := preload("res://tests/run/test_p07_hunt_run.gd")
var _f := 0


func _process(_d: float) -> bool:
	_f += 1
	if _f < 3:
		return false
	var args := OS.get_cmdline_user_args()
	var from := int(args[0]) if args.size() > 0 else 140
	var to := int(args[1]) if args.size() > 1 else 170
	for seed_ in range(from, to):
		var probe := H._hunt_run(seed_)
		if probe == null:
			continue
		var ids: Array = probe.map.node_ids()
		probe.dispose()
		for id in ids:
			var run := H._hunt_run(seed_)
			var n := run.map.get_node(id)
			if not ((n.type == &"battle" or n.type == &"elite") and EnemyKit.has_enemy(n.content)):
				run.dispose()
				continue
			var kit := OS.get_environment("HUNT_KIT")     # 受控装备：真实物品（不改任何数值），以英文 , 分隔的物品 id
			if kit != "":
				var board := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
				for iid in kit.split(","):
					var def := run.items.get_def(StringName(iid))
					if def != null:
						board.try_add(ItemInstance.create(def))
				run.board = board
			P07HuntRun.start(run)
			run.hunt_run["trial_run"] = run.run_id
			run.events.pending_battle = {"node": n.id, "type": String(n.type), "content": n.content.duplicate(true), "kind": "node", "loss_cost": 0}
			var p := P07HuntRun.plan(P07HuntRun.foe_of(run))
			if OS.get_environment("HUNT_DEBUG") != "":
				print("plan %d %d %s %s %s" % [seed_, n.id, n.content.get("enemy", ""), p["reason"], p["mains"]])
			if OS.get_environment("HUNT_PLAN_ONLY") != "" or String(p["reason"]) != P07HuntRun.REASON_OK or P07HuntRun.submit(run, String(p["second"])) != P07HuntRun.REASON_SET:
				run.dispose()
				continue
			P07HuntRun.arm(run)
			run.events.pending_battle = {}
			var f := H._fight(run, n)
			var res: BattleResult = f[0]
			if res != null and OS.get_environment("HUNT_DEBUG") != "":
				print("try %d %d %s won=%s t=%.1f stage1=%d" % [seed_, n.id, n.content.get("enemy", ""), res.winner == 0, StatMath.to_float(res.duration), H._keyed(res, "hunt_stage1").size()])
			if res != null:
				for raw in res.log:
					var e := raw as BattleEvent
					if e.side == 0 and String(e.payload.get("key", "")) == HuntDismantle.SPLIT_KEY:
						print("SEED %d NODE %d %s %s main=%s target=%s kind=%s value=%d won=%s t=%.1f" % [seed_, n.id, n.type, n.content.get("enemy", ""),
							e.payload.get("main", ""), e.payload.get("target", ""), e.payload.get("kind", ""), int(e.payload.get("value", 0)),
							res.winner == 0, StatMath.to_float(res.duration)])
			run.dispose()
	print("DONE")
	return true
