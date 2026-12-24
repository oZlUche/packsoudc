## LINE-01 没停下来的流水线：六台机器各过一次；一百块板子都走得通两台；停在半路拿得回来；冲过、染过的带回营还在；读档不变；没换到的点一个字不动
extends RefCounted

const PREFIX := "user://line_01"


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 第 1 行进，一条直路，机器排在 x = 1、3
static func _straight(kinds: Array) -> LineBoard:
	var b := LineBoard.new()
	b.entry = 1
	b.hue = 2
	for i in kinds.size():
		b.machines[Vector2i(1 + i * 2, 1)] = kinds[i]
	for x in LineBoard.SIZE.x:
		if not b.machines.has(Vector2i(x, 1)):
			b.lay(Vector2i(x, 1), LineBoard.BELT)
	return b


static func _load(db: ItemDatabase, ids: Array) -> LineBoard.Load:
	var out := LineBoard.Load.new()
	for id in ids:
		out.units.append(ItemInstance.create(db.get_def(StringName(id)), 0))
	return out


static func run_boards(t: TestCase) -> void:
	t.begin("LINE-01 · 一百块板子：2 到 3 台机器，都有一条路让一件东西经过至少两台，部件不超")
	var kinds := {}
	for s in 100:
		var b := LineBoard.build(s)
		var way := b.solve(LineBoard.MUST_PASS)
		for at: Vector2i in way:
			b.laid[at] = way[at]
		var got := b.roll(LineBoard.Load.new(), null)
		for kind in b.machines.values():
			kinds[kind] = int(kinds.get(kind, 0)) + 1
		t.check(b.machines.size() in [2, 3] and got["ok"] and (got["passed"] as Array).size() >= 2 and b.left(LineBoard.BELT) >= 0 and b.left(LineBoard.TURN) >= 0,
			"第 %d 块：%s" % [s, got["passed"]])
		t.eq(LineBoard.from_dict(JSON.parse_string(JSON.stringify(b.to_dict()))).to_dict(), b.to_dict(), "存一遍一样")
	t.check(kinds.size() == 6 and kinds.values().min() >= 10, "六种机器都常见：%s" % kinds)


static func run_machines(t: TestCase) -> void:
	t.begin("LINE-01 · 六台机器各过一次")
	var db := _db()
	var b := _straight([LineBoard.PRESS])
	for id: StringName in LineBoard.PRESSED:
		t.check(db.has_def(id) and db.has_def(LineBoard.PRESSED[id]) and LineBoard.fits(db.get_def(LineBoard.PRESSED[id])), "%s 和它压出来的都在" % id)
	var from := _load(db, ["iron_ore"])
	var got := b.roll(from, db)
	t.eq([got["ok"], got["out"][0].units[0].def.id, got["out"][0].units[0].uid, from.units[0].def.id], [true, &"steel_ingot", from.units[0].uid, &"iron_ore"], "矿石变锭，原件没动")
	t.eq(b.roll(_load(db, ["linen_bolt"]), db)["out"][0].units[0].def.id, &"linen_bolt", "没有对应的原样")

	b = _straight([LineBoard.DYE, LineBoard.PUNCH])
	var sword: ItemInstance = b.roll(_load(db, ["shortsword"]), db)["out"][0].units[0]
	t.check(LineMarks.dyed(sword) and LineMarks.punched(sword) and LineMarks.tint(sword) == LineMarks.HUES[2], "染了，也冲了")
	var again := LineBoard.Load.new()
	again.units.append(sword)
	var twice: ItemInstance = b.roll(again, db)["out"][0].units[0]
	t.eq([twice.state[LineMarks.DYE]["n"], twice.state[LineMarks.DYE]["hue"]], [2, 3], "再染一次换下一种颜色")
	var ore: ItemInstance = b.roll(_load(db, ["iron_ore"]), db)["out"][0].units[0]
	t.check(ore.state.is_empty(), "材料不染、不冲")
	var bag := GridInventory.new(Vector2i(6, 4), 0, false)
	var plain := ItemInstance.create(db.get_def(&"shortsword"), 0)
	bag.try_add(plain)
	var w := ItemWeight.of_in(plain, bag)
	t.eq([ItemWeight.of_in(sword, bag), ItemWeight.of_in(twice, bag)], [w - 1, w - 2], "一次轻一重")
	twice.state[LineMarks.DYE]["n"] = 99
	t.eq(ItemWeight.of_in(twice, bag), 1, "最低 1")

	b = _straight([LineBoard.MELT])
	var gear := _load(db, ["longsword"])
	gear.units[0].state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": ItemAffixes.SRC_REAL, "rolls": [{"id": "flat", "value": 3}]}
	got = b.roll(gear, db)
	var stuff: ItemInstance = got["out"][0].units[0]
	t.check(stuff.def.has_tag(&"material") and stuff.def.material == &"metal" and ItemValue.of(stuff.def) <= ItemValue.of_instance(gear.units[0]), "长剑变成一份金属料，不比它值钱：%s" % stuff.def.id)
	t.eq([got["out"][0].clues, stuff.state.is_empty()], [["flat"] as Array[String], true], "带一条线索，词条不跟过来")
	t.eq(b.roll(_load(db, ["longsword"]), db)["out"][0].clues.size(), 0, "没有词条就没有线索")

	b = _straight([LineBoard.PACK, LineBoard.PRESS])
	got = b.roll(_load(db, ["iron_ore", "iron_ore"]), db)
	t.check(got["out"][0].packed and got["out"][0].units.size() == 2 and got["out"][0].units[1].def.id == &"steel_ingot", "两件打成一捆，再过压机一起变")
	t.check(not b.roll(_load(db, ["iron_ore", "copper_ore"]), db)["out"][0].packed, "不一样的打不成")


