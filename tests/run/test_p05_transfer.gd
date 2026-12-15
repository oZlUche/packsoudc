## P05-6 词条转移（Codex docs/collaboration/推进/P05-6-transfer.md）：费用配置、双盾成功（执行单的例子）、选错位与各类配对拒绝零变化、
## 与刷新共用锁位、种类隔离、写失败完整回滚（来源原页原位原朝向、仓库顺序）。预期照执行单的例子与规则表手抄，不拿 [AffixTransfer] 生成
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/run/test_p05_refresh.gd")
const F := preload("res://tests/run/test_p05_fill.gd")
const KITE := &"kite_shield"
const STEEL := &"steel_round_shield"
## 设计答复：稀有度 → [金, 尘]
const FEES := {1: [10, 5], 2: [20, 10], 3: [40, 20], 4: [80, 40]}


## 一件掉落来的盾，词条照 [param rolls]（[[id, 值], ...]）手写
static func _shield(items: ItemDatabase, id: StringName, rolls: Array, src: String = ItemAffixes.SRC_LOOT) -> ItemInstance:
	var inst := ItemInstance.create(items.get_def(id), 0)
	var rs: Array = []
	for pair in rolls:
		rs.append({"id": String(pair[0]), "value": int(pair[1])})
	inst.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": src, "slots": rolls.size(), "rolls": rs}
	return inst


## 余额、计数、待选、仓库里全部实物（uid、页、位置、朝向、状态）和枚举顺序
static func _snap(f: GameFlow) -> String:
	var things: Array = []
	for raw in f.meta.warehouse.items():
		var it := raw as ItemInstance
		things.append([it.uid, f.meta.warehouse.page_of(it.uid), it.origin, it.rotation, it.state])
	return AffixRefresh.canon({"funds": f.meta.funds, "dust": f.meta.dust, "ops": f.meta.process_ops, "fills": f.meta.fill_ops,
		"transfers": f.meta.transfer_ops, "pending": f.meta.process_pending, "items": str(things)})


static func _quote(f: GameFlow, target: int, t: int, source: int, s: int) -> Dictionary:
	return AffixTransfer.plan(f.meta, target, t, source, s, f.items)


static func run_config(t: TestCase) -> void:
	t.begin("P05-6 · 费用配置：process.transfer 按设计答复四档、正整数；缺行、零、多出档位导入报错；刷新、补槽费率不变")
	var r := ItemAffixes.load_rules(ItemAffixes.PATH)
	for rarity in FEES:
		t.eq(AffixTransfer.fee(rarity, r), {"funds": FEES[rarity][0], "dust": FEES[rarity][1]}, "稀有度 %d：%d 金 %d 尘" % [rarity, FEES[rarity][0], FEES[rarity][1]])
	t.eq(AffixTransfer.fee_problems(r), [] as Array[String], "现有配置没有问题")
	t.eq([AffixRefresh.fee(2, r), AffixFill.fee(2, r)], [{"funds": 20, "dust": 10}, {"funds": 40, "dust": 20}], "刷新、补槽费率没被改")
	var cases := {
		"缺第 3 档": func(x: Dictionary) -> void: (x["process"]["transfer"] as Dictionary).erase("3"),
		"零": func(x: Dictionary) -> void: x["process"]["transfer"]["1"] = {"funds": 10, "dust": 0},
		"多出第 0 档": func(x: Dictionary) -> void: x["process"]["transfer"]["0"] = {"funds": 1, "dust": 1},
		"整张缺": func(x: Dictionary) -> void: (x["process"] as Dictionary).erase("transfer"),
	}
	for name in cases:
		var bad := r.duplicate(true)
		(cases[name] as Callable).call(bad)
		t.check(not AffixTransfer.fee_problems(bad).is_empty(), "%s：导入报错" % name)
	var report := ImportReport.new()
	var bad2 := r.duplicate(true)
	(bad2["process"]["transfer"] as Dictionary).erase("4")
	ContentImporter.validate_affix_rules(ContentImporter.Context.new(), report, bad2)
	t.check(report.errors.any(func(e: Dictionary) -> bool: return str(e).contains("process.transfer.4")), "导入器把 process.transfer.4 报成错误")


