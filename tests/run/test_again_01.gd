## AGAIN-01（docs/plans/2026-12-24-same-as-last-time.md）：【照上回】的规则 —— 做满三次才出；料齐、料缺、价变、仓库满各走一次，
## 价钱和手动做一样；读档还记得；存不上整份退回；装备、独一的不进；点击数对照
extends RefCounted

const T := preload("res://tests/meta/test_brew_01.gd")
const T355 := preload("res://tests/meta/test_canteen_355.gd")
const BASKET := {&"iron_ore": 3, &"hardwood_plank": 2, &"sour_wheat": 2, &"copper_ingot": 1}
const SMELT := &"smith_silver_ingot"


static func _flow() -> GameFlow:
	var f := T._flow()
	f.meta.funds = 5000
	f.meta.tech_levels["market"] = 3
	f.derive_techs()
	f.smith_recipes = SmithRecipeDef.load_all()
	return f


static func _goods(f: GameFlow, id: StringName, n: int) -> void:
	for k in n:
		var it := T355._inst(f.items, id, f.meta.allocate_uid())
		assert(f.meta.warehouse.try_add(it, true))


## 手动买一篮；返回花了多少
static func _shop(f: GameFlow, basket: Dictionary = BASKET) -> int:
	var had := f.meta.funds
	for id: StringName in basket:
		assert(f.buy_listed_n(AgainDesk.stall_of(f, id).id, id, basket[id]) == basket[id])
	return had - f.meta.funds


static func _forge(f: GameFlow, n: int) -> void:
	for k in n:
		_goods(f, &"silver_ore", 2)
		var why := f.forge(SMELT)
		assert(why == "", why)


static func _plan(f: GameFlow, place: StringName) -> Dictionary:
	return AgainDesk.plan(f, place)


## 塞满仓库
static func _stuff(f: GameFlow) -> void:
	for id: StringName in [&"wooden_stick", &"iron_ore", &"sour_wheat"]:
		while f.meta.warehouse.try_add(T355._inst(f.items, id, f.meta.allocate_uid()), true):
			pass


static func _face(f: GameFlow) -> String:
	return RegEx.create_from_string("\"(place_seq|next_uid)\":\\d+").sub(JSON.stringify(f.meta.to_dict()), "", true)


static func _reload(f: GameFlow) -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, GameFlow.load_meta_rules())


static func run_brew(t: TestCase) -> void:
	t.begin("AGAIN-01 · 酿桶：同一样摆法封满三次才出；开桶以后按上回摆好；料缺摆上有的，缺的留影、补齐照现价")
	var f := _flow()
	var b := f.meta.canteen.barrel
	t.check(not f.meta.to_dict().has("same"), "没做过不写存档")
	for k in 3:
		t.check(not AgainDesk.open(f, SameAgain.BREW), "第 %d 次以前没有" % (k + 1))
		T._lay(f, T.MIX[&"berry_wine"])
		t.eq(f.brew(&"seal")["why"], "", "封")
		if k < 2:
			f.brew(&"open")
	t.check(AgainDesk.open(f, SameAgain.BREW), "第三次封好就有了")
	t.eq(f.brew(&"again")["why"], BrewBarrel.WHY_SEALED, "还封着：摆不了")
	f.brew(&"open")
	T355.give(f, T.F, 4)
	T355.give(f, T.V, 2)
	t.eq([_plan(f, SameAgain.BREW)["miss"], _plan(f, SameAgain.BREW)["fill"]], [0, {}], "料齐")
	t.eq(f.brew(&"again")["why"], "", "摆好")
	t.eq([BrewBarrel.judge(b.grid), b.grid.item_count(), b.is_sealed(), b.gaps_of(AgainDesk.cells(f, SameAgain.BREW))], [&"berry_wine", 6, false, []], "和上回一样，没替玩家封")
	f.brew(&"seal")
	f.brew(&"open")
	T355.give(f, T.F, 2)
	T355.give(f, T.V, 2)
	var p := _plan(f, SameAgain.BREW)
	t.eq([p["miss"], p["fill"]], [2, {T.F: 2}], "少两份，粮铺有卖")
	f.brew(&"again")
	t.eq([b.grid.item_count(), b.gaps_of(AgainDesk.cells(f, SameAgain.BREW)).size()], [4, 2], "有的照样摆上，缺两格")
	p = _plan(f, SameAgain.BREW)
	var had := f.meta.funds
	t.eq(AgainDesk.fill(f, SameAgain.BREW, p["key"]), "", "补齐")
	t.eq([had - f.meta.funds, p["fill_cost"]], [2 * Market.price_of(f.market(), f.items.get_def(T.F)), 2 * Market.price_of(f.market(), f.items.get_def(T.F))], "和在粮铺买一样的价")
	f.brew(&"again")
	t.eq(BrewBarrel.judge(b.grid), &"berry_wine", "补完就齐")
	T._lay(f, T.MIX[&"mushroom_brew"])
	f.brew(&"seal")
	t.check(not AgainDesk.open(f, SameAgain.BREW), "换了做法，从头数")
	T.Support.cleanup(T.PREFIX)


