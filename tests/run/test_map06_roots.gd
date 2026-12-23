extends RefCounted
## MAP06-B 根须：3 步长一格、先挨着旧的长、没空格不长也不补长；几格老根换几块、休息点免费拔光、撤离自动换；
## 木骨草药皮革不减速；跟着包走、顶不走、自动摆放绕开；存读一致；没写规则的章节什么都没有。

const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "map06_roots"
const KNOT := &"rope_coil"     # 根结由 MAP06-E 加，这里拿一件现成的 1 格材料顶替



static func run(t: TestCase) -> void:
	_other_chapters(t)
	var c := TestSupport.load_content("free_mode", ["events", "loadouts"])
	c.chapter = c.chapter.duplicate() as ChapterDef
	c.chapter.root_rule = RootRule.new()
	c.chapter.root_rule.knot_item = KNOT
	_growing(t, c)
	_walking(t, c)
	_knots(t, c)
	_pulling(t, c)
	_resting(t, c)
	_extract(t, c)
	_battle(t, c)
	_board(t, c)
	_saved(t, c)
	_save_failure(t, c)
	S.cleanup(PREFIX)


static func _start(c: TestSupport.Content) -> GameFlow:
	for seed_ in range(1, 60):
		var f := S.flow(c, PREFIX)
		var rs := f.begin(c.chapter, null, seed_)
		if rs != null and f.pick_spawn(rs.map.entry_ids[0]):
			S.settle(f)
			if f.screen == GameFlow.Screen.MAP and not FieldRest.busy(rs):
				rs.hunters = null
				_clear(rs)
				return f
	return null


## 棋盘上只留一只包，返回它盖住的格
static func _clear(rs: RunState) -> Array[Vector2i]:
	rs.board.clear()
	var bag := ItemInstance.create(rs.items.get_def(&"bag_leather"))
	rs.board.place(bag, Vector2i.ZERO, 0)
	var out: Array[Vector2i] = []
	for local in bag.cells():
		out.append(bag.origin + local)
	return out


static func _step(rs: RunState, passes: int = 0) -> void:
	var i := MoveIntent.new()
	i.kind = MoveIntent.STEP
	i.from_id = rs.travel.current_id
	i.to_id = rs.travel.current_id
	for k in passes:
		i.passes_through.append(rs.travel.current_id)
	RootModule.of(rs)._on_walking(i)


static func _grow(rs: RunState, cells: Array, age: int) -> void:
	for c: Vector2i in cells:
		rs.board.add_root(c, age)


static func _other_chapters(t: TestCase) -> void:
	t.begin("MAP06-B · 没写规则的章节：没有模块、存档没有键、走多少步都不长")
	for ch in GameFlow.load_chapters():
		if ch.root_rule != null:
			t.eq(ch.id, &"tangled_wood", "只有缠根林海写了规则")
	var c := TestSupport.load_content("free_mode", ["events", "loadouts"])
	var f := S.flow(c, PREFIX)
	var rs := f.begin(c.chapter, null, 1)
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	t.check(RootModule.of(rs) == null and not (rs.to_dict()["modules"] as Dictionary).has("roots"), "没有模块、没有存档键")
	t.check(not rs.board.to_dict().has("roots") and not f.pull_roots(), "棋盘存档不多键，也拔不了")
	t.check(not rs.hooks.has(&"root_cells"), "没登记格数")


