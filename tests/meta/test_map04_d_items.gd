## MAP04-D：沉根矿井的根银矿、菌丝绳、夜光菌盖、矿灯。
## 三件材料是矿井特产（只在矿井的随机来源里出，回营地收回）；根银矿在铁匠铺炼成银锭 ×2；矿灯 = 根银矿 + 菌丝绳，
## 头顶（屏幕上方）一格空着才亮：放上东西立刻熄，拿开又亮，转了朝向还是看屏幕上方；亮着开战 12 护甲、每 3 秒清 1 层中毒。
## 炼银和出售不能循环赚钱
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
const T110 := preload("res://tests/meta/test_tech.gd")
const PREFIX := "map04_d"
const MINE := &"sunken_mine"
const MATS: Array[StringName] = [&"glowcap", &"mycelium_cord", &"rootsilver_ore"]
const LAMP := &"miners_lamp"


static func run_def(t: TestCase) -> void:
	t.begin("MAP04-D · 数据：四件都在、不进全局随机来源、说明留空；矿灯是稀有金属饰物、要头顶留空")
	var db := T110._db()
	for id in MATS + [LAMP]:
		var d: ItemDef = db.get_def(id)
		t.not_null(d, "有 %s" % id)
		if d == null:
			continue
		t.check(d.is_no_random_source(), "%s 不进全局随机来源" % id)
		t.eq(d.description, "", "%s 中文说明留空" % id)
		t.eq(String(d.descriptions.get("en", "")), "", "%s 英文说明留空" % id)
		t.check(not db.ids().has(id), "%s 平时不在随机池" % id)
	var lamp: ItemDef = db.get_def(LAMP)
	t.check(lamp.tags.has(&"trinket") and lamp.material == "metal" and lamp.rarity == 2 and lamp.cell_count() == 1, "矿灯：1×1、稀有、金属饰物")
	t.check(lamp.needs_clear_above, "矿灯要头顶留空")
	var ore: ItemDef = db.get_def(&"rootsilver_ore")
	t.eq(ItemWeight.of(ore), 9, "根银矿重 9")
	t.eq(ItemValue.of(ore), 2 * ItemValue.of(db.get_def(&"silver_ingot")), "根银矿值两块银锭（同物同价）")


static func run_local(t: TestCase) -> void:
	t.begin("MAP04-D · 矿井开局：三件材料进随机池，矿灯不进；别的章没有")
	var c := TestSupport.content()
	var mine: ChapterDef = null
	var other: ChapterDef = null
	for ch in c.chapters:
		if ch.id == MINE:
			mine = ch
		elif ch.id == &"free_mode":
			other = ch
	t.not_null(mine, "有沉根矿井")
	if mine == null:
		return
	var items: ItemDatabase = c.items
	var run := RunState.start(mine, 3, items, c.enemies, c.sets)
	for id in MATS:
		t.check(items.ids().has(id), "矿井里 %s 进随机池" % id)
	t.check(not items.ids().has(LAMP), "矿灯只从铁匠铺来")
	if run != null and run.events != null and run.events.rules.search != null:
		var pool: Array[StringName] = []
		pool.assign(items.ids())
		var w := SearchSession.item_weights(pool, run.events.rules.search, items, 3.0, 1, {"mineral": 2.0, "beast_part": 1.2, "plant": 0.8})     # 矿井的产物表
		var i := pool.find(&"rootsilver_ore")
		t.check(i >= 0 and w[i] > 0.0, "矿井深处搜索的权重里有根银矿")
	var run2 := RunState.start(other, 3, items, c.enemies, c.sets)
	for id in MATS:
		t.check(not items.ids().has(id), "换别的章 %s 不在" % id)
	for r in [run, run2]:
		if r != null:
			r.dispose()


