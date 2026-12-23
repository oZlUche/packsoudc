## ITEM-SLIT-SHIELD：狭缝盾 —— 1×3 普通金属盾，格挡 4；营地甲胄铺按原规则上架、能买进仓库；能横竖摆进长条空位（圆盾放不下的地方）；
## 开战格挡 4；带进一局后存档读回原位不变，撤离带回仓库
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "slit_shield"
const ID := &"slit_shield"
const T110 := preload("res://tests/meta/test_tech.gd")


static func run_def(t: TestCase) -> void:
	t.begin("狭缝盾 · 数据：1×3、绿、重 4、价 32、格挡 4、金属盾、说明留空")
	var c := TestSupport.content()
	var d: ItemDef = c.items.get_def(ID)
	t.not_null(d, "有这件")
	if d == null:
		return
	t.eq(d.cell_count(), 3, "三格")
	t.eq(d.shape.cells, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i], "一行三格")
	t.eq(d.rarity, 1, "绿")
	t.eq(ItemWeight.of(d), 4, "重 4")
	t.eq(ItemValue.of(d), 32, "价值 32")
	t.check(d.tags.has(&"shield") and d.material == "metal", "金属盾")
	t.check(d.is_no_random_source(), "标了不进随机来源")
	t.eq(d.combat.base_stats.get("block", 0), 4, "格挡 4")
	t.eq(d.description, "", "中文说明留空给作者")
	t.eq(String(d.descriptions.get("en", "")), "", "英文说明留空")
	t.check(not c.items.ids().has(ID), "首测只从甲胄铺来：不进搜索、局内商店、敌人装备这些随机来源")
	t.check(c.items.ids(true).has(ID), "图鉴照列")
	t.eq(Names.of(d), "狭缝盾", "名字")
	var round_shield: ItemDef = c.items.get_def(&"round_shield")
	t.check(round_shield != null and round_shield.combat.base_stats.get("block", 0) > d.combat.base_stats.get("block", 0), "方格有位置时圆盾格挡更高")
	t.check(not (ItemAffixes.rules().get("items", {}) as Dictionary).has(String(ID)), "不进随机来源就不出词条（甲胄铺卖的是白板）")


static func run_market(t: TestCase) -> void:
	t.begin("狭缝盾 · 营地甲胄铺：按盾标签上架，按原售价买进仓库")
	var c := TestSupport.content()
	var rules := Market.load_rules()
	var armor := Market.stall(&"armor")
	t.not_null(armor, "有甲胄铺")
	if armor == null:
		return
	var lv2 := Market.catalogue(rules, c.items, armor, 2)
	t.check(lv2.has(ID), "集市 2 级（绿货上限）货单里有")
	var lv1 := Market.catalogue(rules, c.items, armor, 1)
	t.check(lv1.has(ID), "集市 1 级：白货不够数，从绿货里按价补上（%s）" % str(lv1))
	var meta := T110._meta()
	meta.facility_levels[Market.ID] = 2
	var price := Market.price_of(rules, c.items.get_def(ID))
	t.check(price > 0, "有售价 %d" % price)
	meta.funds = price - 1
	t.check(Market.can_buy_listed(meta, rules, c.items, armor, ID) != "", "钱不够不能买")
	meta.funds = price + 10
	var got := Market.buy_listed(meta, rules, c.items, armor, ID)
	t.check(got != null and got.def.id == ID, "买到")
	t.eq(meta.funds, 10, "扣原售价")
	t.check(got != null and meta.warehouse.items().has(got), "进仓库")
	t.check(Market.catalogue(rules, c.items, armor, 2).has(ID), "固定摊买了不减")
	for st in Market.stalls():
		if st.id != &"armor":
			t.check(not Market.catalogue(rules, c.items, st, 3).has(ID), "%s 不卖" % st.id)
	t.check(not Market.loose_candidates(rules, c.items).has(ID), "散货摊不进")


static func run_place(t: TestCase) -> void:
	t.begin("狭缝盾 · 摆放：一行三格的空位横放、一列三格竖放；圆盾放不进的长条它能放")
	var c := TestSupport.content()
	var d: ItemDef = c.items.get_def(ID)
	var round_shield: ItemDef = c.items.get_def(&"round_shield")
	var row := GridInventory.new(Vector2i(3, 1), 1, false)
	t.check(row.can_place_def(d, Vector2i.ZERO, 0), "3×1 横放")
	t.check(not row.can_place_def(d, Vector2i.ZERO, 1), "3×1 竖不下")
	t.check(not row.can_place_def(round_shield, Vector2i.ZERO, 0), "圆盾进不了 3×1")
	var col := GridInventory.new(Vector2i(1, 3), 1, false)
	t.check(not col.can_place_def(d, Vector2i.ZERO, 0), "1×3 横不下")
	t.check(col.can_place_def(d, Vector2i.ZERO, 1), "1×3 转一下竖放")
	var inst := ItemInstance.create(d)
	t.check(col.place(inst, Vector2i.ZERO, 1), "竖放进去")
	t.check(col.has_item(inst.uid) and col.free_cell_count() == 0, "竖着占满三格")
	var square := GridInventory.new(Vector2i(2, 2), 1, false)
	t.check(square.can_place_def(round_shield, Vector2i.ZERO, 0), "2×2 方格放得下圆盾")
	t.check(not square.can_place_def(d, Vector2i.ZERO, 0) and not square.can_place_def(d, Vector2i.ZERO, 1), "2×2 方格放不下狭缝盾")


