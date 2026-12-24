## STALL-01 门口的小摊（docs/plans/2026-12-24-little-stall.md）：六种客人、提前写的客人、读档不重抽、当天买的没人要、不能摆的、经济
extends RefCounted

const Support := preload("res://tests/support.gd")
const Stall := preload("res://core/meta/front_stall.gd")
const RATIO := 0.5


static func _flow(name: String) -> GameFlow:
	var f := NodeTrial.new_flow("user://stall01_" + name)
	f.meta.extractions = Stall.OPENS_AT
	f.meta.stall = Stall.new()
	return f


static func _bye(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _lay(f: GameFlow, id: StringName, x: int, y: int, rot: int = 0) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id), rot)
	inst.uid = f.meta.allocate_uid()
	return inst if f.meta.stall.grid.place(inst, Vector2i(x, y), rot) else null


static func _put(f: GameFlow, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	f.meta.warehouse.rescue(inst)
	return inst


## 只来这一位，回来看看买走了谁
static func _visit(f: GameFlow, who: String) -> Array:
	var s := f.meta.stall
	s.next.assign([who])
	var before := f.meta.funds
	var had: Array = s.grid.items().map(func(i: ItemInstance) -> int: return i.uid)
	s.after_run(f.meta, "visit", RATIO)
	return [had.filter(func(u: int) -> bool: return not s.grid.has_item(u)), f.meta.funds - before]


static func _again(f: GameFlow) -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta_rules, f.tech_defs)


static func _worth(inst: ItemInstance, rate: float) -> int:
	return floori(MetaState.sell_price_of(inst, RATIO) * rate + 0.0001)


static func run_six(t: TestCase) -> void:
	t.begin("STALL-01 · 六种客人各买一次、各空手走一次")
	var f := _flow("six")
	var g := f.meta.stall.grid
	for who in Stall.WHO:
		t.eq(_visit(f, who), [[], 0], "%s：桌子空着，空手走" % who)
		t.eq(f.meta.stall.last, [{"who": who, "got": [] as Array[String], "pay": 0}], "%s：记着来过" % who)
	# 赶路的：里面那件更轻也不要
	var mid := _lay(f, &"bandage", 2, 1)
	var edge := _lay(f, &"longsword", 0, 0)
	t.eq(_visit(f, Stall.WALKER), [[edge.uid], _worth(edge, 1.1)], "赶路的：挨着边的")
	t.eq(_visit(f, Stall.WALKER), [[mid.uid], _worth(mid, 1.1)], "边上没了才往里看")
	# 识货的：最稀有的被挤着就走，挪开就买
	var sword := _lay(f, &"longsword", 0, 0)
	var next_to := _lay(f, &"bandage", 1, 0)
	t.eq(_visit(f, Stall.JUDGE), [[], 0], "识货的：旁边有东西，嫌挤")
	g.remove(next_to.uid)
	g.place(next_to, Vector2i(2, 0), 0)
	t.eq(_visit(f, Stall.JUDGE), [[sword.uid], _worth(sword, 1.3)], "四边空着：买，多给三成")
	g.clear()
	# 成双的：不同类不要，隔一格不要，挨着一起走
	var a := _lay(f, &"bandage", 0, 0)
	var ore := _lay(f, &"iron_ore", 1, 0)
	var b := _lay(f, &"bandage_roll", 3, 0)
	t.eq(_visit(f, Stall.PAIRS), [[], 0], "成双的：同类的隔着")
	g.remove(ore.uid)
	g.remove(b.uid)
	g.place(b, Vector2i(1, 0), 0)
	t.eq(_visit(f, Stall.PAIRS), [[a.uid, b.uid], _worth(a, 1.1) + _worth(b, 1.1)], "挨着：两件一起")
	t.eq((f.meta.stall.last[0]["got"] as Array).size(), 2, "记着两件")
	# 小孩：最下面一排、只占一格
	var high := _lay(f, &"bandage", 0, 2)
	var big := _lay(f, &"iron_ore", 1, 2)
	t.eq(_visit(f, Stall.CHILD), [[], 0], "小孩：够不着，大的也不要")
	var low := _lay(f, &"bandage", 4, 3)
	t.eq(_visit(f, Stall.CHILD), [[low.uid], _worth(low, 1.1)], "最下面一排的")
	g.clear()
	t.check(high != null and big != null, "摆得下")
	# 厨子：不吃铁矿；挨着的同类越多出价越高，到两成为止
	_lay(f, &"iron_ore", 0, 0)
	t.eq(_visit(f, Stall.COOK), [[], 0], "厨子：没有吃的")
	g.clear()
	var heart := _lay(f, &"honey_jar", 1, 1)
	t.eq(f.meta.stall.choose(f.meta, Stall.COOK, 10.0)["pay"], Stall.pay(heart, 1.1, 10.0), "单独一件")
	var spots: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(2, 1), Vector2i(1, 2)]
	for n in 4:
		_lay(f, &"wild_berry", spots[n].x, spots[n].y)
		t.eq(f.meta.stall.choose(f.meta, Stall.COOK, 10.0), {"items": [heart] as Array[ItemInstance], "pay": Stall.pay(heart, 1.1 * (1.05 + 0.05 * n), 10.0)}, "挨着 %d 件" % (n + 1))
	g.clear()
	var herb := _lay(f, &"honey_jar", 0, 0)
	_lay(f, &"bandage", 1, 0)
	t.eq(f.meta.stall.choose(f.meta, Stall.COOK, 10.0)["pay"], Stall.pay(herb, 1.1, 10.0), "食材挨着药剂不算同类")
	g.clear()
	# 收旧货的：什么都要，最便宜的
	var dear := _lay(f, &"longsword", 0, 0)
	var cheap := _lay(f, &"wild_berry", 2, 1)
	t.check(_worth(cheap, 1.0) < _worth(dear, 1.0), "价钱分得开")
	t.eq(_visit(f, Stall.RAGS), [[cheap.uid], _worth(cheap, 1.0)], "收旧货的")
	_bye(f)