static func run_lamp_lit(t: TestCase) -> void:
	t.begin("MAP04-D · 矿灯：头顶空着才亮；放上东西立刻熄，拿开又亮；转了朝向还是看屏幕上方；贴棋盘上沿不算空")
	var db := T110._db()
	var board := GridInventory.new(Vector2i(3, 3), 1, false)
	var lamp := ItemInstance.create(db.get_def(LAMP))
	t.check(board.place(lamp, Vector2i(1, 1), 0), "矿灯摆在中间")
	t.check(ClearAbove.lit(board, lamp), "头顶空着：亮")
	t.check(_in_spec(board, lamp.uid), "亮着参战")
	var cap := ItemInstance.create(db.get_def(&"glowcap"))
	t.check(board.place(cap, Vector2i(1, 0), 0), "头顶放一朵菌盖")
	t.check(not ClearAbove.lit(board, lamp), "头顶有东西：熄")
	t.check(not _in_spec(board, lamp.uid), "熄着不参战")
	board.remove(cap.uid)
	t.check(ClearAbove.lit(board, lamp), "拿开又亮")
	t.check(board.place(cap, Vector2i(0, 1), 0), "放在左边")
	t.check(ClearAbove.lit(board, lamp), "左边有东西不影响")
	board.remove(cap.uid)
	for rot in 4:
		board.remove(lamp.uid)
		t.check(board.place(lamp, Vector2i(1, 1), rot), "转 %d 次放回去" % rot)
		t.eq(ClearAbove.cells_above(lamp), [Vector2i(1, 0)] as Array[Vector2i], "转 %d 次：量的还是屏幕上方那格" % rot)
		board.place(cap, Vector2i(1, 0), 0)
		t.check(not ClearAbove.lit(board, lamp), "转 %d 次：头顶有东西照样熄" % rot)
		board.remove(cap.uid)
	board.remove(lamp.uid)
	board.place(lamp, Vector2i(1, 0), 0)
	t.check(not ClearAbove.lit(board, lamp), "贴着棋盘上沿：头顶没有格，不算空着")
	# 两格长的东西竖着、横着量的是不同的格
	var tall := (db.get_def(&"rootsilver_ore") as ItemDef).duplicate() as ItemDef
	tall.needs_clear_above = true
	var bar := ItemInstance.create(tall)
	var b2 := GridInventory.new(Vector2i(3, 4), 1, false)
	b2.place(bar, Vector2i(0, 1), 0)
	t.eq(ClearAbove.cells_above(bar), [Vector2i(0, 0)] as Array[Vector2i], "竖着：只看最上面那格的头顶")
	b2.remove(bar.uid)
	b2.place(bar, Vector2i(0, 1), 1)
	t.eq(ClearAbove.cells_above(bar), [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i], "横着：两列的头顶都要空")


static func run_lamp_battle(t: TestCase) -> void:
	t.begin("MAP04-D · 矿灯开战：亮着护甲 12、对上用毒的身上中毒更少；熄着都没有")
	var db := T110._db()
	var lit := _fight(db, Vector2i(1, 1), 7)
	var off := _fight(db, Vector2i(1, 0), 7)     # 贴上沿 = 熄
	t.eq(int(lit.initial["sides"][0]["resources"].get("armor", [0])[0]), 12, "亮着开战护甲 12")
	t.eq(int(off.initial["sides"][0]["resources"].get("armor", [0])[0]), 0, "熄着没有护甲")
	var lost_lit := 0
	var lost_off := 0
	for s in 100:
		lost_lit += _hp_lost(_fight(db, Vector2i(1, 1), s))
		lost_off += _hp_lost(_fight(db, Vector2i(1, 0), s))
	t.check(lost_lit < lost_off, "100 场：亮着掉血 %d < 熄着 %d" % [lost_lit, lost_off])
	var a := _fight(db, Vector2i(1, 1), 11)
	var b := _fight(db, Vector2i(1, 1), 11)
	t.eq(_no_uid(JSON.stringify(a.final)), _no_uid(JSON.stringify(b.final)), "同一种子重放一样")


