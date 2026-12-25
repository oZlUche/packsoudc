## P07-L1-17 A2 正式流程（Godot 4.7.1，安德烈乌斯，种子 38，出生点 7，候选开关开，我方生命上限 10000 只保证打得赢）：
## 对照局走到最近的普通战斗点直接开战，记下打赢后的尸体；同种子另一局：战前屏多一枚「偷取 100%」→ 按下偷中，弹「拿走哪一件」
## 一格 → 拿走：战利品屏只有这一件，收进背包 → 回到同一个敌人的战前屏：「偷取 70%」、「溜走 100%」、偷袭灰（这次已偷到）→
## 开战打赢：尸体 = 对照局的尸体少偷走的那一件。另：开关关着没有「偷取」。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_encounter_actions_flow.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")


## 打到战利品屏：返回尸体里的东西（id、位置），按字面排
static func _fight(flow: GameFlow, pre) -> Array:
	var out: Array = []
	if pre == null or not pre.start_battle():
		return out
	var guard := 0
	while flow.screen != GameFlow.Screen.LOOT and GameFlow.is_overlay(flow.screen) and guard < 10:
		guard += 1
		Support.settle_one(flow)
	if flow.screen == GameFlow.Screen.LOOT and flow.run.pending_loot != null:
		for raw in flow.run.pending_loot.items():
			out.append([String((raw as ItemInstance).def.id), (raw as ItemInstance).origin])
	out.sort_custom(func(a: Array, b: Array) -> bool: return str(a) < str(b))
	return out


static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-17 A2 · 正式流程：偷取 100% → 选物 → 收进背包 → 回同一敌人 → 偷取 70%、溜走、偷袭灰 → 打赢只少偷走的那件")
	var was := UiText.lang
	var base := Flow._start(root, true)
	t.not_null(base, "对照局出发")
	if base == null:
		return
	UiText.lang = "zh"
	var bflow: GameFlow = base.flow
	var target := Flow._nearest(bflow.run)
	t.check(target >= 0 and Support.walk_to(bflow, target, GameFlow.Screen.PREBATTLE), "对照局走到战斗点 %d" % target)
	var original := _fight(bflow, base.overlay())
	t.check(not original.is_empty(), "对照局打赢有尸体：%s" % str(original))
	R._free(base)
	var g := Flow._start(root, true)
	t.not_null(g, "偷取局出发")
	if g == null:
		UiText.lang = was
		return
	UiText.lang = "zh"
	var flow: GameFlow = g.flow
	var run := flow.run
	t.check(Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到同一个点")
	var pre = g.overlay()
	var key: Button = pre.steal_button() if pre != null else null
	t.not_null(key, "战前屏有「偷取」")
	if key == null:
		R._free(g)
		UiText.lang = was
		return
	t.eq([key.text, key.disabled], ["偷取 100%", false], "第一手 100%")
	var res: Dictionary = pre.steal_try()
	t.eq([bool(res.get("ok", false)), bool(res.get("hit", false)), P07EncounterActions.chances(run)], [true, true, Vector2i(2, 3)], "偷中，扣 1")
	var pick: P07TheftSettlementPick = pre.steal_pick()
	t.not_null(pick, "弹「拿走哪一件」")
	if pick == null:
		R._free(g)
		UiText.lang = was
		return
	t.eq([pre.confirm_key(false), flow.screen, pre.steal_pick() == pick], [false, GameFlow.Screen.PREBATTLE, true], "还没选：回车不开战")
	var tiles := pick.tiles()
	t.eq(tiles.size(), 1, "没有眼力：一件")
	var stolen_key := String(tiles[0].get_meta(&"key"))
	var e := P07TheftSettlement.offer_entry(run, stolen_key)
	var f: Dictionary = (run.theft_settlement["foes"] as Dictionary).values()[0]
	var locked := GridInventory.from_dict(f["corpse"], run.items)
	var stolen := [String(e["id"]), locked.get_item(int(e["uid"])).origin]
	t.check(original.has(stolen), "候选是这一场本来会掉的东西：%s" % str(stolen))
	tiles[0].pressed.emit()
	t.eq(flow.screen, GameFlow.Screen.LOOT, "战利品屏")
	t.eq(run.pending_loot.item_count() if run.pending_loot != null else 0, 1, "只有偷到的这一件")
	flow.take_all_loot()
	t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "收完：回到战前屏")
	var pre2 = g.overlay()
	t.eq([pre2.steal_button().text, pre2.escape_button().art_label], ["偷取 70%", "溜走 100%"], "下一手 70%；逃跑换成溜走（耗 1）")
	var amb: Button = pre2.ambush_button()
	t.check(amb == null or amb.disabled, "这次已偷到：偷袭灰")
	var won := _fight(flow, pre2)
	var expect := original.duplicate()
	expect.erase(stolen)
	t.eq(won, expect, "打赢：尸体少偷走的那一件，别的原样")
	R._free(g)
	UiText.lang = was


static func frame_off(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-17 A2 · 开关关着：战前屏没有「偷取」")
	var g := Flow._start(root, false)
	t.not_null(g, "出发")
	if g == null:
		return
	var flow: GameFlow = g.flow
	var target := Flow._nearest(flow.run)
	t.check(target >= 0 and Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到战斗点")
	var pre = g.overlay()
	t.check(pre != null and pre.steal_button() == null, "没有「偷取」")
	R._free(g)