static func run_foretold(t: TestCase) -> void:
	t.begin("STALL-01 · 提前写的客人和来的一致；读档不重抽；一趟卖出和预告的一样，钱和东西对得上")
	var f := _flow("told")
	var m := f.meta
	var s := m.stall
	s.ensure(m)
	var first := s.next.duplicate()
	t.eq(first.size(), 3, "三位")
	var twin := Stall.new()
	twin.ensure(m)
	t.eq(twin.next, first, "头一回写的，重进不变")
	var faces := {}
	var goods: Array[StringName] = [&"bandage", &"iron_ore", &"honey_jar", &"longsword", &"wild_berry", &"knife", &"bandage_roll"]
	for n in 60:
		for k in 3:
			var inst := ItemInstance.create(f.items.get_def(goods[(n * 3 + k) % goods.size()]), 0)
			inst.uid = m.allocate_uid()
			s.grid.try_add(inst)
		var told := s.visits(m, RATIO)
		var names := s.next.duplicate()
		var loaded := _again(f)
		t.eq(loaded.stall.next, names, "读档：还是这三位")
		t.eq(loaded.stall.visits(loaded, RATIO).map(func(v: Dictionary) -> Array: return [v["who"], v["pay"], v["items"].map(func(i: ItemInstance) -> int: return i.uid)]),
			told.map(func(v: Dictionary) -> Array: return [v["who"], v["pay"], v["items"].map(func(i: ItemInstance) -> int: return i.uid)]), "读档：买的也一样")
		var funds := m.funds
		var count := s.grid.item_count()
		var sum := s.after_run(m, "run-%d" % n, RATIO)
		t.eq(s.last.map(func(v: Dictionary) -> String: return v["who"]), names, "来的就是写的")
		t.eq(s.last.map(func(v: Dictionary) -> int: return v["pay"]), told.map(func(v: Dictionary) -> int: return v["pay"]), "钱也一样")
		t.eq([m.funds - funds, count - s.grid.item_count()], [sum.y, sum.x], "进账、少了几件")
		t.eq(s.next.size(), 3, "又写了三位")
		for who in s.next:
			faces[who] = true
			t.eq(s.next.count(who), 1, "三位不重样")
		loaded.stall.after_run(loaded, "run-%d" % n, RATIO)
		t.eq(loaded.stall.next, s.next, "读档后再走这一趟：下一批也一样")
	t.eq(faces.size(), 6, "六种都来过")
	_bye(f)


static func run_limits(t: TestCase) -> void:
	t.begin("STALL-01 · 不能摆的：锁着、收藏、传说以上、委托要交的、借来的；摆上去再锁的也不卖；东西算进仓外的账")
	var f := _flow("limits")
	var m := f.meta
	var it := _put(f, &"bandage")
	t.eq(Stall.why_not(m, it), "", "平常的能摆")
	it.set_locked(true)
	t.eq(Stall.why_not(m, it), Stall.WHY_LOCKED, "锁着")
	it.set_locked(false)
	m.toggle_favorite(&"bandage")
	t.eq(Stall.why_not(m, it), Stall.WHY_FAVORITE, "收藏")
	m.toggle_favorite(&"bandage")
	var gold := f.items.get_def(&"frigid_tear")
	t.eq([gold.rarity, Stall.why_not_kind(gold), m.stall.grid.accepts(gold)], [4, Stall.WHY_RARE, false], "传说")
	var bag := f.items.get_def(&"rescue_pack_2")
	t.check(not m.stall.grid.accepts(bag), "包")
	var laid := _lay(f, &"bandage", 0, 3)
	laid.set_locked(true)
	for who in Stall.WHO:
		t.eq(_visit(f, who)[0], [], "%s：锁着的不买" % who)
	t.eq(m.uid_count(laid.uid), 1, "桌上的也算一件")
	var back := _again(f)
	t.check(back.allocate_uid() > laid.uid, "读档后编号不撞")
	t.eq(back.stall.grid.get_item(laid.uid).origin, Vector2i(0, 3), "读档：还在原处")
	_bye(f)


