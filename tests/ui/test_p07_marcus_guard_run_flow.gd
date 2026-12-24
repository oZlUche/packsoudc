## P07-L1-20 A1 正式出征（Godot 4.7.1，正式游戏场景，自由模式）：LIVE-MARCUS-01 起协防默认生效（开关已删），马库斯这一趟记上协防，
## 他编译出来的单位挂规则 —— 包里两面圆盾格挡 7（主盾全额 + 副盾 40%），生效编号是主盾；存档读回仍在。
## 对照：布鲁图斯、敌人都是原规则 5；旧档读回没有这一键 = 原规则打完这一趟
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_marcus_guard_run"


static func _free(g: Node) -> void:
	if is_instance_valid(g):
		g.free()
	GameScreen._duel_min = Vector2.ZERO


static func _go(root: Window, who: StringName, keep := false) -> Array:
	var g := Formal.game(root, PREFIX, keep)
	var flow: GameFlow = g.flow
	flow.new_run()
	var setup = g.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	for i in setup._characters.size():
		if setup._characters[i].id == who:
			setup.choose_character(i)
	setup.set_run_seed(5)     # 随机的图里四十张有一张没有普通战斗，这里要真实敌人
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
	t.begin("LIVE-MARCUS-01 · 正式出征：马库斯默认有协防，圆盾一面挡 5、两面挡 7（三面 9 见 test_live_marcus_01），生效编号是主盾；存档读回仍在")
	var got := _go(root, &"marcus")
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	t.check(run != null and run.character.id == &"marcus", "马库斯出发")
	if run == null:
		_free(g)
		return
	t.check(run.marcus_guard, "这一趟记上协防")
	var one := ItemInstance.create(flow.items.get_def(&"round_shield"))
	run.board.try_add(one, true)
	t.eq(CombatantRuntime.from_spec(run.compile_player(), 0).stat_int(BattleStats.BLOCK), 5, "一面圆盾：5")
	run.board.remove(one.uid)
	var rt := _two_shields(flow, run)
	t.eq(_shield_count(run), 2, "包里两面圆盾")
	t.check(rt.block_rule.is_valid(), "单位挂了协防规则")
	t.eq(rt.stat_int(BattleStats.BLOCK), 7, "格挡 7（5 + 5×40%）")
	var pick := rt.block_pick()
	t.eq([String(pick.get("win_from", "")), int(pick.get("uid", -1)) == int(pick.get("main", -2))], ["group", true], "盾组胜出，生效编号 = 主盾")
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
	t.begin("LIVE-MARCUS-01 · 对照：布鲁图斯原规则，两面圆盾格挡 5；旧档（没有协防这一键）读回照原规则打完这一趟")
	var got := _go(root, &"brutus")
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	t.check(run != null, "布鲁图斯出发")
	if run != null:
		t.check(not run.marcus_guard, "布鲁图斯：这一趟没有协防")
		var rt := _two_shields(flow, run)
		t.eq([rt.block_rule.is_valid(), rt.stat_int(BattleStats.BLOCK)], [false, 5], "布鲁图斯：原规则 5")
	_free(g)
	got = _go(root, &"marcus")
	g = got[0]
	flow = got[1]
	run = got[2]
	t.check(run != null, "马库斯出发")
	if run != null:
		var d := run.to_dict()
		d.erase("marcus_guard")     # 构造：转正前存下的旧局没有这一键
		var old := RunState.from_dict(d, run.chapter, run.items, run.enemies, run.sets)
		if old != null:
			t.check(not old.marcus_guard, "旧局读回：没有协防")
			var rt2 := _two_shields(flow, old)
			t.eq([rt2.block_rule.is_valid(), rt2.stat_int(BattleStats.BLOCK)], [false, 5], "旧局：原规则 5，续玩正常")
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)


const InventoryPanelScript := preload("res://ui/game/inventory_panel.gd")


## 这一局地图上各普通战斗点的敌人（真实内容，按编号）
static func _foes(flow: GameFlow, run: RunState) -> Array[CombatantSpec]:
	var out: Array[CombatantSpec] = []
	for id in run.map.node_ids():
		var n: MapNode = run.map.get_node(id)
		if n.type == &"battle" and not n.content.is_empty():
			var spec := EnemyKit.spec_of(n.content, flow.enemies, run.events.pool, flow.items)
			if spec != null:
				out.append(spec)
	return out


## 一场真打：玩家第一次被直接打中时实际挡掉的点数与记的来源（回放读的就是这份日志）
static func _first_block(me: CombatantSpec, foe: CombatantSpec) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var result := BattleSim.run(me, foe, rng)
	for e in result.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.DAMAGE and ev.side == 0 and int(ev.payload.get("block", 0)) > 0:
			return {"block": StatMath.to_int(int(ev.payload["block"])), "uid": int(ev.payload.get(DamageResolver.BLOCK_UID, -999)),
				"amount": StatMath.to_int(int(ev.payload.get("amount", 0))), "initial": result.initial}
	return {"initial": result.initial}


