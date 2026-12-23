## TECH-FOLD-01 折角背架：三级能怎么折、棋盘上折不折得了、东西不丢、存读与旋转、出征 → 撤离 → 包架、科技条件、开局屏的折角窗
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
const V := preload("res://core/run/scavenger_patch.gd")


static func _db() -> ItemDatabase:
	return TestSupport.load_content().items


static func _board(db: ItemDatabase, id: StringName = &"sack", at := Vector2i(2, 2), rot := 0) -> Array:
	var g := GridInventory.new(Vector2i(8, 8), 1, true)
	var bag := ItemInstance.create(db.get_def(id))
	g.place(bag, at, rot)
	return [g, bag]


static func _cells(bag: ItemInstance) -> Array:
	var out: Array = []
	for c in bag.cells():
		out.append(bag.origin + c)
	out.sort()
	return out


static func run_shape(t: TestCase) -> void:
	t.begin("折角 · 三级：同一长边外侧 / 任一边外侧 / 两个角；折完格数不变、四向连通")
	var s := Vector2i(3, 2)
	t.eq(BagFold.targets(s, Vector2i.ZERO, 0), [] as Array[Vector2i], "没研究：哪也挪不了")
	t.eq(BagFold.targets(s, Vector2i.ZERO, 1), [Vector2i(1, -1), Vector2i(2, -1)] as Array[Vector2i], "Ⅰ：左上角只能到上边外侧（自己空出来的那格上面不贴边）")
	var two := BagFold.targets(s, Vector2i.ZERO, 2)
	two.sort()
	var want: Array[Vector2i] = [Vector2i(1, -1), Vector2i(2, -1), Vector2i(-1, 1), Vector2i(3, 0), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
	want.sort()
	t.eq(two, want, "Ⅱ：四边外侧都行")
	t.eq(BagFold.targets(Vector2i(4, 1), Vector2i(3, 0), 1).size(), 6, "长条：两条长边外侧各三格")
	var a := [Vector2i.ZERO, Vector2i(1, -1)]
	var b := [Vector2i(2, 1), Vector2i(1, 2)]
	t.eq(BagFold.shape_why(s, [a, b], 2), BagFold.X_COUNT, "Ⅱ 只能挪一个")
	t.eq(BagFold.shape_why(s, [a, b], 3), "", "Ⅲ 能挪两个")
	t.eq(BagFold.shape_why(s, [a, [Vector2i.ZERO, Vector2i(2, -1)]], 3), BagFold.X_CORNER, "同一个角不能挪两回")
	t.eq(BagFold.shape_why(s, [a, [Vector2i(2, 1), Vector2i(0, -1)]], 3), BagFold.X_EDGE, "要贴着没挪走的边")
	t.eq(BagFold.shape_why(s, [[Vector2i(1, 0), Vector2i(1, -1)]], 3), BagFold.X_CORNER, "不是角不能挪")
	t.eq(BagFold.shape_why(s, [[Vector2i.ZERO, Vector2i(-1, -1)]], 3), BagFold.X_EDGE, "斜对角外面不贴边")
	for size: Vector2i in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 1)]:
		var bad := 0
		for c in BagFold.corners(size):
			for p in BagFold.targets(size, c, 3):
				var cells := BagFold.cells_with(size, [[c, p]])
				if cells.size() != size.x * size.y or not BagFold._connected(cells):
					bad += 1
		t.eq(bad, 0, "%s：每种折法格数不变、连通" % size)