static func run_bought(t: TestCase) -> void:
	t.begin("STALL-01 · 集市上当天买的这一轮没人要，下一轮照常")
	var f := _flow("bought")
	var m := f.meta
	m.funds = 100000
	var st: StallDef = null
	var id := &""
	for s in Market.stalls():
		for c: StringName in Market.catalogue(f.market(), f.items, s, Market.level(m)):
			if id == &"" and Stall.why_not_kind(f.items.get_def(c)) == "" and not BagRack.holds(f.items.get_def(c)):
				st = s
				id = c
	t.check(id != &"", "集市有货")
	var one := Market.buy_listed(m, f.market(), f.items, st, id)
	t.eq(Market.buy_listed_n(m, f.market(), f.items, st, id, 2), 2, "一次买两件")
	t.eq(m.stall.fresh.size(), 3, "三件都记着")
	m.warehouse.remove(one.uid)
	t.check(m.stall.grid.try_add(one), "摆得上")
	t.eq(_again(f).stall.fresh, m.stall.fresh, "读档还记着")
	m.stall.next.assign([Stall.RAGS])
	m.stall.after_run(m, "x", RATIO)
	t.eq([m.stall.last[0]["got"], m.stall.fresh], [[], []], "没人要；过了这一趟就不算刚买的")
	t.eq(_visit(f, Stall.RAGS)[0], [one.uid], "下一趟卖掉")
	_bye(f)


static func run_closed(t: TestCase) -> void:
	t.begin("STALL-01 · 撤离不到五次没有桌子，存档不变；不摆摊，出征一趟营地别的都不变；坏存档照样打得开")
	var f := _flow("closed")
	var m := f.meta
	m.extractions = 4
	m.stall.ensure(m)
	t.eq(m.stall.after_run(m, "a", RATIO), Vector2i.ZERO, "没有客人")
	t.check(not f.stall_open() and not m.to_dict().has("stall"), "不写存档")
	m.extractions = 5
	t.check(f.stall_open(), "第五次")
	var before := m.to_dict()
	m.stall.ensure(m)
	t.eq(m.stall.after_run(m, "b", RATIO), Vector2i.ZERO, "桌子空着")
	var after := m.to_dict()
	t.check(after.has("stall"), "记着客人")
	after.erase("stall")
	t.eq(JSON.stringify(after), JSON.stringify(before), "别的一样不差")
	for bad: Variant in [null, 3, [], {"next": "x", "grid": 1, "fresh": {}, "last": [4]}, {"next": ["cook"], "last": [{"who": "nobody"}]}]:
		var s := Stall.from_dict(bad, f.items)
		t.check(s.untouched(), "坏存档：%s" % str(bad))
	_bye(f)


static func run_settle(t: TestCase) -> void:
	t.begin("STALL-01 · 真从结算走一遍：钱进账、东西没了、存档里也是；同一局结算两次只卖一次")
	var f := _flow("settle")
	var m := f.meta
	m.stall.ensure(m)
	m.stall.next.assign([Stall.RAGS, Stall.CHILD, Stall.WALKER])
	_lay(f, &"bandage", 0, 3)
	_lay(f, &"longsword", 2, 0)
	var told := m.stall.visits(m, f.sell_ratio())
	var sum := 0
	for v in told:
		sum += int(v["pay"])
	NodeTrial.enter(f, {"kind": "rest"})
	m = f.meta
	t.eq(m.stall.grid.item_count(), 2, "出征：桌上的还在")
	f.run.travel.clock.total = maxi(1, f.run.travel.clock.total)
	f.run.fail(&"abandoned")
	if f.result == null:
		f._settle_run()
	t.check(f.formal_run(), "算一次出征")
	t.eq([m.stall.grid.item_count(), f.stall_sold], [0, Vector2i(2, sum)], "两件都卖了")
	var funds := m.funds
	var disk := MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
	t.eq([disk.funds, disk.stall.grid.item_count(), disk.stall.next], [funds, 0, m.stall.next], "和结算一起落了盘")
	f._settle_run()
	f._settled = false
	f.result = null
	f._settle_run()
	t.eq(m.funds, funds, "再结算一次：不多卖")
	_bye(f)


