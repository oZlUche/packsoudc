## STALL-01 门口的小摊（docs/plans/2026-12-24-little-stall.md）：定价和卖出的机会、读档不重抽、旧存档、不能摆的、经济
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


static func _again(f: GameFlow) -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta_rules, f.tech_defs)


static func run_price(t: TestCase) -> void:
	t.begin("STALL-01 · 定价：收购价到集市价，越高越难卖；同一种记得上次的；自己打的最多加一成")
	var f := _flow("price")
	var s := f.meta.stall
	var sword := _lay(f, &"longsword", 0, 0)
	var low := Stall.base_of(sword, RATIO)
	var top := Stall.most_of(sword, RATIO)
	t.eq([low, top], [MetaState.sell_price_of(sword, RATIO), Market.price_of(f.market(), sword.def)], "两头")
	t.eq(s.ask_of(sword, RATIO), low + roundi((top - low) * Stall.START), "没定过：收购价往上两成")
	var before := 1.0
	for ask in range(low, top + 1, Stall.step_of(sword, RATIO)):
		var now := Stall.chance(sword, ask, RATIO)
		t.check(now < before, "%d 金 %.2f" % [ask, now])
		before = now
	t.eq([snappedf(Stall.chance(sword, low, RATIO), 0.01), snappedf(Stall.chance(sword, top, RATIO), 0.01)], [0.9, 0.08], "两头的机会")
	s.set_ask(sword, 1, RATIO)
	t.eq(s.ask_of(sword, RATIO), low, "不低于收购价")
	s.set_ask(sword, top * 9, RATIO)
	t.eq(s.ask_of(sword, RATIO), top, "不高过集市价")
	var twin := _lay(f, &"longsword", 2, 0)
	t.eq(s.ask_of(twin, RATIO), top, "再摆一把：照上次的价")
	var back := _again(f).stall
	t.eq([back.ask_of(back.grid.get_item(sword.uid), RATIO), back.habit], [top, s.habit], "读档还在")
	ItemStory.begin(sword, ItemStory.FORGE)
	t.eq(s.ask_of(sword, RATIO), floori(low * 1.1 + 0.0001), "自己打的")
	_bye(f)


static func run_sell(t: TestCase) -> void:
	t.begin("STALL-01 · 每趟每件掷一次：卖出的多少和写的机会对得上，钱和东西对得上，读档重来一样")
	var f := _flow("sell")
	var m := f.meta
	var s := m.stall
	for at: float in [0.0, 0.5, 1.0]:
		var sold := 0
		var odds := 0.0
		for n in 60:
			for x in 5:
				var inst := _lay(f, &"bandage", x, 0)
				s.set_ask(inst, roundi(lerpf(Stall.base_of(inst, RATIO), Stall.most_of(inst, RATIO), at)), RATIO)
				odds += Stall.chance(inst, s.ask_of(inst, RATIO), RATIO) / 300.0
			var loaded := _again(f) if n < 3 else null
			var funds := m.funds
			var sum := s.after_run(m, "run-%s-%d" % [at, n], RATIO)
			t.eq([m.funds - funds, 5 - s.grid.item_count(), s.last.size()], [sum.y, sum.x, sum.x], "对账")
			if loaded != null:
				t.eq([loaded.stall.after_run(loaded, "run-%s-%d" % [at, n], RATIO), loaded.stall.last], [sum, s.last], "读档重来一样")
			sold += sum.x
			s.grid.clear()
		t.check(absf(sold / 300.0 - odds) < 0.1, "标在 %s：卖了 %d / 300，写的 %.2f" % [at, sold, odds])
	_bye(f)


static func run_old_save(t: TestCase) -> void:
	t.begin("STALL-01 · 旧存档：桌上的东西一件不少、位置不动，照样能卖能收")
	var f := _flow("old")
	var a := _lay(f, &"longsword", 0, 0)
	var b := _lay(f, &"bandage", 4, 3)
	var d := f.meta.to_dict()
	d["stall"] = {"grid": f.meta.stall.grid.to_dict(), "next": ["cook", "rags", "child"], "fresh": [b.uid], "last": [{"who": "cook", "got": ["honey_jar"], "pay": 9}]}
	var m := MetaState.from_dict(JSON.parse_string(JSON.stringify(d)), f.items, f.meta_rules, f.tech_defs)
	t.eq(m.stall.grid.items().map(func(i: ItemInstance) -> Array: return [i.uid, i.origin]), [[a.uid, Vector2i(0, 0)], [b.uid, Vector2i(4, 3)]], "都在原处")
	t.eq(m.stall.last, [] as Array[Dictionary], "以前的客人不留")
	var got := m.stall.grid.get_item(a.uid)
	t.check(m.stall.ask_of(got, RATIO) > Stall.base_of(got, RATIO), "有价")
	t.check(InventoryService.transfer_auto(m.stall.grid, a.uid, m.warehouse), "收得回")
	_bye(f)