static func run_shields(t: TestCase) -> void:
	t.begin("P05-6 · 执行单的例子：蓝色鸢盾（格挡 +1、贴边格挡 +1）第 2 条换成钢圆盾的留白 → 980 / 990、锁第 2 位、钢圆盾消失、另一面同款还在；重进相同；重交不再扣不再吃")
	var c := R._content()
	var items := c.items
	var kite := _shield(items, KITE, [["flat", 1], ["edge", 1]])
	var steel := _shield(items, STEEL, [["flat", 1], ["room", 2]])
	var steel2 := _shield(items, STEEL, [["flat", 1], ["room", 2]])
	var f := R._flow(c, [kite, steel, steel2])
	var count := f.meta.warehouse.item_count()
	var p := _quote(f, kite.uid, 1, steel.uid, 1)
	t.eq(String(p["why"]), "", "能转")
	t.eq([p["old"], p["new"], p["fee"]], [{"id": "edge", "value": 1}, {"id": "room", "value": 2}, {"funds": 20, "dust": 10}], "旧条贴边 1、新条留白 2、蓝档 20 金 10 尘")
	t.eq((p["loss"] as Dictionary)["rolls"], [{"id": "flat", "value": 1}], "损失：钢圆盾的格挡 +1 跟着消失")
	var bk := String(p["key"])
	var got := f.transfer_affix(kite.uid, 1, steel.uid, 1, bk)
	t.eq(String(got["why"]), "", "转了")
	t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops, f.meta.transfer_ops, f.meta.fill_ops], [980, 990, 1, 1, 0], "扣 20 金 10 尘，总次数、转移次数各 1")
	var data := ItemAffixes.of(kite)
	t.eq(AffixRefresh.canon(data["rolls"]), AffixRefresh.canon([{"id": "flat", "value": 1}, {"id": "room", "value": 2, "src": "process"}]), "第 1 条不动，第 2 条换成留白 2（加工来源）")
	t.eq([int(data[AffixRefresh.LOCK_KEY]), String(data["src"]), int(data["slots"])], [1, ItemAffixes.SRC_LOOT, 2], "锁第 2 位，原来源、出生槽数不变")
	t.eq([f.meta.warehouse.has_item(steel.uid), f.meta.warehouse.has_item(steel2.uid), f.meta.warehouse.item_count()], [false, true, count - 1], "指定那面钢圆盾消失、另一面同款还在、仓库少一件")
	var same := _snap(f)
	t.eq(String(f.transfer_affix(kite.uid, 1, steel.uid, 1, bk)["why"]), UiText.t("transfer.stale"), "同一次读档里重交：已经做过了")
	t.eq(_snap(f), same, "同一次读档重交：零变化")
	var g := S.flow(c, R.SLOT, 0.0, null, true)
	t.eq(AffixRefresh.canon(ItemAffixes.of(g.meta.warehouse.get_item(kite.uid))), AffixRefresh.canon(data), "重进：鸢盾一样")
	t.eq([g.meta.funds, g.meta.dust, g.meta.transfer_ops, g.meta.warehouse.has_item(steel.uid)], [980, 990, 1, false], "重进：余额、计数、来源都一样")
	var before := _snap(g)
	t.eq(String(g.transfer_affix(kite.uid, 1, steel.uid, 1, bk)["why"]), UiText.t("transfer.other_save"), "重进后交原请求：报价过期")
	t.eq(String(g.transfer_affix(kite.uid, 1, steel2.uid, 1, bk)["why"]), UiText.t("transfer.other_save"), "旧请求换成同款另一面：也过期")
	t.eq(_snap(g), before, "零变化：不再扣费、不再吃一件")


