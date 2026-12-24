## COLLECTOR-03 收藏家【私人商店】：地图上、战前叫得出，别的屏叫不出；收起再叫、读档都是同一位商人同一批货；
## 换图换货（钱袋、回售物不动）；买来的能直接放进展示柜，放不下不扣钱；护卫只挡第一下直接命中、只管一战；
## 满体力不卖医生；连续买进卖出不赚钱；别的角色没有入口
extends RefCounted

const PS := preload("res://core/run/roles/private_shop.gd")
const Cat := preload("res://tests/run/test_collector_catalog.gd")
const H := preload("res://tests/battle/test_effect_system.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "collector_private_shop"
const ONE := StatMath.ONE


static func _shelf(s: ShopSession) -> Array:
	var out := []
	for v in s.board.items():
		var inst := v as ItemInstance
		out.append([String(inst.def.id), inst.origin, inst.rotation])
	out.sort_custom(func(a: Array, b: Array) -> bool: return str(a) < str(b))
	return out


## 把 [param inst] 放到展示柜里（碰到柜子的空位）；放不下返回 false，棋盘不动
static func _into_case(board: GridInventory, inst: ItemInstance) -> bool:
	for y in board.size.y:
		for x in board.size.x:
			for rot in 2:
				if board.place(inst, Vector2i(x, y), rot):
					if Showcase.shown(board, inst):
						return true
					board.remove(inst.uid)
	return false


## 商人货架上最便宜的一件普通货
static func _cheapest(s: ShopSession) -> ItemInstance:
	var best: ItemInstance = null
	for v in s.board.items():
		var inst := v as ItemInstance
		if inst.def.is_bag or inst.def.is_bullion() or inst.state.has(ShopSession.SOLD_IN_KEY):
			continue
		if best == null or s.goods_price(inst) < s.goods_price(best):
			best = inst
	return best


static func run_flow(t: TestCase) -> void:
	t.begin("COLLECTOR-03 · 地图上叫得出、不算进点；收起再叫、读档货不变；换图换货；刷新不限次数照付刷新费")
	var got := Cat._begin(t, [&"copper_ore"])
	var flow := got[0] as GameFlow
	var content := got[1] as TestSupport.Content
	var rs := got[2] as RunState
	if rs == null:
		return
	rs.wallet.earn(3000, &"test")
	var here := rs.current_node()
	var here_state := here.state
	t.eq(flow.screen, GameFlow.Screen.MAP, "开局在地图上")
	t.eq(PS.reason(rs), "", "收藏家：能叫")
	var before := rs.wallet.balance
	t.eq(flow.open_private_shop(), "", "地图上叫得出")
	var s := rs.events.current_shop
	t.not_null(s, "开了店")
	if s == null:
		return
	t.eq(flow.screen, GameFlow.Screen.SHOP, "进了商店屏")
	t.check(s.private, "是随行商人")
	t.eq(rs.wallet.balance, before, "召唤免费")
	t.eq(here.state, here_state, "脚下的点没被记成去过")
	t.eq(s.refresh_reason(), "", "能刷新")
	var shelf := _shelf(s)
	var purse := s.purse
	t.check(not shelf.is_empty(), "有货")
	t.eq(flow.open_private_shop(), "screen", "店里不能再叫一次")
	s.leave()
	t.eq(flow.screen, GameFlow.Screen.MAP, "收起回地图")
	t.eq(flow.open_private_shop(), "", "再叫")
	s = rs.events.current_shop
	t.eq(_shelf(s), shelf, "收起再叫：货不变")
	t.eq(s.purse, purse, "钱袋不变")
	# 卖给他一件（铜矿），再刷新三次：每次照付刷新费，回售物和钱袋不动
	var ore: ItemInstance = null
	for v in rs.board.items():
		if (v as ItemInstance).def.id == &"copper_ore":
			ore = v
	t.not_null(ore, "身上有铜矿")
	var sold_uid := -1
	if ore != null:
		rs.board.remove(ore.uid)
		t.check(s.board.try_add(ore), "铜矿放上他的棋盘")
		s.sync()
		t.check(s.deal(), "卖出成交")
		sold_uid = ore.uid
	var purse_after_sale := s.purse
	for i in 3:
		var bal := rs.wallet.balance
		t.check(s.refresh(), "第 %d 次刷新" % (i + 1))
		t.eq(bal - rs.wallet.balance, s.refresh_price(), "照普通刷新费付钱")
	t.eq(s.refresh_price(), rs.events.economy.shop_refresh_price, "刷新费 = 普通商店的")
	t.check(s.board.has_item(sold_uid), "卖给他的铜矿刷新后还在")
	t.eq(s.purse, purse_after_sale, "刷新不动钱袋")
	shelf = _shelf(s)
	s.leave()
	# 读档：同一位商人、同一批货
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(rs.to_dict())), content.chapter, content.items, content.enemies, content.sets)
	t.not_null(back, "读档")
	if back != null:
		back.events.economy = rs.events.economy
		var s2 := PS.open(back)
		t.not_null(s2, "读档后叫得出")
		if s2 != null:
			t.eq(_shelf(s2), shelf, "读档：货不变")
			t.eq(s2.purse, purse_after_sale, "读档：钱袋不变")
			t.eq(s2.refreshed, 3, "读档：刷新记录不变")
			s2.leave()
	# 换图：免费换普通货，钱袋、回售物不动
	(rs.exhibit[PS.KEY] as Dictionary)["map"] = "another_map"
	var bal2 := rs.wallet.balance
	t.eq(flow.open_private_shop(), "", "换图后叫")
	s = rs.events.current_shop
	t.check(_shelf(s) != shelf, "换图换货")
	t.eq(rs.wallet.balance, bal2, "换图换货不收钱")
	t.eq(s.purse, purse_after_sale, "换图：钱袋不变")
	t.check(s.board.has_item(sold_uid), "换图：卖给他的还在")
	t.eq(String((rs.exhibit[PS.KEY] as Dictionary)["map"]), PS.map_key(rs), "记下新图")
	s.leave()
	Support.cleanup(PREFIX)


