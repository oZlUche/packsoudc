## GARDENER-04 园丁的菌袋：共生菌袋、寄生、菌丝、菌灵（docs/plans/2026-12-18-gardener-cards.md）
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "gardener_04"


static func _begin(cards: Dictionary, layout: Array = [{"id": "bag_leather", "x": 0, "y": 0, "rot": 0}]) -> GameFlow:
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "buffs"])
	var flow := Support.flow(content, PREFIX)
	flow.meta.commissions.grants["nursery"] = true
	var rs := flow.begin(content.chapter, null, 5, [] as Array[int], load("res://data/characters/gardener.tres"), layout)
	if rs.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(rs.map.entry_ids[0])
	Support.settle(flow)
	for it: ItemInstance in rs.board.items().duplicate():
		if not it.def.is_bag:
			rs.board.remove(it.uid)
	_take(rs, cards)
	return flow


static func _take(run: RunState, cards: Dictionary) -> void:
	for k in cards:
		LevelModule.of(run).taken["card_gardener_" + String(k)] = int(cards[k])


## 一只母袋，左上角在 [param at]
static func _mother(run: RunState, at: Vector2i, rot := 0) -> ItemInstance:
	var bag := GardenerFungus.give(run)
	run.storage.remove(bag.uid)
	return bag if run.board.place(bag, at, rot) else null


static func _bag(run: RunState, id: StringName, at: Vector2i, rot := 0) -> ItemInstance:
	var bag := ItemInstance.create(run.items.get_def(id))
	return bag if run.board.place(bag, at, rot) else null


static func _put(run: RunState, id: StringName, at: Vector2i, rot := 0) -> ItemInstance:
	var it := ItemInstance.create(run.items.get_def(id))
	return it if run.board.place(it, at, rot) else null


## 徒步走到 [param n] 个新地方：直接发「走到了」，省得真走
static func _walk(run: RunState, n: int, fresh := true) -> void:
	for i in n:
		var intent := MoveIntent.new()
		intent.kind = MoveIntent.STEP
		intent.to_id = run.map.node_ids()[i % run.map.node_ids().size()]
		run.travel.last_fresh = fresh
		run.travel.moved.emit(intent, fresh)


static func _cells(b: ItemInstance) -> int:
	return b.def.cell_count()


static func _clear_board(run: RunState) -> void:
	for bags in [false, true]:     # 先拿东西再拿包
		for it: ItemInstance in run.board.items().duplicate():
			if it.def.is_bag == bags:
				run.board.remove(it.uid)


static func run_pick(t: TestCase) -> void:
	t.begin("园丁 · 选【共生菌袋】得到一只菌袋")
	var run := _begin({}).run
	var lv := LevelModule.of(run)
	lv.picked.emit(&"card_gardener_fungus")
	var got := run.storage.items().filter(func(i: ItemInstance) -> bool: return FungusBag.is_fungus(i))
	t.eq(got.size(), 1, "落在脚下一只")
	t.eq([_cells(got[0]), FungusBag.is_host(got[0])], [4, false], "2×2 的母袋")
	for k in ["parasite", "spirit", "hypha"]:
		t.check(not lv.eligible(StringName("card_gardener_" + k)), "%s：没有共生菌袋不出" % k)
	_take(run, {"fungus": 1})
	for k in ["parasite", "spirit", "hypha"]:
		t.check(lv.eligible(StringName("card_gardener_" + k)), "%s：有了就能选" % k)


static func run_grow(t: TestCase) -> void:
	t.begin("园丁 · 菌袋每 3 个新地方长 1 格")
	var run := _begin({"fungus": 1}).run
	var bag := _mother(run, Vector2i(3, 1))
	_walk(run, 5)
	t.eq([_cells(bag), FungusBag.progress(bag)], [4, 0], "空袋不长、不攒")
	var crop := _put(run, &"turnip", Vector2i(3, 1))
	t.check(crop != null, "放进一件作物")
	t.eq(GardenerFungus.plan(run, bag)["cell"], Vector2i(5, 1), "先往右长靠上的一格")
	_walk(run, 2)
	t.eq([_cells(bag), FungusBag.progress(bag)], [4, 2], "走 2 个：攒 2 点")
	_walk(run, 3, false)
	t.eq(FungusBag.progress(bag), 2, "走回去过的地方不算")
	_walk(run, 1)
	t.eq([_cells(bag), FungusBag.progress(bag), run.board.bag_at(Vector2i(5, 1))], [5, 0, bag.uid], "第 3 个：长出预览的那一格")
	t.eq(GardenerFungus.plan(run, bag)["cell"], Vector2i(5, 2), "下一格补齐这一列")
	t.check(run.board.can_place_def(run.items.get_def(GardenerSeeds.SEED), Vector2i(5, 1), 0), "新格子能放东西")
	_walk(run, 6)
	t.eq([_cells(bag), run.board.bag_at(Vector2i(5, 2)), run.board.bag_at(Vector2i(6, 1))], [7, bag.uid, bag.uid], "第 6、9 个各一格")
	_walk(run, 9)
	t.eq([_cells(bag), GardenerFungus.plan(run, bag)["why"]], [10, "fungus.why_edge"], "长到棋盘边")
	_walk(run, 10)
	t.eq([_cells(bag), FungusBag.progress(bag)], [10, 3], "长不出去：只攒着一次")
	t.eq(crop.origin, Vector2i(3, 1), "里面的东西没动")


