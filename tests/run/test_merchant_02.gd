## MERCHANT-02 行商的八张无信者牌（docs/plans/2026-12-23-merchant-cards.md）：每张单拿都有可见效果；拆包两个都到才算、丢一个作废；
## 两头跑不突破整图单数；免单每图一次、读档不刷新；改信停用、改回恢复；别的角色选不到；五张跑单牌的收益不超过不拿牌的两倍
extends RefCounted

const Base := preload("res://tests/run/test_merchant_route.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://core/run/roles/merchant_route.gd")
const C := preload("res://core/run/roles/merchant_cards.gd")
const KEYS: Array[String] = ["haggle", "ramp", "porter", "regular", "waiver", "choice", "split", "double"]


static func _id(key: String) -> StringName:
	return StringName("card_merchant_" + key)


## 【构造】直接拿牌，再走选牌后那一步
static func _take(rs: RunState, keys: Array) -> void:
	for k in keys:
		LevelModule.of(rs).taken[String(_id(k))] = 1
	R.on_picked(rs)


static func _start(t: TestCase, keys: Array = [], funds: int = 0, diff := &"") -> GameFlow:
	var f := Base._depart(t, funds, 7, diff)
	if f != null:
		_take(f.run, keys)
	return f


static func _end(rs: RunState) -> void:
	rs.dispose()
	Support.cleanup(Base.PREFIX)


static func _load(rs: RunState) -> RunState:
	var c := TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "hunter_defs", "difficulties"])
	return RunState.from_dict(JSON.parse_string(JSON.stringify(rs.to_dict())), c.chapter, c.items, c.enemies, c.sets)


## 进行中的货全装进背包（在哪儿的地上都算）
static func _load_up(rs: RunState) -> void:
	for o in R.open_orders(rs):
		for uid in R.left_uids(o):
			var inst := rs.storage.get_item(uid)
			if inst != null:
				rs.storage.remove(uid)
				rs.board.try_add(inst, true)


## 一单一单跑完，返回跑单挣的钱；[param far] = 能挑就挑远的
static func _run_all(f: GameFlow, far: bool) -> int:
	var rs := f.run
	for _i in 12:
		var order := R.current_order(rs)
		if order.is_empty():
			break
		for o in R.open_orders(rs):
			R.pick_dest(rs, int(o["n"]), far)
		_load_up(rs)
		Base._put_at(f, int(order["to"]))
	return int(R.state(rs).get("earned", 0))


static func run_offer(t: TestCase) -> void:
	t.begin("行商八张牌 · 质变位能出；信神、别的角色不出；单子开完了跑单牌不再出")
	var f := _start(t)
	if f == null:
		return
	var rs := f.run
	var lv := LevelModule.of(rs)
	for k in KEYS:
		t.check(lv.rules().is_qual(_id(k)) and lv.eligible(_id(k)), "%s 能出" % k)
		t.check(lv.card_text(_id(k)).length() > 5, "%s 有字" % k)
	rs.character_id = &"brutus"
	t.check(KEYS.all(func(k: String) -> bool: return not lv.eligible(_id(k))), "别的角色一张都不出")
	rs.character_id = R.CHARACTER
	for i in 4:
		R.abandon(rs)
	t.check(R.open_orders(rs).is_empty(), "四单都放弃了")
	t.eq(KEYS.filter(func(k: String) -> bool: return lv.eligible(_id(k))), ["regular", "waiver"], "只剩和单子无关的两张")
	_end(rs)


static func run_haggle(t: TestCase) -> void:
	t.begin("议价：每交一单便宜 4%，最多 16%；卖价不变")
	var f := _start(t, ["haggle"])
	if f == null:
		return
	var rs := f.run
	t.eq(rs.buff_context().shop_price_mult, 1.0, "没交过单：不便宜")
	_run_all(f, false)
	t.eq(R.done_count(rs), 4, "交了四单")
	t.check(is_equal_approx(rs.buff_context().shop_price_mult, 0.84), "四单便宜 16%")
	var def := rs.items.get_def(&"heavy_crossbow")
	var eco := rs.events.economy
	t.check(ShopSession.price_for(def, eco, 0.84) < ShopSession.price_for(def, eco, 1.0), "标价真的低了")
	_end(rs)


static func run_ramp(t: TestCase) -> void:
	t.begin("走单：35、45、55、65")
	var f := _start(t, ["ramp"])
	if f == null:
		return
	t.eq(_run_all(f, false), 200, "四单共 200")
	t.eq(f.run.wallet.balance, 200, "钱包对得上")
	_end(f.run)


