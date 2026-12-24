## SHOP-KIND-01 三种怪店：四分之一的机会、没换的店逐种子不变、教学和固定地图没有；论斤的取整与收购上限；
## 整板放得下才买得了、放好能分开；猜价的高、等于、低；读档不重抽；划算程度和转手；画面上走一遍
extends RefCounted

const PREFIX := "user://shop_kind_01"
const N := 2000


static func _flow(shop: String, coins := 5000, items := "shortsword") -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	NodeTrial.enter(f, {"kind": "shop", "shop": shop, "coins": coins, "items": items})
	return f


static func _rules() -> EconomyRules:
	return SpreadCheck.load_economies().filter(func(r: EconomyRules) -> bool: return r.id == &"standard")[0]


static func _node(seed_: int, kind := &"") -> MapNode:
	var n := MapNode.new()
	n.id = 7
	n.type = &"shop"
	n.content_seed = seed_
	if kind != &"":
		n.content[OddShop.KEY] = String(kind)
	return n


## 一家不在图上的店；你的背包是一块 [param size] 的空棋盘
static func _shop(c: TestSupport.Content, kind: StringName, seed_ := 1, coins := 5000, size := Vector2i(8, 6)) -> ShopSession:
	var s := ShopSession.new(_node(seed_, kind), _rules(), c.items, Wallet.new(coins), 0.5)
	s.home_board = GridInventory.new(size, 1, false)
	s.home_ground = ItemStash.new()
	return s


static func run_chance(t: TestCase) -> void:
	t.begin("SHOP-KIND-01 · 四分之一的机会换成怪店，三种一样多；没换的店开出来和原来一样")
	var got := {}
	for i in N:
		var k := OddShop.roll(_node(hash([i, "shop_kind"])))
		got[k] = int(got.get(k, 0)) + 1
	var odd := N - int(got[&""])
	t.check(absf(odd / float(N) - 0.25) < 0.03, "%d 次里换了 %d 次，约四分之一" % [N, odd])
	for k in OddShop.ALL:
		t.check(absf(int(got.get(k, 0)) / float(odd) - 1.0 / 3.0) < 0.07, "%s 占三分之一左右（%d）" % [k, int(got.get(k, 0))])
	var c := TestSupport.load_content()
	var plain := ShopSession.new(_node(5), _rules(), c.items, Wallet.new(0), 0.5)
	t.eq(plain.odd, &"", "没写的就是普通商店")
	t.check(plain.offers.is_empty() and not plain.node.content["shop"].has("offers") and not plain.node.content["shop"].has("weighed"), "普通商店的存档一个键不多")


static func _start(c: TestSupport.Content, map: String, seed_: int, on := true) -> RunState:
	var r := RunState.start(load("res://data/chapters/%s.tres" % map) as ChapterDef, seed_, c.items, c.enemies, c.sets)
	r.library_enabled = true
	r.odd_shops = on
	r.pick_spawn(r.map.entry_ids[0])
	return r