static func run_case(t: TestCase) -> void:
	t.begin("COLLECTOR-03 · 买来的直接放进展示柜；放不下不扣钱；连续买进卖出不赚钱")
	var got := Cat._begin(t, [])
	var flow := got[0] as GameFlow
	var rs := got[2] as RunState
	if rs == null:
		return
	rs.wallet.earn(3000, &"test")
	t.eq(flow.open_private_shop(), "", "开店")
	var s := rs.events.current_shop
	if s == null:
		return
	var inst := _cheapest(s)
	t.not_null(inst, "有普通货")
	if inst == null:
		return
	var price := s.goods_price(inst)
	var bal := rs.wallet.balance
	s.board.remove(inst.uid)
	t.check(_into_case(rs.board, inst), "放进展示柜")
	s.sync()
	t.check(s.deal(), "成交")
	t.eq(bal - rs.wallet.balance, price, "按标价扣钱")
	t.check(Showcase.shown(rs.board, inst), "成交后是展品")
	# 卖回去：拿回来的钱比付的少
	bal = rs.wallet.balance
	rs.board.remove(inst.uid)
	t.check(s.board.try_add(inst), "放回他棋盘")
	s.sync()
	t.check(s.deal(), "卖回成交")
	var back_money := rs.wallet.balance - bal
	t.check(back_money < price, "卖回 %d < 买入 %d：不赚钱" % [back_money, price])
	# 再买回来再卖：钱只会越来越少
	var start := rs.wallet.balance + price - back_money
	for i in 3:
		var tag := s.tag_price(inst)
		s.board.remove(inst.uid)
		if not rs.board.try_add(inst):
			break
		s.sync()
		s.deal()
		rs.board.remove(inst.uid)
		s.board.try_add(inst)
		s.sync()
		s.deal()
		t.check(tag > 0, "第 %d 轮标价 %d" % [i + 1, tag])
	t.check(rs.wallet.balance <= start - (price - back_money), "连续买进卖出：钱不涨")
	# 放不下：棋盘填满，商人的货拿不过来，不扣钱
	var other := _cheapest(s)
	if other != null:
		var full := GridInventory.new(Vector2i(1, 1), 0, false)
		var filler := ItemInstance.create(rs.items.get_def(&"copper_ore"))
		full.place(filler, Vector2i.ZERO, 0)
		bal = rs.wallet.balance
		s.board.remove(other.uid)
		t.check(not full.try_add(other), "放不下")
		t.check(s.board.place(other, other.origin, other.rotation), "退回他棋盘原位")
		s.sync()
		t.check(s.table_empty(), "桌上空着")
		t.check(not s.deal() or rs.wallet.balance == bal, "没成交")
		t.eq(rs.wallet.balance, bal, "放不下不扣钱")
	s.leave()
	Support.cleanup(PREFIX)