static func run_porter(t: TestCase) -> void:
	t.begin("分运：承运货不计重；开战每件 12 点护甲")
	var f := _start(t)
	if f == null:
		return
	var rs := f.run
	_load_up(rs)
	var heavy := ItemWeight.total_scaled(rs.board, rs.buff_context().weight_pct)
	var bare: int = rs.compile_player().baseline.ensure(BattleStats.MAX_ARMOR).base
	_take(rs, ["porter"])
	t.eq(heavy - ItemWeight.total_scaled(rs.board, rs.buff_context().weight_pct), 4, "轻了一件货的重量")
	t.eq(rs.compile_player().baseline.ensure(BattleStats.MAX_ARMOR).base - bare, 12 * StatMath.ONE, "一件 12 点")
	_take(rs, ["double"])
	_load_up(rs)
	t.eq(rs.compile_player().baseline.ensure(BattleStats.MAX_ARMOR).base - bare, 24 * StatMath.ONE, "两头跑两件 24 点")
	_end(rs)


static func run_regular(t: TestCase) -> void:
	t.begin("熟客：第一次进店得 8 金、5 经验；同一家和读档后都不再给")
	var f := _start(t, ["regular"])
	if f == null:
		return
	var rs := f.run
	var shop := -1
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type == &"shop":
			shop = id
	t.check(shop >= 0, "图上有商店")
	var xp := LevelModule.of(rs).xp
	rs.relocate(MoveIntent.teleport(rs.travel.current_id, shop, 0))
	t.eq(rs.wallet.balance, 8, "进店得 8 金")
	t.check(LevelModule.of(rs).xp > xp, "得了经验")
	if rs.events.current_shop != null:
		rs.events.current_shop.leave()
	rs.events.reopen_shop(rs.map.get_node(shop))
	t.eq(rs.wallet.balance, 8, "同一家再开：不给")
	var back := _load(rs)
	MerchantCards.on_shop(back, back.map.get_node(shop), rs.events.current_shop)
	t.eq(back.wallet.balance, 8, "读档后同一家：不给")
	_end(rs)


static func run_waiver(t: TestCase) -> void:
	t.begin("免单条款：第一次绕行不花时间，第二次照付；读档不刷新；打发猎手也算这一次")
	var f := _start(t, ["waiver"])
	if f == null:
		return
	var rs := f.run
	var fights: Array[int] = []
	for id in rs.map.node_ids():
		var n := rs.map.get_node(id)
		if n.type == &"battle" and EnemyKit.has_enemy(n.content) and id != rs.travel.current_id:
			fights.append(id)
	for i in 2:
		rs.events.pause_before_battle = true
		rs.relocate(MoveIntent.teleport(rs.travel.current_id, fights[i], 0))
		var clock := rs.travel.clock.total
		var enemy: Variant = rs.map.get_node(fights[i]).content.get("enemy")
		t.eq(R.detour_label(rs) == R.tx("detour_free"), i == 0, "第 %d 次按钮上的字" % (i + 1))
		t.eq(f.merchant_detour(), "", "绕开")
		t.eq(rs.travel.clock.total - clock, i, "第 %d 次花的时间" % (i + 1))
		t.eq(rs.map.get_node(fights[i]).content.get("enemy"), enemy, "敌人还在")
	t.check(not MerchantCards.free_ready(_load(rs)), "读档不刷新")
	_end(rs)
	f = _start(t, ["waiver"], 30, &"ascension_3")
	if f == null:
		return
	rs = f.run
	var hs := rs.hunters
	if hs.alive().is_empty():
		hs.spawn()     # 【构造】直接刷
	var h: Hunter = hs.alive()[0]
	for i in 2:
		h.node_id = rs.travel.current_id
		hs._engage(h, hs.def_of(h))
		var labels: Array = rs.events.pending_event().options.map(func(o: EventOption) -> String: return o.label_for())
		var at := labels.find(R.tx("bribe_free") if i == 0 else R.tx("bribe_coin") % R.HUNTER_FEE)
		t.check(at >= 0, "第 %d 次的选项：%s" % [i + 1, labels])
		t.check(rs.events.choose(at), "打发")
		t.eq(rs.wallet.balance, 30 - 10 * i, "第 %d 次后的钱" % (i + 1))
	_end(rs)