static func run_place(t: TestCase) -> void:
	t.begin("SHOP-KIND-01 · 正式出发时掷；没掷中的点内容不变，教学没有；走到隔壁看得见店牌")
	var c := TestSupport.load_content()
	var hit := 0
	for map in ["free_mode", "sunken_mine"]:
		for seed_ in [1, 2, 3]:
			var on := _start(c, map, seed_)
			var off := _start(c, map, seed_, false)
			var diff := []
			for id in on.map.node_ids():
				var a := on.map.get_node(id).to_dict()
				var kind := OddShop.of(on.map.get_node(id))
				if kind != &"":
					hit += 1
					t.eq(on.map.get_node(id).type, &"shop", "只换商店")
					(a["content"] as Dictionary).erase(OddShop.KEY)
				if on.map.get_node(id).type == &"shop":
					t.eq(kind, OddShop.roll(on.map.get_node(id)), "是哪种只看这个点自己的种子")
					if JSON.stringify(a) != JSON.stringify(off.map.get_node(id).to_dict()):
						diff.append(id)
			t.eq(diff, [], "%s %d：商店点别的内容都没动" % [map, seed_])
			on.dispose()
			off.dispose()
	var run := _start(c, "free_mode", 1)
	var data := run.to_dict()
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(data)), run.chapter, run.items, run.enemies, run.sets)
	t.check(back.odd_shops, "开关跟着存档走")
	back.dispose()
	run.dispose()
	t.check(hit > 0, "六张图里换了 %d 家" % hit)
	var r := _start(c, "free_mode", 1)
	var shop := r.map.get_node(r.map.node_ids().filter(func(id: int) -> bool: return r.map.get_node(id).type == &"shop")[0])
	shop.content[OddShop.KEY] = "slab"
	t.check(not OddShop.labels(r).has(shop.id), "还远着看不见")
	r.travel.current_id = r.map.neighbors(shop.id)[0]
	t.eq(OddShop.labels(r).get(shop.id, ""), "一板一板的", "走到隔壁，店牌写着是哪种")
	r.chapter = load("res://data/chapters/prologue.tres")
	shop.content = {}
	OddShop.place(r)
	t.check(r.map.node_ids().all(func(id: int) -> bool: return id != shop.id or OddShop.of(shop) == &""), "教学章节不掷")
	r.dispose()


static func run_weigh(t: TestCase) -> void:
	t.begin("SHOP-KIND-01 · 论斤的：每 1 重 14 金，收你的每 1 重 5 金，不到 1 算 1，最多收 20 重；只摆重的")
	var c := TestSupport.load_content()
	var s := _shop(c, OddShop.WEIGH)
	t.eq(s.board.items().size(), 8, "八件货")
	var pool := OddShop.weigh_pool(s.rules, c.items)
	for inst: ItemInstance in s.board.items():
		t.eq(s.tag_price(inst), 14 * maxi(1, ItemWeight.of(inst.def)), "%s 按重量要价" % inst.def.id)
		t.check(pool.has(inst.def), "%s 在重的那一半里" % inst.def.id)
	var light := ItemInstance.create(c.items.get_def(&"small_backpack")) if c.items.get_def(&"small_backpack") != null else null
	if light != null:
		t.eq(ItemWeight.of(light.def), 0, "包不算重")
		t.eq(s.sell_price_of(light.def, light), 5, "不到 1 算 1")
	var sword := c.items.get_def(&"shortsword")
	var each := ItemWeight.of(sword)
	t.eq(s.sell_price_of(sword, ItemInstance.create(sword)), 5 * each, "短剑 %d 重" % each)
	@warning_ignore("integer_division")
	var fit := 20 / each
	var mine: Array[ItemInstance] = []
	for i in fit + 1:
		mine.append(ItemInstance.create(sword))
	for i in fit:
		t.eq(s.refuse_reason(mine[i]), "", "第 %d 把还收" % (i + 1))
		t.check(s.board.try_add(mine[i]), "摆得下")
		s.sync()
	t.eq(s.refuse_reason(mine[fit]), "他最多收 20 重", "再多就不收")
	t.check(s.deal(), "成交")
	t.eq(s.wallet.balance, 5000 + 5 * each * fit, "按重量拿到钱")
	t.eq(s.weighed, each * fit, "记着收了多重")
	var again := ShopSession.new(s.node, s.rules, c.items, s.wallet, 0.5)
	t.eq(again.weighed, each * fit, "离店再来还记着")
	t.eq(again.refuse_reason(mine[fit]), "他最多收 20 重", "照旧不收")
	var bought := s.board.remove(mine[0].uid)
	s.home_board.try_add(bought)
	s.sync()
	t.eq(int(s.taken[bought.uid]), 5 * each, "当场反悔，原价买回")
	t.check(s.deal(), "买回来了")
	t.eq(s.weighed, each * (fit - 1), "名额也还回来")