static func run_brew_save_fail(t: TestCase) -> void:
	t.begin("AGAIN-01 · 存不上：摆好、补齐、照打、照买都整份退回，次数也不多记")
	var f := _flow()
	for k in 3:
		T._lay(f, T.MIX[&"berry_wine"])
		f.brew(&"seal")
		f.brew(&"open")
		_shop(f)
		_forge(f, 1)
		T._trips(f, 1)
	T355.give(f, T.F, 3)
	T355.give(f, T.V, 2)
	_goods(f, &"silver_ore", 2)
	f.save_meta()
	var before := _face(f)
	var wall := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	DirAccess.make_dir_recursive_absolute(wall)
	t.eq(f.brew(&"again")["why"], BrewBarrel.WHY_SAVE, "摆不成")
	t.eq(_face(f), before, "照旧")
	t.eq(AgainDesk.fill(f, SameAgain.BREW, _plan(f, SameAgain.BREW)["key"]), UiText.t("brew.why_save"), "补不成")
	t.eq(_face(f), before, "钱没花")
	for place: StringName in [SameAgain.FORGE, SameAgain.MARKET]:
		t.eq([_plan(f, place)["why"], AgainDesk.go(f, place, _plan(f, place)["key"])], ["", UiText.t("brew.why_save")], "%s" % place)
		t.eq(_face(f), before, "照旧")
	DirAccess.remove_absolute(wall)
	T.Support.cleanup(T.PREFIX)


static func run_pot(t: TestCase) -> void:
	t.begin("AGAIN-01 · 食堂：出发吃的那一锅记次数，摆法用原来的上次记录；开过饭不出")
	var f := _flow()
	var c := f.meta.canteen
	for k in 3:
		t.check(not AgainDesk.open(f, SameAgain.POT), "第 %d 次以前没有" % (k + 1))
		T355.give(f, T.F, 1)
		T355.give(f, T.V, 1)
		c.load_cells([{"id": "wild_berry", "x": 0, "y": 0, "rot": 0}, {"id": "wild_scallion", "x": 1, "y": 0, "rot": 0}])
		if k == 0:
			t.check(f.begin(TestSupport.load_content("free_mode").chapter, null, 7) != null, "真出发一趟")
			f.run = null
		else:
			c.record_eaten()
			SameAgain.note_pot(f.meta.same, c.last["cells"])
			c.cook_off()
	t.eq((f.meta.same["pot"] as Dictionary).keys(), ["n", "sig"], "只记次数，不再记一份摆法")
	t.check(AgainDesk.open(f, SameAgain.POT), "三次以后有了")
	T355.give(f, T.F, 1)
	t.check(f.canteen_again(), "摆")
	var p := _plan(f, SameAgain.POT)
	t.eq([c.food_count(), p["miss"], p["fill"], c.gaps_of(AgainDesk.cells(f, SameAgain.POT)).size(), c.eaten], [1, 1, {T.V: 1}, 1, false], "有的摆上，差一份，没替玩家开饭")
	t.eq(AgainDesk.fill(f, SameAgain.POT, p["key"]), "", "补齐")
	f.canteen_again()
	t.eq([c.food_count(), _plan(f, SameAgain.POT)["miss"]], [2, 0], "齐了")
	f.canteen_eat()
	t.check(not AgainDesk.open(f, SameAgain.POT) and not f.canteen_again(), "开过饭：不能再换")
	c.eaten = false
	c.last = {}
	t.check(not AgainDesk.open(f, SameAgain.POT), "上一趟没吃：没得照")
	T.Support.cleanup(T.PREFIX)


