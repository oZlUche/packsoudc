## MERCHANT-03 行商的六张普通牌：各选到上限走一遍；压秤花钱后马上变、战斗里的钱不算；急件刚好一半算剩一半；
## 留一手存读后不变、不能反复刷；反悔退样品钱；没选时开战数值和店里货架不变；信神也能出，别的角色不出
extends RefCounted

const M2 := preload("res://tests/run/test_merchant_02.gd")
const Base := preload("res://tests/run/test_merchant_route.gd")
const R := preload("res://core/run/roles/merchant_route.gd")
const C := preload("res://core/run/roles/merchant_common.gd")
const MAX := {"weigh": 3, "sample": 3, "rush": 3, "hug": 3, "fed": 0, "keep": 2}


static func _rank(rs: RunState, key: String, n: int) -> void:
	LevelModule.of(rs).taken[String(M2._id(key))] = n


static func _shops(rs: RunState) -> Array[int]:
	var out: Array[int] = []
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type == &"shop":
			out.append(id)
	return out


static func _enter(rs: RunState, id: int) -> ShopSession:
	rs.relocate(MoveIntent.teleport(rs.travel.current_id, id, 0))
	if rs.events.current_shop == null:
		rs.events.reopen_shop(rs.map.get_node(id))
	return rs.events.current_shop


