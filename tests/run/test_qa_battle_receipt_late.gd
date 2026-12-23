## QA-Battle-Receipt（L1-15 跨场晚到回执）：支付按结算身份入账。
## 真打第一场（88 → 128，实收 40）后截下支付点交出的回执；离开，再在同一个点 / 另一个点锁第二场（结算中）。
## 旧回执晚到：不填进第二场、不新建账、不切走当前这一笔、不改第一笔；之后第二场自己的 17 照常入账。
## 另核：真实支付带着本场身份；不带身份的调用不能给别的点建账。
extends RefCounted

const T := preload("res://tests/run/test_p07_battle_receipt.gd")
const B := preload("res://core/run/p07/p07_battle_receipt.gd")


## 真打第一场并截下支付点的回执：返回 [run, 第一个点, 回执]；开不了局 = []
static func _first(seed_: int) -> Array:
	var run := T._run(seed_, 88)
	var node := T._foe(run) if run != null else null
	if node == null:
		return []
	T._flat(run, 30)
	T._mods(run, 1.2, 10.0)
	var cap: Array = []
	var grab := func(_n: MapNode, d: Dictionary) -> void: cap.append(d.duplicate(true))
	run.events.battle_paid.connect(grab)
	T._fight(run, node)
	run.events.battle_paid.disconnect(grab)
	return [run, node, cap[0] if cap.size() == 1 else {}]


static func _other(run: RunState, node: MapNode) -> MapNode:
	var ids := run.map.node_ids()
	ids.sort()
	for id in ids:
		if id != node.id:
			return run.map.get_node(id)
	return null


static func run_real_carries_id(t: TestCase) -> void:
	t.begin("QA-Battle-Receipt · 真实支付点交出的回执带着这一场的结算身份")
	var f := _first(51)
	if f.is_empty():
		t.check(false, "开局图上有战斗点")
		return
	var run: RunState = f[0]
	var paid: Dictionary = f[2]
	var one := B.current(run)
	t.eq([String(paid.get("receipt", "")), int(paid.get("got", -1))], [String(one["id"]), 40], "回执身份 = 第一笔的身份，实收 40")
	t.eq([one["state"], one["got"], run.wallet.balance], [B.PAID, 40, 128], "第一笔已入账 40，钱包 128")
	t.check(not B.pay(run, f[1], paid), "同一张回执立即再交一遍：不收")


static func _late(t: TestCase, same: bool, settled_first: bool) -> void:
	var tag := ("同点" if same else "异点") + ("·第二场已入账" if settled_first else "·第二场结算中")
	var f := _first(51 if same else 52)
	if f.is_empty():
		t.check(false, "%s：开局图上有战斗点" % tag)
		return
	var run: RunState = f[0]
	var node: MapNode = f[1]
	var old: Dictionary = f[2]
	var one := B.current(run)
	B.leave(run, String(one["id"]))
	var next := node if same else _other(run, node)
	run.travel.current_id = next.id     # 构造：玩家站到第二场的点
	var two := B.open(run, next, {"type": "battle"})
	if settled_first:
		t.check(B.pay(run, next, {"receipt": two, "base": 17, "merit": 17, "before": 128, "got": 17, "after": 145}), "%s：第二场自己的 17 入账" % tag)
	var rows := B.book(run).size()
	t.check(not B.pay(run, node, old), "%s：第一场的旧回执晚到，不收" % tag)
	t.eq(B.book(run).size(), rows, "%s：没多出一笔" % tag)
	t.eq(String(run.battle_receipt["current"]), two, "%s：当前仍是第二场" % tag)
	t.eq(B.page_id(run), two, "%s：这一页仍认第二场" % tag)
	var e1 := B.entry(run, String(one["id"]))
	t.eq([e1["state"], e1["got"], e1["after"]], [B.LEFT, 40, 128], "%s：第一笔原样（已离开、40、入账后 128）" % tag)
	if not settled_first:
		t.eq([B.view(run, two)["state"], B.view(run, two)["got"], B.log_amount(run, next, -1)], [B.SETTLING, 0, -1], "%s：第二场仍结算中，没被填 40，日志不取旧数" % tag)
		t.check(B.pay(run, next, {"receipt": two, "base": 17, "merit": 17, "before": 128, "got": 17, "after": 145}), "%s：随后第二场的 17 照常入账" % tag)
	var v := B.view(run, two)
	t.eq([v["state"], v["got"], v["gain"], B.log_amount(run, next, -1)], [B.PAID, 17, true, 17], "%s：第二场本战 +17、已入账，日志 17" % tag)
	t.check(not B.view(run, String(one["id"]))["gain"], "%s：离开的第一页不重亮" % tag)
	t.eq(run.wallet.balance, 128, "%s：本模块不动钱包（仍 128）" % tag)


static func run_late_same_settling(t: TestCase) -> void:
	t.begin("QA-Battle-Receipt · 同点：第二场已开未结算时旧回执晚到")
	_late(t, true, false)


static func run_late_same_paid(t: TestCase) -> void:
	t.begin("QA-Battle-Receipt · 同点：第二场已入账后旧回执晚到")
	_late(t, true, true)


static func run_late_other_settling(t: TestCase) -> void:
	t.begin("QA-Battle-Receipt · 异点：第二场已开未结算时旧回执晚到")
	_late(t, false, false)


static func run_late_other_paid(t: TestCase) -> void:
	t.begin("QA-Battle-Receipt · 异点：第二场已入账后旧回执晚到")
	_late(t, false, true)


static func run_no_id_no_new_row(t: TestCase) -> void:
	t.begin("QA-Battle-Receipt · 不带身份：只认最近一笔、同一个点、未入账；不给别的点建账，也不认错身份")
	var f := _first(53)
	if f.is_empty():
		t.check(false, "开局图上有战斗点")
		return
	var run: RunState = f[0]
	var node: MapNode = f[1]
	var other := _other(run, node)
	var rows := B.book(run).size()
	t.check(not B.pay(run, other, {"got": 5}), "别的点、无身份：不收")
	t.check(not B.pay(run, node, {"got": 5}), "同点、无身份、已入账：不收")
	t.check(not B.pay(run, node, {"receipt": "nope", "got": 5}), "认不得的身份：不收")
	var two := B.open(run, other, {"type": "battle"})
	t.check(not B.pay(run, node, {"receipt": two, "got": 5}), "身份对、点不对：不收")
	t.check(B.pay(run, other, {"got": 9}), "无身份、最近一笔同点未入账：照记")
	t.eq([B.book(run).size(), B.view(run, two)["got"]], [rows + 1, 9], "只多了 open 的那一笔，实收 9")
