## QA-Action-Ledger#settlement-17 正式流程：战前屏按「偷取」与选物时写档失败 —— 键 / 那一格还能再按；撤去挡写后再按才偷中、才进整理
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_encounter_actions_flow.gd")


static func frame_theft_save_fail(t: TestCase, root: Window) -> void:
	t.begin("QA-Action-Ledger · L1-17 战前屏偷取 / 选物写档失败：不偷中、不进整理，键和那一格可再按；撤去后再按照常")
	var g := Flow._start(root, true)
	t.not_null(g, "出发")
	if g == null:
		return
	var flow: GameFlow = g.flow
	var run := flow.run
	var target := Flow._nearest(run)
	t.check(target >= 0 and Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到战斗点")
	var pre = g.overlay()
	var key: Button = pre.steal_button() if pre != null else null
	t.not_null(key, "有「偷取」")
	if key == null:
		R._free(g)
		return
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(flow.save_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住写入")
	var tip := key.tooltip_text
	var res: Dictionary = pre.steal_try()
	t.eq([bool(res.get("ok", false)), String(res.get("why", ""))], [false, P07TheftSettlement.X_SAVE], "写档失败：没偷")
	t.eq(key.tooltip_text, tip, "说明不改成「偷不了」（不是不能偷）")
	t.eq([key.disabled, pre.steal_pick() == null, P07EncounterActions.chances(run)], [false, true, Vector2i(3, 3)], "键还能按、没弹选物、不扣")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去挡写")
	res = pre.steal_try()
	t.eq([bool(res.get("hit", false)), P07EncounterActions.chances(run)], [true, Vector2i(2, 3)], "再按：偷中，扣 1")
	var pick: P07TheftSettlementPick = pre.steal_pick()
	t.not_null(pick, "弹选物")
	if pick == null:
		R._free(g)
		return
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "再挡住写入")
	pick.tiles()[0].pressed.emit()
	t.eq([flow.screen, P07TheftSettlement.tidying(run), pre.steal_pick() == pick], [GameFlow.Screen.PREBATTLE, "", true], "写档失败：没拿、选物还在")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去挡写")
	pick.tiles()[0].pressed.emit()
	t.eq(flow.screen, GameFlow.Screen.LOOT, "再选：进整理页")
	R._free(g)