static func run_slab(t: TestCase) -> void:
	t.begin("SHOP-KIND-01 · 一板一板的：三块板各三到五件，七折；3×3 空着才买得了，位置照旧，放好能分开")
	var c := TestSupport.load_content()
	for seed_ in range(1, 61):
		var many := _shop(c, OddShop.SLAB, seed_)
		for o in many.offers:
			var its: Array = o["board"].items()
			var sum := 0
			for inst: ItemInstance in its:
				sum += ShopSession.price_for(inst.def, many.rules)
			if its.size() < 3 or its.size() > 5 or int(o["price"]) != ceili(sum * 0.7 - 0.000001) \
					or not its.any(func(i: ItemInstance) -> bool: return i.def.rarity >= 2) or not its.any(func(i: ItemInstance) -> bool: return OddShop.unwanted(i.def)):
				t.check(false, "种子 %d 有一块板不合规矩" % seed_)
	var s := _shop(c, OddShop.SLAB)
	t.eq(s.offers.size(), 3, "三块板")
	t.eq(s.board.items().size(), 0, "他的棋盘空着，只用来收你的东西")
	var block := ItemInstance.create(c.items.get_def(&"iron_ore"))
	s.home_board = GridInventory.new(Vector2i(3, 3), 1, false)
	s.home_board.try_add(block)
	t.eq(OddShop.buy_slab(s, 0), "背包里要有一块 3×3 的空位", "占了一格就放不下")
	t.eq(s.wallet.balance, 5000, "没收钱")
	s.home_board.remove(block.uid)
	var slab: GridInventory = s.offers[0]["board"]
	var want := {}
	for inst: ItemInstance in slab.items():
		want[inst.uid] = [inst.origin, inst.rotation]
	var dealt := []
	s.dealt.connect(func(bought: Array, _g: Array, paid: int, _c: int) -> void: dealt.append([bought.size(), paid]))
	t.eq(OddShop.buy_slab(s, 0), "", "腾空了就买得了")
	var got := {}
	for inst: ItemInstance in s.home_board.items():
		got[inst.uid] = [inst.origin, inst.rotation]
	t.eq(got, want, "连位置一起搬过来")
	t.eq(dealt, [[want.size(), int(s.offers[0]["price"])]], "算一笔成交")
	t.eq(s.wallet.balance, 5000 - int(s.offers[0]["price"]), "付了整板的钱")
	t.check(OddShop.buy_slab(s, 0) != "", "一块板只卖一次")
	var one: ItemInstance = s.home_board.items()[0]
	t.check(s.home_board.remove(one.uid) == one and s.home_board.items().size() == want.size() - 1, "放好以后能单独拿走")
	var again := ShopSession.new(s.node, s.rules, c.items, s.wallet, 0.5)
	t.eq(JSON.stringify(OddShop.save(again.offers)), JSON.stringify(OddShop.save(s.offers)), "离店再来，剩下的板原样")
	var poor := _shop(c, OddShop.SLAB, 1, 3)
	t.check(OddShop.buy_slab(poor, 1) != "" and poor.home_board.items().is_empty() and poor.wallet.balance == 3, "钱不够，什么都不动")


