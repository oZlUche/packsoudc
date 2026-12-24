## TECH-TREE-03：扛重「驮架」、不屈「止损」、禁用「暂缓」、铁匠铺「并排」和秘银「按需冶炼」
extends RefCounted

const Level := preload("res://tests/run/test_level_372.gd")
const Haul := preload("res://tests/inventory/test_bag_haul_01.gd")
const AltTree := preload("res://tests/meta/test_tech_tree_02.gd")
const Tech := preload("res://tests/meta/test_tech.gd")
const Warehouse178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const SWORD := &"smith_mithril_sword"


static func run_choose(t: TestCase) -> void:
	t.begin("TECH-TREE-03 · 科技页换：驮架和暂缓 2 级起、止损 1 级起；两种不叠加；换回来和没换过一样")
	var f := AltTree._flow({"hauling": 1, "undaunted": 1, "level_remove": 1})
	var m := f.meta
	t.check(not f.choose_tech(&"hauling", &"frame") and not f.choose_tech(&"level_remove", &"hold"), "1 级还选不了")
	t.check(f.choose_tech(&"undaunted", &"stop"), "不屈 1 级就能换")
	t.check(m.tech_buffs.has(&"tech_undaunted_stop_1") and not m.tech_buffs.has(&"tech_undaunted_1"), "止损顶掉标准的")
	f.dev_set_tech_level(&"hauling", 3)
	f.dev_set_tech_level(&"level_remove", 2)
	var plain := m.tech_buffs.duplicate()
	t.check(f.choose_tech(&"hauling", &"frame") and f.choose_tech(&"level_remove", &"hold"), "升级后能换")
	var ctx := RunBuffs.context(m.tech_buffs.map(func(id: StringName) -> RunBuffDef: return f.buff_defs[id]))
	t.eq([ctx.carry_capacity_mult, ctx.haul_frame_cap, ctx.free_losses, ctx.loss_discount], [30, 25, 1, 0], "扛重 3 级 +30%、驮架最多 25%，止损一次")
	t.eq([ctx.level_removals, ctx.level_defers], [3, true], "暂缓三次")
	f.choose_tech(&"hauling", &"")
	f.choose_tech(&"level_remove", &"")
	t.eq([m.tech_buffs.size(), plain.all(func(id: StringName) -> bool: return m.tech_buffs.has(id))], [plain.size(), true], "换回来一样")


static func _bagged(db: ItemDatabase) -> GridInventory:
	var board := GridInventory.new(Vector2i(9, 4), 1, true)
	Haul._put(board, db, &"cargo_rack", Vector2i(0, 0))
	Haul._put(board, db, &"cargo_rack", Vector2i(4, 0))
	return board


static func run_frame(t: TestCase) -> void:
	t.begin("TECH-TREE-03 · 驮架：减得最多的那只包，材料减到原重一半；有上限；武器、零件、包外的不减")
	var db := Haul._db()
	var board := _bagged(db)
	var light := Haul._put(board, db, &"copper_ore", Vector2i(0, 0))
	var big := Haul._put(board, db, &"copper_ore", Vector2i(4, 0), 0, 7)
	var mid := Haul._put(board, db, &"copper_ore", Vector2i(5, 0), 0, 1)
	t.eq([ItemWeight.of_in(light, board), ItemWeight.of_in(big, board), ItemWeight.of_in(mid, board)], [3, 10, 4], "3、10、4")
	var p := HaulFrame.plan(board, 99)
	t.eq([p["total"], p["bag"] == board.bag_of(big.uid)], [7, true], "右边那只：5 + 2")
	t.check(not p["cuts"].has(light.uid), "只算一只包")
	t.eq(HaulFrame.plan(board, 6)["total"], 6, "封顶 6")
	t.eq(HaulFrame.plan(board, 0)["total"], 0, "没有这一项不减")
	var knife := _bagged(db)
	Haul._put(knife, db, &"knife", Vector2i(0, 0))
	Haul._put(knife, db, &"brass_gear", Vector2i(2, 0))
	t.eq(HaulFrame.plan(knife, 99)["total"], 0, "武器、零件不减")


