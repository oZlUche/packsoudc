## COLLECTOR-04 收藏家后五项服务：专人运输、临时仓储、收买情报、清场、私人拍卖会。
## 每项没有可用对象时说原因、不扣钱；运输走托付规则、展品先取出；借包归还、里面的东西带回；
## 打听到的那件搜了真的在；清场没有战利品、经验、击杀；拍卖会普通刷新不换；存读一致；别的角色看不到
extends RefCounted

const PS := preload("res://core/run/roles/private_shop.gd")
const Sv := preload("res://core/run/roles/private_services.gd")
const Ex := preload("res://core/run/roles/collector_exhibit.gd")
const Cat := preload("res://tests/run/test_collector_catalog.gd")
const Shop := preload("res://tests/run/test_collector_private_shop.gd")


static func _open(t: TestCase, ids: Array, coins: int) -> Array:
	var got := Cat._begin(t, ids)
	var flow := got[0] as GameFlow
	var rs := got[2] as RunState
	if rs == null:
		return [flow, null, null]
	rs.wallet.spend(rs.wallet.balance, &"test")
	rs.wallet.earn(coins, &"test")
	t.eq(flow.open_private_shop(), "", "叫来商人")
	return [flow, rs, rs.events.current_shop]


static func _reload(flow: GameFlow, rs: RunState) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(rs.to_dict())), rs.chapter, flow.items, flow.enemies)


static func _row(s: ShopSession, id: StringName) -> Dictionary:
	for r: Dictionary in s.service_rows.call():
		if StringName(r["id"]) == id:
			return r
	return {}


## 买不成：说了原因，钱没动
static func _refused(t: TestCase, rs: RunState, s: ShopSession, id: StringName, arg: Variant, name_: String) -> void:
	var bal := rs.wallet.balance
	var why := String(s.buy_service.call(id, arg))
	t.check(why != "" and rs.wallet.balance == bal, "%s：说原因（%s）、不扣钱" % [name_, why])


static func run_courier(t: TestCase) -> void:
	t.begin("COLLECTOR-04 · 专人运输：半价向上取整；展品先取出、之后不生钱；封存拿不回来；不要信使、不占次数；钱不够 / 格子有草稿不送")
	var o := _open(t, [&"copper_ore", &"gravestone_shard"], 3000)
	var flow := o[0] as GameFlow
	var rs := o[1] as RunState
	var s := o[2] as ShopSession
	if s == null:
		return
	var safe := SafeModule.of(rs)
	t.not_null(safe, "有托付格")
	var ore: ItemInstance = null
	for v in rs.board.items():
		if (v as ItemInstance).def.id == &"copper_ore":
			ore = v
	t.not_null(ore, "矿石在手上")
	if safe == null or ore == null:
		return
	t.check(Ex.appraise(rs.board).uids.has(ore.uid), "矿石正在展出")
	var worth := int(Ex.appraise(rs.board).value)
	var price := Sv.courier_price(ore)
	t.eq(price, ceili(ItemValue.of_instance(ore) / 2.0), "运费 = 一半向上取整")
	t.eq(int(_row(s, Sv.COURIER)["price"]), -1, "服务页不写死价钱")
	var rows: Array = s.service_options.call(Sv.COURIER)
	t.check(rows.any(func(r: Dictionary) -> bool: return int(r["arg"]) == ore.uid and int(r["price"]) == price), "列得出矿石和运费")
	t.check(rows.all(func(r: Dictionary) -> bool: return not (r["def"] as ItemDef).is_bag), "包不列")
	_refused(t, rs, s, Sv.COURIER, -5, "手上没有的东西")
	var bal := rs.wallet.balance
	rs.wallet.spend(bal - price + 1, &"test")
	_refused(t, rs, s, Sv.COURIER, ore.uid, "差 1 金")
	t.check(rs.board.has_item(ore.uid), "钱不够：东西没动")
	rs.wallet.earn(1000, &"test")
	var draft := ItemInstance.create(rs.items.get_def(&"bandage"))
	safe.inventory.try_add(draft)
	_refused(t, rs, s, Sv.COURIER, ore.uid, "托付格里有没交出去的")
	safe.inventory.remove(draft.uid)
	bal = rs.wallet.balance
	t.eq(s.buy_service.call(Sv.COURIER, ore.uid), "", "送走了")
	t.eq(bal - rs.wallet.balance, price, "只扣运费")
	t.check(not rs.board.has_item(ore.uid) and safe.inventory.has_item(ore.uid) and safe.is_sealed(ore.uid), "从展柜取出、进托付格封存")
	t.eq(safe.remote_used, 0, "不占信使的次数")
	t.check(int(Ex.appraise(rs.board).value) < worth, "之后的步数不再给它算钱")
	s.leave()
	var back := _reload(flow, rs)
	t.check(back != null and SafeModule.of(back).is_sealed(ore.uid), "存读一致：还封着")