static func run_limits(t: TestCase) -> void:
	t.begin("STALL-01 · 不能摆的：锁着、收藏、传说以上、包；摆上去再锁的不卖；东西算进仓外的账")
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
	t.check(not m.stall.grid.accepts(f.items.get_def(&"rescue_pack_2")), "包")
	var laid := _lay(f, &"bandage", 0, 3)
	m.stall.set_ask(laid, 1, RATIO)
	laid.set_locked(true)
	for n in 20:
		m.stall.after_run(m, "locked%d" % n, RATIO)
	t.check(m.stall.grid.has_item(laid.uid), "锁着的不卖")
	t.eq(m.uid_count(laid.uid), 1, "桌上的也算一件")
	var back := _again(f)
	t.check(back.allocate_uid() > laid.uid, "读档后编号不撞")
	t.eq(back.stall.grid.get_item(laid.uid).origin, Vector2i(0, 3), "读档：还在原处")
	_bye(f)


static func run_closed(t: TestCase) -> void:
	t.begin("STALL-01 · 撤离不到五次没有桌子；不摆摊，存档一样不差；坏存档照样打得开")
	var f := _flow("closed")
	var m := f.meta
	m.extractions = 4
	t.eq(m.stall.after_run(m, "a", RATIO), Vector2i.ZERO, "没开")
	t.check(not f.stall_open(), "四次")
	m.extractions = 5
	t.check(f.stall_open(), "第五次")
	var before := JSON.stringify(m.to_dict())
	t.eq(m.stall.after_run(m, "b", RATIO), Vector2i.ZERO, "桌子空着")
	t.eq(JSON.stringify(m.to_dict()), before, "一样不差")
	for bad: Variant in [null, 3, [], {"grid": 1, "asks": [], "habit": 2, "last": [4]}, {"asks": {"7": 3}, "last": [{"who": "nobody"}]}]:
		t.check(Stall.from_dict(bad, f.items).untouched(), "坏存档：%s" % str(bad))
	_bye(f)


static func run_settle(t: TestCase) -> void:
	t.begin("STALL-01 · 真从结算走一遍：钱进账、东西没了、存档里也是；同一局结算两次只卖一次")
	var f := _flow("settle")
	for x in 5:
		for y in 4:
			f.meta.stall.set_ask(_lay(f, &"bandage", x, y), 1, f.sell_ratio())
	NodeTrial.enter(f, {"kind": "rest"})
	var m := f.meta
	t.eq(m.stall.grid.item_count(), 20, "出征：桌上的还在")
	f.run.travel.clock.total = maxi(1, f.run.travel.clock.total)
	f.run.fail(&"abandoned")
	if f.result == null:
		f._settle_run()
	t.check(f.formal_run(), "算一次出征")
	t.check(f.stall_sold.x > 0 and f.stall_sold.y > 0, "卖了 %s" % f.stall_sold)
	t.eq(m.stall.grid.item_count(), 20 - f.stall_sold.x, "卖掉的没了")
	var funds := m.funds
	var left := m.stall.grid.item_count()
	var disk := MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
	t.eq([disk.funds, disk.stall.grid.item_count(), disk.stall.last], [funds, left, m.stall.last], "和结算一起落了盘")
	f._settle_run()
	f._settled = false
	f.result = null
	f._settle_run()
	t.eq([m.funds, m.stall.grid.item_count()], [funds, left], "再结算一次：不多卖")
	_bye(f)


static func run_economy(t: TestCase) -> void:
	t.begin("STALL-01 · 来回倒卖不赚：标到顶也不高过集市价；买料、打、照最高价卖回不了本")
	var f := _flow("eco")
	var bad: Array[String] = []
	for id in f.items.ids():
		var def := f.items.get_def(id)
		if Stall.why_not_kind(def) == "":
			var most := Stall.most_of(ItemInstance.create(def, 0), f.sell_ratio())
			if most > Market.price_of(f.market(), def):
				bad.append("%s %d>%d" % [id, most, Market.price_of(f.market(), def)])
	t.eq(bad, [] as Array[String], "没有一件赚")
	var inp := EconomyCheck.from_disk(f.items)
	inp.sell_ratio = f.sell_ratio() * Stall.FORGED_MOST
	t.check(EconomyCheck.run(inp)["ok"], "自己打的装备")
	_bye(f)


## AGAIN-01：同一样摆法带着出征三次才有【照上回】；缺的空着，别的不挡就不动；锁着的、武器不拿来凑；读档还在；存不上原样放回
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
	var stick := _lay(f, &"wooden_stick", 0, 0)
	var p := AgainDesk.plan(f, SameAgain.STALL)
	t.eq([p["miss"], p["fill"]], [1, {}], "缺一卷绷带；不出【补齐】")
	t.check(f.stall_again(), "照着摆")
	t.check(s.grid.has_item(ore.uid) and ore.origin == Vector2i(2, 1) and s.grid.has_item(stick.uid), "矿石回到老位置，木棍不挡就不动")
	t.eq(s.gaps_of(cells).size(), 1, "绷带那格还空着")
	_put(f, &"bandage")
	t.check(f.stall_again() and s.gaps_of(cells).is_empty(), "有绷带了：补上")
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
