## TECH-LAB-01：拆样制模（备料单、替代料）
extends RefCounted

const AltTree := preload("res://tests/meta/test_tech_tree_02.gd")
const Warehouse178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const SHIELD := &"smith_plate_cuirass"
const BOW := &"smith_longbow"


static func _lab(level: int, items: Dictionary, funds: int = 3000) -> GameFlow:
	var f := AltTree._flow({"smithy": 2, "warehouse": 3, "pattern_lab": level} if level > 0 else {"smithy": 2, "warehouse": 3})
	f.smith_recipes = SmithRecipeDef.load_all()
	var m := f.meta
	for old in m.warehouse.items().duplicate():
		m.warehouse.remove((old as ItemInstance).uid)
	m.funds = funds
	for id in items:
		for i in int(items[id]):
			_add(f, StringName(id))
	return f


static func _add(f: GameFlow, id: StringName) -> ItemInstance:
	var it := ItemInstance.create(f.items.get_def(id))
	it.uid = f.meta.allocate_uid()
	f.meta.warehouse.try_add(it, true)
	return it


## 这张差 [param less]（键 → 少几件）的一套料
static func _set_of(f: GameFlow, id: StringName, less: Dictionary = {}) -> void:
	var r := SmithRecipeDef.find(f.smith_recipes, id)
	var slots := r.slots()
	for key in Smithy.line_keys(r):
		var def := StringName(key) if not key.begins_with("slot:") else SmithRecipeDef.slot_sample(slots[int(key.substr(5))], f.items).id
		for i in Smithy.line_need(r, key) - int(less.get(key, 0)):
			_add(f, def)


static func _count(f: GameFlow, id: StringName) -> int:
	return f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()


static func _ids(m: MetaState) -> Array:
	var out := m.warehouse.items().map(func(i: ItemInstance) -> String: return "%s#%d%s" % [i.def.id, i.uid, i.prep_for()])
	out.sort()
	return out