static func run_rental(t: TestCase) -> void:
	t.begin("COLLECTOR-04 · 临时仓储：借 2×3 粗麻袋落在地上，每趟一只、不能卖；撤离收走袋子，里面的东西照常带回")
	var o := _open(t, [&"copper_ore"], 1000)
	var flow := o[0] as GameFlow
	var rs := o[1] as RunState
	var s := o[2] as ShopSession
	if s == null:
		return
	t.eq(s.buy_service.call(Sv.RENTAL), "", "借到了")
	t.eq(rs.wallet.balance, 800, "扣 200")
	var bag := Sv.rental(rs)
	t.not_null(bag, "手上有借包")
	if bag == null:
		return
	t.check(rs.storage.has_item(bag.uid), "落在地上")
	t.eq(bag.def.cells_rotated(0).size(), 6, "六格")
	_refused(t, rs, s, Sv.RENTAL, null, "再借一只")
	t.check(s.refuse_reason(bag) != "", "借来的不能卖")
	s.leave()
	# 摆上棋盘，里面放一件
	rs.storage.remove(bag.uid)
	t.check(rs.board.try_add(bag, true), "摆得上棋盘")
	var inside := ItemInstance.create(rs.items.get_def(&"bandage"))
	var placed := false
	for c in bag.def.cells_rotated(bag.rotation):
		if rs.board.place(inside, bag.origin + (c as Vector2i), 0) or rs.board.place(inside, bag.origin + (c as Vector2i), 1):
			placed = true
			break
	t.check(placed, "借包里放得下东西")
	var back := _reload(flow, rs)
	t.check(Sv.rental(back) != null, "存读一致：借包记号还在")
	rs.phase = RunState.Phase.EXTRACTED
	var r := RunResult.settle(rs)
	t.check(r.reclaimed_items.any(func(i: ItemInstance) -> bool: return i.uid == bag.uid), "撤离：袋子收走")
	t.check(not r.carried.any(func(i: ItemInstance) -> bool: return i.uid == bag.uid), "袋子不带回")
	t.check(r.carried.any(func(i: ItemInstance) -> bool: return i.uid == inside.uid) or r.exhibit_delivered.has(inside.uid), "里面的东西没被吞")


static func run_intel(t: TestCase) -> void:
	t.begin("COLLECTOR-04 · 收买情报：只看不动；说的那件就是照常会搜出来的；同一点不重复卖；随机数走法变了也一定在")
	var o := _open(t, [&"copper_ore"], 5000)
	var flow := o[0] as GameFlow
	var rs := o[1] as RunState
	var s := o[2] as ShopSession
	if s == null:
		return
	var before := JSON.stringify(rs.map.to_dict())
	var began := Time.get_ticks_msec()
	var rows: Array = s.service_options.call(Sv.INTEL)
	print("intel options ", rows.size(), " 点 ", Time.get_ticks_msec() - began, " ms")
	t.eq(JSON.stringify(rs.map.to_dict()), before, "看有哪些点：图一点没变")
	t.check(rows.size() >= 3, "有能打听的点（%d）" % rows.size())
	_refused(t, rs, s, Sv.INTEL, rs.travel.current_id, "不是搜索点")
	if rows.size() < 3:
		return
	for k in mini(rows.size(), 6):
		var id := int((rows[k] as Dictionary)["arg"])
		var node := rs.map.get_node(id)
		var plain := rs.peek_search(node)
		var bal := rs.wallet.balance
		t.eq(s.buy_service.call(Sv.INTEL, id), "", "点 %d：打听到了" % id)
		t.eq(bal - rs.wallet.balance, 100, "扣 100")
		var def := Sv.tip_item(rs, node)
		t.check(def != null and plain.has(def.id), "说的是照常会搜出来的那件")
		_refused(t, rs, s, Sv.INTEL, id, "同一点再问")
		if def == null:
			continue
		var twin := MapNode.from_dict(JSON.parse_string(JSON.stringify(node.to_dict())))     # 存读一遍再搜
		var session := rs.events._search_session(twin)
		rs._search_extras(twin, session)
		if k % 2 == 1:
			session.rng.seed = 987 + k     # 换一条随机数：抽到的全变了，打听到的还得在
		var got: Array[StringName] = []
		while session.searches_done < session.max_total() and got.is_empty():
			var res := session.search()
			got.assign(res.get("found", []))
			if not (res.get("encounter", {}) as Dictionary).is_empty():
				session.resume()
		if k % 2 == 0:
			t.eq(got, plain, "点 %d：搜出来的和没打听时一样" % id)
		if not got.is_empty():
			t.check(got.has(def.id) and session.haul_box.items().any(func(i: ItemInstance) -> bool: return i.def == def), "点 %d：「%s」真的在" % [id, Names.of(def)])
			t.check(Sv.tip_item(rs, twin) == null, "搜出来以后不再提示")
	s.leave()
	var back := _reload(flow, rs)
	t.eq(Sv.tip_labels(back), Sv.tip_labels(rs), "存读一致：图上的签")