static func frame_preview(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-20 A2 · 背包棋盘下「协防 · 格挡 N · 原规则 M」随装备挪动刷新，停上去看主盾、副盾折算、生效；布鲁图斯没有这一行")
	var got := _go(root, &"marcus")
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	if run == null:
		t.check(false, "马库斯出发")
		_free(g)
		return
	UiText.lang = "zh"
	var panel = InventoryPanelScript.new()
	panel.setup(run, g.font if g.get("font") != null else ThemeDB.fallback_font)
	root.add_child(panel)
	var note: P07MarcusGuardRunNote = panel.guard_note
	t.check(note != null, "马库斯这一局：棋盘下有协防一行")
	if note == null:
		panel.free()
		_free(g)
		return
	t.check(not note.visible or note.line_text().contains("原规则"), "没盾时：%s" % note.line_text())
	var a := ItemInstance.create(flow.items.get_def(&"round_shield"))
	run.board.try_add(a, true)
	t.eq(note.line_text(), "协防 · 格挡 5 · 原规则 5", "放进一面圆盾：5 / 5")
	var b := ItemInstance.create(flow.items.get_def(&"round_shield"))
	run.board.try_add(b, true)
	t.eq(note.line_text(), "协防 · 格挡 7 · 原规则 5", "再放一面：7 / 5")
	var tip := note.tip_text()
	t.check(tip.contains("主盾") and tip.contains("副盾") and tip.contains("+2") and tip.contains("生效：盾组 7") and tip.contains("只对马库斯本人"), "悬浮窗：%s" % tip)
	run.board.remove(b.uid)
	t.eq(note.line_text(), "协防 · 格挡 5 · 原规则 5", "拿走一面：回到 5（预览不改装备）")
	t.eq(run.board.get_item(a.uid) != null, true, "剩下那面还在原处")
	panel.free()
	_free(g)
	var got2 := _go(root, &"brutus")
	var g2: Node = got2[0]
	if got2[2] != null:
		var p2 = InventoryPanelScript.new()
		p2.setup(got2[2], ThemeDB.fallback_font)
		root.add_child(p2)
		t.eq(p2.guard_note, null, "布鲁图斯：没有这一行")
		p2.free()
	_free(g2)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_battle(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-20 A2 · 真打一场（这一局地图上第一个会直接打中人的普通战斗点的真实敌人）：首次被直接打中时开协防挡得更多、记主盾；回放面板写格挡 7 与明细")
	var got := _go(root, &"marcus")
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	if run == null:
		t.check(false, "马库斯出发")
		_free(g)
		return
	UiText.lang = "zh"
	for i in 2:
		run.board.try_add(ItemInstance.create(flow.items.get_def(&"round_shield")), true)
	var me := run.compile_player()
	var me_off := run.compile_player()
	me_off.block_rule = Callable()     # 关闭对照：同一份装备、同一个敌人、同一颗种子
	var foes := _foes(flow, run)
	t.check(not foes.is_empty(), "地图上有真实敌人")
	var on := {}
	var off := {}
	for i in foes.size():     # 地图每局不同：挑第一个会直接打中人的（远程 / 元素的不碰格挡）
		on = _first_block(me, foes[i])
		off = _first_block(me_off, _foes(flow, run)[i])
		if on.has("block") and off.has("block"):
			break
	t.check(on.has("block") and off.has("block"), "两边都被直接打中过（开 %s / 关 %s）" % [on.get("block", "-"), off.get("block", "-")])
	if on.has("block") and off.has("block"):
		t.eq([off["block"], on["block"]], [mini(5, int(off["amount"]) + int(off["block"])), mini(7, int(on["amount"]) + int(on["block"]))], "首击：关挡 min(5, 伤害)，开挡 min(7, 伤害)")
		var mainu := int(P07MarcusGuardRun.view_of(me)["pick"]["main"])
		t.eq(on["uid"], mainu, "开：记主盾（只记一次）")
	if not on.has("initial"):
		_free(g)
		return
	var panel := CombatantPanel.new()
	root.add_child(panel)
	panel.item_names = CombatantSpec.item_names(me, flow.items)
	panel.reset((on["initial"]["sides"] as Array)[0])
	t.eq(panel.block_value(), 7, "回放面板：格挡 7")
	var text := Glossary.strip_bbcode(BattleView.block_tip(panel))
	t.check(text.contains("主盾") and text.contains("副盾") and text.contains("生效：盾组 7") and not text.contains("备用"), "回放悬浮窗：%s" % text)
	var plain := CombatantPanel.new()
	root.add_child(plain)
	plain.reset((off["initial"]["sides"] as Array)[0])
	t.eq([plain.block_value(), plain.block_pick.is_empty()], [5, true], "关闭对照的回放：5，没有协防明细")
	panel.queue_free()
	plain.queue_free()
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)