## 往左长时左上角跟着挪，内容物不动；转向后往新的方向长
static func run_turn(t: TestCase) -> void:
	t.begin("园丁 · 转动菌袋换方向")
	for rot in 4:
		var run := _begin({"fungus": 1}, []).run
		_clear_board(run)
		var bag := _mother(run, Vector2i(3, 1), rot)
		var crop := _put(run, &"turnip", Vector2i(3, 1), 0)
		var where: Vector2i = [Vector2i(5, 1), Vector2i(4, 3), Vector2i(2, 2), Vector2i(3, 0)][rot]
		t.eq(GardenerFungus.plan(run, bag)["cell"], where, "朝向 %d 往哪长" % rot)
		var before := {}
		for y in 6:
			for x in 8:
				if run.board.bag_at(Vector2i(x, y)) == bag.uid:
					before[Vector2i(x, y)] = true
		_walk(run, 3)
		before[where] = true
		var now := {}
		for c in bag.def.cells_rotated(bag.rotation):
			now[bag.origin + c] = true
		t.eq(now.size(), 5, "朝向 %d：5 格" % rot)
		t.check(before.keys().all(func(c: Vector2i) -> bool: return now.has(c) and run.board.bag_at(c) == bag.uid), "朝向 %d：原来的格子没挪" % rot)
		t.eq([crop.origin, run.board.bag_of(crop.uid)], [Vector2i(3, 1), bag.uid], "朝向 %d：作物还在袋里" % rot)
		# 整只拿起来换个地方，里面的跟着走
		var held := run.board.detach_bag(bag.uid)
		t.check(run.board.attach_bag(held, Vector2i(0, 0), (rot + 1) % 4), "朝向 %d：能整只拿起再放下" % rot)
		t.eq(run.board.bag_of(crop.uid), bag.uid, "朝向 %d：作物跟着走" % rot)