static func run_clear(t: TestCase) -> void:
	t.begin("COLLECTOR-04 · 清场：地图上没有；普通战斗点放行，没有战利品、经验、击杀；精英、搜索时被缠上的不接")
	var o := _open(t, [&"copper_ore"], 1000)
	var flow := o[0] as GameFlow
	var rs := o[1] as RunState
	var s := o[2] as ShopSession
	if s == null:
		return
	_refused(t, rs, s, Sv.CLEAR, null, "没有等着打的")
	s.leave()
	var foe: MapNode = null
	for id in rs.map.node_ids():
		var n := rs.map.get_node(id)
		if n.type == &"battle" and not n.is_visited():
			foe = n
			break
	t.not_null(foe, "有普通战斗点")
	if foe == null:
		return
	rs.travel.current_id = foe.id
	rs.events.handle(foe)
	flow.resume()
	if rs.events.pending_event() != null:     # 遇敌事件：选迎战
		for i in rs.events.pending_event().options.size():
			if rs.events.pending_battle.is_empty():
				rs.events.choose(i)
		flow.resume()
	t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "停在战前准备")
	var saved := rs.events.pending_battle.duplicate(true)
	if saved.is_empty():
		return
	t.eq(flow.open_private_shop(), "", "战前叫来商人")
	s = rs.events.current_shop
	rs.events.pending_battle["type"] = "elite"
	_refused(t, rs, s, Sv.CLEAR, null, "精英")
	rs.events.pending_battle = saved.duplicate(true)
	rs.events.pending_battle["kind"] = "search"
	_refused(t, rs, s, Sv.CLEAR, null, "搜索时被缠上")
	rs.events.pending_battle = saved.duplicate(true)
	var lv := LevelModule.of(rs)
	var was := [lv.xp, lv.level, rs.tally.duplicate(true), rs.storage.item_count(), rs.board.item_count()]
	var bal := rs.wallet.balance
	t.eq(s.buy_service.call(Sv.CLEAR), "", "清掉了")
	t.eq(bal - rs.wallet.balance, 200, "扣 200，也没有打赢的钱")
	t.eq([lv.xp, lv.level, rs.tally.duplicate(true), rs.storage.item_count(), rs.board.item_count()], was, "经验、等级、击杀、东西都没变")
	t.check(rs.pending_loot == null and rs.events.pending_battle.is_empty(), "没有战利品，也不用再打")
	t.check(foe.is_visited(), "点走过了")
	t.eq(flow.screen, GameFlow.Screen.MAP, "店收了，回地图")
	t.eq(rs.events.current_shop, null, "没有留着的店")


