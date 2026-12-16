## QA-Action-Ledger#escape-13dd 正式流程：战前屏按「逃跑」时写档失败 —— 仍在战前屏、等着这一场、键还能按；撤去挡写再按才回地图
extends RefCounted

const F := preload("res://tests/ui/test_p07_encounter_actions_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")


static func frame_escape_save_fail(t: TestCase, root: Window) -> void:
	t.begin("QA-Action-Ledger · L1-16 战前屏逃跑写档失败：不回地图、键还能按；撤去后再按逃掉")
	var g := F._start(root, true)
	t.not_null(g, "出发")
	if g == null:
		return
	var flow: GameFlow = g.flow
	var run := flow.run
	var target := F._nearest(run)
	t.check(target >= 0 and Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到最近的战斗点")
	var pre = g.overlay()
	var key: IconButton = pre.escape_button() if pre != null else null
	t.not_null(key, "有「逃跑」")
	if key == null:
		R._free(g)
		return
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(flow.save_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住写入")
	var res: Dictionary = pre.escape_try()
	t.eq([bool(res["ok"]), String(res["why"])], [false, P07EncounterActions.X_SAVE], "写档失败：没逃掉")
	t.eq([flow.screen, g.overlay() == pre, key.disabled], [GameFlow.Screen.PREBATTLE, true, false], "仍是这一页，键还能按")
	t.check(not run.events.pending_battle.is_empty() and P07EncounterActions.stay_node(run) == null, "这一场还等着，没站在原点")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去挡写")
	var ok: Dictionary = pre.escape_try()
	t.eq([bool(ok["ok"]), String(ok["outcome"]), bool(ok["replay"])], [true, L.O_STAY, false], "再按：逃掉")
	t.eq(flow.screen, GameFlow.Screen.MAP, "回到地图")
	t.eq(pre.escape_try(), {}, "成功后键灰：再按什么都不做")
	R._free(g)
