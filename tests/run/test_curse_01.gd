## CURSE-01（docs/plans/2026-12-24-cursed-things.md）：六件有毛病的东西 —— 毛病发作、伺候好两种都测；只从四处来，一局不重样
extends RefCounted

const FairTest := preload("res://tests/run/test_empty_market.gd")
const MarketBase := preload("res://tests/run/test_p00_baseline.gd")
const U1 := preload("res://tests/battle/test_unique_01.gd")
const T := preload("res://tests/run/test_transform_01.gd")
const PREFIX := "user://test_curse_01"


static func _trial() -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	var why := NodeTrial.enter(f, {"kind": "event"})
	if why != "":
		push_error(why)
	f.run.board.clear()
	for bag in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)]:
		T._put(f, &"bag_leather", bag)
	return f


## 当作打完了一场；[param lines] 是战斗记录
static func _fought(run: RunState, lines: Array[BattleEvent] = []) -> void:
	var r := BattleResult.new()
	r.log.assign(lines if not lines.is_empty() else [T._hit(1, 0)] as Array[BattleEvent])
	r.winner = 0
	run.events.last_battle = {"content": {"enemy": "raider"}, "type": "battle"}
	CursedRun.on_battle(run, r)


static func _hp(run: RunState) -> int:
	return run.compile_player().max_hp


static func run_catalog(t: TestCase) -> void:
	t.begin("CURSE-01 · 六件都在：传说、形状、重量、说明留空；搜不出来，没写进敌人、摊位、奖励池；没有词条；悬浮窗先写毛病再写好处")
	var db := U1._db()
	var cands := SearchSession.candidates(SearchRules.new(), db)
	var used := ""
	for dir: String in ["res://data/enemies", "res://data/loadouts", "res://data/market_stalls", "res://data/enemy_pools", "res://data/reward_pools", "res://data/smith_recipes", "res://data/recipes"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".tres"):
				used += FileAccess.get_file_as_string(dir.path_join(f))
	var want := {&"jealous_blade": [3, 6], &"hungry_box": [4, 5], &"wandering_ring": [1, 1], &"heavy_heart": [4, 8], &"upside_lamp": [2, 2], &"last_page": [1, 0]}
	t.eq(want.keys(), Cursed.IDS, "就这六件")
	for id: StringName in want:
		var d := db.get_def(id)
		var inst := ItemInstance.create(d)
		t.eq([d.cell_count(), ItemWeight.of_in(inst, null), d.rarity, d.description], want[id] + [4, ""], String(id))
		t.check(d.is_no_random_source() and not cands.has(id) and not used.contains("\"%s\"" % id), "%s 没有别的来源" % id)
		t.eq(ItemAffixes.roll(d, 5, "search", db).get("affixes", []), [], "%s 没有词条" % id)
		var tips := Cursed.tip_lines(inst, null)
		t.eq([tips.size(), tips[0].contains(UiText.t("curse.%s" % id).get_slice("%", 0))], [1 if id in [Cursed.BLADE, Cursed.RING] else 2, true], "%s 毛病在前" % id)


static func run_blade(t: TestCase) -> void:
	t.begin("吃醋的剑 · 挨着别的武器不出手，挨着盾照打；搭桥镜连上的也算；拿开就好")
	var db := U1._db()
	for row: Array in [[&"shortsword", Vector2i(1, 0), 0], [&"shortsword", Vector2i(2, 0), 1], [&"kite_shield", Vector2i(1, 0), 1]]:
		var board := U1._board()
		var blade := U1._put(board, db, Cursed.BLADE, Vector2i(0, 0))
		var other := U1._put(board, db, row[0], row[1])
		t.check(other != null, "摆下 %s" % row[0])
		var r := U1._fight(U1._spec(board, 200.0, 1000.0), U1._dummy(), 5.0)
		var fired := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.get_int(&"uid") == blade.uid).size()
		t.eq(fired > 0, row[2] == 1, "%s 在 %s" % [row[0], row[1]])


