extends RefCounted
## AREA-03 一口旧井：走到底、三次铃和两点钟的往返、渗水的格子、没有光、钟走完只留 4 格、自己的包原样、读档不重抽、隔 3 趟再开。

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "old_well"
const HERE := &"old_well"
const WOOD := &"tangled_wood"


static func _flow(c: TestSupport.Content, open: bool = true) -> GameFlow:
	var f := S.flow(c, SLOT)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	if open:
		f.meta.grant_unlock(&"main:tangled_wood")
		f.meta.core_clears.append(WOOD)
	return f


static func _begin(f: GameFlow, s: int = 7) -> WellModule:
	var r := f.begin(f.chapter_of(HERE), null, s)
	f.resume()
	if f.screen == GameFlow.Screen.EVENT:
		f.choose_event(0)
		f.resume()
	return WellModule.of(r)


static func _reload(m: WellModule, c: TestSupport.Content) -> RunState:
	return RunSave.from_text(RunSave.to_text(m._run), c.items, c.enemies, c.sets)


static func _down_to(f: GameFlow, level: int) -> void:
	while WellModule.of(f.run).depth() < level:
		if not f.well_down():
			return


## 脚下这层头一件放得下的装进布袋
static func _take(m: WellModule, to: GridInventory) -> ItemInstance:
	for inst: ItemInstance in m.ground.items():
		if InventoryService.transfer_auto(m.ground, inst.uid, to):
			return inst
	return null


static func run_draw(t: TestCase) -> void:
	t.begin("AREA-03 每层摆什么：60 个种子都是 10 层各 3 件、不重样、长宽不过 3 格；底下必有一件传说")
	var c := Base._content()
	var f := _flow(c)
	var rule := f.chapter_of(HERE).well_rule
	var bad := []
	for s in 60:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var levels := WellThings.draw(rule, c.items, [] as Array[StringName], rng)
		var seen := {}
		for i in levels.size():
			var legends := 0
			for id: StringName in levels[i]:
				var d := c.items.get_def(id)
				seen[id] = true
				legends += int(d.rarity == 4)
				if d.rarity != 4 and d.rarity != rule.level_rarity[i] or not d.cells_rotated(0).all(func(p: Vector2i) -> bool: return p.x < 3 and p.y < 3):
					bad.append([s, i, id])
			if legends != int(i == 9):
				bad.append([s, i, "传说 %d" % legends])
		if levels.size() != 10 or seen.size() != 30:
			bad.append([s, levels.size(), seen.size()])
	t.eq(bad, [], "都对")
	S.cleanup(SLOT)


static func run_bottom(t: TestCase) -> void:
	t.begin("AREA-03 走到底：10 层 10 点钟，只能往下；自己的包原样，带上来的都算带回营地；没有战斗")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f)
	var r := f.run
	var own := r.board.to_dict()
	t.eq([f.screen, m.depth(), CountdownModule.of(r).left()], [GameFlow.Screen.WELL, 0, 14], "井口，14 点钟")
	t.check(not f.well_up() and not f.well_ring() and not f.well_wait(), "井口没有上去、拉铃、等")
	var got: Array[StringName] = []
	for level in range(1, 11):
		t.check(f.well_down(), "下到第 %d 层" % level)
		t.eq([f.screen, m.depth(), m.ground.item_count(), CountdownModule.of(r).left()], [GameFlow.Screen.WELL, level, 3, 14 - level], "第 %d 层三件" % level)
		t.eq(m.is_dark(), level >= 7, "第 %d 层有没有光" % level)
		t.check(m.ground.items().all(func(i: ItemInstance) -> bool: return WellThings.is_shade(i.def) == (level >= 7)), "没有光只看得见形状")
		if level in [1, 7]:
			got.append(WellThings.real_id(_take(m, m.sack).def))
	t.check(not f.well_down(), "到底了")
	t.check(r.map.neighbors(r.travel.current_id).is_empty(), "地图上也回不去")
	t.eq(r.board.to_dict(), own, "自己的包没动")
	t.check(f.well_close() and f.screen == GameFlow.Screen.MAP, "收起看地图")
	f.reopen_node()
	t.eq(f.screen, GameFlow.Screen.WELL, "点脚下再打开")
	t.check(f.well_up() and m.stage == WellModule.Stage.DONE, "上去不要钟")
	t.eq(CountdownModule.of(r).left(), 4, "钟没动")
	t.eq(m.sent, got, "影子换回真的")
	t.eq(r.board.to_dict(), own, "自己的包还是没动")
	t.check(f.well_go() and S.parting(f) != null and r.end_reason == SideAreaDef.HOME, "挑一件，回营地")
	var home := f.result.carried.map(func(i: ItemInstance) -> StringName: return i.def.id)
	for id in got:
		t.check(home.has(id), "%s 带回来了" % id)
	S.cleanup(SLOT)