static func run_sort(t: TestCase) -> void:
	t.begin("LINE-01 · 分拣：两边都要有路；一对分开走，单独一件走上面，一叠对半")
	var db := _db()
	var b := LineBoard.new()
	b.entry = 1
	b.machines[Vector2i(4, 1)] = LineBoard.SORT
	b.machines[Vector2i(5, 0)] = LineBoard.PRESS
	for x in 4:
		b.lay(Vector2i(x, 1), LineBoard.BELT)
	b.lay(Vector2i(4, 0), LineBoard.TURN)
	t.check(b.roll(_load(db, ["iron_ore"]), db)["ok"], "单独一件只要上面有路，转角自己转对了")
	var pair := _load(db, ["iron_ore", "iron_ore"])
	t.check(not b.roll(pair, db)["ok"], "一对还缺下面")
	b.lay(Vector2i(4, 2), LineBoard.TURN)
	b.lay(Vector2i(5, 2), LineBoard.BELT)
	var got := b.roll(pair, db)
	t.eq([got["ok"], got["out"].map(func(l: LineBoard.Load) -> StringName: return l.units[0].def.id)], [true, [&"steel_ingot", &"iron_ore"]], "上面那半过了压机")
	var stack := LineBoard.Load.new()
	var pile := ItemInstance.create(db.get_def(&"earth_crystal"), 0)
	pile.set_stack(5)
	stack.units.append(pile)
	got = b.roll(stack, db)
	t.eq([got["out"].map(func(l: LineBoard.Load) -> int: return l.units[0].stack_count()), pile.stack_count()], [[3, 2], 5], "五个分成三和二")


static func _open(f: GameFlow, items: String, kinds: Array) -> LineTable:
	NodeTrial.leave(f)
	f.meta.board = null
	var why := NodeTrial.enter(f, {"kind": "search", "spot": PuzzleSpot.LINE, "items": "bag_leather"})
	if why != "" or f.screen != GameFlow.Screen.LINE:
		push_error("打不开流水线：%s" % why)
		return null
	for id in items.split(",", false):
		f.run.storage.admit(ItemInstance.create(f.items.get_def(StringName(id)), 0))
	var table := f.run.cart as LineTable
	table.board = _straight(kinds)
	table._keep()
	return table


static func _feed(f: GameFlow, id: String) -> ItemInstance:
	var table := f.run.cart as LineTable
	for from: ItemContainer in [f.run.board, f.run.storage]:
		for inst: ItemInstance in from.items():
			if inst.def.id == StringName(id) and table.why_not(inst) == "":
				InventoryService.transfer_auto(from, inst.uid, table.bed)
				return inst
	return null


static func _mine(f: GameFlow) -> Array:
	var out := f.run._owned_now().map(func(i: ItemInstance) -> String: return "%d %s" % [i.uid, i.def.id])
	out.sort()
	return out