static func run_lamp(t: TestCase) -> void:
	t.begin("倒着点的灯 · 指着的那条空着才亮，空几格回几份；隔一格有东西也灭；顶在最上面也灭；转了看另一边")
	var db := U1._db()
	var made := func(at: Vector2i, rot: int, block: Vector2i) -> Array:
		var board := U1._board()
		var lamp := U1._put(board, db, Cursed.LAMP, at, rot)
		if block.x >= 0:
			U1._put(board, db, &"bandage", block)
		var spec := U1._spec(board)
		var item := spec.item_of(lamp.uid)
		return [Cursed.open_above(board, lamp), item != null, (item.rules[0].effects[0] as ChangeResource).amount if item != null else 0.0]
	t.eq(made.call(Vector2i(2, 3), 0, Vector2i(-1, -1)), [3, true, 36.0], "上面空 3 格：每次 36")
	t.eq(made.call(Vector2i(2, 3), 0, Vector2i(2, 0)), [0, false, 0.0], "最顶上有一件：灭")
	t.eq(made.call(Vector2i(2, 0), 0, Vector2i(-1, -1)), [0, false, 0.0], "顶在最上面：灭")
	t.eq(made.call(Vector2i(2, 4), 1, Vector2i(-1, -1)), [4, true, 48.0], "转一下朝右：数到右边沿")
	t.eq(made.call(Vector2i(2, 4), 1, Vector2i(5, 4)), [0, false, 0.0], "朝右，右边有东西：灭")