static func run_frame_no_stack(t: TestCase) -> void:
	t.begin("TECH-TREE-03 · 驮架不和减重的包、运输架、操练重复：最后都停在原重的一半")
	var db := Haul._db()
	var ex := Haul._example(db, &"cargo_rack")
	var board: GridInventory = ex["board"]
	var mid: ItemInstance = ex["m"]
	t.eq(HaulRelief.total(board), 4, "运输架给中间那件减 4")
	var p := HaulFrame.plan(board, 99)
	t.eq(ItemWeight.of_in(mid, board) - 2 - int(p["cuts"].get(mid.uid, 0)), 3, "原重 5：停在 3，不是减完再减半")
	t.eq([HaulRelief.return_half(board), HaulRelief.return_half(board, p["cuts"])], [0, 0], "没有折返包：两样都是 0")
	board.garden = func(_g: GridInventory) -> Dictionary: return {"exempt": {mid.uid: true}}
	t.check(not HaulFrame.plan(board, 99)["cuts"].has(mid.uid), "园丁围住的已经不计重，不再减")
	board.garden = Callable()
	var half: Array = [{"tags": ["material"], "percent": -50}]
	t.eq(HaulFrame.plan(board, 99, half)["cuts"].size(), 0, "已经按标签减半的不再减")


static func run_frame_run(t: TestCase) -> void:
	t.begin("TECH-TREE-03 · 驮架在一局里：负重少的数就是报出来的数；不带这一条完全不变")
	var on := Level._start(1, [&"tech_hauling_frame_2"] as Array[StringName])
	var off := Level._start(1)
	t.eq(off.haul_frame()["total"], 0, "没有：不减")
	var cap := floori(on.character.weight_capacity * 0.2)
	t.eq(on.carry_capacity() - off.carry_capacity(), RunContext.scaled(on.character.weight_capacity, 15, 0) - on.character.weight_capacity, "上限 +15%")
	for run: RunState in [on, off]:
		var bag: ItemInstance = run.board.bags()[0]
		for uid in run.board.contents_of(bag.uid):
			run.board.remove(uid)
		var ore := ItemInstance.create(run.items.get_def(&"copper_ore"))
		ore.state[ItemInstance.WEIGHT_ADD_KEY] = 37
		var placed := false
		for c: Vector2i in bag.def.cells_rotated(bag.rotation):
			placed = placed or run.board.place(ore, bag.origin + c)
		t.check(placed, "放进包里")
	t.eq(on.haul_frame()["total"], cap, "40 重的一件：封在基础负重的两成")
	t.eq(off.carry_weight() - on.carry_weight(), cap, "负重就少这么多")
	on.dispose()
	off.dispose()


static func run_stop(t: TestCase) -> void:
	t.begin("TECH-TREE-03 · 止损：每局头一次输给点上的敌人不扣，第二次照原价；读档不会再给；体力不会变多")
	var run := Level._start(1, [&"tech_undaunted_stop_1"] as Array[StringName])
	run.board.clear()
	var node: MapNode = null
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"elite" and EnemyKit.has_enemy(n.content):
			node = n
			break
	t.not_null(node, "有精英")
	var hp := run.vitality.current
	t.check(not run.events.fight_content(node, &"elite", node.content), "空手输")
	t.eq(run.vitality.current, hp, "头一次不扣，也不多")
	var saved: int = run.to_dict()["events"]["losses_forgiven"]
	t.eq(saved, 1, "记进存档")
	t.check(not run.events.fight_content(node, &"elite", node.content), "再输")
	t.eq(run.vitality.current, hp - run.node_rules.loss_cost_of(&"elite"), "照原价")
	run.dispose()