static func run_reject(t: TestCase) -> void:
	t.begin("P05-6 · 拒绝一律零变化：选错位（互斥）、同物、异档、跨品类、来源来历不对、值被改、重复、空耗、零条、玩家锁、锁着别的位、钱尘差一点、刷新待选、旧报价")
	var c := R._content()
	var items := c.items
	var kite := _shield(items, KITE, [["flat", 1], ["edge", 1]])
	var steel := _shield(items, STEEL, [["flat", 1], ["room", 2]])
	var green := _shield(items, &"brass_plating", [["flat", 8]])
	var axe := R._staff(items, ["flat", "pct", "edge"])
	var other := _shield(items, STEEL, [["room", 2]], "other")
	var forged := _shield(items, STEEL, [["room", 3]])
	var twin := _shield(items, KITE, [["flat", 1], ["room", 2]])
	var bare := ItemInstance.create(items.get_def(STEEL), 0)
	var locked := _shield(items, STEEL, [["room", 2]])
	locked.state[ItemInstance.LOCKED_KEY] = true
	var held := _shield(items, KITE, [["flat", 1], ["edge", 1]])
	ItemAffixes.of(held)[AffixRefresh.LOCK_KEY] = 0
	var f := R._flow(c, [kite, steel, green, axe, other, forged, twin, bare, locked, held])
	var cases := [
		[kite.uid, 0, steel.uid, 1, UiText.t("transfer.clash"), "改选第 1 位：留白和保留的贴边互斥"],
		[kite.uid, 1, kite.uid, 1, UiText.t("transfer.same"), "同一件"],
		[kite.uid, 1, green.uid, 0, UiText.t("transfer.rarity"), "绿盾当来源：异档"],
		[kite.uid, 1, axe.uid, 2, UiText.t("transfer.rarity"), "金杖当来源：异档"],
		[kite.uid, 1, other.uid, 0, UiText.t("transfer.source_bad") % UiText.t("transfer.bad_source"), "来源词条记的来历不认识"],
		[kite.uid, 1, forged.uid, 0, UiText.t("transfer.bad_value"), "来源留白值被改成 3"],
		[kite.uid, 1, steel.uid, 0, UiText.t("transfer.dup"), "转格挡 +1：鸢盾第 1 条已有"],
		[twin.uid, 1, steel.uid, 1, UiText.t("transfer.no_change"), "留白换留白：空耗"],
		[bare.uid, 0, steel.uid, 1, UiText.t("transfer.no_affix"), "零条目标：先补槽"],
		[kite.uid, 1, locked.uid, 0, UiText.t("transfer.source_bad") % UiText.t("fill.locked"), "来源玩家锁着"],
		[held.uid, 1, steel.uid, 1, UiText.t("refresh.locked_other") % 1, "目标锁着第 1 位：只能转那一位"],
		[kite.uid, 5, steel.uid, 1, UiText.t("refresh.bad_slot"), "目标位越界"],
	]
	for row in cases:
		var before := _snap(f)
		var p := _quote(f, int(row[0]), int(row[1]), int(row[2]), int(row[3]))
		t.eq(String(p["why"]), String(row[4]), String(row[5]))
		t.eq(String(f.transfer_affix(int(row[0]), int(row[1]), int(row[2]), int(row[3]), String(p["key"]))["why"]), String(row[4]), "%s：提交也拒绝" % row[5])
		t.eq(_snap(f), before, "%s：零变化" % row[5])
	# 跨品类：同为蓝装的放血刀
	var blade := F._blue_locked(items)
	ItemAffixes.of(blade).erase(AffixRefresh.LOCK_KEY)
	f.meta.warehouse.try_add(blade, true)
	t.eq(String(_quote(f, kite.uid, 1, blade.uid, 0)["why"]), UiText.t("transfer.category"), "放血刀当来源：盾和武器分开")
	# 钱、尘差一点
	for pair in [["funds", 19, "refresh.no_funds"], ["dust", 9, "refresh.no_dust"]]:
		f.meta.funds = 1000
		f.meta.dust = 1000
		f.meta.set(String(pair[0]), int(pair[1]))
		var before := _snap(f)
		var p := _quote(f, kite.uid, 1, steel.uid, 1)
		t.eq(String(p["why"]), UiText.t(String(pair[2])), "%s 只有 %d：拒绝" % pair.slice(0, 2))
		t.eq(String(f.transfer_affix(kite.uid, 1, steel.uid, 1, String(p["key"]))["why"]), UiText.t(String(pair[2])), "%s：提交也拒绝" % pair[0])
		t.eq(_snap(f), before, "%s 不够：零变化" % pair[0])
	f.meta.funds = 1000
	f.meta.dust = 1000
	# 看完报价后目标变了（加了玩家锁）：报价失效
	var q := String(_quote(f, kite.uid, 1, steel.uid, 1)["key"])
	var before2 := _snap(f)
	steel.state[ItemInstance.LOCKED_KEY] = true
	t.eq(String(f.transfer_affix(kite.uid, 1, steel.uid, 1, q)["why"]), UiText.t("transfer.source_bad") % UiText.t("fill.locked"), "确认前来源被锁：拒绝")
	steel.state.erase(ItemInstance.LOCKED_KEY)
	steel.state["weight_add"] = 1
	t.eq(String(f.transfer_affix(kite.uid, 1, steel.uid, 1, q)["why"]), UiText.t("refresh.quote_changed"), "确认前来源状态变了：报价失效")
	steel.state.erase("weight_add")
	# 看完报价后来源被挪了位置（同一件、状态不变）：报价也失效
	var wh := f.meta.warehouse
	var order := wh.order_snapshot()
	var home := [steel.origin, steel.rotation, wh.page_of(steel.uid)]
	wh.remove(steel.uid)
	var moved := false
	for y in range(11, -1, -1):
		for x in range(11, -1, -1):
			if not moved and Vector2i(x, y) != home[0] and wh.place(steel, Vector2i(x, y), int(home[1]), int(home[2])):
				moved = true
	t.check(moved and steel.origin != home[0], "来源挪到 %s（原 %s）" % [steel.origin, home[0]])
	t.eq(String(f.transfer_affix(kite.uid, 1, steel.uid, 1, q)["why"]), UiText.t("refresh.quote_changed"), "确认前来源挪了位置：报价失效")
	wh.remove(steel.uid)
	wh.place(steel, home[0], int(home[1]), int(home[2]))
	wh.restore_order(order)
	t.eq(_snap(f), before2, "零变化")
	# 刷新付了费留着待选：转移暂停
	var rq := String(AffixRefresh.plan(f.meta, axe.uid, 2, items)["key"])
	t.eq(f.refresh_affix(axe.uid, 2, rq), "", "刷新留着待选")
	t.eq(String(_quote(f, kite.uid, 1, steel.uid, 1)["why"]), UiText.t("fill.pending"), "有刷新待选：转移暂停")
	# 计数坏了
	f.meta.process_pending = {}
	axe.state.erase(AffixRefresh.HOLD_KEY)
	f.meta.transfer_ops = f.meta.process_ops + 1
	t.eq(String(_quote(f, kite.uid, 1, steel.uid, 1)["why"]), UiText.t("process.count_bad"), "计数坏：转移拒绝")
	t.eq(String(AffixFill.plan(f.meta, bare.uid, items)["why"]), UiText.t("process.count_bad"), "计数坏：补槽也拒绝")