static func run_which(t: TestCase) -> void:
	t.begin("折角 · 只有普通矩形包能折：特色包、机关匣、借来的、配发的、钉住的、打了补丁的都不行")
	var db := _db()
	var plain: Array = []
	for id: StringName in db.all_ids():
		var def := db.get_def(id)
		if BagFold.plain_def(def):
			plain.append(String(def.id))
	plain.sort()
	t.eq(plain, ["bag_leather", "bag_long", "bag_small", "sack"], "道具库里的普通包")
	for key in [ItemInstance.LOAN_KEY, "role_loan", ItemInstance.ISSUED_KEY]:
		var it := ItemInstance.create(db.get_def(&"sack"))
		it.state[key] = "trial"
		t.eq(BagFold.bag_why(it), BagFold.X_LOAN, "%s 不能折" % key)
	var pinned := ItemInstance.create(db.get_def(&"sack"))
	pinned.set_pinned(true)
	t.eq(BagFold.bag_why(pinned), BagFold.X_PINNED, "钉住的不能折")
	var patched := ItemInstance.create(db.get_def(&"sack"))
	patched.state[V.PATCH_KEY] = [[2, 0]]
	t.eq(BagFold.bag_why(patched), BagFold.X_BAG, "打了补丁的不能折")


static func run_board(t: TestCase) -> void:
	t.begin("折角 · 棋盘上：别的格子和东西原地不动；四个朝向都对；随时折回来")
	var db := _db()
	for rot in 4:
		var got := _board(db, &"sack", Vector2i(2, 2), rot)
		var g: GridInventory = got[0]
		var bag: ItemInstance = got[1]
		var before := _cells(bag)
		var apple := ItemInstance.create(db.get_def(&"salve"))
		var spot := BagFold.board_cell(bag, Vector2i(1, 1))
		t.check(g.place(apple, spot, 0), "朝向 %d：包里放一件" % rot)
		var m := [[Vector2i(1, 0), Vector2i(2, 1)]]
		var to := BagFold.board_cell(bag, Vector2i(2, 1))
		var from := BagFold.board_cell(bag, Vector2i(1, 0))
		t.check(BagFold.apply(g, bag, m, 1)["ok"], "朝向 %d：折成" % rot)
		var want := before.duplicate()
		want.erase(from)
		want.append(to)
		want.sort()
		t.eq(_cells(bag), want, "朝向 %d：只有那一格换了地方" % rot)
		t.eq([apple.origin, g.bag_of(apple.uid), bag.rotation], [spot, bag.uid, rot], "朝向 %d：东西没动，还在这只包里" % rot)
		var copy := GridInventory.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())), db)
		t.eq(_cells(copy.get_item(bag.uid)), want, "朝向 %d：存读后形状还在" % rot)
		t.eq(copy.item_count(), 2, "朝向 %d：存读后一件不少" % rot)
		t.eq(JSON.stringify(copy.to_dict()), JSON.stringify(g.to_dict()), "朝向 %d：存读逐字节一样" % rot)
		t.check(BagFold.apply(g, bag, [], 1)["ok"], "朝向 %d：折回来" % rot)
		t.eq(_cells(bag), before, "朝向 %d：回到原样" % rot)
		t.check(not bag.state.has(BagFold.KEY), "朝向 %d：状态里不留记号" % rot)
	var g2 := _board(db)
	var b2: ItemInstance = g2[1]
	BagFold.apply(g2[0], b2, [[Vector2i(1, 0), Vector2i(2, 1)]], 1)
	var bits := b2.def.shape.to_bits(0)
	var load_ := (g2[0] as GridInventory).detach_bag(b2.uid)
	t.check((g2[0] as GridInventory).attach_bag(load_, Vector2i(3, 3), 1), "折过的包能拿起来转着放")
	t.eq([b2.rotation, b2.def.shape.to_bits(0), b2.cells().size()], [1, bits, 6], "转了还是那个形状")