static func run_forge(t: TestCase) -> void:
	t.begin("AGAIN-01 · 铁匠铺：上一趟打几件就照打几件；工钱、用料和手动一样；料缺不打，补得上的写价")
	var f := _flow()
	_forge(f, 2)
	T._trips(f, 1)
	t.check(not AgainDesk.open(f, SameAgain.FORGE), "两件还没有")
	_forge(f, 3)
	T._trips(f, 1)
	_goods(f, &"silver_ore", 6)
	var p := _plan(f, SameAgain.FORGE)
	t.eq([p["count"], p["why"], p["miss"], p["cost"], p["rows"]], [3, "", 0, 60, [{"id": &"silver_ore", "n": 6, "miss": 0}]], "上趟三件")
	var had := f.meta.funds
	t.eq(T._have(f, &"silver_ingot"), 5, "看报价不动东西")
	t.eq(AgainDesk.go(f, SameAgain.FORGE, p["key"]), "", "照打")
	t.eq([had - f.meta.funds, T._have(f, &"silver_ingot"), T._have(f, &"silver_ore")], [60, 8, 0], "三件、六块矿、六十")
	t.eq(AgainDesk.go(f, SameAgain.FORGE, p["key"]), UiText.t("same.changed"), "同一份报价只成交一次")
	p = _plan(f, SameAgain.FORGE)
	t.check(p["why"] != "" and p["miss"] > 0, "没料：差 %d 份" % p["miss"])
	had = f.meta.funds
	t.check(AgainDesk.go(f, SameAgain.FORGE, p["key"]) != "" and f.meta.funds == had, "不打不扣")
	t.eq(p["fill"], {}, "这一级集市不卖银矿石：不出【补齐】")
	_goods(f, &"silver_ore", 6)
	f.meta.funds = 59
	t.eq(_plan(f, SameAgain.FORGE)["why"], UiText.t("smithy.no_funds"), "钱不够三件的工钱：一件也不打")
	f.meta.funds = 5000
	_goods(f, &"flint", 3)
	_goods(f, &"seasoned_timber", 3)
	for k in 3:
		t.eq(f.forge(&"smith_gravel_arrows"), "", "打箭")
	p = _plan(f, SameAgain.FORGE)
	var flint := Market.price_of(f.market(), f.items.get_def(&"flint")) + Market.price_of(f.market(), f.items.get_def(&"seasoned_timber"))
	t.eq([p["fill"], p["fill_cost"], p["miss"]], [{&"flint": 1, &"seasoned_timber": 1}, flint, 2], "差两份，补齐写明价钱")
	had = f.meta.funds
	t.eq([AgainDesk.fill(f, SameAgain.FORGE, p["key"]), had - f.meta.funds, _plan(f, SameAgain.FORGE)["why"]], ["", flint, ""], "补完就能打")
	for it: ItemInstance in f.meta.warehouse.items():
		f.meta.warehouse.remove(it.uid)
	for k in 3:
		SameAgain.note_forge(f.meta.same, &"smith_lightning_rod", {}, BrewBarrel.now(f.meta))
	_goods(f, &"struck_timber", 1)
	p = _plan(f, SameAgain.FORGE)
	t.check(p["miss"] == 1 and (p["fill"] as Dictionary).size() == 1 and p["fill_why"] == "", "材料格缺一份：挑集市里合格的最便宜的 %s" % [p["fill"]])
	t.eq([AgainDesk.fill(f, SameAgain.FORGE, p["key"]), _plan(f, SameAgain.FORGE)["why"]], ["", ""], "补上就能打")
	for id: StringName in [&"longsword", &"round_shield", &"leather_armor", &"swift_darts", &"rope_gloves"]:
		t.check(not SameAgain.forgeable(f.items.get_def(id)), "%s 不进" % id)
	T.Support.cleanup(T.PREFIX)