## 设计稿的首测例：第 3 次转化，第 6 次两袋各长一格，第 9 次再各一格
static func run_parasite(t: TestCase) -> void:
	t.begin("园丁 · 寄生：第 3、6、9 个新地方")
	var flow := _begin({"fungus": 1, "parasite": 1}, [])
	var run := flow.run
	_clear_board(run)
	var a := _mother(run, Vector2i(0, 0))
	var b := _bag(run, &"bag_small", Vector2i(2, 0))
	var base := b.def
	var was := _cells(b)
	_put(run, &"turnip", Vector2i(0, 0))
	var inside := _put(run, &"turnip", Vector2i(2, 0))
	var heavy := ItemWeight.total(run.board)
	var worth := ItemValue.of_in(b, run.board)
	t.eq([GardenerFungus.plan(run, a)["kind"], GardenerFungus.plan(run, a)["host"]], [GardenerFungus.HOST, b.uid], "预览：会寄生那只包")
	_walk(run, 2)
	t.check(not FungusBag.is_fungus(b), "没攒够不转")
	_walk(run, 1)
	t.check(FungusBag.is_host(b), "第 3 个新地方转化")
	t.eq([_cells(a), _cells(b), FungusBag.progress(b)], [4, was, 0], "容量不变，新袋从 0 开始")
	t.eq([ItemWeight.total(run.board) - heavy, ItemValue.of_in(b, run.board)], [was, worth], "每格多 1 点负重，价值不变")
	t.eq(inside.origin, Vector2i(2, 0), "里面的东西没动")
	t.eq(GardenerFungus.plan(run, a)["why"], "fungus.why_fungus", "前面已经是菌袋")
	var held := run.board.detach_bag(a.uid)
	t.check(run.board.attach_bag(held, Vector2i(0, 3), 0), "把母袋挪到空处")
	_walk(run, 3)
	t.eq([_cells(a), _cells(b)], [5, was + 1], "第 6 个：两袋各长一格")
	_walk(run, 3)
	t.eq([_cells(a), _cells(b)], [6, was + 2], "第 9 个：再各长一格")
	# 改信：停长，形状和负重都留着；回到无信仰接着长
	Support.follow(run, &"nature")
	_walk(run, 4)
	t.eq([_cells(a), _cells(b), FungusBag.host_weight(b)], [6, was + 2, was], "改信后不长，也不还原")
	t.eq(GardenModule.of(run).growing(), false, "改信停了")
	# 存读
	flow.save()
	var again := Support.flow(TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "buffs"]), PREFIX, 10000.0, null, true)
	t.check(again.continue_run(), "读档续玩")
	var a2 := again.run.board.get_item(a.uid)
	var b2 := again.run.board.get_item(b.uid)
	t.eq([a2.def.cells_rotated(a2.rotation), a2.origin, a2.state], [a.def.cells_rotated(a.rotation), a.origin, a.state], "母袋的形状和进度没变")
	t.eq([b2.def.cells_rotated(b2.rotation), b2.origin, b2.state], [b.def.cells_rotated(b.rotation), b.origin, b.state], "被寄生的包也没变")
	t.eq(ItemWeight.total(again.run.board), ItemWeight.total(run.board), "负重一样")
	# 撤离
	run.phase = RunState.Phase.EXTRACTED
	run.end_reason = &"extracted"
	var res := RunResult.settle(run)
	t.check(not res.carried.any(func(i: ItemInstance) -> bool: return i.uid == a.uid), "母袋不带走")
	t.check(res.carried.any(func(i: ItemInstance) -> bool: return i.uid == b.uid), "被寄生的包带走")
	t.eq([b.def.id, b.def.shape.cells, b.origin, b.state.has(FungusBag.KEY), ItemWeight.of_in(b, null)], [base.id, base.shape.cells, Vector2i(2, 0), false, 0], "原形状、原位置，没有多余的格和负重")
	t.eq(res.carried.filter(func(i: ItemInstance) -> bool: return i.def.id == &"turnip").size(), 2, "两袋里的东西都带走")


static func run_two(t: TestCase) -> void:
	t.begin("园丁 · 两只菌袋争同一只包，只转一次")
	var run := _begin({"fungus": 1, "parasite": 1}, []).run
	_clear_board(run)
	var a := _mother(run, Vector2i(0, 0))
	var b := _mother(run, Vector2i(0, 2))
	var c := _bag(run, &"bag_leather", Vector2i(2, 1), 0)
	for y in [0, 2]:
		_put(run, &"turnip", Vector2i(0, y))
	# 让两只都朝着它：母袋一往右第一格是 (2,0)，先让它长一格
	_walk(run, 3)
	t.eq([_cells(a), FungusBag.is_host(c), FungusBag.progress(b)], [5, true, 0], "上面的长一格，下面的寄生")
	_walk(run, 3)
	t.eq([_cells(a), FungusBag.progress(a), GardenerFungus.plan(run, a)["why"]], [5, 3, "fungus.why_fungus"], "上面的攒够了，但那只已经是菌袋")
	t.eq(FungusBag.host_weight(c), c.def.cell_count(), "只加了一次负重")


static func run_refuse(t: TestCase) -> void:
	t.begin("园丁 · 哪些包不能寄生，理由写在预览里")
	var run := _begin({"fungus": 1}, []).run
	_clear_board(run)
	var a := _mother(run, Vector2i(0, 0))
	_put(run, &"turnip", Vector2i(0, 0))
	var plain := _bag(run, &"bag_small", Vector2i(2, 0))
	t.eq(GardenerFungus.plan(run, a)["why"], "fungus.why_bag", "没有【寄生】：普通包也挡路")
	_take(run, {"parasite": 1})
	t.eq(GardenerFungus.plan(run, a)["why"], "", "有了就能寄生")
	plain.set_pinned(true)
	t.eq(GardenerFungus.plan(run, a)["why"], "fungus.why_own", "随身的不行")
	plain.set_pinned(false)
	plain.state["role_loan"] = true
	t.eq(GardenerFungus.plan(run, a)["why"], "fungus.why_own", "借来的不行")
	run.board.remove(plain.uid)
	for id in [&"herb_pouch", &"journal_bag_2", &"mirror_pack", &"rift_bag", &"sacrifice_box", &"travelers_old_pack", &"escape_pack", &"messenger_pack", &"lone_king_pack"]:
		var bag := _bag(run, id, Vector2i(2, 0))
		t.eq(GardenerFungus.host_why(run, bag), "fungus.why_special", "%s 是特色包" % id)
		t.check(GardenerFungus.tip(run, a).contains(Names.of(bag.def)), "%s：悬浮窗点名" % id)
		run.board.remove(bag.uid)