static func run_bell(t: TestCase) -> void:
	t.begin("AREA-03 拉铃：空桶拉不动；送上去的安全；空桶两点钟以后下来（往下走、原地等都算）；一共三次")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f)
	_down_to(f, 1)
	t.check(not f.well_ring(), "空桶不拉")
	var a := _take(m, m.pail).def.id
	t.check(f.well_ring(), "第一次")
	t.eq([m.sent, m.pail_here(), m.pail_wait(), m.rings_left()], [[a] as Array[StringName], false, 2, 2], "上去了，桶还要两点钟")
	f.well_down()
	t.eq([m.pail_here(), m.pail_wait()], [false, 1], "过了一点")
	t.check(f.well_wait(), "原地等")
	t.eq([m.pail_here(), m.depth(), CountdownModule.of(f.run).left()], [true, 2, 11], "两点钟到了，桶下来了，人没动")
	_take(m, m.pail)
	t.check(f.well_ring(), "第二次")
	_down_to(f, 4)
	_take(m, m.pail)
	t.check(f.well_ring(), "第三次")
	_down_to(f, 6)
	_take(m, m.pail)
	t.check(m.pail_here() and not m.can_ring() and not f.well_ring(), "没有第四次")
	t.check(f.well_up(), "上去")
	t.eq(m.sent.size(), 4, "桶里没拉走的也一起带上去")
	S.cleanup(SLOT)


static func run_wet(t: TestCase) -> void:
	t.begin("AREA-03 渗水：第 4 层起一层湿一格，从最下一排起；湿的放不进，压着的不掉，拿起来就放不回去")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f)
	_down_to(f, 3)
	t.eq(m.wet().size(), 0, "第 3 层还是干的")
	for i in 16:
		var one := ItemInstance.create(HouseThings.def("lamp"))
		t.check(m.sack.try_add(one), "塞满")
	_down_to(f, 4)
	var at: Vector2i = m.wet()[0]
	t.eq([m.wet().size(), at.y], [1, 3], "最下一排湿了一格")
	t.eq(m.sack.item_count(), 16, "压着的没掉")
	var uid := m.sack.cell_uid(at)
	var held := m.sack.remove(uid)
	t.check(not m.sack.can_place_def(held.def, at, 0), "拿起来就放不回去")
	t.check(not m.sack.try_add(held), "也没有别的空位")
	_down_to(f, 10)
	t.eq([m.wet().size(), m.wet().filter(func(p: Vector2i) -> bool: return p.y == 3).size()], [7, 4], "到底一共 7 格，先湿完最下一排")
	t.eq(m.sack.item_count(), 15, "一件没少")
	S.cleanup(SLOT)