static func run_refuse(t: TestCase) -> void:
	t.begin("折角 · 折不了时说原因，什么都不动：里面有东西、出背架、挖掉的格、压到别的包")
	var db := _db()
	var got := _board(db)
	var g: GridInventory = got[0]
	var bag: ItemInstance = got[1]
	var it := ItemInstance.create(db.get_def(&"salve"))
	g.place(it, Vector2i(3, 2), 0)
	var m := [[Vector2i(1, 0), Vector2i(2, 1)]]
	var sig := JSON.stringify(g.to_dict())
	var r := BagFold.apply(g, bag, m, 1)
	t.eq([r["ok"], r["why"], r["item"]], [false, BagFold.X_ITEM, it], "角上有东西：说是哪一件")
	t.check(BagFoldBox.why_text(r).contains(Names.of(it.def)), "那句话写着它的名字")
	t.eq(JSON.stringify(g.to_dict()), sig, "什么都没动")
	g.remove(it.uid)
	g.place(it, Vector2i(3, 3), 0)
	var other := ItemInstance.create(db.get_def(&"bag_small"))
	g.place(other, Vector2i(4, 3), 0)
	r = BagFold.check(g, bag, m, 1)
	t.eq([r["why"], r["item"]], [BagFold.X_OVER, other], "压到别的包")
	g.remove(other.uid)
	g.set_blocked(Vector2i(4, 3), true)
	t.eq(BagFold.check(g, bag, m, 1)["why"], BagFold.X_EDGE, "挖掉的格")
	var edge := _board(db, &"sack", Vector2i(6, 0))
	t.eq(BagFold.check(edge[0], edge[1], m, 1)["why"], BagFold.X_EDGE, "出背架")
	t.eq(BagFold.check(edge[0], edge[1], m, 0)["why"], BagFold.X_LEVEL, "没研究")
	var wide := _board(db, &"bag_leather", Vector2i(2, 2))
	var w: GridInventory = wide[0]
	var small := ItemInstance.create(db.get_def(&"bag_small"))
	w.place(small, Vector2i(5, 2), 0)
	var long_: ItemInstance = null
	for id: StringName in db.all_ids():
		var def := db.get_def(id)
		if not def.is_bag and def.shape.to_bits(0) in ["11", "1\n1"] and def.tags.is_empty() == false:
			long_ = ItemInstance.create(def)
			break
	if long_ != null and w.place(long_, Vector2i(4, 2), 0 if long_.def.shape.size_rotated(0).x == 2 else 1):
		r = BagFold.apply(w, wide[1], [[Vector2i(2, 0), Vector2i(1, -1)]], 2)
		t.eq([r["why"], r["item"]], [BagFold.X_ITEM, long_], "跨在两只包上的东西也不会掉")


static func run_price(t: TestCase) -> void:
	t.begin("折角 · 卖和拆按原包算；读不懂的折法当没折，包留着")
	var db := _db()
	var got := _board(db)
	var bag: ItemInstance = got[1]
	var plain := ItemInstance.create(db.get_def(&"sack"))
	BagFold.apply(got[0], bag, [[Vector2i(1, 0), Vector2i(2, 1)]], 1)
	t.eq(ItemValue.of_instance(bag), ItemValue.of_instance(plain), "价值一样")
	t.eq(MetaState.sell_price_of(bag, 0.5), MetaState.sell_price_of(plain, 0.5), "卖价一样")
	t.eq(Alchemy.can_dissolve(bag), Alchemy.can_dissolve(plain), "能不能拆一样")
	t.eq(db.get_def(&"sack").shape.to_bits(0), plain.def.shape.to_bits(0), "定义没被改")
	for bad in ["x", [[0, 0, 0, 0]], [[0, 0, 1]], [[1, 1, 5, 5]], [[0.5, 0, 2, 1]], [[0, 0, 2, 1], [0, 0, 2, 2]]]:
		var it := ItemInstance.from_dict({"uid": 9, "def": "sack", "state": {"fold": bad}}, db)
		t.eq([it != null, it.state.has(BagFold.KEY), it.def.shape.cell_count()], [true, false, 6], "%s 当没折" % str(bad))
	var gear := ItemInstance.from_dict({"uid": 9, "def": "messenger_pack", "state": {"fold": [[0, 0, 1, 1]]}}, db)
	t.check(not gear.state.has(BagFold.KEY), "特色包上的折法不认")