static func run_choice(t: TestCase) -> void:
	t.begin("挑终点：两处不同；远的多 15；没挑就走送近的")
	var f := _start(t, ["choice"])
	if f == null:
		return
	var rs := f.run
	var o := R.current_order(rs)
	var two := R.dest_choices(o)
	t.eq(two.size(), 2, "给了两处")
	if two.size() < 2:
		return
	var dist := rs.map.spread({int(o["from"]): 0}, [int(o["from"])] as Array[int])
	t.check(int(dist[two[1]]) > int(dist[two[0]]), "远的真的更远")
	t.eq(R.dest_choices(R.current_order(_load(rs))), two, "读档后还是这两处")
	t.eq(f.merchant_pick(1, true), "", "挑远的")
	t.check(f.merchant_pick(1, false) != "", "挑过不能改")
	_load_up(rs)
	Base._put_at(f, two[1])
	t.eq(rs.wallet.balance, 50, "远的 35 + 15")
	var o2 := R.current_order(rs)
	var next := R.dest_choices(o2)
	t.eq(next.size(), 2, "第二单也给两处")
	Base._put_at(f, rs.map.neighbors(rs.travel.current_id)[0])
	var now := R.current_order(rs)
	t.check(R.dest_choices(now).is_empty() and (int(now["n"]) != 2 or int(now["to"]) == next[0]), "没挑就走：送近的")
	_end(rs)


static func run_split(t: TestCase) -> void:
	t.begin("拆包：两个单格包；分两趟也行，两个都到才付；丢一个 = 作废、另一个也收走")
	var f := _start(t, ["split"])
	if f == null:
		return
	var rs := f.run
	var o := R.current_order(rs)
	var uids := R.left_uids(o)
	t.eq(uids.size(), 2, "两个包")
	t.check(uids.all(func(u: int) -> bool: return rs.storage.get_item(u).def.cell_count() == 1), "都是单格")
	var from := int(o["from"])
	var one := rs.storage.get_item(uids[0])
	rs.storage.remove(one.uid)
	rs.board.try_add(one, true)
	Base._put_at(f, int(o["to"]))
	t.eq([rs.wallet.balance, R.left_uids(o).size()], [0, 1], "先到一个：不付，还差一个")
	var back := _load(rs)
	t.eq(R.left_uids(R.current_order(back)).size(), 1, "读档：还差一个")
	Base._put_at(f, from)
	_load_up(rs)
	Base._put_at(f, int(o["to"]))
	t.eq([rs.wallet.balance, R.done_count(rs)], [35, 1], "第二个到了才付")
	var o2 := R.current_order(rs)
	var left := R.left_uids(o2)
	t.eq(left.size(), 2, "第二单也是两个包")
	R._take_cargo(rs, left[0])     # 【构造】丢了一个
	Base._put_at(f, rs.map.neighbors(rs.travel.current_id)[0])
	t.eq(String(R.state(rs)["orders"][1]["state"]), R.LOST, "丢一个：作废")
	t.eq(R._where(rs, left[1]), "", "另一个也收走")
	t.eq(rs.wallet.balance, 35, "不付钱")
	_end(rs)


static func run_double(t: TestCase) -> void:
	t.begin("两头跑：同时两单、不送同一处；整图还是四单；改信停一单位、改回恢复")
	var f := _start(t, ["double"])
	if f == null:
		return
	var rs := f.run
	var open := R.open_orders(rs)
	t.eq(open.size(), 2, "选完马上有两单")
	t.check(int(open[0]["to"]) != int(open[1]["to"]), "不送同一处")
	t.eq(R.open_orders(_load(rs)).size(), 2, "读档还是两单")
	rs.choose_starting_faith(&"earth")     # 【构造】改信
	t.eq(rs.active_faith_id(), &"earth", "信了大地之神")
	t.eq(R.slots(rs), 1, "信神：只能接一单")
	_load_up(rs)
	Base._put_at(f, int(open[0]["to"]))
	t.eq([rs.wallet.balance, R.open_orders(rs).size()], [35, 1], "已接的照常交，不补第二单")
	rs.choose_starting_faith(&"")
	Base._put_at(f, rs.map.neighbors(rs.travel.current_id)[0])
	t.eq(R.open_orders(rs).size(), 2, "改回来：走一步就补上")
	_run_all(f, false)
	t.eq([(R.state(rs)["orders"] as Array).size(), R.done_count(rs), rs.wallet.balance], [4, 4, 140], "整图四单，一单不多")
	_end(rs)


static func run_income(t: TestCase) -> void:
	t.begin("收益对照：五张跑单牌全拿、都送远的，不超过不拿牌的两倍")
	var plain := _start(t)
	var a := _run_all(plain, false)
	_end(plain.run)
	var full := _start(t, ["ramp", "porter", "choice", "split", "double"])
	var b := _run_all(full, true)
	t.eq(R.done_count(full.run), 4, "四单都交了")
	t.check(b > a and b <= a * 2, "不拿牌 %d 金，全拿 %d 金" % [a, b])
	print("【对照】收益对照：不拿牌 %d，五张全拿 %d，等级 %d" % [a, b, LevelModule.of(full.run).level()])
	_end(full.run)
