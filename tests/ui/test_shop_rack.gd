## 商店的包架（作者 2026-12-25 选「左侧立架」）：进货、买、撤回、存档、换货时不动；怪店和写死货架的点没有
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "shop_rack"


static func _node(seed_: int) -> MapNode:
	var n := MapNode.new()
	n.id = 1
	n.type = &"shop"
	n.content_seed = seed_
	return n


static func run_stock(t: TestCase) -> void:
	t.begin("包架 · 进货：两三只，头一只普通或优良，不重样；货架上不再混包；写死货架的点和怪店没有")
	var items := ItemDatabase.new()
	items.load_dir()
	var econ := load(ContentPaths.asset_file("economy_rules", "standard")) as EconomyRules
	var counts := {}
	for seed_ in 60:
		var s := ShopSession.new(_node(seed_), econ, items, Wallet.new(), 0.5, 1.0, BagPool.standard())
		counts[s.rack.size()] = true
		var lines := s.rack.map(func(g: GridInventory) -> String: return ShopSession.bag_line((g.items()[0] as ItemInstance).def.id))
		var twice := lines.any(func(l: String) -> bool: return lines.count(l) > 1)
		var cheap := (s.rack[0].items()[0] as ItemInstance).def.rarity <= ShopSession.RACK_CHEAP
		if twice or not cheap or s.board.items().any(func(i: ItemInstance) -> bool: return i.def.is_bag):
			t.check(false, "种子 %d：%s" % [seed_, lines])
	var sizes := counts.keys()
	sizes.sort()
	t.eq(sizes, [2, 3], "六十家店：两只或三只")
	var fixed := _node(3)
	fixed.content[ShopSession.FIXED_KEY] = ["shortsword"]
	t.check(ShopSession.new(fixed, econ, items, Wallet.new(), 0.5, 1.0, BagPool.standard()).rack.is_empty(), "写死货架的点没有包架")
	var odd := _node(3)
	odd.content[OddShop.KEY] = String(OddShop.WEIGH)
	t.check(ShopSession.new(odd, econ, items, Wallet.new(), 0.5, 1.0, BagPool.standard()).rack.is_empty(), "怪店没有包架")


static func _open(root: Window) -> Dictionary:
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	f.begin(c.chapter, NodeScreens._kit(c), 1)
	f.run.wallet.earn(90000, &"test")
	f.run.events.bag_pool = BagPool.standard()
	var node := _node(17)
	f.run.events._open_shop(node)
	return {"screen": _show(root, f, node), "flow": f, "node": node}


static func _show(root: Window, f: GameFlow, node: MapNode) -> Variant:
	var screen = load("res://ui/game/shop_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	root.add_child(screen)
	screen.open({"node": node, "session": f.run.events.current_shop})
	return screen


static func _close(screen: Variant) -> void:
	screen.leave()
	screen.get_parent().remove_child(screen)
	screen.free()


static func frame_trade(t: TestCase, root: Window) -> void:
	t.begin("包架 · 拿、撤、拖错地方、成交、换货、离店再来、读档")
	var o := _open(root)
	var screen = o["screen"]
	var f: GameFlow = o["flow"]
	var s := f.run.events.current_shop
	var pocket := s.rack[0]
	var bag := pocket.items()[0] as ItemInstance
	t.check(screen.bag_rack() != null and screen.bag_rack().views.size() == s.rack.size(), "界面上有包架，一只一格")
	t.check(screen.take(bag.uid) and not pocket.has_item(bag.uid) and s.taken.has(bag.uid), "拿过来：待成交")
	t.eq(s.goods_left(), s.price_of(bag.def), "左盘是它的价")
	t.check(screen._allow_drop(bag, pocket) and not screen._allow_drop(bag, s.rack[1]), "只能放回自己那一格")
	var mine := ItemInstance.create(f.items.get_def(&"bandage"))
	t.check(not screen._allow_drop(mine, pocket), "自己的东西放不上包架")
	t.check(screen.withdraw(bag.uid) and pocket.has_item(bag.uid) and s.taken.is_empty(), "撤回：回到原来那一格")
	t.check(InventoryService.transfer_auto(pocket, bag.uid, s.board), "拖到他的棋盘上")
	s.sync()
	t.check(pocket.has_item(bag.uid) and not s.board.has_item(bag.uid), "自己回包架")
	screen.take(bag.uid)
	s.cancel_table()
	t.check(pocket.has_item(bag.uid), "全撤：回到原来那一格")
	var before := f.run.wallet.balance
	screen.take(bag.uid)
	t.check(screen.deal() and pocket.items().is_empty() and not s.is_merchants(bag.uid), "成交：归你，那一格空着")
	t.eq(before - f.run.wallet.balance, s.price_of(bag.def), "只付它的价")
	var left := s.rack[1].items().map(func(i: ItemInstance) -> int: return i.uid)
	s.refreshes = 1
	t.check(s.refresh(), "换一批货")
	t.eq(s.rack[1].items().map(func(i: ItemInstance) -> int: return i.uid), left, "包架不动")
	_close(screen)
	f.run.events._open_shop(o["node"])
	var again := f.run.events.current_shop
	t.check(again.rack[0].items().is_empty(), "离店再来：卖掉的那格还空着")
	t.eq(again.rack[1].items().map(func(i: ItemInstance) -> int: return i.uid), left, "剩下的还是原来那只")
	t.check(ShopSession.saved_items((o["node"] as MapNode).content["shop"]).any(func(d: Dictionary) -> bool: return int(d["uid"]) == left[0]), "存档里算得到包架上的编号")
	again.leave()


static func run_old_save(t: TestCase) -> void:
	t.begin("包架 · 老存档：混在货架上的包照旧能买，不补包架")
	var items := ItemDatabase.new()
	items.load_dir()
	var econ := load(ContentPaths.asset_file("economy_rules", "standard")) as EconomyRules
	var n := _node(5)
	ShopSession.new(n, econ, items, Wallet.new(), 0.5)
	var board := GridInventory.new(ShopSession.BOARD_SIZE, 0, false)
	var bag := ItemInstance.create(items.get_def(&"bag_small"), 0)
	board.try_add(bag)
	n.content["shop"]["board"] = board.to_dict()
	var s := ShopSession.new(n, econ, items, Wallet.new(), 0.5, 1.0, BagPool.standard())
	t.check(s.rack.is_empty() and s.is_merchants(bag.uid) and s.board.has_item(bag.uid), "没有包架，那只包还在货架上")
	t.check(not (n.content["shop"] as Dictionary).has("rack"), "存档不多写键")