static func run_rack(t: TestCase) -> void:
	t.begin("折角 · 包架：折过的另起一格，存读还在；没折过的存档一个字不多")
	var db := _db()
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.grant_bags([db.get_def(&"sack"), db.get_def(&"sack"), db.get_def(&"bag_small")])
	var plain := m.to_dict()
	t.check(not plain.has("bag_folds") and not plain.has("deeds"), "没折过不写键")
	var bag: ItemInstance = m.rack.items()[0]
	t.check(BagFold.set_moves(bag, [[0, 0, 2, 1]]), "折一只")
	t.eq(m.rack.slots().map(func(s: Dictionary) -> Array: return [String(s["inst"].def.id), s["n"], s["inst"].state.has(BagFold.KEY)]),
		[["sack", 1, false], ["sack", 1, true], ["bag_small", 1, false]], "三格：没折的、折过的、小背包")
	m.note_deed(&"turn_bag")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), db, GameFlow.load_meta_rules(), GameFlow.load_techs())
	var again := back.rack.get_item(bag.uid)
	t.eq([again.def.shape.to_bits(0), BagFold.moves_of(again)], [bag.def.shape.to_bits(0), BagFold.moves_of(bag)], "存读后折法还在")
	t.check(back.deeds.has("turn_bag"), "转过包这件事也记得")
	t.eq(back.sell_bag(bag.uid), MetaState.sell_price_of(bag, 0.5), "包架上卖按原价")
	var view := BagRackView.new().setup(m.rack)
	t.eq(view.uid_at_local(view.slot_rect(1).get_center()), bag.uid, "点第二格拿的是折过的那只")
	view.free()


static func run_tech(t: TestCase) -> void:
	t.begin("折角 · 科技：1/2/2 见识；扛重 2 级、转过一次普通包才能研究")
	var defs := GameFlow.load_techs()
	var def := TechService.find(defs, &"bag_fold")
	t.not_null(def, "有这项科技")
	if def == null:
		return
	t.eq(def.tiers.map(func(x: TechTier) -> int: return x.insight), [1, 2, 2], "价钱")
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.insight = 5
	t.eq(TechService.gates_left(m, def).size(), 2, "两个条件都差")
	t.check(not TechService.upgrade(m, def), "升不了")
	m.tech_levels["hauling"] = 1
	m.note_deed(&"turn_bag")
	t.eq(TechService.gates_left(m, def), [{"tech": &"hauling", "level": 2}] as Array[Dictionary], "扛重 1 级还不够")
	m.tech_levels["hauling"] = 2
	for lv in [1, 2, 3]:
		t.check(TechService.upgrade(m, def), "升到 %d" % lv)
		t.eq(m.fold_level, lv, "能折到 %d 级" % lv)
		t.check(def.effect.describe_level(lv) != "", "写着这一级能做什么")
	t.eq(m.insight, 0, "共花 5 点见识")
	t.check(not m.to_dict().has("fold_level"), "等级推算，不入档")