static func run_clock(t: TestCase) -> void:
	t.begin("AREA-03 钟走完：被拽上去，手里只留 4 格，由玩家挑；送上去的不受影响；不到 4 格的直接上去")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f)
	_down_to(f, 1)
	var safe := _take(m, m.pail).def.id
	f.well_ring()
	for i in 10:
		m.sack.try_add(ItemInstance.create(c.items.get_def(&"knife")))
	t.eq(m.loose_cells() > 4, true, "手里超过 4 格")
	for i in 12:
		f.well_wait()
	t.eq([m.stage, CountdownModule.of(f.run).left()], [WellModule.Stage.DOWN, 1], "还剩一点")
	f.well_wait()
	t.eq([m.stage, f.screen, f.run.is_over()], [WellModule.Stage.KEEP, GameFlow.Screen.WELL, false], "挑留下哪几格")
	t.check(not f.well_close() and not f.well_up() and not f.well_down(), "只能挑")
	var cells := 0
	for i in m.loose().size():
		if m.toggle(i):
			cells += m.loose()[i].def.cell_count()
	t.eq([cells <= 4, m.keep_left()], [true, 4 - cells], "最多 4 格")
	t.check(m.toggle(m.kept[0]) and m.toggle(0), "放手再抓别的")
	var back := _reload(m, c)
	t.eq([WellModule.of(back).stage, WellModule.of(back).kept, WellModule.of(back).open()], [WellModule.Stage.KEEP, m.kept, true], "读档还在挑")
	back.dispose()
	var n := m.kept.size()
	t.check(f.well_confirm(), "抓紧")
	t.eq([m.sent.size(), m.sent[0]], [n + 1, safe], "留下的加上送上去的")
	t.check(f.well_go() and S.parting(f) != null and f.result.outcome == &"extracted", "挑一件，算成功回营")
	f.meta.side_waits.clear()
	m = _begin(f)
	_down_to(f, 1)
	for i in 13:
		f.well_wait()
	t.eq(m.stage, WellModule.Stage.DONE, "空手的直接上来")
	S.cleanup(SLOT)


static func run_save(t: TestCase) -> void:
	t.begin("AREA-03 存读档：每层都读一次，摆的、装的、湿的、桶、铃都不变，也不重抽")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f, 11)
	for level in range(1, 11):
		f.well_down()
		_take(m, m.pail if m.pail_here() and level % 2 == 0 else m.sack)
		if level % 3 == 0:
			f.well_ring()
		var back := _reload(m, c)
		var b := WellModule.of(back)
		t.eq(b.to_dict(), m.to_dict(), "第 %d 层读档一样" % level)
		t.eq([b.wet(), b.pail_wait(), b.depth(), b.loose_cells()], [m.wet(), m.pail_wait(), level, m.loose_cells()], "湿的、桶、深浅都一样")
		t.check(b.wet().all(func(p: Vector2i) -> bool: return b.sack.is_blocked(p)), "湿的还是湿的")
		back.dispose()
	f.well_up()
	var after := _reload(m, c)
	t.eq([WellModule.of(after).stage, after.storage.item_count()], [WellModule.Stage.DONE, f.run.storage.item_count()], "上来以后读档：不再给第二遍")
	after.dispose()
	S.cleanup(SLOT)


static func run_gate(t: TestCase) -> void:
	t.begin("AREA-03 入口：林海首胜以后才有，去过一次再完成 3 趟主图才又开；不推进主图")
	var c := Base._content()
	var f := _flow(c, false)
	t.check(not SideAreas.found(f.meta, f.chapter_of(HERE)), "还没听说")
	f.meta.core_clears.append(WOOD)
	t.check(SideAreas.open(f.meta, f.chapter_of(HERE)), "开了")
	SideAreas.after_run(f.meta, f.chapter_of(HERE), 3)
	t.eq(SideAreas.wait(f.meta, f.chapter_of(HERE)), 3, "隔 3 趟")
	for i in 3:
		SideAreas.after_run(f.meta, f.chapter_of(WOOD), 5)
	t.check(SideAreas.open(f.meta, f.chapter_of(HERE)) and not SideAreas.advances(f.chapter_of(HERE)), "又开了")
	S.cleanup(SLOT)


static func run_keep_all(t: TestCase) -> void:
	t.begin("AREA-03 湿袋子里乱搬 400 次：一件都不会丢")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f, 5)
	_down_to(f, 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var boards: Array[GridInventory] = [m.ground, m.sack, m.pail]
	var count := func() -> int: return boards.reduce(func(sum: int, b: GridInventory) -> int: return sum + b.item_count(), 0)
	var n: int = count.call()
	for i in 400:
		var from: GridInventory = boards[rng.randi_range(0, 2)]
		var to: GridInventory = boards[rng.randi_range(0, 2)]
		if from.item_count() > 0:
			InventoryService.move(from, from.items()[rng.randi_range(0, from.item_count() - 1)].uid, to, Vector2i(rng.randi_range(0, 3), rng.randi_range(0, 3)), rng.randi_range(0, 3))
			if from.item_count() > 0 and from != to:
				InventoryService.transfer_auto(from, from.items()[0].uid, to)
		if count.call() != n:
			break
	t.eq(count.call(), n, "还是 %d 件" % n)
	S.cleanup(SLOT)