static func run_guess(t: TestCase) -> void:
	t.begin("SHOP-KIND-01 · 猜价的：高了、正好都成交，按报的收；低了那件收走；底价六成到八成六，读档不变")
	var c := TestSupport.load_content()
	var s := _shop(c, OddShop.GUESS)
	t.eq(s.offers.size(), 4, "四件货")
	var faces := {}
	for seed_ in range(1, 81):
		for o in _shop(c, OddShop.GUESS, seed_).offers:
			var full := ShopSession.price_for((o["board"].items()[0] as ItemInstance).def, s.rules)
			var low := ceili(full * (0.6 + 0.065 * int(o["face"])) - 0.000001)
			var high := ceili(full * (0.6 + 0.065 * (int(o["face"]) + 1)))
			faces[int(o["face"])] = true
			if int(o["floor"]) < low or int(o["floor"]) > high:
				t.check(false, "种子 %d 的底价和脸对不上" % seed_)
	t.eq(faces.size(), 4, "四种脸都见得到")
	var item0 := s.offers[0]["board"].items()[0] as ItemInstance
	t.check(ItemTooltip.describe(item0).contains("？"), "悬浮窗不写它值多少")
	t.eq(OddShop.bid(s, 0, 0)["why"], "先填一个价", "没填不算报过")
	var floors := s.offers.map(func(o: Dictionary) -> int: return int(o["floor"]))
	t.eq(OddShop.bid(s, 0, floors[0] + 7), {"why": "", "sold": true}, "高了，成交")
	t.eq(s.wallet.balance, 5000 - floors[0] - 7, "按报的收")
	t.check(s.home_board.has_item(item0.uid) and not item0.state.has(OddShop.UNPRICED), "进了背包，价值写回来了")
	t.eq(OddShop.bid(s, 1, floors[1])["sold"], true, "正好等于底价，成交")
	var left := s.wallet.balance
	t.eq(OddShop.bid(s, 2, floors[2] - 1), {"why": "", "sold": false}, "低了一点，不卖")
	t.eq([s.wallet.balance, s.home_board.items().size(), bool(s.offers[2]["gone"])], [left, 2, true], "没收钱，东西收走了")
	t.check(OddShop.bid(s, 2, 9999)["why"] != "", "收走的报不了第二次")
	var again := ShopSession.new(s.node, s.rules, c.items, s.wallet, 0.5)
	t.eq(again.offers.map(func(o: Dictionary) -> Array: return [int(o["floor"]), bool(o["gone"])]),
		s.offers.map(func(o: Dictionary) -> Array: return [int(o["floor"]), bool(o["gone"])]), "底价和收走的都没变")
	s.wallet.balance = 5
	t.check(OddShop.bid(s, 3, 6)["why"] != "" and not bool(s.offers[3]["gone"]), "报得比身上的钱多，不算数")


static func run_worth(t: TestCase) -> void:
	t.begin("SHOP-KIND-01 · 花一样的钱，平均得到普通商店的 0.9～1.25 倍；买来带回营地卖都不赚")
	var c := TestSupport.load_content()
	var value := {}
	var cost := {}
	var back := GameFlow.load_meta_rules().sell_ratio
	var add := func(key: String, v: float, p: float) -> void:
		value[key] = float(value.get(key, 0.0)) + v
		cost[key] = float(cost.get(key, 0.0)) + p
	for seed_ in 300:
		for inst: ItemInstance in _shop(c, OddShop.WEIGH, seed_).board.items():
			add.call("论斤", ItemValue.of(inst.def), OddShop.weigh_price(inst.def))
		for o in _shop(c, OddShop.SLAB, seed_).offers:
			var v := 0.0
			for inst: ItemInstance in o["board"].items():
				v += ItemValue.of(inst.def) * (back if OddShop.unwanted(inst.def) else 1.0)     # 不想要的只算带回去卖的钱
			add.call("整板", v, int(o["price"]))
		for o in _shop(c, OddShop.GUESS, seed_).offers:
			var full := ItemValue.of((o["board"].items()[0] as ItemInstance).def)
			add.call("猜价，一律报九成", full, ceili(full * 0.9))
			add.call("猜价，看得懂脸", full, ceili(full * (0.6 + 0.065 * (int(o["face"]) + 1))))
	for key in value:
		var got := float(value[key]) / float(cost[key])
		t.check(got >= 0.9 and got <= 1.25, "%s：%.2f 倍" % [key, got])
	var inp := SpreadCheck.from_disk(c.items)
	inp.stalls = []
	inp.shelves = []
	inp.buy_back = false
	var out := SpreadCheck.run(inp)
	var odd_rows: Array = out["rows"].filter(func(r: Dictionary) -> bool: return JSON.stringify(r).contains(SpreadCheck.BUY_WEIGH) or JSON.stringify(r).contains(SpreadCheck.BUY_GUESS))
	t.check(odd_rows.size() > 100, "两种买法都进了经济检查（%d 行）" % odd_rows.size())
	t.check(bool(out["ok"]), "没有倒挂也没有等价：%s" % JSON.stringify(out["errors"]).left(300))