static func run_market(t: TestCase) -> void:
	t.begin("AGAIN-01 · 集市：一趟买的算一篮，三篮一样就出；按现价，价变了先再给看一眼；钱、仓库只够几件就写差几份")
	var f := _flow()
	for k in 3:
		t.check(not AgainDesk.open(f, SameAgain.MARKET), "第 %d 篮以前没有" % (k + 1))
		_shop(f)
		f.buy_listed(&"arms", Market.catalogue(f.market(), f.items, Market.stall(&"arms"), 3)[0])
		T._trips(f, 1)
	var by_hand := _shop(_flow())
	var p := _plan(f, SameAgain.MARKET)
	t.eq([p["miss"], p["cost"], (p["rows"] as Array).map(func(r: Dictionary) -> StringName: return r["id"])], [0, by_hand, BASKET.keys()], "同样的几样、和手动买一样的价；武器不进")
	var had := f.meta.funds
	var rules := f.market()
	var was := rules.price_mult
	rules.price_mult = was * 2.0
	t.eq([AgainDesk.go(f, SameAgain.MARKET, p["key"]), f.meta.funds], [UiText.t("same.changed"), had], "价钱变了：先不买")
	t.check(_plan(f, SameAgain.MARKET)["cost"] > by_hand, "报新价")
	rules.price_mult = was
	t.eq([AgainDesk.go(f, SameAgain.MARKET, p["key"]), had - f.meta.funds], ["", by_hand], "买了，一分不差")
	T._trips(f, 1)
	f.meta.funds = Market.price_of(rules, f.items.get_def(&"iron_ore")) * 2
	p = _plan(f, SameAgain.MARKET)
	t.check(p["miss"] > 0 and p["cost"] <= f.meta.funds, "钱只够几件：差 %d 份" % p["miss"])
	t.eq(AgainDesk.go(f, SameAgain.MARKET, p["key"]), "", "买够得着的")
	t.check(f.meta.funds >= 0, "没花超")
	T._trips(f, 1)
	f.meta.funds = 5000
	t.eq(_plan(f, SameAgain.MARKET)["rows"].size(), BASKET.size(), "上回没买齐，那一篮还是原来那几样")
	_stuff(f)
	p = _plan(f, SameAgain.MARKET)
	t.eq([p["why"], p["cost"]], [UiText.t("market.full"), 0], "仓库满")
	had = f.meta.funds
	t.check(AgainDesk.go(f, SameAgain.MARKET, p["key"]) != "" and f.meta.funds == had, "一件不买、一分不花")
	f.meta.warehouse.remove((f.meta.warehouse.items().filter(func(it: ItemInstance) -> bool: return it.def.id == &"iron_ore")[0] as ItemInstance).uid)
	p = _plan(f, SameAgain.MARKET)
	t.eq([AgainDesk.go(f, SameAgain.MARKET, p["key"]), had - f.meta.funds, int(p["cost"]) > 0], ["", p["cost"], true], "空出一格就买放得下的，只付那几件的钱")
	T.Support.cleanup(T.PREFIX)


static func run_reload(t: TestCase) -> void:
	t.begin("AGAIN-01 · 读档还记得；坏的、不认得的不收")
	var f := _flow()
	for k in 3:
		_shop(f)
		_forge(f, 2)
		T._lay(f, T.MIX[&"honey_mead"])
		f.brew(&"seal")
		f.brew(&"open")
		T._trips(f, 1)
	var m := _reload(f)
	t.eq(m.same, f.meta.same, "逐项一样")
	for place: StringName in [SameAgain.BREW, SameAgain.FORGE, SameAgain.MARKET]:
		t.check(SameAgain.ready(m.same, place, BrewBarrel.now(m)), "%s 还在" % place)
	t.eq(SameAgain.from_save({"brew": 3, "pot": {"n": -1}, "x": {}, "market": {"n": 4, "done": {"iron_ore": 0}}}),
		{"market": {"n": 4, "stay": 0, "done": {}, "now": {}, "again": false}}, "坏的不收")
	t.eq(SameAgain.from_save(null), {}, "老存档没有")
	T.Support.cleanup(T.PREFIX)


## 一步算一下：摆一件、点一颗键都算一下。手动那一列照现在的页面数
static func run_clicks(t: TestCase) -> void:
	t.begin("AGAIN-01 · 点击数：四样各连做十趟，少六成以上")
	var by_hand := {"酿桶": 6 + 1 + 1, "食堂": 6 + 1, "铁匠铺": 2 + 3 * 2, "集市": 2 + BASKET.size() * 3}     # 摆六件 + 封 + 开；摆六件 + 开饭；翻类、点开 + 三件各（打造、选料确认）；翻两个摊 + 每样（双击、拖数量、买下）
	var again := {"酿桶": 1 + 1 + 1, "食堂": 1 + 1, "铁匠铺": 2, "集市": 2}
	var sums := [0, 0]
	for k: String in by_hand:
		sums[0] += by_hand[k] * 10
		sums[1] += again[k] * 10
		t.check(again[k] * 10 <= by_hand[k] * 4, "%s 十趟 %d 下 → %d 下" % [k, by_hand[k] * 10, again[k] * 10])
	t.check(sums[1] * 10 <= sums[0] * 4, "合计 %d → %d" % sums)