static func _growing(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP06-B · 长：3 步一格，先挨着旧的，没空格不长也不补长")
	var rs := _start(c).run
	var b := rs.board
	var bag := _clear(rs)
	_step(rs)
	_step(rs)
	t.eq(b.root_cells().size(), 0, "两步不长")
	_step(rs)
	t.eq(b.root_cells().size(), 1, "第三步长一格")
	t.check(bag.has(b.root_cells()[0]) and b.free_cell_count() == bag.size() - 1, "长在包里，占一个空格")
	t.eq(rs.hooks.root_cells(), 1, "登记的格数跟着变")
	for i in 3 * (bag.size() - 2):
		_step(rs)
	t.eq(RootModule.of(rs).clusters().size(), 1, "一直挨着旧的长，连成一片")
	for i in 9:
		_step(rs)
	t.eq([b.root_cells().size(), b.free_cell_count()], [bag.size(), 0], "长满就停")
	b.remove_roots([bag[0]] as Array[Vector2i])
	_step(rs)
	_step(rs)
	t.eq(b.root_cells().size(), bag.size() - 1, "没空格的那几次不补长")
	_step(rs)
	t.eq(b.root_cells().size(), bag.size(), "下一次照常")
	_clear(rs)
	RootModule.of(rs).steps = 0
	_step(rs, 5)
	t.eq(b.root_cells().size(), 2, "一段路途经 5 个点算 6 步")
	var other := _start(c).run
	RootModule.of(other).turns = RootModule.of(rs).turns - 2
	_step(other, 5)
	t.eq(other.board.root_cells(), b.root_cells(), "同一局同一次，长在同一格")


static func _walking(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP06-B · 真走：走一段算一段，传送不算")
	var f := _start(c)
	var rs := f.run
	rs.travel.on_node_event = func(n: MapNode) -> void:
		n.state = MapNode.State.VISITED
		rs.arrived.emit(n.id, true)
	var walked := 0
	while walked < 6:
		var to := -1
		for id in rs.travel.available_moves():
			if to < 0 or not rs.travel.arrivals.has(id):
				to = id
		var intent := MapNavigator.resolve_step(rs.map, rs.travel.current_id, to)
		if to < 0 or not rs.step_to(to):
			break
		walked += intent.passes_through.size() + 1
	t.check(walked >= 6, "走得动")
	@warning_ignore("integer_division")
	t.eq(rs.board.root_cells().size(), walked / 3, "走了 %d 步" % walked)
	var tele := MoveIntent.new()
	tele.kind = MoveIntent.TELEPORT
	var before := rs.board.to_dict()
	for i in 3:
		RootModule.of(rs)._on_walking(tele)
	t.eq(rs.board.to_dict(), before, "传送不算步")


static func _knots(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP06-B · 换：1、3、7 格老根换 0、1、2 块；再走 6 步才算老；两片不合着算")
	var rs := _start(c).run
	rs.board.clear()
	for x in [0, 3]:     # 两只包拼出够大的一片
		for y in [0, 3]:
			rs.board.place(ItemInstance.create(rs.items.get_def(&"bag_leather")), Vector2i(x, y), 0)
	var m := RootModule.of(rs)
	var line: Array[Vector2i] = []
	for y in rs.board.size.y:
		for i in rs.board.size.x:
			var x := i if y % 2 == 0 else rs.board.size.x - 1 - i
			if line.size() < 7 and rs.board.bag_at(Vector2i(x, y)) != 0 and (line.is_empty() or (line[-1] - Vector2i(x, y)).length() == 1.0):
				line.append(Vector2i(x, y))
	t.eq(line.size(), 7, "排得出 7 格")
	for want in [[1, 0], [3, 1], [7, 2]]:
		rs.board.remove_roots(rs.board.root_cells())
		_grow(rs, line.slice(0, want[0]), 6)
		var p := m.preview(line[0])
		t.eq([(p["cells"] as Array).size(), p["knots"]], want, "%d 格老根换 %d 块" % want)
	rs.board.remove_roots(rs.board.root_cells())
	_grow(rs, line.slice(0, 3), 5)
	t.eq(m.knots_of(m.cluster(line[0])), 0, "只走了 5 步还不老")
	rs.board.age_roots(1)
	t.eq(m.knots_of(m.cluster(line[0])), 1, "第 6 步就老了")
	rs.board.remove_roots([line[1]] as Array[Vector2i])
	_grow(rs, line.slice(3, 4), 6)
	t.eq([m.clusters().size(), m.all_knots()], [2, 0], "断成两片，各不够 3 格")


static func _pulling(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP06-B · 拔：花 1 点行动钟，只拔这一片，换来的在地上，拔完就存")
	var f := _start(c)
	var rs := f.run
	var bag := _clear(rs)
	var row := bag.filter(func(p: Vector2i) -> bool: return p.y == bag[0].y)
	t.check(row.size() >= 3, "一行够三格")
	_grow(rs, row.slice(0, 3), 6)
	var load_ := rs.carry_weight()
	var clock := rs.travel.clock.total
	var on_ground := rs.storage.item_count()
	t.check(f.pull_roots(row[0]), "拔得掉：%s" % f.last_roots.get("reason", ""))
	t.eq([rs.board.root_cells().size(), rs.travel.clock.total - clock, rs.storage.item_count() - on_ground], [0, 1, 1], "根须没了，1 点行动钟，地上多一块")
	t.eq([(f.last_roots["items"] as Array).size(), f.last_roots["items"][0].def.id], [1, KNOT], "说得出给了什么")
	t.eq(load_ - rs.carry_weight(), 3, "每格根须重 1")
	t.check(FileAccess.file_exists(f.save_path) and not FileAccess.get_file_as_string(f.save_path).contains("\"roots\":[["), "存档里也拔掉了")
	t.check(not f.pull_roots(row[0]) and f.last_roots["reason"] == "gone", "没有根须的格拔不了")
	_grow(rs, [row[0]], 0)
	t.check(not f.pull_roots() and rs.board.root_cells().size() == 1, "要花行动钟时不能一次拔光")
	rs.board.try_add(ItemInstance.create(rs.items.get_def(RootModule.KNIFE)))
	clock = rs.travel.clock.total
	t.check(f.pull_roots(row[0]) and rs.travel.clock.total == clock, "带着修枝刀就不花行动钟")
	_grow(rs, [row[0]], 0)
	f.screen = GameFlow.Screen.SHOP
	t.check(not f.pull_roots(row[0]), "不在地图上不能拔")


static func _resting(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP06-B · 休息点免费，一次拔光")
	var f := _start(c)
	var rs := f.run
	var bag := _clear(rs)
	rs.current_node().type = &"rest"
	t.check(RootModule.of(rs).at_rest(), "站在休息点")
	_grow(rs, [bag[0], bag[-1]], 0)
	var clock := rs.travel.clock.total
	t.check(f.pull_roots(), "拔光：%s" % f.last_roots.get("reason", ""))
	t.eq([rs.board.root_cells().size(), rs.travel.clock.total], [0, clock], "全没了，不花行动钟")


static func _extract(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP06-B · 撤离：根须全没，老根照样换，放得下就带走，只算一次；战败什么也不给")
	for won in [true, false]:
		var rs := _start(c).run
		var bag := _clear(rs)
		var row := bag.filter(func(p: Vector2i) -> bool: return p.y == bag[0].y)
		_grow(rs, row.slice(0, 3), 9)
		if won:
			rs.force_extract()
		else:
			rs.fail(&"test")
		var got := rs.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == KNOT).size()
		t.eq([rs.board.root_cells().size(), got], [0, 1 if won else 0], "撤离" if won else "战败")
		RootModule.of(rs).settle(true)
		t.eq(rs.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == KNOT).size(), got, "再结算不多给")


static func _haste(rs: RunState, uid: int) -> int:
	return rs.compile_player(true).item_of(uid).stats.total_of(BattleStats.HASTE)


static func _battle(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP06-B · 战斗：每格挨着的根须让武器急速 −5%；木、骨、草药、皮革的不减")
	var rs := _start(c).run
	var m := RootModule.of(rs)
	var seen := {}
	for id in rs.items.ids():
		var d := rs.items.get_def(id)
		if not d.tags.has(&"weapon") or d.is_bag or d.cell_count() > 3 or seen.has(d.material) or d.has_faith():
			continue
		var bag := _clear(rs)
		var w := ItemInstance.create(d)
		if not rs.board.try_add(w):
			continue
		var clean := _haste(rs, w.uid)
		var near := bag.filter(func(p: Vector2i) -> bool: return rs.board.cell_uid(p) == 0)
		for p: Vector2i in near:
			rs.board.add_root(p)
			if m.touching(w) == 2:
				break
		if m.touching(w) != 2:
			continue
		seen[d.material] = true
		var spared := d.material in [&"wood", &"bone", &"herb", &"leather"]
		var slowed := _haste(rs, w.uid)
		if spared:
			t.eq(slowed, clean, "%s（%s）不减" % [id, d.material])
		else:
			t.check(absf(float(clean - slowed) / StatMath.ONE - 0.1) < 0.011, "%s（%s）两格 −10%%：%d → %d" % [id, d.material, clean, slowed])
	t.check(seen.has(&"metal") and (seen.has(&"wood") or seen.has(&"bone")), "两类都试过：%s" % [seen.keys()])


static func _board(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP06-B · 棋盘：顶不走、绕开摆；包放回原位还在，挪走、落地就没了")
	var rs := _start(c).run
	var b := rs.board
	var bag := _clear(rs)
	var bag_uid := b.bag_at(bag[0])
	b.add_root(bag[0], 4)
	var one := ItemInstance.create(rs.items.get_def(KNOT))
	t.check(not b.can_place_item(one, bag[0], 0) and b.place_displacing(one, bag[0]) == null, "放不上去，也顶不走")
	t.check(b.any_locked(b.displaced_by(one.def, bag[0], 0)), "拖上去标红")
	t.check(b.try_add(one) and b.root_age(bag[0]) == 4 and one.origin != bag[0], "自动摆放绕开")
	t.eq(b.items().size(), 2, "根须不是道具")
	var free := b.free_cell_count()
	t.eq(b.layout_copy().root_cells(), b.root_cells(), "试摆的副本带着")
	var p := b.detach_bag(bag_uid)
	t.eq(b.root_cells().size(), 0, "拿起包：不在盘上")
	t.check(b.attach_bag(p, Vector2i.ZERO, 0) and b.root_age(bag[0]) == 4 and b.free_cell_count() == free, "放回原位：还在")
	p = b.detach_bag(bag_uid)
	t.check(b.attach_bag(p, Vector2i(1, 0), 0) and b.root_cells().is_empty(), "挪一格：没了")
	p = b.detach_bag(bag_uid)
	b.attach_bag(p, Vector2i.ZERO, 0)
	t.check(b.root_cells().is_empty(), "再挪回来也没有")
	b.remove(one.uid)
	b.add_root(bag[0], 4)
	t.check(InventoryService.transfer_auto(b, bag_uid, rs.storage), "空包放到地上")
	b.place(rs.storage.remove(bag_uid), Vector2i.ZERO, 0)
	t.check(b.root_cells().is_empty(), "落过地再放回来：没了")
	b.add_root(bag[0], 4)
	var plan := b.replace_bag_plan(bag_uid, ItemInstance.create(rs.items.get_def(&"bag_leather")), {}, Vector2i.ZERO, 0)
	t.check(plan["ok"], "换包不被根须挡住")
	t.check(not b.add_root(bag[0]) and not b.add_root(Vector2i(b.size.x - 1, b.size.y - 1)), "占了的、没有包的格不长")


static func _saved(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP06-B · 存读：位置、新老、步数都一致，读完接着长在同一格")
	var rs := _start(c).run
	_clear(rs)
	for i in 13:
		_step(rs)
	var text := JSON.stringify(rs.to_dict())
	var back := RunState.from_dict(JSON.parse_string(text), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "读得回来")
	if back == null:
		return
	t.eq(back.board.to_dict()["roots"], rs.board.to_dict()["roots"], "位置和新老")
	t.eq([RootModule.of(back).steps, RootModule.of(back).turns], [1, 4], "攒的步数")
	for i in 5:
		_step(rs)
		_step(back)
	t.eq(back.board.to_dict()["roots"], rs.board.to_dict()["roots"], "接着长也一样")


static func _save_failure(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP06-B · 存不进去：根须、时间都退回")
	var f := _start(c)
	var bag := _clear(f.run)
	_grow(f.run, [bag[0]], 2)
	var total := f.run.travel.clock.total
	var block := AtomicFile.tmp_path(f.save_path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(block))
	var ok := f.pull_roots(bag[0])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(block))
	t.check(not ok and f.last_roots["reason"] == "save_failed", "报存不进去")
	t.eq([f.run.board.root_age(bag[0]), f.run.travel.clock.total], [2, total], "都还在")