static func run_reload(t: TestCase) -> void:
	t.begin("SHOP-KIND-01 · 三种在试用台各走一遍；存档再继续，货、底价、收过的重量都不变")
	for kind in OddShop.ALL:
		var f := _flow(String(kind))
		var shop := f.run.events.current_shop
		t.check(shop != null and shop.odd == kind, "%s 开门" % kind)
		t.check(shop.belt_offers.is_empty() and shop.first_mult == 1.0 and shop.price_mult == 1.0, "不卖随身的，不打折")
		var before := JSON.stringify(shop.node.content["shop"])
		var at := shop.node.id
		f.save()
		f.continue_run()
		t.eq(JSON.stringify(f.run.map.get_node(at).content["shop"]), before, "%s 读档不重抽" % kind)
		NodeTrial.leave(f)
		NodeTrial.remove_saves(f)


static func run_modules(t: TestCase) -> void:
	t.begin("SHOP-KIND-01 · 怪店不赊账；讨价的加成不算数")
	var f := _flow("weigh")
	var shop := f.run.events.current_shop
	var order := AdvanceOrderModule.new()
	order.install(f.run)
	t.check(not order.offered(shop.board.items()[0]), "代订不了")
	shop.odd = &""
	t.check(order.offered(shop.board.items()[0]), "普通商店订得了")
	var cheap := ShopSession.new(_node(3, OddShop.WEIGH), _rules(), f.items, Wallet.new(0), 0.5, 0.5)
	for inst: ItemInstance in cheap.board.items():
		t.eq(cheap.goods_price(inst), OddShop.weigh_price(inst.def), "半价的加成在这儿没用")
	var had := cheap.board.items().map(func(i: ItemInstance) -> int: return i.uid)
	t.check(cheap.add_goods(1, 2, "keep") == 1, "【留一手】在论斤的店里也多摆一件")
	var pool := OddShop.weigh_pool(_rules(), f.items)
	for inst: ItemInstance in cheap.board.items():
		if not had.has(inst.uid):
			t.check(inst.def.rarity >= 2 and pool.has(inst.def), "多摆的也从够重的里挑")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func frame_screen(t: TestCase, root: Window) -> void:
	t.begin("SHOP-KIND-01 · 画面：三种店各摆得出来，按键买板、填数报价")
	for kind in OddShop.ALL:
		var f := _flow(String(kind), 5000, "bandage")
		var s := f.run.events.current_shop
		var screen = load("res://ui/game/shop_screen.gd").new()
		screen.flow = f
		screen.font = UiPalette.cjk_font()
		root.add_child(screen)
		screen.open({"node": s.node, "session": s})
		var counter = screen.odd_counter()
		t.check(counter != null, "%s 有自己的柜面" % kind)
		t.eq(screen.npc.greet_text != "", true, "进店说自己那一句")
		if kind == OddShop.SLAB:
			var board := f.run.board
			var want: int = s.offers[0]["board"].items().size()
			var had := board.items().size()
			var key := counter.find_child("SlabKey0", true, false) as Button
			if OddShop.slab_spot(s.offers[0]["board"], board).x < 0:
				t.check(key.disabled and key.tooltip_text != "", "放不下，键灰着写原因")
			else:
				key.pressed.emit()
				t.eq(board.items().size(), had + want, "整板进了背包")
				t.check(key.disabled, "卖掉的键灰了")
		elif kind == OddShop.GUESS:
			counter.bid_box(1).text = "1"
			t.check(not counter.bid(1) and screen.line_text() == "他把那件收走了", "报低了，说一句")
			counter.nudge(0, 5)
			t.eq(counter.bid_box(0).text, "5", "点 + 加 5")
			counter.bid_box(0).text = str(s.offers[0]["floor"])
			t.check(counter.bid(0), "按底价报，成交")
			t.check(not counter.bid_box(1).editable, "收走的那格不能再填")
		else:
			t.check(screen.offer(f.run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"bandage" and s.refuse_reason(i) == "")[0].uid), "能放上秤卖")
			t.check(s.goods_right() % 5 == 0 and s.goods_right() > 0, "按重量给钱")
		screen.leave()
		screen.queue_free()
		NodeTrial.leave(f)
		NodeTrial.remove_saves(f)