static func run_smelt(t: TestCase) -> void:
	t.begin("MAP04-D · 铁匠铺：根银矿炼出银锭 ×2；根银矿 + 菌丝绳打一盏矿灯；仓库只够放一块时不炼")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var recipes := SmithRecipeDef.load_all()
	var smelt := SmithRecipeDef.find(recipes, &"smith_rootsilver_ingot")
	var lamp_r := SmithRecipeDef.find(recipes, &"smith_miners_lamp")
	t.check(smelt != null and smelt.group == SmithRecipeDef.SMELT and smelt.output == &"silver_ingot" and smelt.output_count == 2, "冶炼：根银矿 → 银锭 ×2")
	t.check(lamp_r != null and lamp_r.group == "trinket" and lamp_r.output == LAMP, "饰物：矿灯")
	if smelt == null or lamp_r == null:
		return
	t.eq(smelt.shown_name(db.get_def(&"silver_ingot")), "银锭 ×2", "格子和卷轴写出一次几块")
	t.eq(lamp_r.shown_name(db.get_def(LAMP)), "矿灯", "一件的不写数")
	var m := T110._meta()
	m.funds = 1000
	var ore := T110._add(m, db, &"rootsilver_ore")
	t.eq(Smithy.can_forge(m, smelt, db), "", "能炼")
	var got := Smithy.forge(m, smelt, db)
	t.not_null(got, "炼出来了")
	t.check(not m.warehouse.has_item(ore.uid), "根银矿扣了")
	t.eq(_count(m, &"silver_ingot"), 2, "仓库多了两块银锭")
	t.eq(m.funds, 1000 - smelt.funds, "扣工钱")
	T110._add(m, db, &"rootsilver_ore")
	T110._add(m, db, &"mycelium_cord")
	var lamp := Smithy.forge(m, lamp_r, db)
	t.check(lamp != null and lamp.def.id == LAMP and m.warehouse.has_item(lamp.uid), "矿灯进仓库")
	t.eq(_count(m, &"rootsilver_ore") + _count(m, &"mycelium_cord"), 0, "两样料扣了")
	# 仓库只剩一块银锭的位置：不炼，什么也不动
	var tight := T110._meta()
	tight.funds = 1000
	var o2 := T110._add(tight, db, &"rootsilver_ore")
	var filler := 0
	while tight.warehouse.room_for(db.get_def(&"silver_ingot"), 2) >= 2 and filler < 400:
		if T110._add(tight, db, &"link_pin") == null:
			break
		filler += 1
	t.eq(tight.warehouse.room_for(db.get_def(&"silver_ingot"), 2), 1, "仓库只剩一块银锭的位置")
	t.eq(Smithy.can_forge(tight, smelt, db), UiText.t("smithy.full"), "放不下两块：不炼")
	t.is_null(Smithy.forge(tight, smelt, db), "硬炼也不出")
	t.check(tight.warehouse.has_item(o2.uid) and tight.funds == 1000, "根银矿和钱都没动")


static func run_economy(t: TestCase) -> void:
	t.begin("MAP04-D · 经济：炼银不赚钱（两块银锭的价 ≤ 根银矿 + 工钱），尘补根银矿再炼再化尘不赚尘；导入时的闭环检查过了")
	var db := T110._db()
	var ore := ItemValue.of(db.get_def(&"rootsilver_ore"))
	var ingot := ItemValue.of(db.get_def(&"silver_ingot"))
	var smelt := SmithRecipeDef.find(SmithRecipeDef.load_all(), &"smith_rootsilver_ingot")
	t.check(2 * ingot <= ore + smelt.funds, "两块银锭 %d ≤ 根银矿 %d + 工钱 %d" % [2 * ingot, ore, smelt.funds])
	var rules := Alchemy.load_rules()
	var cost := Alchemy.line_cost(smelt, "rootsilver_ore", db, rules)
	t.check(cost < 0 or 2 * ingot <= cost, "根银矿要么不能尘补，要么一块的尘 %d ≥ 两块银锭化成的尘上限 %d" % [cost, 2 * ingot])
	var lamp := ItemValue.of(db.get_def(LAMP))
	t.check(lamp < ore + ItemValue.of(db.get_def(&"mycelium_cord")), "矿灯价 %d 低于两样料 —— 打灯是为了用，不是为了卖" % lamp)