static func frame_flow(t: TestCase, root: Window) -> void:
	t.begin("折角 · 开局屏：没研究看不到；转包记一次；开窗、点角、点格、确认；出征、撤离、回包架形状都在")
	Support.cleanup("fold01")
	var p := Support.paths("fold01")
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	flow.new_run()
	var setup = game.base()
	for i in flow.characters.size():
		if flow.characters[i].id == &"brutus":
			setup.choose_character(i)
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	setup.show_page(1)
	var board: GridInventory = setup.board
	var bag: ItemInstance = null
	for b: ItemInstance in board.bags():
		if BagFold.bag_why(b) == "" and bag == null:
			bag = b
	t.not_null(bag, "棋盘上有普通包")
	if bag == null:
		game.queue_free()
		return
	var ids := func() -> Array: return setup.item_actions(bag.uid, setup._board_view).map(func(a: ItemActions.Action) -> StringName: return a.id)
	t.check(not ids.call().has(&"fold"), "没研究：没有「折角」")
	t.check(setup.open_fold(bag.uid) == null, "没研究：开不了")
	setup._drag._on_grab_requested(setup._board_view, bag.uid, Vector2.ONE * 5.0)
	setup._drag.rotate_dragged()
	setup._drag.cancel()
	t.check(flow.meta.deeds.has("turn_bag"), "拖着转一下就记住了")
	flow.meta.tech_levels["bag_fold"] = 3
	flow.derive_techs()
	t.check(ids.call().has(&"fold"), "研究了：有「折角」")
	for b: ItemInstance in board.bags():     # 腾地方：别的包先收回包架
		if b != bag and not setup._preset_uids.has(b.uid):
			setup.rack_bag(b.uid)
	var pay := board.detach_bag(bag.uid)
	board.attach_bag(pay, Vector2i(2, 1), 0)
	var box: BagFoldBox = setup.open_fold(bag.uid)
	t.not_null(box, "开窗")
	var sig := JSON.stringify(board.to_dict())
	box.press(BagFold.board_cell(bag, Vector2i.ZERO))
	t.eq(box.picked, Vector2i.ZERO, "拿起左上角")
	t.check(not box.spots().is_empty(), "外侧亮着能去的格子")
	box.press(BagFold.board_cell(bag, Vector2i(1, -1)))
	t.eq(box.moves, [[Vector2i.ZERO, Vector2i(1, -1)]], "挪过去了（预览）")
	t.eq(JSON.stringify(board.to_dict()), sig, "真棋盘还没动")
	box.press(BagFold.board_cell(bag, Vector2i(1, -1)))
	t.eq(box.moves, [], "再点那格 = 放回去")
	t.check(box.ok_key.disabled, "和现在一样：没什么可确认")
	box.press(BagFold.board_cell(bag, Vector2i.ZERO))
	box.press(BagFold.board_cell(bag, Vector2i(1, -1)))
	setup.escape()
	t.eq(JSON.stringify(board.to_dict()), sig, "Esc 退出：什么都没动")
	box = setup.open_fold(bag.uid)
	t.not_null(box, "再开")
	box.press(BagFold.board_cell(bag, Vector2i.ZERO))
	box.press(BagFold.board_cell(bag, Vector2i(1, -1)))
	t.check(box.confirm(), "确认")
	var bits := bag.def.shape.to_bits(0)
	t.eq(BagFold.moves_of(bag), [[Vector2i.ZERO, Vector2i(1, -1)]], "真棋盘折了")
	flow.meta.briefing_seen.append(&"briefing_legion")
	t.check(Support.depart(setup), "出发")
	t.not_null(flow.run, "开了一局")
	if flow.run != null:
		var folded := func(items: Array) -> Array: return items.filter(func(i: ItemInstance) -> bool: return i.state.has(BagFold.KEY)).map(func(i: ItemInstance) -> String: return i.def.shape.to_bits(0))
		t.eq(folded.call(flow.run.board.items()), [bits], "局里形状还在")
		var c := TestSupport.load_content()
		var read := GridInventory.from_dict(JSON.parse_string(JSON.stringify(flow.run.board.to_dict())), c.items)
		t.eq(folded.call(read.items()), [bits], "局里存读后还在")
		flow.run.force_extract()
		var meta := flow.meta
		meta.absorb(RunResult.settle(flow.run))
		t.eq(folded.call(meta.board.items()), [bits], "撤离带回来还在")
		for b: ItemInstance in meta.board.bags():
			if b.state.has(BagFold.KEY):
				for u in meta.board.contents_of(b.uid) + meta.board.straddlers_of(b.uid):
					meta.board.remove(u)
				meta.board.remove(b.uid)
				meta.put_bag(b)
		var kept := MetaState.from_dict(JSON.parse_string(JSON.stringify(meta.to_dict())), c.items, GameFlow.load_meta_rules(), GameFlow.load_techs())
		t.eq(folded.call(kept.rack.items()), [bits], "进包架、存读后还在")
	game.queue_free()
	Support.cleanup("fold01")