static func run_shared_lock(t: TestCase) -> void:
	t.begin("P05-6 · 已锁位装备：刷新锁第 2 位的鸢盾只能转第 2 位，转后仍锁第 2 位、刷新也只能刷第 2 位")
	var c := R._content()
	var items := c.items
	var kite := _shield(items, KITE, [["flat", 1], ["edge", 1]])
	ItemAffixes.of(kite)[AffixRefresh.LOCK_KEY] = 1
	var steel := _shield(items, STEEL, [["room", 2]])
	var f := R._flow(c, [kite, steel])
	t.eq(String(_quote(f, kite.uid, 0, steel.uid, 0)["why"]), UiText.t("refresh.locked_other") % 2, "第 1 位：锁着别的位")
	t.eq(String(f.transfer_affix(kite.uid, 1, steel.uid, 0, String(_quote(f, kite.uid, 1, steel.uid, 0)["key"]))["why"]), "", "第 2 位：转了")
	t.eq([AffixRefresh.lock_of(kite), String(((ItemAffixes.of(kite)["rolls"] as Array)[1] as Dictionary)["id"])], [1, "room"], "仍锁第 2 位、是留白")
	t.eq(String(AffixRefresh.plan(f.meta, kite.uid, 0, items)["why"]), UiText.t("refresh.locked_other") % 2, "刷新第 1 位：锁着别的位")
	t.eq(String(AffixRefresh.plan(f.meta, kite.uid, 1, items)["why"]), "", "刷新第 2 位：照常")


static func run_kinds(t: TestCase) -> void:
	t.begin("P05-6 · 种类隔离：先转移再刷新 / 只刷新，刷新抽到的一样；先转移再补槽 / 只补槽，补槽抽到的一样")
	var c := R._content()
	var items := c.items
	var results := {}
	for order in ["refresh", "transfer_refresh", "fill", "transfer_fill"]:
		ItemInstance.reset_uid_counter()
		var staff := R._staff(items, ["flat", "pct", "edge"])
		var axe := F._bare(items, F.GREEN)
		var kite := _shield(items, KITE, [["flat", 1], ["edge", 1]])
		var steel := _shield(items, STEEL, [["room", 2]])
		var f := S.flow(c, "p05_transfer_" + order, 0.0)
		f.meta.funds = 1000
		f.meta.dust = 1000
		for inst in [staff, axe, kite, steel]:
			f.meta.warehouse.try_add(inst, true)
		f.save_meta()
		for step in order.split("_"):
			match step:
				"transfer":
					t.eq(String(f.transfer_affix(kite.uid, 1, steel.uid, 0, String(_quote(f, kite.uid, 1, steel.uid, 0)["key"]))["why"]), "", "%s：转" % order)
				"refresh":
					t.eq(f.refresh_affix(staff.uid, 2, String(AffixRefresh.plan(f.meta, staff.uid, 2, items)["key"])), "", "%s：刷" % order)
					results[order] = String((f.meta.process_pending["new"] as Dictionary)["id"])
				"fill":
					t.eq(String(f.fill_affix(axe.uid, String(AffixFill.plan(f.meta, axe.uid, items)["key"]))["why"]), "", "%s：补" % order)
					results[order] = F._ids(axe)
	t.eq(results["transfer_refresh"], results["refresh"], "先转一次不改刷新抽到的")
	t.eq(results["transfer_fill"], results["fill"], "先转一次不改补槽抽到的")