static func run_page(t: TestCase) -> void:
	t.begin("最后一页 · 空格超过 4 格不算；归零留 1 点再给三成；先轮到【不死】，再轮到它，最后是【借命灯】；一场一次")
	var db := U1._db()
	var made := func(size: Vector2i, extra: Array, hp: float) -> CombatantSpec:
		var board := GridInventory.new(size, 0, false)
		U1._put(board, db, Cursed.PAGE, Vector2i(0, 0))
		for i in extra.size():
			U1._put(board, db, extra[i], Vector2i(1 + i, 0))
		return U1._spec(board, hp)
	var foe := func() -> CombatantSpec:
		var board := U1._board()
		U1._put(board, db, &"greatsword", Vector2i(0, 0))
		return U1._spec(board, 100000.0, 10000.0)
	t.eq([made.call(Vector2i(5, 1), [], 20.0).breakers, made.call(Vector2i(6, 1), [], 20.0).breakers], [{"last_page": true}, {}], "空 4 格算，空 5 格不算")
	var with := U1._fight(made.call(Vector2i(5, 1), [], 20.0), foe.call(), 60.0)
	var bare := U1._fight(made.call(Vector2i(6, 1), [], 20.0), foe.call(), 60.0)
	t.eq([U1._effect(with, "last_page").size(), U1._effect(bare, "last_page").size()], [1, 0], "救一次；不算数时不救")
	t.check(with.winner == 1 and with.duration > bare.duration, "多撑了一下，还是打不过")
	var back := with.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0 and e.payload["key"] == "hp" and int(e.payload["delta"]) > 0)
	t.eq(back.map(func(e: BattleEvent) -> int: return StatMath.to_int(int(e.payload["current"]))), [1, 7], "先留 1 点，再加三成（6 点）")
	var both: CombatantSpec = made.call(Vector2i(3, 2), [&"borrowed_flame"], 20.0)
	both.undying_sec = 3.0
	var r := U1._fight(both, foe.call(), 60.0)
	var order := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) in ["undying", "last_page", "borrowed_flame"]).map(
		func(e: BattleEvent) -> String: return e.payload["effect"])
	t.eq(order, ["undying", "last_page", "borrowed_flame"], "先后")
	var lines := BattleNarrator.lines(with, ["我", "敌"], [{}, {}]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	t.check(lines.any(func(s: String) -> bool: return s.contains("最后一页")), "战记写了")


static func run_page_run(t: TestCase) -> void:
	t.begin("最后一页 · 一局一次：用过以后不再编进去，读档也记得；没用到不算用过")
	var f := _trial()
	var run := f.run
	T._put(f, Cursed.PAGE, Vector2i(0, 0))
	for y in 6:
		for x in 6:
			if run.board.free_cell_count() > 4 and run.board.cell_uid(Vector2i(x, y)) == GridInventory.EMPTY_UID:
				T._put(f, &"acid_vial", Vector2i(x, y))
	t.check(run.compile_player().breakers.has("last_page"), "空格不多：算数")
	_fought(run)
	t.check(run.compile_player().breakers.has("last_page"), "没用到：下一场还在")
	var e := BattleEvent.new()
	e.name = BattleEvent.EFFECT_RESOLVED
	e.side = 0
	e.payload = {"effect": "last_page"}
	_fought(run, [e] as Array[BattleEvent])
	t.check(not run.compile_player().breakers.has("last_page"), "用过了：不算数")
	t.eq(CursedRun.from_save(JSON.parse_string(JSON.stringify(run.to_dict()))["cursed"]).get("page"), true, "存档记得")
	T._done(f)


static func run_box(t: TestCase) -> void:
	t.begin("饿匣子 · 标出的那件就是吃掉的那件；最便宜的先吃；包、任务物品、借来的、锁上的不吃；没得吃下一场少一成生命，只少一场；吃一件武器 +4%，最多 +40%，离了匣子就没有")
	var f := _trial()
	var run := f.run
	var box := T._put(f, Cursed.BOX, Vector2i(2, 2))
	var sword := T._put(f, &"shortsword", Vector2i(5, 0))
	var base := StatMath.to_float(run.compile_player().item_of(sword.uid).stats.total_of(BattleStats.DAMAGE))
	var dear := T._put(f, &"living_band", Vector2i(1, 2))
	var cheap := T._put(f, &"bandage", Vector2i(2, 1))
	var away := T._put(f, &"acid_vial", Vector2i(0, 5))
	t.eq(Cursed.meal(run.board), cheap, "标出最便宜的")
	_fought(run)
	t.eq([run.board.has_item(cheap.uid), run.board.has_item(dear.uid), run.board.has_item(away.uid)], [false, true, true], "吃的就是它，没挨着的不动")
	var fed := StatMath.to_float(run.compile_player().item_of(sword.uid).stats.total_of(BattleStats.DAMAGE))
	t.check(is_equal_approx(fed, base * 1.04), "武器 +4%%：%s → %s" % [base, fed])
	t.eq(run.change_news.filter(func(r: Dictionary) -> bool: return r.has("text")).size(), 1, "地图上说一声")
	for mark: String in ["locked", "loan", "issued", "staked"]:
		var was := dear.state.duplicate(true)
		match mark:
			"locked": dear.set_locked(true)
			"loan": dear.state[ItemInstance.LOAN_KEY] = "x"
			"issued": dear.state[ItemInstance.ISSUED_KEY] = "x"
			"staked": dear.set_staked(true)
		t.eq(Cursed.meal(run.board), null, "%s：不吃" % mark)
		dear.state = was
	dear.set_locked(true)
	_fought(run)
	t.check(run.board.has_item(dear.uid) and run.cursed.get("hungry", false), "锁着：没吃，饿着")
	run.cursed.erase("hungry")
	var full := _hp(run)
	run.cursed["hungry"] = true
	@warning_ignore("integer_division")
	t.eq(_hp(run), full * 90 / 100, "饿着：下一场生命少一成")
	_fought(run)
	t.check(run.cursed.get("hungry", false), "还是没得吃：接着饿")
	dear.set_locked(false)
	_fought(run)
	t.eq([run.cursed.has("hungry"), run.cursed.get("fed")], [false, 2], "吃上了就不饿")
	run.cursed["fed"] = 30
	t.eq(CursedRun.fed_pct(run), 40, "最多 +40%")
	var again := CursedRun.from_save(JSON.parse_string(JSON.stringify(run.to_dict()))["cursed"])
	t.eq(again.get("fed"), 30, "存档记得")
	run.board.remove(box.uid)
	t.eq(CursedRun.fed_pct(run), 0, "匣子不在包里：没有加成")
	T._done(f)


static func run_box_stack(t: TestCase) -> void:
	t.begin("饿匣子 · 成摞的一口只吃一个")
	var f := _trial()
	T._put(f, Cursed.BOX, Vector2i(2, 2))
	var id := &"earth_crystal"
	var pile := T._put(f, id, Vector2i(1, 2))
	pile.set_stack(3)
	_fought(f.run)
	t.eq([pile.stack_count(), f.run.cursed.get("fed")], [2, 1], "%s 三个剩两个" % id)
	T._done(f)


static func run_ring(t: TestCase) -> void:
	t.begin("走来走去的戒指 · 每走一步挪到别的空格；读档重走去同一格；没有空格就待着；挨着的武器急速 +40%，挪开就没有")
	var f := _trial()
	var run := f.run
	var ring := T._put(f, Cursed.RING, Vector2i(1, 1))
	var sword := T._put(f, &"shortsword", Vector2i(2, 0))
	var haste := func() -> float: return StatMath.to_float(run.compile_player().item_of(sword.uid).stats.total_of(BattleStats.HASTE))
	var near: float = haste.call()
	run.board.remove(ring.uid)
	run.board.place(ring, Vector2i(5, 5))
	t.check(is_equal_approx(near - haste.call(), 0.4), "挨着多四成：%s / %s" % [near, haste.call()])
	var spots := {}
	for i in 12:
		var was := ring.origin
		run.travel.clock.total += 1
		CursedRun.on_moved(run)
		t.check(ring.origin != was and run.board.cell_uid(ring.origin) == ring.uid and run.board.cell_uid(was) == GridInventory.EMPTY_UID, "第 %d 步：%s → %s" % [i + 1, was, ring.origin])
		spots[ring.origin] = true
	t.check(spots.size() >= 6, "去的地方不重样：%d 处" % spots.size())
	run.board.remove(ring.uid)
	run.board.place(ring, Vector2i(5, 5))
	run.travel.clock.total -= 11
	CursedRun.on_moved(run)
	var again := ring.origin
	run.board.remove(ring.uid)
	run.board.place(ring, Vector2i(5, 5))
	CursedRun.on_moved(run)
	t.eq(ring.origin, again, "同一步重来：同一格")
	for y in 6:
		for x in 6:
			if run.board.cell_uid(Vector2i(x, y)) == GridInventory.EMPTY_UID:
				T._put(f, &"acid_vial", Vector2i(x, y))
	run.travel.clock.total += 1
	CursedRun.on_moved(run)
	t.eq(ring.origin, again, "满了：待着")
	T._done(f)


static func run_heart(t: TestCase) -> void:
	t.begin("沉甸甸的心 · 重量跟着等级走，最低 8；护甲 = 自身重量的 12 倍；读档不变")
	var f := _trial()
	var run := f.run
	var heart := T._put(f, Cursed.HEART, Vector2i(0, 0))
	var armor := func() -> int: return StatMath.to_int(run.compile_player().item_of(heart.uid).stats.total_of(BattleStats.MAX_ARMOR))
	t.eq([armor.call(), ItemWeight.of_in(heart, run.board)], [96, 8], "等级低：8 重、96 护甲")
	heart.state[Cursed.LEVEL_KEY] = 15
	t.eq(ItemWeight.of_in(heart, run.board), 15, "15 级：15 重")
	t.eq(Cursed.heart_armor(run.board, heart), 180, "180 护甲")
	var lv := LevelModule.of(run)
	while lv.level() < 12:
		lv.xp += 10.0
	var now := lv.level()
	t.eq([armor.call(), ItemWeight.of_in(heart, run.board)], [now * 12, now], "升到 %d 级：跟着变" % now)
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(heart.to_dict())), f.items)
	t.eq(ItemWeight.of_in(back, null), now, "存了再读一样重")
	T._done(f)