static func run_table(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 替代表：只有同档同材质的普通素材，不碰指定材料；两份不比一份便宜；写错会报")
	var items := AltTree._flow().items
	var all := SmithRecipeDef.load_all()
	t.eq(CraftSwap.validate(all, items), [] as Array[String], "现在的表没问题")
	t.check(CraftSwap.table().size() >= 10, "有 %d 张配方" % CraftSwap.table().size())
	for bad in [{"nope": {"a": "b"}}, {String(BOW): {"ironwood_branch": "steel_ingot"}}, {String(BOW): {"iron_ore": "copper_ore"}}, {"smith_leather_armor": {"tanned_leather": "tanned_leather"}}]:
		t.eq(CraftSwap.validate(all, items, bad).size(), 1, "报错：%s" % str(bad))


static func run_closed(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 没研究：没有备料、没有替代；1 级只有备料")
	for lv in [0, 1]:
		var f := _lab(lv, {"hardwood_plank": 9})
		_set_of(f, BOW, {"ironwood_branch": 1})
		var r := SmithRecipeDef.find(f.smith_recipes, BOW)
		f.set_prep(BOW, true)
		t.eq([f.meta.prep, CraftSwap.options(f.meta, r).size()], [BOW if lv == 1 else &"", 0], "%d 级" % lv)
		if lv == 0:
			t.check(not f.meta.to_dict().has("prep"), "存档不写键")
			t.eq(f.forge_swapping(BOW, ["ironwood_branch"] as Array[String]), UiText.t("swap.short"), "抵不了")


static func run_prep_guard(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 备料：留的料卖不掉、交不出、别的配方用不上、自动取料碰不到；只留要的件数")
	var f := _lab(1, {"steel_ingot": 6})
	var m := f.meta
	_set_of(f, SHIELD)
	var r := SmithRecipeDef.find(f.smith_recipes, SHIELD)
	t.eq(f.set_prep(SHIELD, true), "", "留上")
	var held := m.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.is_prepped())
	var need := 0
	for key in Smithy.line_keys(r):
		need += Smithy.line_need(r, key)
	t.eq(held.size(), need, "只留这一张要的件数")
	t.eq(PrepList.short_text(PrepList.rows(m, r, f.items)), "", "一件不差")
	for it: ItemInstance in held:
		t.check(it.is_locked_by_player(), "%s 算锁着" % it.def.id)
		var a := ItemActions.sell(it, 10, func(_u: int) -> int: return 1)
		t.check(not a.enabled and a.reason == UiText.t("prep.held"), "卖：灰着写原因")
		var n := m.funds
		m.sell_item(it.uid, 1.0)
		t.check(m.warehouse.get_item(it.uid) != null and m.funds == n, "真去卖也卖不掉")
		t.check(StandardCraft.held_reason(m, it) != "", "别的配方：标准制作不拿")
		t.check(Alchemy.guarded(m, it) or it.is_locked_by_player(), "炼金不拿")
	var steel := held.filter(func(i: ItemInstance) -> bool: return i.def.id == &"steel_ingot")
	for other in f.smith_recipes:
		if (other as SmithRecipeDef).id == SHIELD:
			continue
		for key in Smithy.line_keys(other):
			for it in Smithy.line_choices(m, other, key):
				if it.is_prepped():
					t.check(false, "%s 能选到留着的料" % (other as SmithRecipeDef).id)
	t.check(not steel.is_empty() and Smithy.line_choices(m, r, "steel_ingot")[0].is_prepped(), "自己这张照用，排最前")
	var comm := CommissionDef.new()
	var stage := CommissionStage.new()
	stage.params = {"id": "tanned_leather"}
	comm.stages = [stage] as Array[CommissionStage]
	t.eq(Commissions.hand_in_choices(m, comm, 0).size(), 0, "交委托：选不到")
	var free := _add(f, &"tanned_leather")
	t.eq(Commissions.hand_in_choices(m, comm, 0), [free] as Array[ItemInstance], "没留的那张能交")


static func run_prep_tech(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 备料：交科技、一键炼金也不拿；放开那一件要点两下，放开后就能卖")
	var f := _lab(1, {})
	_set_of(f, SHIELD)
	f.set_prep(SHIELD, true)
	var steel: ItemInstance = f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"steel_ingot")[0]
	var def: TechDef = f.tech_of(&"safe_box")
	f.meta.tech_levels[&"safe_box"] = 1
	t.check(TechService.can_submit(f.meta, def, steel.def), "接应队要钢锭")
	t.check(not f.submit_tech(&"safe_box", steel.uid) and f.meta.warehouse.get_item(steel.uid) != null, "留着的不交")
	var auto := Alchemy.auto_picks(f.meta, f.meta.warehouse.items())
	t.check(not (auto["uids"] as Array).has(steel.uid), "一键炼金跳过")
	var a := ItemActions.lock(steel, f.meta.warehouse)
	t.eq([a.label, a.danger], [UiText.t("prep.release"), true], "放开要点两下")
	a.run.call()
	t.check(not steel.is_locked_by_player(), "放开了")
	t.check(f.submit_tech(&"safe_box", steel.uid), "这下能交")
	t.eq(PrepList.short_text(PrepList.rows(f.meta, SmithRecipeDef.find(f.smith_recipes, SHIELD), f.items)),
		UiText.t("prep.short_one") % [Names.of(steel.def), 1, ItemValue.of(steel.def)], "差的一块按原价写")


static func run_prep_life(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 备料：换一张就放开原来的；补留；存读一样；打成收单；写不进存档时单子和料都回来")
	var f := _lab(1, {})
	_set_of(f, SHIELD, {"steel_ingot": 1})
	_set_of(f, BOW)
	f.set_prep(BOW, true)
	f.set_prep(SHIELD, true)
	t.check(f.meta.warehouse.items().all(func(i: ItemInstance) -> bool: return not i.is_prepped() or i.prep_for() == SHIELD), "只剩一张的")
	_add(f, &"steel_ingot")
	t.eq(f.top_up_prep(), 1, "补留一块")
	t.eq(f.top_up_prep(), 0, "够了不再留")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta_rules, f.tech_defs)
	t.eq([back.prep, _ids(back)], [SHIELD, _ids(f.meta)], "读回来一样")
	var kept := _ids(f.meta)
	f.meta.tech_levels[&"pattern_lab"] = 2
	var good := f.meta_path
	f.meta_path = "user://no_such_dir/%s/meta.json" % "x".repeat(300)
	var std := f.standard_craft(SHIELD, StandardCraft.MODE_REAL, StandardCraft.quote_key(StandardCraft.plan(f.meta, SmithRecipeDef.find(f.smith_recipes, SHIELD), StandardCraft.MODE_REAL, f.items)))
	t.check(std != "", "没成：%s" % std)
	t.eq([_ids(f.meta), f.meta.prep], [kept, SHIELD], "都在")
	f.meta_path = good
	t.eq(f.forge(SHIELD), "", "打成")
	t.eq([f.meta.prep, f.meta.warehouse.items().any(func(i: ItemInstance) -> bool: return i.is_prepped())], [&"", false], "收单")
	t.eq(_count(f, &"ironwood_branch") > 0, true, "长弓的料没动")


static func run_swap(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 替代：两份抵一份；只认表里的；2 级一样、3 级两样；没有初始词条、不算首制")
	var f := _lab(2, {"hardwood_plank": 2, "linen_bolt": 2, "steel_ingot": 4})
	var r := SmithRecipeDef.find(f.smith_recipes, BOW)
	_set_of(f, BOW, {"ironwood_branch": 1, "rope_coil": 1})
	var opts := CraftSwap.options(f.meta, r)
	t.eq(opts.map(func(o: Dictionary) -> Array: return [o["key"], o["alt"], o["why"]]), [["ironwood_branch", &"hardwood_plank", ""], ["rope_coil", &"linen_bolt", ""]], "两样都差，都能抵")
	var both: Array[String] = ["ironwood_branch", "rope_coil"]
	var before := [_ids(f.meta), f.meta.funds]
	t.check(f.forge_swapping(BOW, both) != "", "2 级不能抵两样")
	t.eq([_ids(f.meta), f.meta.funds], before, "没动")
	f.meta.tech_levels[&"pattern_lab"] = 3
	t.eq(f.swap_quote(BOW, both)["why"], "", "3 级能")
	t.eq([_ids(f.meta), f.meta.funds], before, "看报价不动仓库")
	t.eq(f.forge_swapping(BOW, both), "", "打成")
	t.eq([_count(f, &"hardwood_plank"), _count(f, &"linen_bolt"), _count(f, &"steel_ingot"), _count(f, r.output), f.meta.funds], [0, 0, 4, 1, int(before[1]) - r.funds], "各用两份")
	t.check(not f.meta.forged_recipes.has(String(BOW)) and not f.meta.forged_recipes.has(BOW), "不算真料打造过")
	var g := _lab(2, {"silver_ingot": 2})
	_set_of(g, SHIELD, {"steel_ingot": 1})
	g.meta.found_defs["plate_cuirass"] = 1
	g.meta.extracted_defs["plate_cuirass"] = 1
	var one: Array[String] = ["steel_ingot"]
	for mode in StandardCraft.MODES:
		if mode != StandardCraft.MODE_REAL or not StandardCraft.listed(SmithRecipeDef.find(g.smith_recipes, SHIELD), g.items):
			continue
		var q := g.swap_quote(SHIELD, one, {}, mode)
		t.eq([q["why"], q["plan"].get("full_real"), q["plan"].get("roll"), q["plan"].get("notice")], ["", false, false, UiText.t("swap.notice")], "标准制作：不算全真料、没有首条")
		t.check(g.forge_swapping(SHIELD, one, {}, {}, mode, "old") != "", "旧报价不成交")
		t.eq(g.forge_swapping(SHIELD, one, {}, {}, mode, StandardCraft.quote_key(q["plan"])), "", "照报价打成")
		var made: ItemInstance = g.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"plate_cuirass")[0]
		t.check(not made.state.has(ItemAffixes.KEY) and not made.state.has(ItemInstance.SWAPPED_KEY), "没有词条")


static func run_swap_guard(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 替代：锁着的、收藏的不拿去抵；替代料不够、料没差时不给抵；指定材料没有替代；挑好的料照用")
	var f := _lab(3, {"hardwood_plank": 2})
	var r := SmithRecipeDef.find(f.smith_recipes, BOW)
	_set_of(f, BOW, {"ironwood_branch": 1})
	var plank: ItemInstance = f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"hardwood_plank")[0]
	plank.set_locked(true)
	t.eq(CraftSwap.options(f.meta, r)[0]["why"], UiText.t("swap.short"), "锁了一块：不够")
	plank.set_locked(false)
	var sel := Smithy.fill_picks(f.meta, r, {}, {"ironwood_branch": 1})
	t.eq(f.forge_swapping(BOW, ["ironwood_branch"] as Array[String], {}, sel), "", "挑了料再抵")
	var g := _lab(3, {"hardwood_plank": 4})
	_set_of(g, BOW)
	t.eq(CraftSwap.options(g.meta, r).size(), 0, "不差就没有")
	for rid in CraftSwap.table():
		var rec := SmithRecipeDef.find(g.smith_recipes, StringName(rid))
		for key in CraftSwap.table()[rid]:
			t.check(not StandardCraft.real_keys(rec).has(key), "%s 的 %s 不是必须实物的" % [rid, key])


static func run_swap_gate(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 替代不开门槛：没学会的配方不给抵；尘制不给抵")
	var f := _lab(3, {"hardwood_plank": 2})
	var r := SmithRecipeDef.find(f.smith_recipes, BOW)
	_set_of(f, BOW, {"ironwood_branch": 1})
	t.eq(CraftSwap.options(f.meta, r, StandardCraft.MODE_DUST).size(), 0, "尘制没有")
	var magus := SmithRecipeDef.find(f.smith_recipes, &"smith_magus_staff")
	t.eq([Smithy.knows(f.meta, magus), CraftSwap.options(f.meta, magus).size()], [false, 0], "没学法杖")
	f.meta.tech_levels[&"smithy"] = 0
	t.eq(CraftSwap.options(f.meta, r).size(), 0 if not Smithy.knows(f.meta, r) else 1, "照配方会不会打")


static func frame_smithy(t: TestCase, root: Window) -> void:
	t.begin("TECH-LAB-01 · 打造页：【备料】按下写还差什么；【抵】按下能打、选料窗少挑一件、2 级换着抵")
	var f := _lab(2, {"hardwood_plank": 2, "linen_bolt": 2})
	_set_of(f, BOW, {"ironwood_branch": 1, "rope_coil": 1})
	var s: Control = Warehouse178._screen(f, root)
	s.show_tab("smithy")
	var sp = s.smithy_panel()
	sp.open_recipe(BOW)
	var scroll: ForgeDrawer = sp.drawer()
	t.check(scroll.options.prep_key().visible and scroll.options.swap_keys().size() == 2 and scroll.why() != "", "两颗【抵】、一颗【备料】")
	scroll.options.prep_key().button_pressed = true
	t.eq(f.meta.prep, BOW, "留上了")
	t.check(scroll.options.prep_key().button_pressed and scroll.options.notice_label().visible, "写还差：%s" % scroll.options.notice_label().text)
	scroll.options.swap_keys()[0].button_pressed = true
	t.eq(sp.swapped_lines(), ["ironwood_branch"] as Array[String], "抵铁木")
	scroll.options.swap_keys()[1].button_pressed = true
	t.eq(sp.swapped_lines(), ["rope_coil"] as Array[String], "2 级：换成抵绳子")
	_add(f, &"ironwood_branch")
	sp.rebuild()
	t.check(scroll.why() == "", "能打了")
	t.eq(sp.dust_choice(), {"rope_coil": 1}, "选料窗少挑一卷")
	scroll.options.prep_key().button_pressed = false
	t.eq(f.meta.prep, &"", "放开")
	s.queue_free()