static func run_save_fail(t: TestCase) -> void:
	t.begin("P05-6 · 写失败：只读档、写入失败都全回原态（来源原页原位原朝向、仓库顺序、目标、余额、计数）、磁盘不动；恢复后同一报价再交成了、只扣一次")
	var c := R._content()
	var items := c.items
	var kite := _shield(items, KITE, [["flat", 1], ["edge", 1]])
	var steel := _shield(items, STEEL, [["flat", 1], ["room", 2]])
	var axe := F._bare(items, F.GREEN)
	var f := R._flow(c, [kite, steel, axe])
	var q := String(_quote(f, kite.uid, 1, steel.uid, 1)["key"])
	var before := _snap(f)
	var bytes := FileAccess.get_file_as_bytes(f.meta_path)
	f.newer_slot = 1
	t.eq(String(f.transfer_affix(kite.uid, 1, steel.uid, 1, q)["why"]), UiText.t("refresh.save_failed"), "只读档：撤回")
	f.newer_slot = 0
	t.eq(_snap(f), before, "只读档：全回原态")
	t.eq(FileAccess.get_file_as_bytes(f.meta_path), bytes, "磁盘没动")
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住局外档写入")
	t.eq(String(f.transfer_affix(kite.uid, 1, steel.uid, 1, q)["why"]), UiText.t("refresh.save_failed"), "写入失败：撤回")
	t.eq(_snap(f), before, "写入失败：全回原态")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	t.eq(String(f.transfer_affix(kite.uid, 1, steel.uid, 1, q)["why"]), "", "同一报价再交：成了")
	t.eq([f.meta.funds, f.meta.dust, f.meta.warehouse.has_item(steel.uid)], [980, 990, false], "只扣一次、来源没了")


## 一份独立存档（路径 [param slot]），放同号同物：1 = 鸢盾（格挡 1、贴边 1）、2 = 钢圆盾（格挡 1、留白 2），各 1000 金尘、零操作，存盘
static func _save_with_pair(c: TestSupport.Content, slot: String) -> GameFlow:
	ItemInstance.reset_uid_counter()
	var kite := _shield(c.items, KITE, [["flat", 1], ["edge", 1]])
	var steel := _shield(c.items, STEEL, [["flat", 1], ["room", 2]])
	var f := S.flow(c, slot, 0.0)
	f.meta.funds = 1000
	f.meta.dust = 1000
	f.meta.warehouse.try_add(kite, true)
	f.meta.warehouse.try_add(steel, true)
	f.save_meta()
	return f