static func run_sources(t: TestCase) -> void:
	t.begin("来源 · 首领、精英、最深一层的宝箱才有；几成机会照表；问几次都一样；一局不重样；身上有的不再出")
	var c := TestSupport.load_content()
	var got := {}
	var asked := {}
	for s in 60:
		var run := RunState.start(c.chapter, s + 1, c.items, c.enemies, c.sets, [] as Array[StringName])
		var top := 0
		for id in run.map.node_ids():
			top = maxi(top, run.map.get_node(id).tier)
		for id in run.map.node_ids():
			var node := run.map.get_node(id)
			for source: StringName in [&"battle", &"core", &"elite", &"deep_chest"]:
				if source != &"battle" and source != &"deep_chest" and node.type != source:
					continue
				var out := CursedRun.at(run, node, source)
				t.check(out == &"" or (source != &"battle" and (source != &"deep_chest" or node.tier >= top - 1)), "%s 不该有" % source)
				t.eq(CursedRun.at(run, node, source), out, "再问一样")
				asked[source] = int(asked.get(source, 0)) + 1
				got[source] = int(got.get(source, 0)) + (1 if out != &"" else 0)
		var given: Array = (run.cursed.get("given", {}) as Dictionary).values()
		var once := {}
		for g in given:
			once[g] = true
		t.eq(once.size(), given.size(), "一局不重样")
		run.dispose()
	t.check(int(got.get(&"core", 0)) >= 8 and int(got.get(&"core", 0)) <= 34, "首领 60 局出 %s 次" % got.get(&"core", 0))
	var late := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, [] as Array[StringName])
	late.board.clear()
	var bag := ItemInstance.create(c.items.get_def(&"bag_leather"))
	late.board.place(bag, Vector2i(0, 0))
	late.board.place(ItemInstance.create(c.items.get_def(Cursed.PAGE)), Vector2i(0, 0))
	t.check(not CursedRun._left(late).has(Cursed.PAGE), "身上有的不再出")
	late.dispose()


