## MOD-03 A2 实局界面：地图背包窗「战术预设」签 → 预设窗（同名武器按 #编号、指定 / 撤销 / 清空，每下即存档）；
## 战前屏「借明」键写背包预设与来源；弹出选择里「本场不用 / 恢复背包预设」只改这一场；开战一次确认、额外弹窗 0；
## 战报里借明接收的是背包指定的那一把。真实正式局（p04_formal），只把生命上限调高让战斗打进黑夜。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_sun_run_flow.gd")
const B := preload("res://core/run/p07/p07_bag_plan.gd")
const PREFIX := "mod03_bag_plan_ui"
const SUN := &"sun"


static func _window(map) -> BagWindow:
	for ch in map._bag.get_children() if map._bag != null else []:
		if ch is BagWindow:
			return ch
	return null


static func _press(n: Node, id: String) -> bool:
	var b := n.find_child(id, true, false) as Button
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


static func frame_run(t: TestCase, root: Window) -> void:
	t.begin("MOD-03 A2 · 实局界面：背包「战术预设」→ 指定同名第二把 → 战前键写「背包预设」→ 本场不用 / 恢复 → 一次开战，借明接收的是那一把")
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	t.check(Formal.open_temple(flow, SUN), "日神神殿开着")
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, SUN)
	if run == null:
		t.check(false, "出发奉日神")
		R._free(g)
		return
	t.check(flow.pick_spawn(int(R.ROUTE["entry"])), "出生点")
	var tough := run.player_baseline.duplicate() as CombatantBaseline
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	P07SunRun.start(run)
	run.sun_run["trial_run"] = run.run_id     # 测试控制：接受借明试用（选牌附试用另有 test_p07_sun_run_flow）
	for it in run.board.items():     # 测试控制：起手装备挪进仓位（只留包），腾出两把长剑的位置
		var inst := it as ItemInstance
		if not inst.def.is_bag and not inst.def.has_faith():
			run.board.remove(inst.uid)
	var swords: Array = []
	for _i in 2:
		var it := ItemInstance.create(run.items.get_def(&"longsword"))
		if run.board.try_add(it, true):
			swords.append(it.uid)
	t.eq(swords.size(), 2, "背包里两把同名长剑")
	var map = g.base()
	map.toggle_bag()
	var win := _window(map)
	t.not_null(win, "开了背包窗")
	if win == null or swords.size() < 2:
		R._free(g)
		return
	t.not_null(win.find_child("BagPlanKey", true, false), "接受了借明：背包窗多一枚「战术预设」签")
	var pw: P07BagPlanRun = win.open_bag_plan()
	t.not_null(pw, "开预设窗")
	if pw == null:
		R._free(g)
		return
	var keys := pw.find_children("Sun_*", "Button", true, false)
	t.eq(keys.size(), 1 + P07SunRun.receivers(run)["rows"].size(), "「不指定」+ 每件武器一键")
	var k1 := pw.find_child("Sun_%d" % int(swords[0]), true, false) as Button
	var k2 := pw.find_child("Sun_%d" % int(swords[1]), true, false) as Button
	t.check(k1 != null and k2 != null and k1.text != k2.text and k1.text.ends_with("#%d" % int(swords[0])), "同名两把按 #编号区分（%s / %s）" % [k1.text if k1 else "", k2.text if k2 else ""])
	var rng := run.rng.to_dict()
	t.check(_press(pw, "Sun_%d" % int(swords[1])), "指定第二把")
	t.eq(int(flow.bag_plan_intents()["sun"]["uid"]), int(swords[1]), "存进这一趟的预设")
	var disk := JSON.parse_string(FileAccess.get_file_as_string(flow.save_path)) as Dictionary
	t.eq(int((((disk.get("run", disk) as Dictionary).get("bag_plan", {}) as Dictionary).get("intents", {}) as Dictionary).get("sun", {}).get("uid", 0)) if disk != null else 0, int(swords[1]), "每下即存盘")
	t.check(_press(pw, "Sun_%d" % int(swords[0])), "改成第一把")
	t.check(_press(pw, "Undo"), "撤销")
	t.eq(int(flow.bag_plan_intents()["sun"]["uid"]), int(swords[1]), "撤销回到第二把")
	t.check(_press(pw, "Clear"), "清空")
	t.eq(flow.bag_plan_intents(), B.empty_intents(), "清空：照原规则")
	t.check(_press(pw, "Undo"), "再撤销")
	t.eq(int(flow.bag_plan_intents()["sun"]["uid"]), int(swords[1]), "清空也能撤销")
	t.eq(run.rng.to_dict(), rng, "整理预设不动随机流")
	pw.close()
	map.toggle_bag()
	var target := Flow._next_battle(run)
	t.check(target >= 0 and Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到战斗点 %d" % target)
	var pre = g.overlay()
	if pre == null or pre.screen != GameFlow.Screen.PREBATTLE:
		t.check(false, "到了战前屏")
		R._free(g)
		return
	var bag_text := P07SunRun.tx("key_set") % Names.of_item(run.board.get_item(int(swords[1]))) + P07BagPlanRun.tx("bag")
	t.eq(pre.sun_button().text, bag_text, "战前「借明」键写背包预设与来源（不弹窗）")
	var pick: P07SunRunPick = pre.open_sun_pick()
	var off := pick.get_parent().find_child("BagPlanOff", true, false) as Button if pick != null else null
	t.check(off != null and off.text == P07BagPlanRun.tx("off"), "展开改本场：有「本场不用」")
	if off != null:
		off.pressed.emit()
	t.eq([flow.bag_plan_is_off(B.SUN), pre.sun_button().text], [true, P07SunRun.tx("key_set") % P07BagPlanRun.tx("off")], "本场不用：键上写明，选择收起")
	pick = pre.open_sun_pick()
	off = pick.get_parent().find_child("BagPlanOff", true, false) as Button if pick != null else null
	t.check(off != null and off.text == P07BagPlanRun.tx("back"), "再展开：「恢复背包预设」")
	if off != null:
		off.pressed.emit()
	t.eq([flow.bag_plan_is_off(B.SUN), pre.sun_button().text], [false, bag_text], "恢复背包预设")
	var popups_before := root.get_children().size()
	var payload := {}
	var grab := func(sc: int, p: Dictionary) -> void:
		if sc == GameFlow.Screen.BATTLE and payload.is_empty():
			payload.merge(p)
	flow.screen_changed.connect(grab)
	t.check(pre.start_battle(), "按一次「开战」就打")
	flow.screen_changed.disconnect(grab)
	t.eq(root.get_children().size(), popups_before, "额外弹窗 0")
	var res: BattleResult = payload.get("result", null)
	var lines := P07SunCarry.lines_of(res.log) if res != null else []
	t.eq(int(flow.bag_plan_locked["sun"].get("uid", 0)), int(swords[1]), "开战锁定背包指定的第二把")
	t.check(lines.is_empty() or int(lines[0]["recv"]) == int(swords[1]), "战报里接收借明的是那一把（这一场%s借明记录）" % ("有" if not lines.is_empty() else "没有"))
	t.eq([run.sun_run["plan"], run.sun_run["armed"], run.bag_plan.has("off")], [{}, {}, false], "打完：本场改动、锁定都清掉，预设留着")
	t.eq(int(flow.bag_plan_intents()["sun"]["uid"]), int(swords[1]), "预设留到下一场")
	R._free(g)
