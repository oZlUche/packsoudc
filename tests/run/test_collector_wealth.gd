## COLLECTOR-05 收藏家的持金流六张牌：设计稿两个例子逐项算对；账本只认该认的；一掷千金按净消费在下一场自动生效；
## 没钱不报错；读档不重付；改信暂停、恢复后账本还在；别的角色抽不到
extends RefCounted

const W := preload("res://core/run/roles/collector_wealth.gd")
const Cat := preload("res://tests/run/test_collector_catalog.gd")
const PS := preload("res://core/run/roles/private_shop.gd")
const Support := preload("res://tests/run/flow_support.gd")
const ONE := StatMath.ONE
const ALL: Array[StringName] = [W.WEALTH, W.POMP, W.THROW, W.SQUANDER, W.GILDED, W.WORTH]


## 开一局收藏家，柜里 [param items]，钱包正好 [param gold]
static func _run(t: TestCase, gold: int, items: Array = []) -> RunState:
	var rs := Cat._begin(t, items)[2] as RunState
	if rs != null:
		rs.wallet.balance = gold
		rs.exhibit.erase(W.LEDGER)
	return rs


static func _take(rs: RunState, cards: Dictionary) -> void:
	var lv := LevelModule.of(rs)
	for id: StringName in ALL:
		lv.taken.erase(String(id))
	for id: StringName in cards:
		lv.taken[String(id)] = int(cards[id])


static func _nums(rs: RunState) -> Array:
	var s := W.snapshot(rs)
	return [s["armor"], s["physical"], s["stake"]]


static func run_example(t: TestCase) -> void:
	t.begin("COLLECTOR-05 · 设计稿的例子：3000 金，投 2000、付 80；各张牌逐项叠上去")
	var rs := _run(t, 3000)
	if rs == null:
		return
	t.check(rs.wallet.spend(2000, &"collector_invest"), "投资 2000")
	t.eq(PS.buy(PS.ESCORT, rs), "", "付 80 雇一个人")
	t.eq([rs.wallet.balance, W.spent(rs)], [920, 2080], "B 920，S 2080")
	t.eq(_nums(rs), [0, 0, 0], "一张牌都没有：什么都没有")
	_take(rs, {W.WEALTH: 1})
	t.eq(_nums(rs), [0, 46, 0], "财大气粗：46")
	_take(rs, {W.WEALTH: 1, W.SQUANDER: 1})
	t.eq(_nums(rs), [0, 98, 0], "加千金散尽：98")
	_take(rs, {W.WEALTH: 1, W.SQUANDER: 1, W.POMP: 1, W.GILDED: 2, W.THROW: 1})
	t.eq(_nums(rs), [55, 137, 0], "拿牌前的消费不追溯")
	rs.wallet.spend(20, &"shop_refresh")
	t.eq(W.pending_damage(rs), 2, "一级累计 2")
	_take(rs, {W.WEALTH: 1, W.SQUANDER: 1, W.POMP: 1, W.GILDED: 2, W.THROW: 2})
	rs.wallet.spend(200, &"shop")
	rs.wallet.earn(60, &"shop_sell")
	rs.wallet.spend(100, &"service_doctor")
	rs.wallet.earn(100, &"service_doctor")
	t.eq(W.pending_damage(rs), 37, "一级 2 加二级净购 35，退款冲回")
	var spec := rs.compile_player()
	t.eq(CollectorBattle.lit(spec)["wealth"], {"armor": 45, "physical": 131, "stake": 37}, "余额 760，累计消费 2240")
	t.eq(_nums(rs), [45, 131, 37], "重复预览不清空")
	rs.hooks.before_battle(spec, Cat._foe(1000.0), &"battle")
	t.eq([rs.wallet.balance, W.spent(rs)], [760, 2240], "开战不扣钱，累计消费不变")
	t.eq(int(CollectorBattle.lit(rs.compile_player())["wealth"]["stake"]), 0, "下一场不重复")
	_take(rs, {W.WEALTH: 1, W.POMP: 3, W.THROW: 3, W.GILDED: 3})
	rs.wallet.spend(1, &"shop_refresh")
	rs.wallet.spend(2, &"collector_invest")
	t.eq(_nums(rs), [68, 83, 1], "满级合计 3 金，按一半向下取整")
	Support.cleanup(Cat.PREFIX)


