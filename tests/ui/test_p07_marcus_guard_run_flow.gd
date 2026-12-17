## P07-L1-20 A1 正式出征（Godot 4.7.1，正式游戏场景，魔法废墟）：候选开关「马库斯协防」开着时，马库斯这一趟记上协防，
## 他编译出来的单位挂规则 —— 包里两面圆盾格挡 7（主盾全额 + 副盾 40%），生效编号是主盾；存档读回仍在。
## 对照：开关关着、布鲁图斯、敌人都是原规则 5；出发后再拨开关不影响这一趟（下一趟才切换）
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_marcus_guard_run"


static func _free(g: Node) -> void:
	if is_instance_valid(g):
		g.free()
	GameScreen._duel_min = Vector2.ZERO


static func _go(root: Window, who: StringName, on: bool, keep := false) -> Array:
	var g := Formal.game(root, PREFIX, keep)
	var flow: GameFlow = g.flow
	flow.settings.marcus_guard = on
	flow.new_run()
	var setup = g.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	for i in setup._characters.size():
		if setup._characters[i].id == who:
			setup.choose_character(i)
	var went := Formal.FlowSupport.depart(setup)
	return [g, flow, flow.run if went else null]


## 包里放两面圆盾，编译出这一局的玩家单位
static func _two_shields(flow: GameFlow, run: RunState) -> CombatantRuntime:
	for i in 2:
		var s := ItemInstance.create(flow.items.get_def(&"round_shield"))
		run.board.try_add(s, true)
	return CombatantRuntime.from_spec(run.compile_player(), 0)


static func _shield_count(run: RunState) -> int:
	return run.board.items().filter(func(i: Variant) -> bool: return (i as ItemInstance).def.id == &"round_shield").size()


static func frame_marcus(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-20 A1 · 正式出征：开关开着的马库斯这一趟有协防，两面圆盾格挡 7、生效编号是主盾；存档读回仍在；出发后关开关这一趟不变")
	var got := _go(root, &"marcus", true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	t.check(run != null and run.character.id == &"marcus", "马库斯出发")
	if run == null:
		_free(g)
		return
	t.check(run.marcus_guard, "这一趟记上协防")
	var rt := _two_shields(flow, run)
	t.eq(_shield_count(run), 2, "包里两面圆盾")
	t.check(rt.block_rule.is_valid(), "单位挂了协防规则")
	t.eq(rt.stat_int(BattleStats.BLOCK), 7, "格挡 7（5 + 5×40%）")
	var pick := rt.block_pick()
	t.eq([String(pick.get("win_from", "")), int(pick.get("uid", -1)) == int(pick.get("main", -2))], ["group", true], "盾组胜出，生效编号 = 主盾")
	flow.settings.marcus_guard = false
	t.eq(CombatantRuntime.from_spec(run.compile_player(), 0).stat_int(BattleStats.BLOCK), 7, "出发后关开关：这一趟不变")
	t.check(flow.save(), "局内存档")
	_free(g)
	var g2 := Formal.game(root, PREFIX, true)
	var f2: GameFlow = g2.flow
	t.check(f2.continue_run(), "读档继续")
	if f2.run != null:
		t.check(f2.run.marcus_guard, "读回仍有协防")
		t.eq(CombatantRuntime.from_spec(f2.run.compile_player(), 0).stat_int(BattleStats.BLOCK), 7, "读回格挡仍是 7")
	_free(g2)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_off(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-20 A1 · 对照：开关关着的马库斯、开关开着的布鲁图斯都是原规则，两面圆盾格挡 5")
	for row in [[&"marcus", false], [&"brutus", true]]:
		var got := _go(root, row[0], row[1])
		var g: Node = got[0]
		var flow: GameFlow = got[1]
		var run: RunState = got[2]
		t.check(run != null, "%s 出发" % row[0])
		if run != null:
			t.check(not run.marcus_guard, "%s（开关 %s）：这一趟没有协防" % [row[0], row[1]])
			var rt := _two_shields(flow, run)
			t.eq([rt.block_rule.is_valid(), rt.stat_int(BattleStats.BLOCK)], [false, 5], "%s：原规则 5" % row[0])
		_free(g)
	Formal.FlowSupport.cleanup(PREFIX)