## 卖一件；返回它的实物
static func _sell(t: TestCase, rs: RunState, shop: ShopSession, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(rs.items.get_def(id))
	inst.uid = rs.board.allocate_uid() if rs.board.has_method("allocate_uid") else inst.uid
	shop.purse = 999
	t.check(shop.board.try_add(inst), "%s 放上桌" % id)
	t.check(shop.deal(), "卖掉 %s" % id)
	return inst


static func _shelf(shop: ShopSession) -> Array:
	return shop.board.items().map(func(i: ItemInstance) -> String: return String(i.def.id))


static func run_offer(t: TestCase) -> void:
	t.begin("行商普通牌 · 不占质变位、到上限不再出；信神也能出；别的角色不出；单子跑完了三张跑单牌不出")
	var f := M2._start(t)
	if f == null:
		return
	var rs := f.run
	var lv := LevelModule.of(rs)
	for k: String in MAX:
		t.check(not lv.rules().is_qual(M2._id(k)) and lv.eligible(M2._id(k)), "%s 能出" % k)
		t.check(lv.card_text(M2._id(k)).length() > 5 and not lv.card_text(M2._id(k)).contains("%"  + "d"), lv.card_text(M2._id(k)))
		_rank(rs, k, maxi(1, MAX[k]) if MAX[k] > 0 else 9)
		t.eq(lv.eligible(M2._id(k)), MAX[k] == 0, "%s 到上限" % k)
		_rank(rs, k, 0)
	rs.selected_faith = &"earth" if "selected_faith" in rs else &""
	t.check(MAX.keys().all(func(k: String) -> bool: return lv.eligible(M2._id(k))), "信神照出")
	rs.character_id = &"brutus"
	t.check(MAX.keys().all(func(k: String) -> bool: return not lv.eligible(M2._id(k))), "别的角色一张都不出")
	rs.character_id = R.CHARACTER
	for i in R.MAX_ORDERS:
		if not R.open_orders(rs).is_empty():
			R.abandon(rs)
	t.eq(MAX.keys().filter(func(k: String) -> bool: return lv.eligible(M2._id(k))), ["weigh", "sample", "keep"], "单子没了：跑单的三张不出")
	M2._end(rs)


static func run_fight(t: TestCase) -> void:
	t.begin("压秤、贴身货、路上吃饱 · 开战时的数；压秤花钱后马上变；没选时一样不加")
	var f := M2._start(t, [], 1000)
	if f == null:
		return
	var rs := f.run
	rs.wallet.balance = 420
	var dagger := ItemInstance.create(rs.items.get_def(&"knife"))
	t.check(rs.board.try_add(dagger, true), "带一把刀")
	var before := rs.compile_player(true)
	t.check(before.amps.is_empty(), "没选：没有增幅")
	for n in [1, 3]:
		_rank(rs, "weigh", n)
		rs.wallet.balance = 420
		t.eq(_amp(rs, dagger.uid), 8 * n, "%d 级、420 金：封顶 +%d%%" % [n, 8 * n])
		rs.wallet.spend(271, &"test")
		t.eq(_amp(rs, dagger.uid), 2 * n, "花到 149 金：+%d%%" % (2 * n))
	rs.wallet.balance = 420
	_rank(rs, "weigh", 1)
	t.check(LevelModule.of(rs).card_text(&"card_merchant_weigh").contains("+16%"), "牌面写再选一级以后是多少")
	rs.wallet.balance = 49
	t.eq(_amp(rs, dagger.uid), 0, "不到 50 金：没有")
	rs.wallet.balance = 420
	var spec := rs.compile_player(false)
	rs.wallet.balance = 0
	t.eq(spec.amps.size(), 1, "开战时算定，之后钱变了不跟着变")
	_rank(rs, "weigh", 0)
	# 贴身货：把货摆到刀旁边
	M2._load_up(rs)
	var cargo := rs.board.get_item(int(R.current_order(rs)["uid"]))
	t.not_null(cargo, "货在背包里")
	var plain := _haste(rs, dagger.uid)
	_rank(rs, "hug", 3)
	var near := RuleBreakers.touching(rs.board, cargo).has(dagger.uid)
	if not near:
		near = _beside(rs.board, dagger, cargo)
	t.check(near, "刀挨着货")
	t.check(absf(_haste(rs, dagger.uid) - plain - 0.3) < 0.001, "三级 +30%%（%s）" % (_haste(rs, dagger.uid) - plain))
	t.eq(C.hugged(rs).count(dagger.uid), 1, "只算一次")
	_rank(rs, "hug", 0)
	var regen := _regen(rs)
	_rank(rs, "fed", 4)
	t.check(absf(_regen(rs) - regen - 9.6) < 0.001, "四级、手上有单：耐力回复 +9.6")
	for i in R.MAX_ORDERS:
		if not R.open_orders(rs).is_empty():
			R.abandon(rs)
	t.check(absf(_regen(rs) - regen) < 0.001, "没有单子：不加")
	M2._end(rs)


static func _amp(rs: RunState, uid: int) -> int:
	var sum := 0
	for a in rs.compile_player(true).amps:
		if a.id == &"card_merchant_weigh":
			sum += roundi(StatMath.to_float(int(a.by_item.get(uid, 0))) * 100.0)
	return sum


static func _haste(rs: RunState, uid: int) -> float:
	return StatMath.to_float(rs.compile_player(true).item_of(uid).stats.total_of(BattleStats.HASTE))


static func _regen(rs: RunState) -> float:
	return StatMath.to_float(rs.compile_player(true).baseline.total_of(BattleStats.REGEN_STAMINA))


static func _beside(board: GridInventory, a: ItemInstance, b: ItemInstance) -> bool:
	board.remove(a.uid)
	for y in board.size.y:
		for x in board.size.x:
			if board.place(a, Vector2i(x, y)):
				if RuleBreakers.touching(board, b).has(a.uid):
					return true
				board.remove(a.uid)
	return false


static func run_rush(t: TestCase) -> void:
	t.begin("急件 · 行动钟还剩一半以上才多给；刚好一半算")
	for late in [-1, 0, 1]:
		var f := M2._start(t)
		if f == null:
			return
		var rs := f.run
		_rank(rs, "rush", 3)
		var clock := CountdownModule.of(rs)
		var half := ceili(clock.limit() / 2.0)
		while clock.left() > half - late and rs.travel.clock.total < 999:
			rs.travel.wait(1, &"test")
		var fits := clock.left() * 2 >= clock.limit()
		t.eq(fits, late <= 0, "剩 %d / %d" % [clock.left(), clock.limit()])
		M2._load_up(rs)
		var order := R.current_order(rs)
		var pay := R.pay_of(order)
		var was := rs.wallet.balance
		Base._put_at(f, int(order["to"]))
		t.eq(rs.wallet.balance - was, pay + (36 if fits else 0), "三级交货")
		M2._end(rs)


static func run_shop(t: TestCase) -> void:
	t.begin("样品、留一手 · 每种头一次卖出给钱、反悔退钱；多摆的货稀有以上、读档不变、同一家不再给")
	var f := M2._start(t)
	if f == null:
		return
	var rs := f.run
	var id := _shops(rs)[0]
	var shop := _enter(rs, id)
	var plain := _shelf(shop)
	_rank(rs, "sample", 3)
	_rank(rs, "keep", 2)
	var was := rs.wallet.balance
	var price := shop.sell_price_of(rs.items.get_def(&"bandage"))
	var one := _sell(t, rs, shop, &"bandage")
	var got := rs.wallet.balance - was
	t.check(got >= price + 12, "头一次卖纱布：货款另加 12（共 %d）" % got)
	var extra := _shelf(shop).filter(func(s: String) -> bool: return not plain.has(s) and s != "bandage")
	t.eq(extra.size(), 2, "多摆出两件：%s" % [extra])
	t.check(extra.all(func(s: String) -> bool: return rs.items.get_def(StringName(s)).rarity >= 2), "都是稀有以上")
	t.eq(shop.notes.size(), 2, "成交那句话后面写明两件事")
	was = rs.wallet.balance
	_sell(t, rs, shop, &"bandage")
	t.check(rs.wallet.balance - was <= got - 12, "第二件纱布：没有样品钱")
	t.eq(_shelf(shop).filter(func(s: String) -> bool: return not plain.has(s) and s != "bandage").size(), 2, "第二次成交不再多摆")
	var back := M2._load(rs)
	var saved := func(run: RunState) -> String: return JSON.stringify(JSON.parse_string(JSON.stringify((run.map.get_node(id).content["shop"] as Dictionary)["board"])))
	t.eq(saved.call(back), saved.call(rs), "存读后货架一样")
	t.eq(C.sold_kinds(back), ["bandage"], "卖过哪几种也记着")
	t.eq((back.map.layout_meta[C.DEALT_KEY] as Array).map(func(v: Variant) -> int: return int(v)), [id], "这家店成交过也记着")
	# 反悔：把第一件买回来，样品钱退掉
	was = rs.wallet.balance
	var asked := shop.tag_price(one)
	t.check(shop.board.remove(one.uid) != null and rs.board.try_add(one, true), "把第一件拿回来")
	t.check(shop.deal(), "反悔成交")
	t.eq(was - rs.wallet.balance, asked + 12, "照原价买回，样品钱也退了")
	t.eq(C.sold_kinds(rs), [], "这一种算没卖过")
	M2._end(rs)


static func run_plain(t: TestCase) -> void:
	t.begin("没选牌 · 成交后货架只多出卖掉的那件，钱只有货款")
	var f := M2._start(t)
	if f == null:
		return
	var rs := f.run
	var shop := _enter(rs, _shops(rs)[0])
	var plain := _shelf(shop)
	plain.append("bandage")
	var now_ := shop.notes.size()
	_sell(t, rs, shop, &"bandage")
	var after := _shelf(shop)
	plain.sort()
	after.sort()
	t.eq(after, plain, "货架")
	t.eq(shop.notes.size(), now_, "没有多余的话")
	M2._end(rs)