static func run_auction(t: TestCase) -> void:
	t.begin("COLLECTOR-04 · 私人拍卖会：三件蓝～金、标价另付；普通刷新不换；再付 500 才换；存读一致；没候选不扣钱")
	var o := _open(t, [&"copper_ore"], 20000)
	var flow := o[0] as GameFlow
	var rs := o[1] as RunState
	var s := o[2] as ShopSession
	if s == null:
		return
	t.eq(s.service_options.call(Sv.AUCTION), [], "没请之前没有货")
	t.eq(s.buy_service.call(Sv.AUCTION, null), "", "请来一批")
	t.eq(rs.wallet.balance, 19500, "扣 500")
	var lots: Array = s.service_options.call(Sv.AUCTION)
	var ids := lots.map(func(r: Dictionary) -> StringName: return (r["def"] as ItemDef).id)
	t.eq(lots.size(), 3, "三件")
	t.check(lots.all(func(r: Dictionary) -> bool: return (r["def"] as ItemDef).rarity in [2, 3, 4]), "都是蓝～金")
	t.check(ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "三件不重样")
	var legal := ShopSession.candidates(s.rules, rs.items)
	t.check(ids.all(func(i: StringName) -> bool: return legal.has(i)), "都是当地货架上能有的")
	t.check(s.refresh(), "普通刷新")
	var same := func(x: ShopSession) -> Array: return x.service_options.call(Sv.AUCTION).map(func(r: Dictionary) -> StringName: return (r["def"] as ItemDef).id)
	t.eq(same.call(s), ids, "普通刷新不换拍卖会的货")
	var bal := rs.wallet.balance
	var price := int((lots[1] as Dictionary)["price"])
	t.eq(price, s.price_of((lots[1] as Dictionary)["def"]), "按标价")
	t.eq(s.buy_service.call(Sv.AUCTION, 1), "", "买下第二件")
	t.eq(bal - rs.wallet.balance, price, "扣标价")
	var got := rs.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.id == ids[1])
	t.eq(got.size(), 1, "落在地上")
	_refused(t, rs, s, Sv.AUCTION, 1, "同一件再买")
	s.leave()
	var back := _reload(flow, rs)
	t.eq(JSON.stringify(MapGraph.normalize(back.exhibit.get("merchant", {}).get(Sv.AUCTION_KEY, {}))), JSON.stringify(MapGraph.normalize(rs.exhibit["merchant"][Sv.AUCTION_KEY])), "存读一致")
	flow.open_private_shop()
	s = rs.events.current_shop
	t.eq(same.call(s), ids, "收起再叫：还是这一批")
	t.check(bool((s.service_options.call(Sv.AUCTION)[1] as Dictionary)["sold"]), "买走的还标着")
	t.eq(s.buy_service.call(Sv.AUCTION, null), "", "再请一批")
	t.check(same.call(s) != ids, "换了一批")
	# 当地没有够格的货
	var all := s.rules
	var narrow := all.duplicate() as EconomyRules
	var tags: Array[StringName] = []
	for id in rs.items.ids():
		for tag in rs.items.get_def(id).tags:
			if not tags.has(tag):
				tags.append(tag)
	narrow.shop_exclude_tags = tags
	s.rules = narrow
	var left := Sv._lots(rs, s, 9).size()
	t.check(left < 3, "过滤后不足三件（%d）" % left)
	if left == 0:
		_refused(t, rs, s, Sv.AUCTION, null, "没候选")
	else:
		t.check(String(_row(s, Sv.AUCTION)["tip"]).contains(str(left)), "先说有几件")
	s.rules = all


static func run_others(t: TestCase) -> void:
	t.begin("COLLECTOR-04 · 别的角色看不到这五项")
	var o := _open(t, [&"copper_ore"], 5000)
	var rs := o[1] as RunState
	var s := o[2] as ShopSession
	if s == null:
		return
	t.eq((s.service_rows.call() as Array).size(), 7, "收藏家：七项")
	t.eq((s.service_rows.call() as Array).filter(func(r: Dictionary) -> bool: return String(r["tip"]) == "" or String(r["name"]) == "").size(), 0, "每项有名字和说明")
	rs.character_id = &"scavenger"
	for id in Sv.IDS:
		_refused(t, rs, s, id, null, "别的角色买 %s" % id)
	s.leave()
	t.eq(PS.reason(rs), "none", "叫不出商人")
	rs.character_id = &"collector"
	s = null
	rs.wallet.spend(rs.wallet.balance, &"test")
	rs.events.open_private_shop(PS.merchant_node(rs), 0.0)
	for id in [Sv.RENTAL, Sv.INTEL, Sv.AUCTION]:
		t.eq(PS.why_not(rs, id, rs.events.current_shop), UiText.t("shop.refresh_poor"), "没钱：%s 说钱不够" % id)