static func run_economy(t: TestCase) -> void:
	t.begin("STALL-01 · 来回倒卖不赚：集市买来的，出价最高的客人也给不到本钱")
	var f := _flow("eco")
	var rules := f.market()
	var bad: Array[String] = []
	for id in f.items.ids():
		var def := f.items.get_def(id)
		if Stall.why_not_kind(def) != "":
			continue
		var inst := ItemInstance.create(def, 0)
		var most := maxi(Stall.pay(inst, Stall.PAY_JUDGE, f.sell_ratio()), Stall.pay(inst, Stall.PAY * (1.0 + Stall.COOK_MOST), f.sell_ratio()))
		if most > Market.price_of(rules, def):
			bad.append("%s %d>%d" % [id, most, Market.price_of(rules, def)])
	t.eq(bad, [] as Array[String], "没有一件赚")
	var inp := EconomyCheck.from_disk(f.items)
	inp.sell_ratio = f.sell_ratio() * Stall.PAY
	t.check(EconomyCheck.run(inp)["ok"], "买料、打、照平常价卖：回不了本")
	inp.sell_ratio = f.sell_ratio() * Stall.PAY * (1.0 + Stall.COOK_MOST)
	inp.recipes = inp.recipes.filter(func(r: SmithRecipeDef) -> bool: return not ItemStory.tracks(f.items.get_def(r.output)))
	t.check(EconomyCheck.run(inp)["ok"], "不是装备的，照最高价也回不了本")
	var sword := _lay(f, &"longsword", 0, 0)
	ItemStory.begin(sword, ItemStory.FORGE)
	t.eq(f.meta.stall.choose(f.meta, Stall.JUDGE, RATIO)["pay"], _worth(sword, 1.1), "自己打的装备，识货的只给平常价")
	_bye(f)


## AGAIN-01：同一样摆法带着出征三次才有【照上回】；缺的空着，别的不挡就不动；当天买的、锁着的、武器不拿来凑；读档还在；存不上原样放回
static func run_again(t: TestCase) -> void:
	t.begin("AGAIN-01 · 小摊照上回摆")
	var f := _flow("again")
	var s := f.meta.stall
	for k in 3:
		t.check(not AgainDesk.open(f, SameAgain.STALL), "第 %d 次以前没有" % (k + 1))
		_lay(f, &"bandage", 0, 0)
		_lay(f, &"iron_ore", 2, 1)
		_lay(f, &"longsword", 4, 0)
		s.after_run(f.meta, "again%d" % k, RATIO)
		for it: ItemInstance in s.grid.items():
			s.grid.remove(it.uid)
	t.check(AgainDesk.open(f, SameAgain.STALL), "三次以后有了")
	var cells := AgainDesk.cells(f, SameAgain.STALL)
	t.eq(cells.map(func(c: Dictionary) -> String: return c["id"]), ["bandage", "iron_ore"], "长剑不记")
	t.eq(MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, GameFlow.load_meta_rules()).same, f.meta.same, "读档还记得")
	var ore := _put(f, &"iron_ore")
	var fresh := _put(f, &"bandage")
	s.note_bought(fresh.uid)
	var stick := _lay(f, &"wooden_stick", 0, 0)
	var p := AgainDesk.plan(f, SameAgain.STALL)
	t.eq([p["miss"], p["fill"]], [1, {}], "绷带是当天买的，算缺；不出【补齐】")
	t.check(f.stall_again(), "照着摆")
	t.check(s.grid.has_item(ore.uid) and ore.origin == Vector2i(2, 1) and s.grid.has_item(stick.uid), "矿石回到老位置，木棍不挡就不动")
	t.eq(s.gaps_of(cells).size(), 1, "绷带那格还空着")
	s.fresh.clear()
	t.check(f.stall_again() and s.gaps_of(cells).is_empty(), "绷带能卖了：补上")
	t.check(not s.grid.has_item(stick.uid) and f.meta.warehouse.has_item(stick.uid), "挡着的木棍收回仓库")
	_bye(f)


static func run_again_unsaved(t: TestCase) -> void:
	t.begin("AGAIN-01 · 小摊：存不上，每件原样放回")
	var f := _flow("again_unsaved")
	var s := f.meta.stall
	for k in 3:
		SameAgain.note_stall(f.meta.same, [{"id": "iron_ore", "x": 2, "y": 1, "rot": 0}])
	var ore := _put(f, &"iron_ore")
	var stick := _lay(f, &"wooden_stick", 2, 0)
	var page := f.meta.warehouse.page_of(ore.uid)
	var spot := [page, ore.origin, stick.origin]
	var path := f.meta_path
	f.meta_path = "user://no_such_dir/x/meta.json"
	t.check(not f.stall_again(), "没成")
	f.meta_path = path
	t.eq([f.meta.warehouse.page_of(ore.uid), ore.origin, stick.origin, s.grid.item_count()], spot + [1], "都在原处")
	_bye(f)
