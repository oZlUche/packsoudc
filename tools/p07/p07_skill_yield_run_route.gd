extends SceneTree
## P07-L1-12 让手路线核对（只读，隔离存档 `user://p07_skill_yield_run_route_*`）：安德烈乌斯种子 38 奉技巧、出生点 7，第一场记下线索、接受，
## 定「制式短剑（0, 0）让给 匕首（4, 0）」，打下一场：先按真实装备打（同刻是否可达），再逐个试：拿掉另外两件武器 + 耐力上限测试控制，
## 看哪一档真的让出并接手。冷却一律不动。
##     godot --headless --path . --script res://tools/p07/p07_skill_yield_run_route.gd -- [耐力上限,...] [让出行号,接手行号] [keep]
## 行号按战前屏的出手顺序从 0 数；默认 0,1（制式短剑（0, 0）让给 匕首（4, 0））；带 keep = 试耐力上限时不拿掉别的武器
const Flow := preload("res://tests/ui/test_p07_skill_yield_run_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PREFIX := "p07_skill_yield_run_route"
var _f := 0
var _pair := [0, 1]
var _keep := false


func _initialize() -> void:
	GameDirector.fades_allowed = false


func _process(_d: float) -> bool:
	_f += 1
	if _f < 3:
		return false
	var caps: Array = [0]
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		for x in String(args[0]).split(","):
			caps.append(int(x))
	if args.size() > 1:
		_pair = [int(String(args[1]).split(",")[0]), int(String(args[1]).split(",")[1])]
	_keep = args.size() > 2 and String(args[2]) == "keep"
	for cap in caps:
		_one(int(cap))
	Support.cleanup(PREFIX)
	quit(0)
	return true


func _one(cap: int) -> void:
	var t := TestCase.new()
	var s := Flow.depart_to_clue(t, root, PREFIX)
	if s.is_empty() or (s["clue"] as Dictionary).is_empty():
		print("NO CLUE ", cap)
		return
	var g: Node = s["g"]
	var flow: GameFlow = s["flow"]
	var run: RunState = s["run"]
	run.skill_yield_run["offer_window"] = "t"
	flow.skill_yield_run_answer("t", true)
	var rows := P07SkillYieldRun.rows(run)
	var y := int(rows[_pair[0]]["uid"])
	var r_uid := int(rows[_pair[1]]["uid"])
	if cap > 0:
		for r in rows:
			if not _keep and int(r["uid"]) != y and int(r["uid"]) != r_uid:
				run.board.remove(int(r["uid"]))
		var b := run.player_baseline.duplicate() as CombatantBaseline
		b.base_stats = b.base_stats.duplicate()
		b.base_stats[BattleStats.MAX_STAMINA] = float(cap)
		run.player_baseline = b
	var pre = Flow.walk_to_prebattle(g, flow)
	if pre == null:
		print("NO PRE ", cap)
		Route._free(g)
		return
	print("SET ", cap, " ", flow.skill_yield_set(y, r_uid), " ", P07SkillYieldRun.pair_text(run, y, r_uid))
	pre.start_battle()
	var last: Dictionary = run.skill_yield_run.get("last", {})
	print("CAP ", cap, " LAST ", last)
	Route._free(g)
