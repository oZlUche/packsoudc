## 655：转卖对账事务测试 —— 锁定拒绝、交换取消、卖出回购、买下新货、离店重进后折扣失效再回购
extends RefCounted

const H := preload("res://tests/run/test_shop_barter_290.gd")
const Ledger := preload("res://core/run/mod_655/resale_ledger.gd")
const Erosion := preload("res://core/run/erosion/item_erosion.gd")
const SEED: int = 655


static func run_resale(t: TestCase) -> void:
	t.begin("mod_655_resale")
	_scenario(t)


static func collect() -> Dictionary:
	return _scenario(null)


## 记一条检查：有 TestCase 就交给它，同时收进错误表
static func _ck(t: TestCase, errs: Array[String], cond: bool, msg: String) -> void:
	if t != null:
		t.check(cond, msg)
	if not cond:
		errs.append(msg)


## 独立期望：位置、侵蚀层、上限、是否商人的
static func _ex(exp: Dictionary, inst: ItemInstance, loc: String, c: int, l: int, own: bool) -> void:
	if inst != null:
		exp[inst.uid] = [loc, c, l, own]


static func _find_knife(s: ShopSession) -> ItemInstance:
	for v: Variant in s.board.items():
		var inst: ItemInstance = v as ItemInstance
		if inst != null and inst.def != null and inst.def.id == &"knife":
			return inst
	return null