static func _leveled(levels: int, buffs: Array[StringName]) -> RunState:
	var run := Level._start(3, buffs)
	var lv := LevelModule.of(run)
	lv.gain(float(lv.rules().total_for(levels)), LevelModule.SRC_BATTLE)
	while bool(lv.current_pick().get("qual", false)):
		lv.offer()
		lv.pick(0)
	return run


static func run_hold(t: TestCase) -> void:
	t.begin("TECH-TREE-03 · 暂缓：当场补位，随后两次不出，第三次起能出；同一张不能再缓；存读一样")
	var run := _leveled(6, [&"tech_level_remove_hold_2"] as Array[StringName])
	var lv := LevelModule.of(run)
	var offer := lv.offer().duplicate()
	var gone: String = offer[1]
	t.eq(lv.defer_card(1), "", "缓中间那张")
	t.eq([lv.removals_left(), lv.offer().size(), lv.offer()[0], lv.offer()[2]], [2, offer.size(), offer[0], offer[2]], "用掉一次，另两张没动，补了一张")
	t.check(not lv.offer().has(StringName(gone)) and not lv.removed.has(gone), "走了，但没有禁用")
	var d: Dictionary = JSON.parse_string(JSON.stringify(lv.to_dict()))
	var seen: Array[bool] = []
	for i in 3:
		lv.pick(0)
		seen.append(LevelDefer.hidden(lv, false).has(gone))
		if i < 2:
			t.check(not lv.offer().has(StringName(gone)), "随后第 %d 次不出" % (i + 1))
	t.eq(seen, [true, true, false] as Array[bool], "避开两次就回来")
	lv.offer()
	lv.offer_ids[0] = gone
	t.check(lv.defer_card(0) != "" and lv.removals_left() == 2, "同一张不能再缓，不扣次数")
	lv.restore(d)
	t.eq(lv.to_dict()["deferred"], {gone: LevelDefer.ROUNDS + 1}, "读回来还在避开")
	run.dispose()


static func run_hold_edges(t: TestCase) -> void:
	t.begin("TECH-TREE-03 · 暂缓：只剩这一张时不扣次数；一整类都缓了照常出；改信补选不能缓；没这一条时存档不多写、抽牌不变")
	var run := _leveled(4, [&"tech_level_remove_hold_2"] as Array[StringName])
	var lv := LevelModule.of(run)
	var only: String = lv.offer()[0]
	for cid in lv.rules().card_ids():
		if String(cid) != only and not lv.removed.has(String(cid)):
			lv.removed.append(String(cid))
	lv.offer_ids = [only] as Array[String]
	var draws := lv.draws
	t.eq(lv.defer_card(0), UiText.t("level.defer_only"), "只剩它：不让缓")
	t.eq([lv.removals_left(), lv.draws, lv.deferred.size(), lv.offer_ids], [3, draws, 0, [only]], "什么也没动")
	lv.deferred[only] = 2
	t.eq(LevelDefer.hidden(lv, false), [] as Array[String], "能出的都缓着：照常出")
	lv.deferred.clear()
	lv.god_state[LevelModule.REPICK_BASE] = 1
	t.eq(lv.defer_card(0), UiText.t("level.defer_repick"), "改信补选：不让缓")
	run.dispose()
	var ban := _leveled(6, [&"tech_level_remove_2"] as Array[StringName])
	var bl := LevelModule.of(ban)
	t.check(not bl.defers() and not bl.to_dict().has("deferred"), "标准的还是禁用，不写新键")
	ban.dispose()


static func _smith(silver: int, funds: int, mithril: int = 0) -> GameFlow:
	var f := AltTree._flow({"smithy": 2, "mithril_smelting": 1})
	f.smith_recipes = SmithRecipeDef.load_all()
	var m := f.meta
	for old in m.warehouse.items().duplicate():
		m.warehouse.remove((old as ItemInstance).uid)
	m.funds = funds
	var ids: Array[StringName] = [&"fire_gland", &"steel_ingot"]
	for r in f.smith_recipes:
		if r.id == SWORD:
			ids.append(SmithRecipeDef.slot_sample(r.slots()[0], f.items).id)
	for i in silver:
		ids.append(&"silver_ingot")
	for i in mithril:
		ids.append(&"mithril_ingot")
	for id in ids:
		var it := ItemInstance.create(f.items.get_def(id))
		it.uid = m.allocate_uid()
		m.warehouse.try_add(it)
	return f