static func run_table(t: TestCase) -> void:
	t.begin("LINE-01 · 停在半路拿得回来、不算用掉；走到头才变样、花两点；用满三次就停；铺好的路留着")
	var f := NodeTrial.new_flow(PREFIX)
	var table := _open(f, "iron_ore,iron_ore,bag_leather", [LineBoard.PRESS])
	var node := f.run.current_node()
	var before := _mine(f)
	t.eq(f.pull_line(), LineTable.WHY_EMPTY, "空着拉不动")
	var bag: ItemInstance = f.run.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.is_bag)[0]
	t.eq(table.why_not(bag), MineCart.WHY_BAG, "包不能上")
	var ore := _feed(f, "iron_ore")
	table.lift(Vector2i(4, 1))
	var clock := f.run.travel.clock.total
	t.eq([f.pull_line(), table.bed.has_item(ore.uid), LineTable.uses_left(node), f.run.travel.clock.total], [LineTable.WHY_STOPPED, true, 3, clock], "缺一格：东西还在进料口，不算次数，不花时间")
	t.check(f.close_cart() and _mine(f) == before, "收起来东西都回来了")
	t.check(f.reopen_node() and f.screen == GameFlow.Screen.LINE, "站着还能再开")
	table = f.run.cart as LineTable
	t.check(table.board.laid.size() == 4 and table.lay(Vector2i(4, 1), LineBoard.BELT), "路还在，补上")
	_feed(f, "iron_ore")
	_feed(f, "iron_ore")
	t.eq(f.pull_line(), LineTable.WHY_PAIR, "没有打包机，不能两件一起")
	for n in 3:
		table = f.run.cart as LineTable
		InventoryService.transfer_all(table.bed, f.run.storage)
		var fed := _feed(f, "iron_ore" if n < 2 else "steel_ingot")
		t.eq(f.pull_line(), "", "第 %d 次" % (n + 1))
		t.check(f.run._owned_now().any(func(i: ItemInstance) -> bool: return i.uid == fed.uid and i.def.id == &"steel_ingot"), "同一件变成了锭，在手上")
		t.eq([LineTable.uses_left(node), f.run.travel.clock.total], [2 - n, clock + 2 * (n + 1)], "记一次，花两点")
		t.eq(f.screen, GameFlow.Screen.LINE, "接着看着板子")
	t.check(node.is_visited() and not PuzzleSpot.waiting(node), "三次用满，这个点了结")
	f.close_cart()
	t.check(not f.can_reopen(), "再也开不了")
	NodeTrial.leave(f)


static func run_keep(t: TestCase) -> void:
	t.begin("LINE-01 · 打的捆占一格、轻三成、带得出去自己拆开；染过冲过的存读一遍、带回营都还在；冲过的伤害 −5%、快 8%")
	var f := NodeTrial.new_flow(PREFIX)
	_open(f, "iron_ore,iron_ore", [LineBoard.PACK])
	var a := _feed(f, "iron_ore")
	var b := _feed(f, "iron_ore")
	t.eq(f.pull_line(), "", "打包")
	var bale: ItemInstance = f.run._owned_now().filter(func(i: ItemInstance) -> bool: return i.uid == a.uid)[0]
	t.eq([bale.def.cell_count(), bale.stack_count(), ItemWeight.of_in(bale, f.run.board), FoldedGoods.baled(bale)], [1, 2, roundi(ItemWeight.of(f.items.get_def(&"iron_ore")) * 2 * 0.7), true], "一格，两件，轻三成")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(bale.to_dict())), f.items)
	t.eq([back.def.cell_count(), ItemWeight.of_in(back, f.run.board)], [1, ItemWeight.of_in(bale, f.run.board)], "读回来一样")
	t.eq((f.run.cart as LineTable).why_not(bale), LineTable.WHY_PILE, "捆着的不能再上")
	var parts := preload("res://core/run/scavenger_bundle.gd").unpack(bale)
	t.eq([parts.map(func(i: ItemInstance) -> int: return i.uid), parts[0].def.cell_count(), parts.any(FoldedGoods.baled)], [[a.uid, b.uid], 2, false], "出图拆回原来两件")

	_open(f, "shortsword", [LineBoard.DYE, LineBoard.PUNCH])
	var sword := _feed(f, "shortsword")
	t.eq(f.pull_line(), "", "染、冲")
	f.close_cart()
	var held: ItemInstance = f.run._owned_now().filter(func(i: ItemInstance) -> bool: return i.uid == sword.uid)[0]
	if not f.run.board.has_item(held.uid):
		InventoryService.transfer_auto(f.run.storage, held.uid, f.run.board)
	t.check(f.run.board.has_item(held.uid), "剑在背包里")
	var stats := {held.uid: StatSet.new()}
	(stats[held.uid] as StatSet).set_base(BattleStats.DAMAGE, StatMath.from_float(100.0))
	(stats[held.uid] as StatSet).set_base(BattleStats.HASTE, StatMath.from_float(100.0))
	LineMarks.apply(f.run.board, [held.uid] as Array[int], stats)
	t.eq([(stats[held.uid] as StatSet).total_int_of(BattleStats.DAMAGE), (stats[held.uid] as StatSet).total_int_of(BattleStats.HASTE)], [95, 108], "伤害 −5%，攻击速度 +8%")
	var saved := RunState.from_dict(JSON.parse_string(JSON.stringify(f.run.to_dict())), f.run.chapter, f.run.items, f.run.enemies, f.run.sets)
	var loaded := saved.board.get_item(held.uid)
	t.check(loaded.state == held.state and LineMarks.tip_rows(loaded).size() == 2, "读档还在，说明里两行")
	t.eq(PuzzleSpot.state(saved.current_node())["used"] as int, 1, "用过几次也在")
	f.run.force_extract()
	var r := RunResult.settle(f.run)
	f.meta.absorb(r)
	var home: Array = f.meta.board.items() if f.meta.board != null else f.meta.warehouse.items()
	t.check(home.any(func(i: ItemInstance) -> bool: return i.def.id == &"shortsword" and LineMarks.punched(i) and LineMarks.dyed(i)), "带回营还在")
	NodeTrial.leave(f)


