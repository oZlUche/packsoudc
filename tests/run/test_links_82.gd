extends RefCounted

const Camp := preload("res://ui/game/rest_camp_screen.gd")
const Ledger := preload("res://tests/run/test_p02_ledger.gd")
const A := preload("res://tests/battle/test_p04_call.gd")


static func run_links(t: TestCase) -> void:
	t.begin("精修与引星战斗 · 注入角色和已取得状态")
	var r := Ledger.Preview._run(Ledger.Base._content(), 5)
	var start: int = r.map.entry_ids[0]
	t.check(r.pick_spawn(start), "出生")
	r.character_id = &"scavenger"
	var node := r.map.get_node(start)
	node.type = &"rest"
	var lv := LevelModule.of(r)
	t.check(Camp.assembly_preview(r, node, []).is_empty(), "无牌不开放")
	if lv == null:
		t.check(false, "升级模块")
		r.dispose()
		return
	lv.taken["card_scavenger_assemble"] = 1
	lv.taken["card_scavenger_book"] = 2
	var board := r.board
	r.board = GridInventory.new(Vector2i(8, 8), 97)
	for i in 3:
		t.check(r.board.try_add(ItemInstance.create(r.items.get_def(&"iron_ore"))), "材料")
	var before := r.board.to_dict()
	var data := Camp.assembly_preview(r, node, [])
	t.eq(data.get("known", []).size(), 7, "七种图样")
	var rows: Array = data.get("units", [])
	t.eq(rows.size(), 3, "三件材料")
	t.check(Camp.assembly_preview(r, node, rows).get("valid", false), "可预留")
	t.eq(r.board.to_dict(), before, "不扣料")
	var plain: Dictionary = Camp.assembly_preview(r, node, rows, "单手武器").quote
	lv.taken["card_scavenger_polish"] = 2
	var polished: Dictionary = Camp.assembly_preview(r, node, rows, "单手武器").quote
	t.eq(int(polished["values"][0]), int(plain["values"][0]) + 4, "精修只提升同档第一槽伤害")
	t.eq(r.board.to_dict(), before, "精修不改变原件")
	r.board = board
	r.character_id = &"astrologer"
	lv.taken["card_astrologer_guide"] = 1
	var inp := CompileInput.new()
	inp.baseline = A._baseline()
	var row := A._row([A._def(&"blade", [A._rule(OnSchedule.new(), 2, [A._hit(20)])])])
	for off in [true, false]:
		r.map.layout_meta.star_guide = {"kind": "core", "stars": 6, "arrived": true, "target": start, "deviation": off, "path": [start], "lit": 0}
		node.type = &"core"
		var spec := BattleCompiler.compile(row.board, inp)
		var enemy := CombatantRuntime.from_spec(spec, 1)
		preload("res://core/run/role_rules.gd").before_battle(r, spec)
		var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), enemy, RandomNumberGenerator.new())
		ctx.overtime = OvertimeRules.or_default(null)
		var wait: int = ctx.initial_cooldowns(0)[row.uids[0]]
		t.eq(wait, StatMath.from_float(2.0 if off else 1.4), "六星首等与偏航")
		BattleSim.run_context(ctx, 1.5)
		t.eq(enemy.resources.current(BattleStats.RES_HP), (1000 if off else 948) * StatMath.ONE, "额外首攻与正常首攻各一次，偏航无加成")
	r.dispose()


static func run_milestones(t: TestCase) -> void:
	t.begin("归航里程 · 预置距奖励一步，正式移动与存读")
	const Rules := preload("res://core/run/role_rules.gd")
	const Guide := preload("res://core/run/star_guide.gd")
	for stars in [2, 3, 6]:
		var r := Ledger.Preview._run(Ledger.Base._content(), 5)
		t.check(r.pick_spawn(r.map.entry_ids[0]), "出生")
		r.character_id = &"astrologer"
		LevelModule.of(r).taken["card_astrologer_guide"] = 1
		var state := {}
		t.check(Guide.select_route(state, Rules.guide_plan(r, &"extract")), "实图归航")
		state.stars = stars - 1
		r.map.layout_meta.star_guide = state
		r.travel.arrival_gate = func(_intent, _first): return true
		var dest := int(state.path[1])
		t.check(r.travel.step_to(dest) and r.travel.is_holding(), "拦截挂起")
		t.eq(r.storage.item_count(), 0, "挂起不掉落")
		var saved := Ledger._reload(r)
		r.dispose()
		saved.travel.on_node_event = func(_n): pass
		t.check(saved.travel.finish_arrival(), "真正进点")
		var expected := int(stars != 2)
		t.eq(saved.storage.item_count(), expected, "第 %d 星当地掉落" % stars)
		if saved.storage.item_count() > 0:
			var item: ItemInstance = saved.storage.items()[0]
			t.check(SearchSession.is_material(item.def) and not item.def.is_unique(), "普通材料")
		var back := Ledger._reload(saved)
		saved.dispose()
		preload("res://core/run/guide_rewards.gd").award(back, {"milestone": stars, "break": dest})
		t.eq(back.storage.item_count(), expected, "存读后重复信号不补发")
		var spec := back.hooks.player_spec()
		var owner := CombatantRuntime.from_spec(spec, 0)
		t.check(owner.resources.current(BattleStats.RES_ARMOR) >= StatMath.mul(spec.max_hp, StatMath.from_float(stars * 0.03)), "正式编译含归航护甲")
		back.dispose()


static func run_core(t: TestCase) -> void:
	t.begin("征途 · 预览、非核心战、核心首攻一次及读档")
	var r := Ledger.Preview._run(Ledger.Base._content(), 5)
	var start := int(r.map.entry_ids[0])
	t.check(r.pick_spawn(start), "出生")
	r.character_id = &"astrologer"
	LevelModule.of(r).taken["card_astrologer_guide"] = 1
	r.map.get_node(start).type = &"core"
	r.map.layout_meta.star_guide = {"kind": "core", "stars": 6, "arrived": true, "target": start, "path": [start], "lit": 0}
	var inp := CompileInput.new()
	inp.baseline = A._baseline()
	var row := A._row([A._def(&"blade", [A._rule(OnSchedule.new(), 2, [A._hit(20)])])])
	for i in 3:
		var kind := &"hunter" if i == 0 else &"core"
		var state: Dictionary = r.map.layout_meta.star_guide.duplicate(true)
		r.hooks.player_spec()
		t.eq(r.map.layout_meta.star_guide, state, "预览不消费首攻")
		var spec := BattleCompiler.compile(row.board, inp)
		var enemy := BattleCompiler.compile(row.board, inp)
		preload("res://core/run/role_rules.gd").before_battle(r, spec)
		r.hooks.before_battle(spec, enemy, kind)
		var foe := CombatantRuntime.from_spec(enemy, 1)
		var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), foe, RandomNumberGenerator.new())
		ctx.overtime = OvertimeRules.or_default(null)
		BattleSim.run_context(ctx, 0.5)
		var expected := 974 if i == 1 else 1000
		t.eq(foe.resources.current(BattleStats.RES_HP), expected * StatMath.ONE, "首攻只在首次核心战")
		var saved := Ledger._reload(r)
		r.dispose()
		r = saved
	r.dispose()