static func _ids(m: MetaState) -> Array:
	var out := m.warehouse.items().map(func(i: ItemInstance) -> String: return "%s#%d" % [i.def.id, i.uid])
	out.sort()
	return out


static func run_smelt(t: TestCase) -> void:
	t.begin("TECH-TREE-03 · 按需冶炼：只炼缺的，银锭和钱照冶炼配方；报的价就是扣的钱")
	for have in [0, 1]:
		var f := _smith(6, 1000, have)
		var r := SmithRecipeDef.find(f.smith_recipes, SWORD)
		var q := f.smelt_quote(SWORD)
		t.eq([q["n"], q["silver"], q["funds"], q["why"]], [2 - have, 3 * (2 - have), 150 * (2 - have), ""], "有 %d 块" % have)
		t.eq(f.meta.warehouse.items().size(), 3 + 6 + have, "看报价不动仓库")
		t.eq(f.forge_smelting(SWORD), "", "打成")
		t.eq(f.meta.funds, 1000 - r.funds - int(q["funds"]), "钱")
		var left := f.meta.warehouse.items().map(func(i: ItemInstance) -> StringName: return i.def.id)
		t.eq([left.count(&"mithril_sword"), left.count(&"mithril_ingot"), left.count(&"silver_ingot")], [1, 0, 6 - int(q["silver"])], "只用掉该用的")
	var f2 := _smith(6, 1000, 2)
	t.eq(f2.smelt_quote(SWORD)["n"], 0, "不差：没有这一项")
	f2.meta.tech_levels[&"mithril_smelting"] = 0
	t.eq(SmeltShort.count(f2.meta, SmithRecipeDef.find(f2.smith_recipes, SWORD), f2.smith_recipes), 0, "没学冶炼：没有")


static func run_smelt_atomic(t: TestCase) -> void:
	t.begin("TECH-TREE-03 · 按需冶炼：缺银锭、缺别的料、钱只够一半、写不进存档，都整笔不动")
	for case in [["缺银锭", 5, 1000, &""], ["钱不够", 6, 499, &""], ["缺火焰腺", 6, 1000, &"fire_gland"]]:
		var f := _smith(case[1], case[2])
		for it: ItemInstance in f.meta.warehouse.items().duplicate():
			if it.def.id == case[3]:
				f.meta.warehouse.remove(it.uid)
		var before := [_ids(f.meta), f.meta.funds, f.meta.dust]
		t.check(f.forge_smelting(SWORD) != "", "%s：不做" % case[0])
		t.eq([_ids(f.meta), f.meta.funds, f.meta.dust], before, "%s：什么也没动" % case[0])
	var g := _smith(6, 1000)
	var kept := [_ids(g.meta), g.meta.funds, g.meta.forged_recipes.size()]
	g.meta_path = "user://no_such_dir/%s/meta.json" % "x".repeat(300)
	t.eq(g.forge_smelting(SWORD), UiText.t("craft.save_failed"), "写不进：说一声")
	t.eq([_ids(g.meta), g.meta.funds, g.meta.forged_recipes.size()], kept, "回到打造前")