static func run_delivered(t: TestCase) -> void:
	t.begin("来源 · 真拿得到：首领战利品里有；最深一层的宝箱开出来有；集市九摊里真摆着一件")
	var c := TestSupport.load_content()
	var core := 0
	var chest := 0
	for s in 12:
		var run := RunState.start(c.chapter, s + 1, c.items, c.enemies, c.sets, [] as Array[StringName])
		for id in run.map.node_ids():
			var node := run.map.get_node(id)
			if node.type != &"core":
				continue
			var want := CursedRun.at(run, node, CursedRun.CORE)
			var got: Array = run.events.won_rolled(node, &"core", node.content)["treasure"]
			var have := got.filter(func(x: StringName) -> bool: return Cursed.IDS.has(x))
			t.eq(have, [] if want == &"" else [want], "种子 %d 首领" % (s + 1))
			core += have.size()
		run.dispose()
	t.check(core > 0, "十二局首领至少出过一件")
	for s in 40:
		var run := RunState.start(c.chapter, s + 1, c.items, c.enemies, c.sets, [] as Array[StringName])
		var node: MapNode = null
		for id in run.map.node_ids():
			var n := run.map.get_node(id)
			if n.type == &"chest" and CursedRun.deepest(run, n) and CursedRun.at(run, n, CursedRun.DEEP_CHEST) != &"":
				node = n
		if node != null and run.events.open_chest(node):
			var want := CursedRun.at(run, node, CursedRun.DEEP_CHEST)
			var ids := run.events.current_search.haul().items().map(func(it: ItemInstance) -> StringName: return it.def.id)
			t.check(ids.has(want), "箱子里有 %s" % want)
			chest += 1
		run.dispose()
		if chest > 0:
			break
	t.check(chest > 0, "四十局里开到过一只")
	var f := FairTest._flow(MarketBase._content())
	var fairs := 0
	for s in 8:
		var r := FairTest._begin(f, s + 1)
		var given: Array = (r.cursed.get("given", {}) as Dictionary).values()
		var shown := 0
		for id in r.map.node_ids():
			for g: String in r.map.get_node(id).content.get(ShopSession.FIXED_KEY, []):
				shown += 1 if Cursed.IDS.has(StringName(g)) else 0
		t.eq(shown, given.size(), "记着几件，摊上就几件")
		t.check(shown <= 1, "最多一件")
		fairs += shown
		f.run = null
		r.dispose()
	t.check(fairs > 0 and fairs < 8, "八趟里有的有、有的没有：%d" % fairs)