static func run_worth(t: TestCase) -> void:
	t.begin("COLLECTOR-05 · 身价：柜内估值算进持金伤害和金甲，不算进一掷千金；候选写出受益的牌")
	var rs := _run(t, 920, [&"golden_horn"])
	if rs == null:
		return
	rs.exhibit[W.LEDGER] = {"paid": 2080}
	var lv := LevelModule.of(rs)
	t.check(lv.card_text(W.WORTH).ends_with(UiText.t("role.worth_none")), "一张受益的牌都没有：直说")
	var v := int(W.CollectorExhibit.appraise(rs.board)["value"])
	t.check(v > 0, "柜里有展品（估值 %d）" % v)
	_take(rs, {W.WEALTH: 1, W.SQUANDER: 1, W.POMP: 1, W.GILDED: 2, W.THROW: 2, W.WORTH: 1})
	t.eq(v, 1000, "柜里的展品正好值 1000")
	t.eq(_nums(rs), [115, 207, 0], "柜内估值与旧账不增加真实伤害")
	var text := lv.card_text(W.WORTH)
	t.check(text.contains("财大气粗") and text.contains("金甲"), "候选列出受益的牌：%s" % text)
	t.check(lv.card_text(W.SQUANDER).contains("2080"), "千金散尽写出已花多少")
	Support.cleanup(Cat.PREFIX)


static func run_ledger(t: TestCase) -> void:
	t.begin("COLLECTOR-05 · 账本：服务刷新直接加、买卖算全趟净支出、卖货冲不掉投资、退款冲原账；撤离费、事件、收入不算")
	var rs := _run(t, 10000)
	if rs == null:
		return
	rs.wallet.spend(300, &"shop")
	rs.wallet.earn(100, &"shop_sell")
	t.eq(W.spent(rs), 200, "买 300 卖 100：净 200")
	rs.wallet.earn(900, &"shop_sell")
	t.eq(W.spent(rs), 0, "卖得更多：最低零")
	rs.wallet.spend(500, &"service_doctor")
	rs.wallet.spend(20, &"shop_refresh")
	t.eq(W.spent(rs), 520, "卖货冲不掉服务和刷新")
	rs.wallet.spend(700, &"shop")
	t.eq(W.spent(rs), 520, "再买 700：全趟净支出刚好抵平")
	rs.wallet.earn(500, &"service_doctor")
	t.eq(W.spent(rs), 20, "服务退款冲销原账")
	for reason: StringName in [&"extract", &"event", &"ransom", &"bet"]:
		rs.wallet.spend(50, reason)
	rs.wallet.earn(50, &"exhibit")
	t.eq(W.spent(rs), 20, "撤离费、事件、赎金、赌桌、巡展收入都不算")
	t.check(not rs.wallet.spend(999999, &"shop"), "钱不够")
	t.eq(W.spent(rs), 20, "失败的交易不算")
	Support.cleanup(Cat.PREFIX)