static func run_services(t: TestCase) -> void:
	t.begin("COLLECTOR-03 · 服务页：护卫 80 写进下一战、打完一战失效；医生 300 回 1 点体力，满体力不卖；秤上有东西不卖")
	var got := Cat._begin(t, [])
	var flow := got[0] as GameFlow
	var rs := got[2] as RunState
	if rs == null:
		return
	rs.wallet.earn(1000, &"test")
	t.eq(flow.open_private_shop(), "", "开店")
	var s := rs.events.current_shop
	if s == null:
		return
	t.check(s.service_rows.is_valid(), "有服务页")
	var rows: Array = s.service_rows.call()
	t.eq(rows.slice(0, 2).map(func(r: Dictionary) -> Array: return [String(r["id"]), int(r["price"])]), [["escort", 80], ["doctor", 300]], "头两项")
	t.check(rs.vitality.is_full(), "开局满体力")
	t.check(PS.why_not(rs, PS.DOCTOR, s) != "", "满体力：医生不卖")
	var bal := rs.wallet.balance
	t.check(String(s.buy_service.call(PS.DOCTOR)) != "", "满体力买不了")
	t.eq(rs.wallet.balance, bal, "没扣钱")
	rs.vitality.spend(1, &"test")
	var v := rs.vitality.current
	t.eq(String(s.buy_service.call(PS.DOCTOR)), "", "少 1 点：买医生")
	t.eq([rs.vitality.current, bal - rs.wallet.balance], [v + 1, 300], "回 1 点、扣 300")
	bal = rs.wallet.balance
	t.eq(String(s.buy_service.call(PS.ESCORT)), "", "雇护卫")
	t.eq(bal - rs.wallet.balance, 80, "扣 80")
	t.check(PS.why_not(rs, PS.ESCORT, s) != "", "一战一人：雇好了不再卖")
	t.eq(CollectorBattle.lit(rs.compile_player()).get("escort", {}), {"n": 1}, "写进下一战")
	PS.after_battle(rs)
	t.eq(CollectorBattle.lit(rs.compile_player()).get("escort", {}), {}, "打完一战：护卫走了")
	t.eq(PS.why_not(rs, PS.ESCORT, s), "", "能再雇")
	# 秤上有东西：不卖服务
	var inst := _cheapest(s)
	if inst != null:
		s.board.remove(inst.uid)
		rs.board.try_add(inst)
		s.sync()
		t.check(PS.why_not(rs, PS.ESCORT, s) != "", "秤上有东西：先清秤")
		s.cancel_table()
	s.leave()
	# 打完一战（信号）护卫就走
	rs.exhibit[PS.ESCORT_KEY] = true
	rs.events.battle_finished.emit(rs.current_node(), BattleResult.new(), true)
	t.check(not PS.escort_booked(rs), "battle_finished 之后护卫走了")
	Support.cleanup(PREFIX)


static func run_escort(t: TestCase) -> void:
	t.begin("COLLECTOR-03 · 护卫：敌人第一次直接命中整下挡掉，第二下照打；持续伤害不消耗")
	var ctx := Cat._ctx(Cat._player({"escort": {"n": 1}}), Cat._foe(1000.0, 0, [Cat._gun(9, 1.0, 20.0)]))
	H._advance_to(ctx, 1.0)
	t.eq(Cat._hp(ctx, 0), 100 * ONE, "第一下挡掉")
	H._advance_to(ctx, 2.0)
	t.eq(Cat._hp(ctx, 0), 80 * ONE, "第二下照打")
	ctx = Cat._ctx(Cat._player({"escort": {"n": 1}}), Cat._foe(1000.0))
	DamageResolver.deal(ctx, ctx.sides[0], 10 * ONE, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.EFFECT, "test_dot")
	t.eq(Cat._hp(ctx, 0), 90 * ONE, "非直接命中：照扣")
	t.check(not CollectorBattle.of(ctx.sides[0]).state.has("escort_used"), "护卫还在")
	ctx = Cat._ctx(Cat._player({}), Cat._foe(1000.0, 0, [Cat._gun(9, 1.0, 20.0)]))
	H._advance_to(ctx, 1.0)
	t.eq(Cat._hp(ctx, 0), 80 * ONE, "没雇护卫：照打")


static func run_entry(t: TestCase) -> void:
	t.begin("COLLECTOR-03 · 别的角色没有入口；战斗中叫不出；战前准备屏叫得出、收起回战前屏")
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts"])
	var flow := Support.flow(content, PREFIX)
	Support.pass_tutorials(flow)
	var rs := flow.begin(content.chapter, null, 5, [] as Array[int], null, [], null, &"", 0, -1, 0)
	if rs != null and rs.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(rs.map.entry_ids[0])
	t.not_null(rs, "开局（默认角色）")
	if rs != null:
		t.check(rs.character_id != PS.CHARACTER, "不是收藏家")
		t.eq(PS.reason(rs), "none", "别的角色：没有入口")
		t.check(flow.open_private_shop() != "", "叫不出")
		t.eq(CollectorBattle.lit(rs.compile_player()).get("escort", {}), {}, "别的角色不带护卫")
	Support.cleanup(PREFIX)
	var got := Cat._begin(t, [])
	flow = got[0] as GameFlow
	rs = got[2] as RunState
	if rs == null:
		return
	flow.screen = GameFlow.Screen.BATTLE
	t.eq(flow.open_private_shop(), "screen", "战斗中叫不出")
	flow.screen = GameFlow.Screen.PREBATTLE
	rs.events.pending_battle = {"node": rs.current_node().id, "type": "battle"}
	t.eq(flow.open_private_shop(), "", "战前准备屏叫得出")
	t.eq(flow.screen, GameFlow.Screen.SHOP, "进了商店屏")
	var s := rs.events.current_shop
	if s != null:
		s.leave()
	t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "收起回战前屏")
	rs.events.pending_battle = {}
	Support.cleanup(PREFIX)