static func run_smelt_picks(t: TestCase) -> void:
	t.begin("TECH-TREE-03 · 按需冶炼：玩家挑去当金属料的银锭不拿去炼；标准制作的真料做法也能现炼，换过的报价不成交")
	var f := _smith(7, 1000)
	var m := f.meta
	var r := SmithRecipeDef.find(f.smith_recipes, SWORD)
	var silver: ItemInstance = m.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"silver_ingot")[0]
	var picks := Smithy.fill_picks(m, r, {"slot:1": [silver.uid]}, {"mithril_ingot": 2})
	t.eq(f.forge_smelting(SWORD, {}, picks), "", "打成")
	t.check(m.warehouse.get_item(silver.uid) == null, "挑的那块用在剑上")
	t.eq(m.warehouse.items().map(func(i: ItemInstance) -> StringName: return i.def.id).count(&"steel_ingot"), 1, "钢锭没动")
	var g := _smith(6, 1000)
	g.meta.extracted_defs["mithril_sword"] = 1
	var q := g.smelt_quote(SWORD, {}, StandardCraft.MODE_REAL)
	t.eq([q["n"], q["why"]], [2, ""], "真料做法报得出价")
	var before := _ids(g.meta)
	t.check(g.forge_smelting(SWORD, {}, {}, StandardCraft.MODE_REAL, "old") != "", "旧报价：不做")
	t.eq(_ids(g.meta), before, "没动")
	t.eq(g.forge_smelting(SWORD, {}, {}, StandardCraft.MODE_REAL, StandardCraft.quote_key(q["plan"])), "", "照报价打成")


static func run_compare(t: TestCase) -> void:
	t.begin("TECH-TREE-03 · 并排：高级配方 2 级起；共用的料排前面、相加；两件抢同一件料时只算一份")
	var f := _smith(6, 1000, 2)
	var m := f.meta
	var sword := SmithRecipeDef.find(f.smith_recipes, SWORD)
	var hammer := SmithRecipeDef.find(f.smith_recipes, &"smith_warhammer")
	t.check(SmithCompare.open(m) and SmithCompare.fits(m, sword, f.items) and SmithCompare.fits(m, hammer, f.items), "能比")
	t.check(not SmithCompare.fits(m, SmithRecipeDef.find(f.smith_recipes, SmeltShort.RECIPE), f.items), "锭不是成品")
	var rows := SmithCompare.rows(m, sword, sword, f.items)
	var by := {}
	for row in rows:
		by[row["key"]] = [row["a"], row["b"], row["have"]]
	t.eq(by["mithril_ingot"], [2, 2, 2], "两把剑各要两块，只有两块")
	t.eq(by["gem:2"], [1, 1, 1], "晶石只有一颗，不会两边都算有")
	t.check(int(SmithCompare.rows(m, sword, hammer, f.items).size()) >= sword.inputs.size(), "两种都列")
	f.dev_set_tech_level(&"smithy", 1)
	t.check(not SmithCompare.open(m), "1 级没有")


static func frame_smithy(t: TestCase, root: Window) -> void:
	t.begin("TECH-TREE-03 · 铁匠铺：【现炼】按下后秘银那格够数、工钱加上、选料窗不再要秘银；【并排】点第二件弹出来")
	var f := _smith(6, 1000)
	var s: Control = Warehouse178._screen(f, root)
	s.show_tab("smithy")
	var sp = s.smithy_panel()
	sp.open_recipe(SWORD)
	var scroll: ForgeDrawer = sp.drawer()
	var fee := scroll.wage()
	t.check(scroll.options.smelt_key().visible and not scroll.options.smelt_key().disabled and scroll.why() != "", "差料：有【现炼】，还打不了")
	scroll.options.smelt_key().button_pressed = true
	t.check(scroll.why() == "" and scroll.wage() == fee + 300, "按下：能打了，工钱多 300")
	t.eq(sp.dust_choice(), {"mithril_ingot": 2}, "选料窗不用挑秘银")
	sp.open_recipe(SWORD)
	sp.open_recipe(SWORD)
	t.check(not scroll.options.smelt_key().button_pressed, "收起再打开：回到没按")
	scroll.options.compare_key().button_pressed = true
	sp.open_recipe(&"smith_warhammer")
	t.not_null(s.find_child("CompareBox", true, false), "弹出并排")
	t.eq(sp.opened(), SWORD, "打造界面还是原来那张")
	s.queue_free()