static func run_place(t: TestCase) -> void:
	t.begin("LINE-01 · 只在沙漏和矿井，一局至多一处；换上以后别的点一个字不动")
	var f := NodeTrial.new_flow(PREFIX)
	f.skip_prologue()
	for c in f.chapters:
		t.eq(c.line_share > 0.0, c.id in [&"clockwork_hourglass", &"sunken_mine"], "%s" % c.id)
	for id in [&"clockwork_hourglass", &"sunken_mine"]:
		var with: ChapterDef = f.chapter_of(id)
		f.meta.grant_unlock(StringName("main:" + String(id)))
		var without := with.duplicate() as ChapterDef
		without.line_share = 0.0
		var hits := 0
		for s in 6:
			var maps := []
			for c in [without, with]:
				f.meta.board = null
				if f.begin(c, f.loadout_of(&"standard"), 100 + s) == null:
					t.check(false, "开不了 %s" % id)
					return
				maps.append(f.run.map.to_dict())
				NodeTrial.leave(f)
			var changed := 0
			for i in (maps[0]["nodes"] as Array).size():
				if maps[0]["nodes"][i] != maps[1]["nodes"][i]:
					changed += 1
					t.eq(maps[1]["nodes"][i]["content"]["spot"]["kind"], PuzzleSpot.LINE, "变的那个就是流水线")
			t.check(changed <= 1, "至多一处")
			hits += changed
		t.check(hits >= 1, "%s：六局里有 %d 局出了" % [id, hits])


static func run_clue(t: TestCase) -> void:
	t.begin("LINE-01 · 线索：结算并进营地、存得住；刷新词条时抽的之外还能直接挑它，用掉就没了；没有的用不了")
	var f := NodeTrial.new_flow(PREFIX)
	var meta := f.meta
	meta.funds = 100000
	meta.dust = 100000
	var inst := ItemInstance.create(f.items.get_def(&"longsword"), 0)
	inst.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": ItemAffixes.SRC_REAL, "rolls": [{"id": "flat", "value": ItemAffixes.value_of(&"flat", inst.def)}]}
	meta.warehouse.admit(inst)
	var cands: Array = AffixRefresh.plan(meta, inst.uid, 0, f.items)["cands"]
	var want := String(cands[0])
	t.check(AffixRefresh.plan(meta, inst.uid, 0, f.items, ItemAffixes.rules(), false, want)["why"] != "", "没有线索用不了")
	AffixClues.learn(meta, [want])
	t.eq(MetaState.from_dict(JSON.parse_string(JSON.stringify(meta.to_dict())), f.items).affix_clues, {want: 1}, "存得住")
	var p := AffixRefresh.plan(meta, inst.uid, 0, f.items, ItemAffixes.rules(), false, want)
	t.eq([p["why"], AffixRefresh.submit(meta, inst.uid, 0, p["key"], f.items, ItemAffixes.rules(), false, want)], ["", ""], "报价、付钱")
	t.check(meta.process_pending[AffixRefresh.ALT]["id"] == want and meta.process_pending["new"]["id"] != want and meta.affix_clues.is_empty(), "两条不一样，线索用掉了")
	t.eq(AffixRefresh.pending_why(meta, f.items), "", "待选记录对得上")
	t.eq(AffixRefresh.choose(meta, int(meta.process_pending["op"]), true, f.items, true), "", "挑线索那条")
	t.eq(ItemAffixes.of(inst)["rolls"][0]["id"], want, "换上了")


static func run_economy(t: TestCase) -> void:
	t.begin("LINE-01 · 没有来回赚的：压出来的不会再变回去，回炉得的料不比原来那件值钱")
	var db := _db()
	for id: StringName in LineBoard.PRESSED:
		t.check(not LineBoard.PRESSED.has(LineBoard.PRESSED[id]), "%s 只能往下走一道" % id)
	for id in db.ids():
		var def := db.get_def(id)
		if LineMarks.is_gear(def) and LineBoard.fits(def):
			var u := ItemInstance.create_preview(def, 0, 1)
			var into := LineBoard.melted(u, db)
			t.check(into == null or ItemValue.of(into) <= ItemValue.of(def), "%s 回炉" % id)


static func run(t: TestCase) -> void:
	run_boards(t)
	run_machines(t)
	run_sort(t)
	run_table(t)
	run_keep(t)
	run_place(t)
	run_clue(t)
	run_economy(t)
