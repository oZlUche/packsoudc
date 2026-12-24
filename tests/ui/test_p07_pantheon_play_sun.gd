## P07-L1-06 A2 · 日神同种子对照与跨局偏好（Godot 4.7.1，安德烈乌斯 7×6，种子 38，候选开关开，出发页奉日神；路线同 L1-05）：
## 两局同种子走到同一处战斗点的战前屏，一局不选借明、一局选同一件武器：不选的那场战记没有借明、不记发现，结算后账号没有偏好行；
## 选了的那场夜里取回、记发现，结算记进账号 → 读档后万神院有「已发现【借明】」→ 主动开偏好 → 再奉日神出征，
## 第一次普通选牌只附日神的「选用【借明】」（不附狩猎、大地），跳过照常选牌
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const S := preload("res://tests/ui/test_p07_sun_run_flow.gd")
const PREFIX := "p07_pantheon_play_sun"
const SUN := &"sun"
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")


## 一场的己方各件打到对手身上的伤害合计（定点，按实例号；含被护甲吸收的）
static func _dealt(res: BattleResult) -> Dictionary:
	var out := {}
	if res == null:
		return out
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.get_int(&"source_side", -1) == 0:
			var uid := e.get_int(&"uid")
			out[uid] = int(out.get(uid, 0)) + absi(e.get_int(&"amount")) + absi(e.get_int(&"absorbed"))
	return out


## 同种子走到兑现那一处战前屏：[param choose] = 选背包第一件可接收的武器；返回这一场的记录（失败 = 空）
static func _branch(t: TestCase, root: Window, prefix: String, choose: bool) -> Dictionary:
	var tag := "选借明" if choose else "不选"
	var g := Formal.game(root, prefix)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_encounter = true
	Formal.open_temple(flow, SUN)
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, SUN)
	if run == null or not flow.pick_spawn(int(R.ROUTE["entry"])):
		t.check(false, "%s：出发" % tag)
		R._free(g)
		return {}
	var tough := run.player_baseline.duplicate() as CombatantBaseline     # 测试控制同 L1-05：只抬生命上限让战斗打进黑夜
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	for id in run.map.node_ids():     # FOE-EVEN-01 把对手的生命压下来了：对手也抬一倍，不然没到黑夜就打完
		var n := run.map.get_node(id)
		if EnemyKit.has_enemy(n.content):
			n.content[EnemyKit.HP_MULT] = float(n.content.get(EnemyKit.HP_MULT, 1.0)) * 2.0
	var clue := {}
	var fought := 0
	while clue.is_empty() and fought < 4:
		fought += 1
		var p := S._battle(g, flow, run)
		if p.is_empty():
			break
		clue = S._clue_of(p.get("result", null))
		Support.settle(flow)
	var map = g.base()
	var lv := LevelModule.of(run)
	S._to_normal_pick(lv)
	map.show_level_pick()
	var box: P07SunRunBox = map.sun_run_box()
	if box == null or clue.is_empty():
		t.check(false, "%s：线索与选牌附借明" % tag)
		R._free(g)
		return {}
	box.answer(true)
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	Support.settle(flow)
	var target := S._next_battle(run)
	if target < 0 or not Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE):
		t.check(false, "%s：走到战斗点" % tag)
		R._free(g)
		return {}
	var pre = g.overlay()
	var chosen := 0
	if choose:
		var pick: P07SunRunPick = pre.open_sun_pick()
		(pick.find_child("SunConfirm", true, false) as Button).pressed.emit()
		chosen = int(P07SunRun.plan_now(run).get("uid", 0))
		pre.close_sun_pick()
	var enemy := String(run.map.get_node(target).content.get("enemy", ""))
	var payload := {}
	var grab := func(sc: int, pl: Dictionary) -> void:
		if sc == GameFlow.Screen.BATTLE and payload.is_empty():
			payload.merge(pl)
	flow.screen_changed.connect(grab)
	pre.start_battle()
	flow.screen_changed.disconnect(grab)
	var res: BattleResult = payload.get("result", null)
	var lines := P07SunCarry.lines_of(res.log) if res != null else []
	var out := {"g": g, "flow": flow, "run": run, "clue": [clue.get("day_uid", 0), clue.get("night_uid", 0)], "target": target, "enemy": enemy,
		"chosen": chosen, "lines": lines, "acc": P07SunCarry.account(lines), "dealt": _dealt(res), "won": res != null and res.winner == 0,
		"time": StatMath.to_float(res.duration) if res != null else -1.0, "found": bool(run.sun_run.get("discovered", false))}
	Support.settle(flow)
	return out


## 结束这一局（撤离）并结算
static func _finish(flow: GameFlow) -> void:
	if flow.run != null and not flow.run.is_over():
		flow.run.force_extract()
	flow._settle_run()