## QA-Transfer-Session：A 档的报价拿到 B 档（同号、同物、同快照）提交 → 扣款、移走来源之前就拒绝，两边零变化、B 磁盘不动；
## 两边各自预览，报价不同；重读 A 后读档前的报价也过期，A 重新报价照常能成；成交后重交（A、B 两边）都不再扣；B 写失败也零变化；B 用自己的报价照常成
static func run_session(t: TestCase) -> void:
	t.begin("P05-6 · QA-Transfer-Session：A 档报价在 B 档提交拒绝零变化；两档报价不同；重读 A 旧报价过期、重新报价照常；成交重交不再扣；写失败零变化；B 自己的报价照常")
	var c := R._content()
	var a := _save_with_pair(c, "p05_tx_a")
	var b := _save_with_pair(c, "p05_tx_b")
	t.eq([a.meta.warehouse.items().map(func(i: ItemInstance) -> int: return i.uid), b.meta.warehouse.items().map(func(i: ItemInstance) -> int: return i.uid)], [[1, 2], [1, 2]], "两档同号同物")
	var qa := String(_quote(a, 1, 1, 2, 1)["key"])
	t.eq(String(_quote(a, 1, 1, 2, 1)["why"]), "", "A 能转")
	t.check(qa != String(_quote(b, 1, 1, 2, 1)["key"]), "两档各自预览：报价不同（带各自的存档标识）")
	t.check(a.meta.session_id() != b.meta.session_id(), "两档标识不同")
	var sa := _snap(a)
	var sb := _snap(b)
	var disk_b := FileAccess.get_file_as_bytes(b.meta_path)
	t.eq(String(b.transfer_affix(1, 1, 2, 1, qa)["why"]), UiText.t("transfer.other_save"), "A 的报价交给 B：拒绝")
	t.eq([_snap(a), _snap(b)], [sa, sb], "两边零变化（余额、计数、物品）")
	t.eq(FileAccess.get_file_as_bytes(b.meta_path), disk_b, "B 磁盘没动")
	var b2 := S.flow(c, "p05_tx_b", 0.0, null, true)
	t.eq([b2.meta.funds, b2.meta.dust, b2.meta.transfer_ops, b2.meta.warehouse.has_item(2)], [1000, 1000, 0, true], "重读 B：没扣、来源还在")
	# B 写失败时交 A 的报价：一样在扣款前拒绝
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(b.meta_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住 B 的写入")
	t.eq(String(b.transfer_affix(1, 1, 2, 1, qa)["why"]), UiText.t("transfer.other_save"), "B 写不了时交 A 的报价：照样拒绝")
	t.eq(_snap(b), sb, "零变化")
	t.eq(String(b.transfer_affix(1, 1, 2, 1, String(_quote(b, 1, 1, 2, 1)["key"]))["why"]), UiText.t("refresh.save_failed"), "B 自己的报价但写失败：撤回")
	t.eq(_snap(b), sb, "写失败：全回原态")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	# 切去 B 再重读 A：标识只在内存里，A 的旧报价也过期；A 重新报价照常成，只扣一次
	t.check(a.save_meta(), "A 存盘")
	t.check(not (a.meta.to_dict() as Dictionary).has("save_id"), "标识不写进存档")
	var a2 := S.flow(c, "p05_tx_a", 0.0, null, true)
	var sa2 := _snap(a2)
	t.eq(String(a2.transfer_affix(1, 1, 2, 1, qa)["why"]), UiText.t("transfer.other_save"), "重读 A：读档前的报价过期")
	t.eq(_snap(a2), sa2, "过期：零变化")
	var qa2 := String(_quote(a2, 1, 1, 2, 1)["key"])
	t.eq(String(a2.transfer_affix(1, 1, 2, 1, qa2)["why"]), "", "重读 A 后重新报价：照常成")
	t.eq([a2.meta.funds, a2.meta.dust, a2.meta.transfer_ops, a2.meta.warehouse.has_item(2)], [980, 990, 1, false], "A 扣一次、来源没了")
	var done := _snap(a2)
	t.eq(String(a2.transfer_affix(1, 1, 2, 1, qa2)["why"]), UiText.t("transfer.stale"), "A 成交后重交：已经做过了")
	t.eq(_snap(a2), done, "不再扣")
	var sb2 := _snap(b2)
	t.eq(String(b2.transfer_affix(1, 1, 2, 1, qa2)["why"]), UiText.t("transfer.other_save"), "A 成交后把报价拿去 B：仍拒绝")
	t.eq(_snap(b2), sb2, "B 零变化")
	# 同档正常确认（对照）
	t.eq(String(b2.transfer_affix(1, 1, 2, 1, String(_quote(b2, 1, 1, 2, 1)["key"]))["why"]), "", "B 用自己的报价：成")
	t.eq([b2.meta.funds, b2.meta.dust, b2.meta.transfer_ops, b2.meta.warehouse.has_item(2)], [980, 990, 1, false], "B 只扣一次、只吃指定来源")
	S.cleanup("p05_tx_a")
	S.cleanup("p05_tx_b")


## QA-Transfer-Session（复测证据）：同一个 GameFlow 用存档位切换。档 1 报价 → load_slot(2) 提交拒绝；
## 1 → 2 → 1 回到档 1 提交也拒绝（重读即过期）；两处零变化、两份磁盘都不扣；回档 1 重新报价照常成、只扣一次
static func run_slot_switch(t: TestCase) -> void:
	t.begin("P05-6 · QA-Transfer-Session：存档位 1 的报价 load_slot(2) 后提交拒绝；1→2→1 后提交也拒绝；零变化；重新报价照常成")
	var c := R._content()
	var root := "user://test_p05_tx_slots"
	var slots := SaveSlots.new(root)
	for n in range(1, SaveSlots.COUNT + 1):
		slots.remove(n)
	for n in [1, 2]:
		ItemInstance.reset_uid_counter()
		var m := GameFlow.new_meta(c.meta_rules)
		m.funds = 1000
		m.dust = 1000
		m.warehouse.try_add(_shield(c.items, KITE, [["flat", 1], ["edge", 1]]), true)
		m.warehouse.try_add(_shield(c.items, STEEL, [["flat", 1], ["room", 2]]), true)
		slots.ensure_dir(n)
		t.eq(MetaSave.write(m, slots.meta_path(n)), OK, "写好存档位 %d" % n)
	var f := S.flow(c, "p05_tx_slots")
	f.slots = slots
	f.use_slot(1)
	t.eq([f.slot, f.meta.funds, f.meta.warehouse.has_item(1), f.meta.warehouse.has_item(2)], [1, 1000, true, true], "在档 1")
	var q1 := String(_quote(f, 1, 1, 2, 1)["key"])
	t.eq(String(_quote(f, 1, 1, 2, 1)["why"]), "", "档 1 能转")
	# 1 → 2：拿档 1 的报价在档 2 提交
	f.load_slot(2)
	t.eq(f.slot, 2, "切到档 2")
	var s2 := _snap(f)
	var disk2 := FileAccess.get_file_as_bytes(slots.meta_path(2))
	t.eq(String(f.transfer_affix(1, 1, 2, 1, q1)["why"]), UiText.t("transfer.other_save"), "档 1 的报价交给档 2：拒绝")
	t.eq(_snap(f), s2, "档 2 零变化")
	t.eq(FileAccess.get_file_as_bytes(slots.meta_path(2)), disk2, "档 2 磁盘没动")
	# 1 → 2 → 1：回到档 1 再交原报价
	f.load_slot(1)
	t.eq(f.slot, 1, "切回档 1")
	var s1 := _snap(f)
	var disk1 := FileAccess.get_file_as_bytes(slots.meta_path(1))
	t.eq(String(f.transfer_affix(1, 1, 2, 1, q1)["why"]), UiText.t("transfer.other_save"), "1→2→1：原报价在档 1 也拒绝")
	t.eq(_snap(f), s1, "档 1 零变化")
	t.eq(FileAccess.get_file_as_bytes(slots.meta_path(1)), disk1, "档 1 磁盘没动")
	# 同次读档重新报价：照常成，只扣一次
	var q := String(_quote(f, 1, 1, 2, 1)["key"])
	t.eq(String(f.transfer_affix(1, 1, 2, 1, q)["why"]), "", "档 1 重新报价：成")
	t.eq([f.meta.funds, f.meta.dust, f.meta.transfer_ops, f.meta.warehouse.has_item(2)], [980, 990, 1, false], "扣一次、吃指定来源")
	t.eq(int(MetaSave.read(c.items, slots.meta_path(2), c.meta_rules).funds), 1000, "档 2 磁盘始终没扣")
	for n in range(1, SaveSlots.COUNT + 1):
		slots.remove(n)
	S.cleanup("p05_tx_slots")


## QA-Transfer-Owner：同编号的钢圆盾（或鸢盾）另放一件在局外棋盘 / 仓库第二页，存读后仍在 → 报价、提交都拒绝（归属对不上），零变化
static func run_owner(t: TestCase) -> void:
	t.begin("P05-6 · QA-Transfer-Owner：来源或目标的编号在局外棋盘 / 仓库第二页另有一件 → 报价与提交都拒绝、存读后照样拒绝、零变化")
	var c := R._content()
	for k in ["来源同号在局外棋盘", "来源同号在仓库第二页", "目标同号在仓库第二页"]:
		ItemInstance.reset_uid_counter()
		var kite := _shield(c.items, KITE, [["flat", 1], ["edge", 1]])
		var steel := _shield(c.items, STEEL, [["flat", 1], ["room", 2]])
		var f := R._flow(c, [kite, steel])
		t.eq(String(_quote(f, kite.uid, 1, steel.uid, 1)["why"]), "", "%s：放进去之前能转" % k)
		var twin := _shield(c.items, KITE if k.begins_with("目标") else STEEL, [["flat", 1], ["room", 2]])
		twin.uid = kite.uid if k.begins_with("目标") else steel.uid
		if k.ends_with("棋盘"):
			f.meta.board = GridInventory.new(Vector2i(6, 6))
			t.check(f.meta.board.try_add(twin), "%s：放上棋盘" % k)
		else:
			f.meta.warehouse.set_page_count(2)
			t.check(f.meta.warehouse.place(twin, Vector2i(0, 0), 0, 1), "%s：放进第二页" % k)
		for g in [f, _reloaded(t, c, f, k)]:
			t.eq((g as GameFlow).meta.uid_count(twin.uid), 2, "%s：这个编号有两件" % k)
			var before := _snap(g)
			var p := _quote(g, kite.uid, 1, steel.uid, 1)
			t.eq(String(p["why"]), UiText.t("transfer.owner"), "%s：报价拒绝" % k)
			t.eq(String((g as GameFlow).transfer_affix(kite.uid, 1, steel.uid, 1, String(p["key"]))["why"]), UiText.t("transfer.owner"), "%s：提交拒绝" % k)
			t.eq([_snap(g), (g as GameFlow).meta.uid_count(twin.uid)], [before, 2], "%s：零变化，两件都还在" % k)
		S.cleanup(R.SLOT)


static func _reloaded(t: TestCase, c: TestSupport.Content, f: GameFlow, k: String) -> GameFlow:
	t.check(f.save_meta(), "%s：存档" % k)
	return S.flow(c, R.SLOT, 0.0, null, true)


## QA-Transfer-Data：消耗来源之前先核目标 —— 要换掉的原条实值被改成 99、两槽目标多追加一条重复的格挡 +1、其余条的值被改 →
## 报价与提交都拒绝（存读后），钱尘、计数、来源原样；来源选中条值 99 照旧拒绝（对照）
static func run_target_data(t: TestCase) -> void:
	t.begin("P05-6 · QA-Transfer-Data：目标原条值 99 / 追加重复条 / 其余条值被改 / 编号未知、来源未选中条值 99 / 未知 / 重复 / 超条数 → 消耗前拒绝零变化；来源选中条值 99 照旧拒绝")
	var c := R._content()
	var cases := [
		["目标原条贴边值 99", [["flat", 1], ["edge", 99]], [["flat", 1], ["room", 2]], UiText.t("transfer.target_bad")],
		["目标多一条重复格挡 +1", [["flat", 1], ["edge", 1], ["flat", 1]], [["flat", 1], ["room", 2]], UiText.t("transfer.target_bad")],
		["目标其余条格挡值 99", [["flat", 99], ["edge", 1]], [["flat", 1], ["room", 2]], UiText.t("transfer.target_bad")],
		["目标第 1 条编号未知", [["unknown", 1], ["edge", 1]], [["flat", 1], ["room", 2]], UiText.t("transfer.target_bad")],
		["来源未选中条格挡 99", [["flat", 1], ["edge", 1]], [["flat", 99], ["room", 2]], UiText.t("transfer.source_data")],
		["来源未选中条编号未知", [["flat", 1], ["edge", 1]], [["unknown", 1], ["room", 2]], UiText.t("transfer.source_data")],
		["来源重复留白", [["flat", 1], ["edge", 1]], [["room", 2], ["room", 2]], UiText.t("transfer.source_data")],
		["来源两槽三条（追加百分比）", [["flat", 1], ["edge", 1]], [["flat", 1], ["room", 2], ["pct", 5]], UiText.t("transfer.source_data")],
		["来源选中条值 99（对照）", [["flat", 1], ["edge", 1]], [["flat", 1], ["room", 99]], UiText.t("transfer.bad_value")],
	]
	for row in cases:
		var k := String(row[0])
		ItemInstance.reset_uid_counter()
		var kite := _shield(c.items, KITE, row[1])
		var steel := _shield(c.items, STEEL, row[2])
		var f := R._flow(c, [kite, steel])
		var g := _reloaded(t, c, f, k)
		var before := _snap(g)
		var p := _quote(g, kite.uid, 1, steel.uid, 1)
		t.eq(String(p["why"]), String(row[3]), "%s：报价拒绝" % k)
		t.eq(String(g.transfer_affix(kite.uid, 1, steel.uid, 1, String(p["key"]))["why"]), String(row[3]), "%s：提交拒绝" % k)
		t.eq([_snap(g), g.meta.funds, g.meta.dust, g.meta.warehouse.has_item(steel.uid)], [before, 1000, 1000, true], "%s：不扣、来源还在、目标不变" % k)
		S.cleanup(R.SLOT)