static func run_block(t: TestCase) -> void:
	t.begin("狭缝盾 · 开战：棋盘上的狭缝盾给格挡 4，换成圆盾给 5")
	var c := TestSupport.content()
	for pair in [[ID, 4], [&"round_shield", 5]]:
		var board := GridInventory.new(Vector2i(3, 3), 1, false)
		var inst := ItemInstance.create(c.items.get_def(pair[0]))
		t.check(board.try_add(inst), "%s 上棋盘" % pair[0])
		var spec := BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(100)))
		var foe := BattleCompiler.compile(null, CompileInput.of(CombatantBaseline.with_hp(100)))
		var fight := BattleSim.run(spec, foe, RandomNumberGenerator.new(), 1.0)
		var layers: Array = fight.initial.sides[0].get("block_layers", [])
		var best := 0
		for l in layers:
			best = maxi(best, int(StatMath.to_float(int(l["value"]))))
		t.eq(best, pair[1], "%s 开战格挡 %d" % [pair[0], pair[1]])


static func frame_buy_carry_extract(t: TestCase, root: Window) -> void:
	t.begin("狭缝盾 · 正式流程：甲胄铺买进仓库 → 出征带上 → 存档读回原位 → 撤离带回仓库")
	Support.cleanup(PREFIX)
	var p := Support.paths(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	for ch in flow.chapters:
		if ch.grants_unlock != &"":
			flow.meta.grant_unlock(ch.grants_unlock)
	flow.meta.facility_levels[Market.ID] = 2
	var rules := Market.load_rules()
	flow.meta.funds += Market.price_of(rules, flow.items.get_def(ID))
	var bought := Market.buy_listed(flow.meta, rules, flow.items, Market.stall(&"armor"), ID)
	t.check(bought != null, "甲胄铺买到")
	if bought == null:
		_close(game)
		return
	var before := _count(flow)
	flow.new_run()
	var setup = game.base()
	setup.choose_character(0)
	for i in setup._chapters.size():
		if setup._chapters[i].allow_carry_in and flow.tutorial_number(setup._chapters[i]) == 0:
			setup.choose_chapter(i)
			break
	setup.show_page(1)
	t.check(setup.carry_in(bought.uid), "从仓库带上")
	t.check(setup.board.has_item(bought.uid), "在出征棋盘上")
	t.eq(_count(flow), before - 1, "仓库少了这一面")
	var origin: Vector2i = setup.board.get_item(bought.uid).origin
	var rot: int = setup.board.get_item(bought.uid).rotation
	flow.next_run_seed = 5
	setup.show_page(2)
	if setup.needs_spawn():
		setup.pick_spawn(setup._preview.entry_ids()[0])
	t.check(Support.depart(setup), "出发")
	var run: RunState = flow.run
	if run == null:
		_close(game)
		return
	Support.skip_opening_pick(game.base(), run)
	var mine := run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == ID)
	t.eq(mine.size(), 1, "局内棋盘上有狭缝盾")
	if mine.size() == 1:
		var inst: ItemInstance = mine[0]
		t.check(inst.origin == origin and inst.rotation == rot, "原位原朝向带进局")
		var again := RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)
		var back := again.board.get_item(inst.uid) if again != null else null
		t.check(back != null and back.def.id == ID and back.origin == inst.origin and back.rotation == inst.rotation, "存档读回原位不变")
		if again != null:
			again.dispose()
		var spec := run.compile_player(true)
		var foe := BattleCompiler.compile(null, CompileInput.of(CombatantBaseline.with_hp(100)))
		var layers: Array = BattleSim.run(spec, foe, RandomNumberGenerator.new(), 1.0).initial.sides[0].get("block_layers", [])
		t.check(layers.any(func(l) -> bool: return int(l["uid"]) == inst.uid), "开战这面盾进格挡层")
	run.force_extract()
	flow.resume()
	t.eq(flow.screen, GameFlow.Screen.RESULT, "→ 结算")
	if flow.result != null:
		t.eq(flow.result.carried.filter(func(i: ItemInstance) -> bool: return i.def.id == ID).size(), 1, "撤离带出")
	flow.finish_result()
	flow.store_all()
	t.eq(_count(flow), before, "回到仓库（买进后 %d 件，带出去再带回 %d 件）" % [before, _count(flow)])
	_close(game)


static func _count(flow: GameFlow) -> int:
	return flow.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == ID).size()


static func _close(game) -> void:
	game.flow.to_main_menu()
	game.queue_free()
	Support.cleanup(PREFIX)