static func frame_same_seed(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-06 A2 · 日神同种子对照：同一处战斗点不选 / 选借明；不选的那局不记发现、不开偏好；选了的取回、记发现，结算进账号，读档开偏好再出征只附日神「选用」，跳过照常选牌")
	var a := _branch(t, root, PREFIX + "_a", false)
	if a.is_empty():
		return
	t.check((a["lines"] as Array).is_empty(), "不选：战记没有借明（让出 / 取回 / 作废都没有）")
	t.check(not bool(a["found"]), "不选：不记发现")
	var fa: GameFlow = a["flow"]
	_finish(fa)
	t.check(not P07SunRun.discovered(fa.meta) and not fa.sun_memory_open() and not fa.sun_memory_prefer(true), "不选那局结算：账号没有发现，偏好开不了")
	print("SUN_SAME_SEED none target=%d enemy=%s won=%s time=%.2f dealt=%s" % [a["target"], a["enemy"], a["won"], a["time"], JSON.stringify(a["dealt"])])
	R._free(a["g"])
	var b := _branch(t, root, PREFIX + "_b", true)
	if b.is_empty():
		return
	t.eq([b["clue"], b["target"], b["enemy"]], [a["clue"], a["target"], a["enemy"]], "同种子：同一条线索、同一处战斗点、同一名对手")
	var acc: Dictionary = b["acc"]
	t.check(int(b["chosen"]) > 0 and int(acc.get("cashed", 0)) > 0 and int(acc.get("gain", 0)) > 0, "选了：夜里取回、目标确实多损失（让出 %s / 取回 %s / 多损失 %s）" % [acc.get("given", 0), acc.get("cashed", 0), acc.get("gain", 0)])
	t.check(bool(b["found"]), "选了：记发现")
	var give: Dictionary = (acc.get("gives", []) as Array)[0] if not (acc.get("gives", []) as Array).is_empty() else {}
	var cash: Dictionary = (acc.get("cashes", []) as Array)[0] if not (acc.get("cashes", []) as Array).is_empty() else {}
	var da: Dictionary = a["dealt"]
	var db: Dictionary = b["dealt"]
	var giver := int(give.get("uid", 0))
	var taker := int(cash.get("uid", 0))
	t.eq(taker, int(b["chosen"]), "取回落在选的那件")
	t.eq([int(da.get(giver, 0)) - int(db.get(giver, 0)), int(db.get(taker, 0)) - int(da.get(taker, 0))], [int(give.get("diff", -1)), int(cash.get("diff", -1))],
		"同种子两场逐件对照：让出那件白天那一击少打的 = 让出值，接收那件夜里那一击多打的 = 取回值（其余各件一样）")
	t.check(da.keys().all(func(k: int) -> bool: return k == giver or k == taker or int(da[k]) == int(db.get(k, -1))), "别的武器两场打的一样")
	print("SUN_SAME_SEED chosen uid=%d target=%d won=%s time=%.2f acc=%s dealt=%s" % [b["chosen"], b["target"], b["won"], b["time"], JSON.stringify(acc), JSON.stringify(b["dealt"])])
	var fb: GameFlow = b["flow"]
	_finish(fb)
	t.check(P07SunRun.discovered(fb.meta) and fb.last_sun_found and not P07SunRun.prefer(fb.meta), "结算：记进账号，默认不开偏好")
	R._free(b["g"])
	# 读档：同一份存档重开
	var g := Formal.game(root, PREFIX + "_b", true)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_encounter = true
	t.check(P07SunRun.discovered(flow.meta) and flow.sun_memory_open(), "读档：账号仍记得发现")
	var view = PantheonPanelScript.new()
	view.setup(flow)
	t.not_null(view.find_child("SunMemory", true, false), "万神院有「已发现【借明】」那一行")
	t.check(view.set_sun_memory(true) and P07SunRun.prefer(flow.meta), "主动开偏好（另一次明确操作才存）")
	view.free()
	t.check(P07SunRun.prefer(MetaSave.read(flow.items, flow.meta_path)), "偏好写进存档")
	var run := Formal.depart(g, int(R.ROUTE["seed"]) + 1, &"", -1, SUN)
	if run == null:
		t.check(false, "再奉日神出征")
		R._free(g)
		return
	t.check(bool(run.sun_run.get("prefer", false)) and (run.sun_run.get("clue", {}) as Dictionary).is_empty(), "开局拍下偏好，这一趟还没有线索")
	var map = g.base()
	var lv := LevelModule.of(run)
	S._to_normal_pick(lv)
	map.show_level_pick()
	var box: P07SunRunBox = map.sun_run_box()
	t.not_null(box, "第一次普通选牌：附日神")
	t.check(map.hunt_run_box() == null and map.earth_trial_box() == null, "只附日神（狩猎、大地都不附）")
	if box != null:
		t.eq((box.find_child("SunTitle", true, false) as Label).text, P07SunRun.tx("title_again"), "写「选用【借明】」")
		var offer := lv.offer()
		box.answer(false)
		t.eq(lv.offer(), offer, "跳过：三张牌不变")
	var before := lv.pending()
	map.level_pick_panel().choose(0)
	t.eq(lv.pending(), before - 1, "跳过后照常选牌")
	map.close_level_pick()
	R._free(g)