static func frame_mine_carry_back(t: TestCase, root: Window) -> void:
	t.begin("MAP04-D · 正式流程：矿井局里三件材料在随机来源里 → 摆上棋盘、撤离带回仓库 → 炼银、打矿灯 → 回营地随机池收回")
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
		if ch.requires_unlock != &"":
			flow.meta.grant_unlock(ch.requires_unlock)
	flow.meta.grant_unlock(StringName("main:" + String(MINE)))
	flow.new_run()
	var setup = game.base()
	setup.choose_character(0)
	var picked := false
	for i in setup._chapters.size():
		if setup._chapters[i].id == MINE:
			setup.choose_chapter(i)
			picked = true
			break
	t.check(picked, "能选沉根矿井")
	if not picked:
		_close(game)
		return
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
	for id in MATS:
		t.check(flow.items.ids().has(id), "局里 %s 在随机来源里" % id)
	var got: Array[ItemInstance] = []
	for id in [&"rootsilver_ore", &"mycelium_cord", &"glowcap"]:
		var inst := ItemInstance.create(flow.items.get_def(id))
		if run.board.try_add(inst):
			got.append(inst)
	t.eq(got.size(), 3, "三件摆上棋盘")
	run.force_extract()
	flow.resume()
	t.eq(flow.screen, GameFlow.Screen.RESULT, "→ 结算")
	flow.finish_result()
	flow.store_all()
	for id in MATS:
		t.eq(_count(flow.meta, id), 1, "%s 进了仓库" % id)
		t.check(not flow.items.ids().has(id), "回营地 %s 不在随机来源" % id)
	var lamp_r := SmithRecipeDef.find(flow.smith_recipes, &"smith_miners_lamp")
	flow.meta.funds += 200
	var why: String = flow.forge(&"smith_miners_lamp") if lamp_r != null else "没有配方"
	t.eq(why, "", "铁匠铺打出矿灯")
	t.eq(_count(flow.meta, LAMP), 1, "矿灯进仓库")
	_close(game)


## ---- 帮手 ----

static func _in_spec(board: GridInventory, uid: int) -> bool:
	var spec := BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(100)))
	for it in spec.items:
		if (it as CompiledItem).source_uid == uid:
			return true
	return false


## 矿灯摆在 [param at]（3×3 棋盘），对手一把挨着毒手套的短剑（出手上毒）
static func _fight(db: ItemDatabase, at: Vector2i, seed_: int) -> BattleResult:
	var board := GridInventory.new(Vector2i(3, 3), 1, false)
	board.place(ItemInstance.create(db.get_def(LAMP)), at, 0)
	var spec := BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(3000)))
	var fb := GridInventory.new(Vector2i(3, 3), 1, false)
	fb.place(ItemInstance.create(db.get_def(&"shortsword")), Vector2i(0, 0), 0)
	fb.place(ItemInstance.create(db.get_def(&"envenomed_gauntlet")), Vector2i(1, 0), 0)     # 挨着短剑：每次出手上一层毒
	var foe := BattleCompiler.compile(fb, CompileInput.of(CombatantBaseline.with_hp(3000)))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	return BattleSim.run(spec, foe, rng, 20.0)


static func _hp_lost(r: BattleResult) -> int:
	return int(r.initial["sides"][0]["resources"]["hp"][0]) - int(r.final["sides"][0]["resources"]["hp"][0])


static func _no_uid(text: String) -> String:
	return RegEx.create_from_string("\"uid\":\\d+").sub(text, "\"uid\":0", true)


static func _count(m: MetaState, id: StringName) -> int:
	return m.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()


static func _close(game) -> void:
	game.flow.to_main_menu()
	game.queue_free()
	Support.cleanup(PREFIX)