static func run_hypha(t: TestCase) -> void:
	t.begin("园丁 · 菌丝：多攒一点的概率")
	var run := _begin({"fungus": 1, "hypha": 3}).run
	var node := run.map.get_node(run.map.node_ids()[1])
	for lv in [0, 1, 2, 3]:
		_take(run, {"hypha": lv})
		var extra := 0
		for i in 400:
			_clear_board(run)
			var bag := _mother(run, Vector2i(0, 0))
			_put(run, &"turnip", Vector2i(0, 0))
			node.content_seed = 1000 + i
			GardenerFungus.visit(run, node)
			extra += FungusBag.progress(bag) - 1
		t.check(absi(extra - 400 * lv / 5) <= 40, "%d 级：400 次里多攒 %d 次" % [lv, extra])


static func run_spirit(t: TestCase) -> void:
	t.begin("园丁 · 菌灵：面积定伤害，袋里的东西定效果")
	var run := _begin({"fungus": 1}, []).run
	_clear_board(run)
	var bag := _mother(run, Vector2i(0, 0))
	t.check(run.compile_player().item_of(bag.uid) == null, "没拿牌不参战")
	_take(run, {"spirit": 1})
	var item := run.compile_player().item_of(bag.uid)
	t.eq(StatMath.to_float(item.stats.total_of(BattleStats.DAMAGE)), 4.0 * GardenerSpore.DAMAGE_PER_CELL, "空袋也发射，伤害只看格数")
	for i in 4:
		FungusBag.grow(run.board, bag)
	t.eq(StatMath.to_float(run.compile_player().item_of(bag.uid).stats.total_of(BattleStats.DAMAGE)), 8.0 * GardenerSpore.DAMAGE_PER_CELL, "长到 8 格翻倍")
	# 同类取最高，拿走退回剩下的
	Support.follow(run, &"nature")
	t.check(run.compile_player().item_of(bag.uid) == null, "改信停战")


static func _shots(run: RunState, uid: int, seconds: float, foe: CombatantSpec) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var out := []
	for e in BattleSim.run(run.compile_player(), foe, rng, seconds).log:
		if e.name == BattleEvent.DAMAGE and e.get_int(&"uid") == uid and e.side == 1:
			out.append([snappedf(StatMath.to_float(e.time), 0.01), snappedf(StatMath.to_float(e.get_int(&"raw")), 0.1), e])
	return out


static func _dummy(run: RunState, weapon := &"", armor := 0.0) -> CombatantSpec:
	var inp := CompileInput.new()
	inp.baseline = CombatantBaseline.with_hp(100000.0)
	if armor > 0.0:
		inp.baseline_mods.append(StatModifier.make(BattleStats.MAX_ARMOR, StatModifier.Mode.ADD, armor))
	if weapon == &"":
		return BattleCompiler.compile(null, inp)
	var g := GridInventory.new(Vector2i(4, 4), 9, false)
	g.place(ItemInstance.create(run.items.get_def(weapon)), Vector2i.ZERO)
	return BattleCompiler.compile(g, inp)


static func _spirit(crop := &"") -> Array:
	var run := _begin({"fungus": 1, "spirit": 1}, []).run
	_clear_board(run)
	var bag := _mother(run, Vector2i(0, 0))
	if crop != &"":
		_put(run, crop, Vector2i(0, 0))
	return [run, bag]


static func _times(rows: Array) -> Array:
	return rows.map(func(r: Array) -> float: return r[0])


static func _plain(rows: Array, want: float) -> bool:
	return rows.all(func(r: Array) -> bool: return (r[2] as BattleEvent).get_bool(&"crit") or is_equal_approx(r[1], want))