static func _scenario(t: TestCase) -> Dictionary:
	var errs: Array[String] = []
	var led: Ledger = Ledger.new()
	var items: ItemDatabase = H._items()
	var node: MapNode = H._node(SEED)
	node.content[ShopSession.FIXED_KEY] = ["knife"]
	var wallet: Wallet = Wallet.new(5000)
	var rules: EconomyRules = H._rules(3)
	var shop: ShopSession = H._shop(items, wallet, node, rules)
	var c: ItemInstance = _find_knife(shop)
	_ck(t, errs, c != null, "固定货里应有 knife")
	if c == null:
		return {"ok": false, "errors": errs, "rows": led.rows, "seed": SEED}
	var a: ItemInstance = H._own(shop, items, &"knife")
	var b: ItemInstance = H._own(shop, items, &"knife")
	Erosion.add(a, 3)
	Erosion.add(a, 3)
	Erosion.add(b, 4)
	_ck(t, errs, Erosion.count(c) == 0 and Erosion.limit(c) == 3, "新货 C 应为 0/3")
	_ck(t, errs, a.uid != b.uid and b.uid != c.uid and a.uid != c.uid, "三件同名物品 UID 各异")
	var exp: Dictionary = {}
	_ex(exp, a, "bag", 2, 3, false)
	_ex(exp, b, "bag", 1, 4, false)
	_ex(exp, c, "merchant", 0, 3, true)
	led.capture("before", shop, exp)
	# 锁着的 B 放上桌：成交被拒，状态不变，然后取消
	b.set_locked(true)
	_ck(t, errs, H._give(shop, b), "实物转移成功")
	_ex(exp, b, "merchant", 1, 4, false)
	led.capture("locked_staged", shop, exp)
	var locked_state := b.state.duplicate(true)
	_ck(t, errs, not shop.deal(), "锁定物不能成交")
	_ck(t, errs, b.state == locked_state, "拒绝后物品状态不变")
	led.capture("locked_after", shop, exp)
	shop.cancel_table()
	_ex(exp, b, "bag", 1, 4, false)
	led.capture("locked_cancel", shop, exp)
	b.set_locked(false)
	# A 换 C：摆上桌后取消
	_ck(t, errs, H._give(shop, a), "实物转移成功")
	_ck(t, errs, H._take(shop, c), "实物转移成功")
	_ex(exp, a, "merchant", 2, 3, false)
	_ex(exp, c, "bag", 0, 3, true)
	led.capture("swap_staged", shop, exp)
	shop.cancel_table()
	_ex(exp, a, "bag", 2, 3, false)
	_ex(exp, c, "merchant", 0, 3, true)
	led.capture("swap_cancel", shop, exp)
	# 卖出 A，同一次进店回购
	_ck(t, errs, H._give(shop, a), "实物转移成功")
	_ck(t, errs, shop.deal(), "卖出 A 成交")
	_ck(t, errs, shop.resale.has(a.uid), "A 记入回购价")
	_ex(exp, a, "merchant", 2, 3, true)
	led.capture("sold_a", shop, exp)
	_ck(t, errs, H._take(shop, a), "实物转移成功")
	_ck(t, errs, shop.deal(), "回购 A 成交")
	_ck(t, errs, not shop.resale.has(a.uid), "回购后清掉回购价")
	_ex(exp, a, "bag", 2, 3, false)
	led.capture("buyback_a", shop, exp)
	# 真正买下没动过的 C
	_ck(t, errs, H._take(shop, c), "实物转移成功")
	_ck(t, errs, shop.deal(), "买下 C 成交")
	_ex(exp, c, "bag", 0, 3, false)
	led.capture("bought_c", shop, exp)
	# 再卖 A、刷新、回购
	_ck(t, errs, H._give(shop, a), "实物转移成功")
	_ck(t, errs, shop.deal(), "再卖 A 成交")
	_ex(exp, a, "merchant", 2, 3, true)
	led.capture("resold_before_refresh", shop, exp)
	shop.refreshes = 1
	_ck(t, errs, shop.refresh(), "实际刷新成功")
	_ck(t, errs, shop.resale.has(a.uid), "刷新保留回购资格")
	led.capture("resold_refresh", shop, exp)
	_ck(t, errs, H._take(shop, a), "实物转移成功")
	_ck(t, errs, shop.deal(), "刷新后回购 A 成交")
	_ex(exp, a, "bag", 2, 3, false)
	led.capture("buyback_refresh", shop, exp)
	# 第三次卖出，离店后同一节点重进，接回原来的容器
	_ck(t, errs, H._give(shop, a), "实物转移成功")
	_ck(t, errs, shop.deal(), "第三次卖 A 成交")
	_ex(exp, a, "merchant", 2, 3, true)
	led.capture("sold_before_leave", shop, exp)
	var uid_a: int = a.uid
	shop.leave()
	led.capture("left", shop, exp)
	var shop2: ShopSession = ShopSession.new(node, rules, items, wallet, 0.3)
	shop2.home_board = shop.home_board
	shop2.home_ground = shop.home_ground
	var a2: ItemInstance = shop2.board.get_item(uid_a)
	_ck(t, errs, a2 != null, "重进后 A 仍在商人棋盘")
	if a2 != null:
		_ck(t, errs, not shop2.resale.has(uid_a), "离店后回购折扣失效")
		_ck(t, errs, shop2.tag_price(a2) == shop2.price_of(a2.def), "重进后按正常售价挂牌")
		led.capture("reopen", shop2, exp)
		_ck(t, errs, H._take(shop2, a2), "实物转移成功")
		_ck(t, errs, shop2.deal(), "重进后买回 A 成交")
		_ex(exp, a2, "bag", 2, 3, false)
		led.capture("reopen_buyback", shop2, exp)
		_ck(t, errs, shop2.home_board.get_item(uid_a) == a2, "重进后取回实际恢复的实例")
	# 关闭的账本与空店都不记账
	var off: Ledger = Ledger.new()
	off.enabled = false
	_ck(t, errs, off.capture("off", shop2, exp).is_empty() and off.rows.is_empty(), "关闭账本不记")
	_ck(t, errs, led.capture("null", null, exp).is_empty(), "空店返回空")
	for e: String in led.errors:
		_ck(t, errs, false, e)
	return {"ok": errs.is_empty(), "errors": errs, "rows": led.rows, "seed": SEED}