static func run_save_and_faith(t: TestCase) -> void:
	t.begin("COLLECTOR-05 · 没钱不报错；读档不重付；改信暂停、恢复后账本还在；牌池只给收藏家")
	var got := Cat._begin(t, [])
	var rs := got[2] as RunState
	if rs == null:
		return
	var content := got[1] as TestSupport.Content
	var lv := LevelModule.of(rs)
	rs.exhibit.erase(W.LEDGER)
	t.eq([W.WEALTH, W.GILDED, W.WORTH].filter(lv.eligible), [W.WEALTH, W.GILDED, W.WORTH], "三张没有前置的能出")
	t.eq([W.POMP, W.THROW, W.SQUANDER].filter(lv.eligible), [], "另外三张要先拿财大气粗")
	_take(rs, {W.WEALTH: 1})
	t.eq([W.POMP, W.THROW, W.SQUANDER].filter(lv.eligible), [W.POMP, W.THROW, W.SQUANDER], "拿了就能出")
	_take(rs, {W.WEALTH: 1, W.POMP: 3, W.THROW: 3, W.SQUANDER: 1, W.GILDED: 3})
	t.eq([W.WEALTH, W.POMP, W.THROW, W.SQUANDER, W.GILDED].filter(lv.eligible), [], "满级退池")
	rs.wallet.balance = 0
	var spec := rs.compile_player()
	t.check(not CollectorBattle.lit(spec).has("wealth"), "一分钱没有：不写进战斗")
	rs.hooks.before_battle(spec, Cat._foe(10.0), &"battle")
	t.eq(rs.wallet.balance, 0, "也不扣钱")
	rs.wallet.balance = 1000
	rs.wallet.spend(500, &"collector_invest")
	var d: Variant = JSON.parse_string(JSON.stringify(rs.to_dict()))
	var back := RunState.from_dict(d, rs.chapter, content.items, content.enemies)
	t.not_null(back, "读得回来")
	if back != null:
		t.eq([back.wallet.balance, W.spent(back), W.pending_damage(back)], [500, 500, 250], "读档保留未结算伤害")
		back.hooks.before_battle(back.compile_player(), Cat._foe(1000.0), &"battle")
		t.eq([back.wallet.balance, W.pending_damage(back)], [500, 0], "开战清空且不扣钱")
	t.eq((d as Dictionary)["exhibit"][W.LEDGER], {"paid": 500.0}, "账本跟着存档")
	rs.selected_faith = &"brute"
	var paused := W.snapshot(rs)
	t.eq([paused["physical"], paused["stake"]], [0, 0], "改信：暂停结算")
	rs.wallet.spend(100, &"service_doctor")
	rs.selected_faith = &""
	t.eq(W.pending_damage(rs), 250, "暂停期间的消费不追加伤害")
	t.eq([W.spent(rs), W.snapshot(rs)["physical"]], [600, 77], "恢复：账本一直在记")
	rs.character_id = &"marcus"
	t.eq(ALL.filter(lv.eligible), [], "别的角色抽不到")
	t.eq(W.snapshot(rs)["physical"], 0, "也没有效果")
	Support.cleanup(Cat.PREFIX)


## 开场的结算记录：[[出处, 类型, 量]]
static func _hits(r: BattleResult) -> Array:
	var out := []
	for raw in r.log:
		var e := raw as BattleEvent
		if e != null and e.name == BattleEvent.DAMAGE and e.side == 1:
			out.append(["true" if e.payload.has("pure") else String(e.payload.get("type", "")), StatMath.to_int(int(e.payload.get("amount", 0)))])
	return out


static func run_battle(t: TestCase) -> void:
	t.begin("COLLECTOR-05 · 开场先物理再真实，然后才轮到连弩台；物理过护甲、真实不过；目标倒下就停；每场一次")
	var exhibit := {"crossbow": {"arrows": 1, "dmg": 10, "every_ms": 60000}, "wall": {"armor": 18}, "wealth": {"armor": 20, "physical": 30, "stake": 40}}
	var me := Cat._player(exhibit)
	var r := BattleSim.run(me, Cat._foe(500.0, 10), RandomNumberGenerator.new(), 5.0)
	t.eq(_hits(r).slice(0, 3), [["physical", 20], ["true", 40], ["physical", 10]], "30 物理被 10 护甲挡掉一截，40 真实全额，再是弩箭")
	t.eq(_hits(r).filter(func(h: Array) -> bool: return h[0] == "true").size(), 1, "真实只打一次")
	var armor := r.log.filter(func(e: BattleEvent) -> bool: return e.side == 0 and String(e.payload.get("key", "")) == String(BattleStats.RES_ARMOR))
	t.check(not armor.is_empty() and int((armor.back() as BattleEvent).payload["current"]) == 38 * ONE, "金甲和铁壁相加：38")
	r = BattleSim.run(me, Cat._foe(15.0), RandomNumberGenerator.new(), 5.0)
	t.eq([_hits(r).size(), r.winner], [1, 0], "第一下就倒：后面的不打了")