static func run_modes(t: TestCase) -> void:
	t.begin("园丁 · 菌灵的五种打法")
	var d := 4.0 * GardenerSpore.DAMAGE_PER_CELL
	var got := _spirit()
	var rows := _shots(got[0], got[1].uid, 10.0, _dummy(got[0]))
	t.eq(_times(rows), [3.0, 6.0, 9.0], "直射：每 3 秒一发，第一发也等 3 秒")
	t.check(_plain(rows, d), "直射：一发 D")
	got = _spirit(&"rice_sack")
	rows = _shots(got[0], got[1].uid, 13.0, _dummy(got[0]))
	t.eq(_times(rows), [6.0, 12.0], "重炮：每 6 秒")
	t.check(_plain(rows, d * 2.0), "重炮：双倍")
	got = _spirit(&"red_berry_cluster")
	rows = _shots(got[0], got[1].uid, 7.0, _dummy(got[0]))
	t.eq(_times(rows), [3.0, 3.2, 6.0, 6.2], "连珠：两发隔 0.2 秒，下一轮不往后拖")
	t.check(_plain(rows, d * 0.5), "连珠：每发一半")
	got = _spirit(&"dried_herbs")
	rows = _shots(got[0], got[1].uid, 7.5, _dummy(got[0]))
	t.eq(_times(rows), [3.0, 4.0, 6.0, 7.0], "迟发：1 秒后爆开")
	t.check(_plain(rows, d * 0.5), "迟发：两半")
	got = _spirit(&"turnip")
	rows = _shots(got[0], got[1].uid, 8.5, _dummy(got[0]))
	t.eq(_times(rows), [4.0, 7.0], "伏击没等到敌人出手：到点自己射")
	t.check(_plain(rows, d), "伏击：没等到就是 D")
	rows = _shots(got[0], got[1].uid, 20.0, _dummy(got[0], &"shortsword"))
	var early := rows.filter(func(r: Array) -> bool: return not (r[2] as BattleEvent).get_bool(&"crit") and is_equal_approx(r[1], d * 1.5))
	t.check(early.size() > 0, "敌人在蓄好后出手：先吃 150%%（%d 发）" % early.size())
	t.eq(rows.size(), 6, "一轮只射一次（%s）" % str(_times(rows)))
	t.check(rows.all(func(r: Array) -> bool: return fmod(r[0], 3.0) <= 1.001), "每一发都落在蓄好后的 1 秒里")


static func run_extras(t: TestCase) -> void:
	t.begin("园丁 · 菌灵的附加效果")
	var got := _spirit()
	var run: RunState = got[0]
	var bag: ItemInstance = got[1]
	for i in 8:
		FungusBag.grow(run.board, bag)
	t.eq(_cells(bag), 12, "2×6 的菌袋")
	var want := {&"knife": ["dagger", 5], &"bonefang_dagger": ["dagger", 12], &"steel_broadsword": ["sword", 12], &"magic_staff": ["staff", 8],
		&"brass_plating": ["shield", 20], &"hand_crossbow": ["ranged", 5], &"short_spear": ["polearm", 0], &"club": ["heavy", 0]}
	for id: StringName in want:
		var it := ItemInstance.create(run.items.get_def(id))
		t.check(run.board.try_add(it, true), "%s 放得进" % id)
		var ex: Array = GardenerSpore.read(run, bag)["extras"]
		t.eq(ex.size(), 1, "%s 给一条" % id)
		var v: Array = want[id]
		if int(v[1]) > 0:
			t.eq([ex[0]["key"], ex[0]["value"]], v, "%s 给的是" % id)
		else:
			t.eq(ex[0]["key"], v[0], "%s 给的是" % id)
		run.board.remove(it.uid)
	var weak := ItemInstance.create(run.items.get_def(&"knife"))
	var strong := ItemInstance.create(run.items.get_def(&"bonefang_dagger"))
	run.board.try_add(weak, true)
	run.board.try_add(strong, true)
	t.eq(GardenerSpore.read(run, bag)["extras"], [{"key": "dagger", "value": 12, "uid": strong.uid}], "同类取最高")
	run.board.remove(strong.uid)
	t.eq(GardenerSpore.read(run, bag)["extras"], [{"key": "dagger", "value": 5, "uid": weak.uid}], "拿走退回剩下的")
	run.board.remove(weak.uid)
	# 种子：头一发提前一半
	var seed_ := GardenerSeeds.make(run, &"turnip")
	run.board.try_add(seed_)
	t.eq(_times(_shots(run, bag.uid, 8.0, _dummy(run))), [1.5, 4.5, 7.5], "萌发：第一发 1.5 秒，之后照旧")
	run.board.remove(seed_.uid)
	# 盾：有护甲才加
	var full := 12.0 * GardenerSpore.DAMAGE_PER_CELL
	run.board.try_add(ItemInstance.create(run.items.get_def(&"brass_plating")), true)
	t.check(_plain(_shots(run, bag.uid, 7.0, _dummy(run)), full), "破壳：没护甲不加")
	t.check(_plain(_shots(run, bag.uid, 7.0, _dummy(run, &"", 5000.0)), full * 1.2), "破壳：有护甲 +20%")
	t.check(GardenerFungus.tip(run, bag).contains(Names.of(run.items.get_def(&"brass_plating"))), "悬浮窗写明是谁给的")
