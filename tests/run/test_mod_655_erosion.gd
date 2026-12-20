## 655：转卖与侵蚀的集成测试 —— 卖出期间不被侵蚀、回购后成为唯一候选、账本只读不推随机数、暂停/恢复、第 3 层损毁恰好一次
extends RefCounted

const Ledger := preload("res://core/run/mod_655/resale_ledger.gd")
const H := preload("res://tests/run/test_shop_barter_290.gd")
const A9 := preload("res://tests/run/test_ten_ascensions_320.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const SEED := 655


static func run_erosion(t: TestCase) -> void:
	t.begin("655 · 转卖与 A9 道具侵蚀：卖出不侵蚀、回购后唯一候选、账本只读、暂停恢复、损毁一次")
	var r: Dictionary = collect()
	t.check(bool(r["ok"]), "655 整体通过（seed %d）" % int(r["seed"]))
	for e: String in (r["errors"] as Array[String]):
		t.check(false, e)


## 真实成交；返回值是 false 记一笔
static func _deal(shop: ShopSession, errs: Array[String], what: String) -> void:
	if not shop.deal():
		errs.append("%s：成交失败" % what)


## 快照；fixture = 构造出来的状态（不是真结算的结果）
static func _cap(led: Ledger, label: String, shop: ShopSession, exp: Dictionary, fixture: bool) -> void:
	var snap: Dictionary = led.capture(("构造:" if fixture else "实结算:") + label, shop, exp) as Dictionary
	if not snap.is_empty():
		snap["fixture"] = fixture


static func collect() -> Dictionary:
	var errs: Array[String] = []
	var led: Ledger = Ledger.new()
	var c: Variant = NodeScreens._content()
	var run: RunState = A9._a9_run(c, SEED)
	if run == null or run.travel == null or run.travel.erosion == null:
		if run != null:
			run.dispose()
		return {"ok": false, "errors": ["进阶九开局、有侵蚀"] as Array[String], "rows": [], "seed": SEED}
	var items: ItemDatabase = c.items as ItemDatabase
	var node: MapNode = run.map.get_node(run.map.node_ids()[0])
	A9._deepen(run, node, 2)
	var shop: ShopSession = H._shop(items, Wallet.new(5000), H._node(SEED), H._rules(2))
	# 同名实物，层数和上限独立构造
	const knife := &"knife"
	var a: ItemInstance = H._own(shop, items, knife)
	var b: ItemInstance = H._own(shop, items, knife)
	ItemErosion.add(a, 3)
	ItemErosion.add(a, 3)
	ItemErosion.add(b, 4)
	_cap(led, "A2/3 B1/4 在包里", shop, {a.uid: ["bag", 2, 3, false], b.uid: ["bag", 1, 4, false]}, true)
	# 真实卖出 A
	if not H._give(shop, a):
		errs.append("A 上桌失败")
	_deal(shop, errs, "卖出 A")
	_cap(led, "A 卖给商人", shop, {a.uid: ["merchant", 2, 3, true], b.uid: ["bag", 1, 4, false]}, false)
	# 临时把店里的棋盘挂成 run.board
	var old_board: GridInventory = run.board
	run.board = shop.home_board
	var rng0: Dictionary = run.rng.to_dict().duplicate(true)
	_cap(led, "结算前", shop, {a.uid: ["merchant", 2, 3, true], b.uid: ["bag", 1, 4, false]}, false)
	var rng_ok := run.rng.to_dict() == rng0
	if not rng_ok:
		errs.append("账本快照推进了 run.rng")
	if led.rows.back()["candidates"] != [b.uid]:
		errs.append("商人持有 A 时只有 B 应入选")
	var field: ErosionField = run.travel.erosion
	field.settle(node, true)
	_cap(led, "A 在商人手里时侵蚀", shop, {a.uid: ["merchant", 2, 3, true], b.uid: ["bag", 2, 4, false]}, false)
	# B 放到地上，真实回购 A
	shop.home_board.remove(b.uid)
	var ground_ok: bool = shop.home_ground.admit(b)
	shop.sync()
	if not ground_ok:
		errs.append("B 放不到地上")
	if not H._take(shop, a):
		errs.append("A 回包失败")
	_deal(shop, errs, "回购 A")
	_cap(led, "回购 A、B 在地上", shop, {a.uid: ["bag", 2, 3, false], b.uid: ["ground", 2, 4, false]}, false)
	var last: Dictionary = led.rows.back() as Dictionary
	if (last.get("candidates", []) as Array) != [a.uid]:
		errs.append("回购后 A 应是唯一候选")
	# 关掉账本：不写行；再打开
	var n_rows: int = led.rows.size()
	led.enabled = false
	var off: Dictionary = led.capture("关闭中", shop, {}) as Dictionary
	if not off.is_empty() or led.rows.size() != n_rows:
		errs.append("关闭的账本仍在记录")
	# 暂停侵蚀模块：保留旧引用，结算无效
	run.set_module_enabled(&"erosion", false)
	field.settle(node, true)
	led.enabled = true
	if not field.paused():
		errs.append("暂停后 field.paused() 应为真")
	field.settle(node, true)
	_cap(led, "暂停中结算", shop, {a.uid: ["bag", 2, 3, false], b.uid: ["ground", 2, 4, false]}, false)
	run.set_module_enabled(&"erosion", true)
	if run.travel.erosion != field or field.paused():
		errs.append("恢复后侵蚀场应是同一个且不再暂停")
	# 真正走进：A 到第 3 层，恰好损毁一次
	var hits: Array[Dictionary] = []
	var on_gone: Callable = func(inst: ItemInstance, reason: StringName) -> void:
		hits.append({"inst": inst, "reason": reason})
	run.item_destroyed.connect(on_gone)
	field.settle(node, true)
	run.item_destroyed.disconnect(on_gone)
	_cap(led, "走进后 A 损毁", shop, {a.uid: ["gone", 0, 0, false], b.uid: ["ground", 2, 4, false]}, false)
	if not led.rows.back()["candidates"].is_empty():
		errs.append("损毁后背包应无候选")
	if hits.size() != 1 or (hits[0]["inst"] as ItemInstance) != a:
		errs.append("A 应恰好损毁一次（实际 %d 次）" % hits.size())
	if ItemErosion.count(a) != 3 or ItemErosion.limit(a) != 3 or hits.is_empty() or hits[0]["reason"] != &"erosion":
		errs.append("销毁前应为侵蚀 3/3")
	if shop.home_board.has_item(a.uid):
		errs.append("A 损毁后仍在棋盘上")
	if ItemErosion.count(b) != 2 or ItemErosion.limit(b) != 4:
		errs.append("B 应保持 2/4")
	run.board = old_board
	run.dispose()
	for e: String in led.errors:
		errs.append(e)
	return {"ok": errs.is_empty(), "errors": errs, "rows": led.rows, "seed": SEED, "rng_unchanged": rng_ok, "destroyed_uid": a.uid, "destroyed_count": hits.size()}
