## QA-Recovery-Identity / QA-Recovery-Legacy / QA-Loss-Conflict（修复线）：
## 追索原件一进背包就记取回（跟着局内存档），卖掉 / 放回地上 / 重读都不复活旧键；P06-3 完整旧记录迁一次成 waiting；
## 实物编号撞车时整局暂缓结算，局内档留着，消除后只结一次。
extends RefCounted

const R := preload("res://tests/run/test_p06_recovery.gd")
const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const LostPack := preload("res://tests/run/test_p06_lost_pack.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")


## 第二趟走到点上取进背包，存档再读；返回 {f, inst}（f 是读档后的流程）
static func _pick_and_reload(c, f: GameFlow) -> Dictionary:
	var run := R._again(c, f)
	var inst := R._reach(f) if run != null else null
	if inst == null or not R._take(run, inst):
		return {}
	f.save()
	var f2 := Support.flow(c, R.PREFIX, 10000.0, null, true)
	f2.settings.p06_entrust = true
	f2.lost_pack_rules = f.lost_pack_rules
	if not f2.continue_run():
		return {}
	return {"f": f2, "uid": inst.uid}


static func run_sold_then_extract(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity：取进背包、读档、卖掉（不在手上）、撤离 → 取回、记录终止；之后几趟不再放、不再兑现")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var key := String(l["key"])
	var p := _pick_and_reload(c, f)
	t.check(not p.is_empty(), "走到点上、取进背包、存读")
	if p.is_empty():
		Support.cleanup(R.PREFIX)
		return
	var g: GameFlow = p["f"]
	t.check((g.run.get("p06_picked") as Dictionary).has(key) if g.run.get("p06_picked") is Dictionary else false, "读档后还记着这一趟取回过")
	t.not_null(g.run.board.remove(int(p["uid"])), "卖掉（离开背包，不在任何地方）")
	t.eq(P06Recovery.tagged(g.run), null, "这一局里已经找不到它")
	g.run.force_extract()
	g.resume()
	t.eq([g.result.recovery, R._status(g)[0]], ["picked", "recovered"], "撤离：取回、记录终止（不是 left）")
	for trip in 2:
		var again := R._again(c, g)
		t.check(again != null and P06Recovery.placed_node(again) < 0, "第 %d 趟：不再放行囊" % (trip + 3))
		t.eq(String(g.meta.lost_pack.get("status", "")), "recovered", "第 %d 趟：记录还是 recovered" % (trip + 3))
		if again == null:
			break
		again.force_extract()
		g.resume()
		g.finish_result()
	Support.cleanup(R.PREFIX)


static func run_dropped_then_defeat(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity：取进背包后又放回地上、战败 → 取回（旧键终止），那件按普通损失；有新的一份也只能是新键")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var key := String(l["key"])
	var p := _pick_and_reload(c, f)
	if p.is_empty():
		t.check(false, "取进背包、存读")
		Support.cleanup(R.PREFIX)
		return
	var g: GameFlow = p["f"]
	var uid := int(p["uid"])
	t.check(InventoryService.transfer_auto(g.run.board, uid, g.run.storage), "放回地上")
	g.run.fail(&"qa_recovery")
	g.resume()
	t.eq([g.result.recovery, R._status(g)[0] if String(g.meta.lost_pack.get("key", "")) == key else "recovered"], ["picked", "recovered"], "战败：算取回，旧键终止")
	t.check(String(g.meta.lost_pack.get("key", "")) != key or String(g.meta.lost_pack.get("status", "")) == "recovered", "旧键不复活")
	var tgt := R._target(g, uid)
	t.check(tgt == "lost" or (tgt == P06LostPack.TARGET and String(g.meta.lost_pack.get("key", "")) != key), "那件按普通损失（或成了新键的一份），不是 pack_left")
	Support.cleanup(R.PREFIX)


static func run_full_bag_keeps_chance(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity 对照：没拿进背包（还在地上）撤离 → left，回 waiting，不记取回")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var run := R._again(c, f)
	var inst := R._reach(f) if run != null else null
	if inst == null:
		t.check(false, "走到点上")
		Support.cleanup(R.PREFIX)
		return
	t.check(not (run.get("p06_picked") is Dictionary) or (run.get("p06_picked") as Dictionary).is_empty(), "没进背包：不记取回")
	run.force_extract()
	f.resume()
	t.eq([f.result.recovery, R._status(f)], ["left", ["waiting", 2]], "没取：left、还剩 2 次")
	Support.cleanup(R.PREFIX)


## P06-3 试验档的旧记录：record_of 去掉三个窗口字段、状态 active
static func _legacy(c, chances: int = 3) -> Dictionary:
	var def: ItemDef = LostPack._gear(c)[0]
	var inst := ItemInstance.create(def, 0)
	var r := RunResult.new()
	r.run_id = "old_run"
	r.chapter_id = c.chapter.id
	var rec := P06LostPack.record_of(r, inst, P06LostPack.key_of("old_run", inst.uid), chances)
	for k in ["remaining", "active_run", "charged_runs"]:
		rec.erase(k)
	rec["status"] = "active"
	return rec


static func run_legacy_migrate(t: TestCase) -> void:
	t.begin("QA-Recovery-Legacy：完整旧记录迁一次成 waiting（键、原件、次数不丢）；已有新字段 / 残缺 / 读不懂的原样不放行")
	var c = NodeScreens._content()
	var old := _legacy(c)
	var json: Dictionary = JSON.parse_string(JSON.stringify(old))     # 存档读回（整数变浮点）
	var got := P06LostPack.normalize(json, c.items)
	t.eq([got["status"], got["remaining"], got["active_run"], got["charged_runs"], got["chances"]], ["waiting", 3, "", [], 3], "迁成 waiting、余次 = 初始次数、没扣过")
	t.eq([got["key"], got["def"], (got["item"] as Dictionary)["def"]], [old["key"], old["def"], (old["item"] as Dictionary)["def"]], "键、原件不变")
	t.eq(P06LostPack.why_bad(got, c.items), "", "迁完能用")
	t.eq(P06LostPack.normalize(got, c.items), got, "再读一次不变（只迁一次）")
	var partial := old.duplicate(true)
	partial["remaining"] = 1
	t.eq(P06LostPack.normalize(partial, c.items)["status"], "active", "残缺（只有部分新字段）：原样，不重置次数")
	var broken := old.duplicate(true)
	broken["def"] = "no_such_item"
	(broken["item"] as Dictionary)["def"] = "no_such_item"
	t.eq(P06LostPack.normalize(broken, c.items).has("remaining"), false, "原件读不懂：原样，不放行")
	var wrong := old.duplicate(true)
	wrong["status"] = "recovered"
	t.eq(P06LostPack.normalize(wrong, c.items).has("remaining"), false, "旧状态不是 active：原样")
	var zero := old.duplicate(true)
	zero["chances"] = 0
	t.eq(P06LostPack.normalize(zero, c.items).has("remaining"), false, "次数不对：原样")


static func run_legacy_place(t: TestCase) -> void:
	t.begin("QA-Recovery-Legacy：旧记录读档后同章出发放上、只扣一次，重读不再扣")
	var c = NodeScreens._content()
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	if f == null:
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	run.fail(&"qa_legacy")
	f.resume()
	f.finish_result()
	var old := _legacy(c)
	var meta_d := f.meta.to_dict()
	meta_d["lost_pack"] = JSON.parse_string(JSON.stringify(old))
	f.meta = MetaState.from_dict(meta_d, c.items, f.meta.rules)
	t.eq(R._status(f), ["waiting", 3], "读档：迁成 waiting、3 次")
	var again := R._again(c, f)
	t.eq([f.last_recovery, R._status(f)], ["placed", ["active", 2]], "同章出发：放上、扣一次")
	f.save()
	var f2 := Support.flow(c, R.PREFIX, 10000.0, null, true)
	f2.settings.p06_entrust = true
	f2.meta = f.meta
	t.check(f2.continue_run() and again != null, "重读")
	t.eq(R._status(f2), ["active", 2], "重读不再扣")
	Support.cleanup(R.PREFIX)


static func run_uid_conflict(t: TestCase) -> void:
	t.begin("QA-Loss-Conflict：地上一件和棋盘上一件同编号 → 战败结算暂缓（局外不记账、局内档留着）；消除后只结一次")
	var c = NodeScreens._content()
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	if f == null:
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	var gear := LostPack._gear(c)
	f.lost_pack_rules = {"eligible": [String(gear[0].id)], "chances": 3}
	var on_board: ItemInstance = null
	for raw in run.board.items():
		if not (raw as ItemInstance).def.is_bag and not run.board.keeps((raw as ItemInstance).uid):
			on_board = raw
			break
	if on_board == null:
		t.check(false, "棋盘上有一件")
		Support.cleanup(Protect.PREFIX)
		return
	var dup := ItemInstance.create(gear[0], 0)
	dup.uid = on_board.uid
	run.storage.insert(dup)
	t.check(f.save(), "存档（带撞号）")
	var runs := f.meta.runs
	var settled := f.meta.settled_runs.duplicate()
	var pack := f.meta.lost_pack.duplicate(true)
	run.fail(&"qa_conflict")
	f.resume()
	t.check(f.result != null and f.result.get("held") == true, "结算暂缓")
	t.eq(Array(f.result.get("identity_conflicts")) if f.result.get("identity_conflicts") is Array else [], [on_board.uid], "报出撞号的编号")
	t.eq([f.meta.runs, f.meta.settled_runs, f.meta.lost_pack], [runs, settled, pack], "局外不记账、不加局数、不动行囊")
	t.check(RunSave.exists(f.save_path), "局内档留着")
	# 新进程读回：还撞号 → 还暂缓
	var f2 := Support.flow(c, Protect.PREFIX, 10000.0, null, true)
	f2.settings.p06_entrust = true
	f2.lost_pack_rules = f.lost_pack_rules
	f2.meta = f.meta
	t.check(f2.continue_run(), "读档")
	f2.resume()
	t.check(f2.result != null and f2.result.get("held") == true and f2.meta.runs == runs, "读档后还撞号：还暂缓")
	# 消除冲突（地上的副本移走）→ 存档 → 再读 → 只结一次
	var ground_dup: ItemInstance = null
	for raw in f2.run.storage.items():
		if (raw as ItemInstance).uid == on_board.uid:
			ground_dup = raw
	t.not_null(ground_dup, "读档后地上那件还在（可恢复）")
	if ground_dup != null:
		f2.run.storage.remove(ground_dup.uid)
	RunSave.write(f2.run, f2.save_path)
	var f3 := Support.flow(c, Protect.PREFIX, 10000.0, null, true)
	f3.settings.p06_entrust = true
	f3.lost_pack_rules = f.lost_pack_rules
	f3.meta = f2.meta
	t.check(f3.continue_run(), "消除后读档")
	f3.resume()
	t.check(f3.result != null and not f3.result.get("held") == true and (not (f3.result.get("identity_conflicts") is Array) or (f3.result.get("identity_conflicts") as Array).is_empty()), "这次照常结算")
	t.eq(f3.meta.runs, runs + 1, "局数只加一次")
	t.check(f3.meta.settled_runs.has(run.run_id), "记为结过")
	Support.cleanup(Protect.PREFIX)


## 第一趟：地上放一件 [param def]、战败 → 局外一份 waiting 的行囊（名单只有它）
static func _lose_def(c, def: ItemDef) -> GameFlow:
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	if f == null:
		return null
	Entrust._on_ground(s["run"], def)
	f.lost_pack_rules = {"eligible": [String(def.id)], "chances": 3}
	(s["run"] as RunState).fail(&"qa_recovery")
	f.resume()
	return f


static func run_consumed_on_ground(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity 补充：原件落地后没进背包，直接在地上损毁 → 取回、旧键终止（只有还躺在地上才算没取）")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var run := R._again(c, f)
	var inst := R._reach(f) if run != null else null
	if inst == null:
		t.check(false, "走到点上")
		Support.cleanup(R.PREFIX)
		return
	t.check(run.destroy_item(inst, run.storage), "地上直接损毁（没进背包）")
	t.eq(P06Recovery.tagged(run), null, "哪都找不到")
	run.force_extract()
	f.resume()
	t.eq([f.result.recovery, R._status(f)[0]], ["picked", "recovered"], "撤离：取回、旧键终止")
	var again := R._again(c, f)
	t.check(again != null and P06Recovery.placed_node(again) < 0, "下一趟不再放")
	Support.cleanup(R.PREFIX)


static func run_craft_three_trips(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity 补充：取回的噬血骨刺在地上和霜腺合成霜牙，三趟里只有第一趟能取到骨刺、合成一次")
	var c = NodeScreens._content()
	var spike: ItemDef = c.items.get_def(&"bloodbone_spike")
	var gland: ItemDef = c.items.get_def(&"frost_gland")
	if spike == null or gland == null:
		t.check(false, "内容里有噬血骨刺和霜腺")
		return
	var f := _lose_def(c, spike)
	t.not_null(f, "第一趟战败留下骨刺")
	if f == null:
		Support.cleanup(Protect.PREFIX)
		return
	t.eq(String(f.meta.lost_pack.get("def", "")), "bloodbone_spike", "行囊里是骨刺")
	var crafted := 0
	var recipes := RecipeDef.load_all()
	for trip in 3:
		f.finish_result()
		var run := R._again(c, f)
		if run == null:
			t.check(false, "第 %d 趟出发" % (trip + 2))
			break
		var got := R._reach(f)
		if got != null:
			var g := Entrust._on_ground(run, gland)
			CraftingModule.of(run).recipes = recipes
			var done := CraftingModule.of(run).fuse_items(got, run.storage, g, run.storage)
			if bool(done.get("ok", false)):
				crafted += 1
		run.fail(&"qa_recovery_craft")
		f.resume()
	t.eq(crafted, 1, "三趟只合成一次")
	t.eq(String(f.meta.lost_pack.get("key", "")) == "" or String(f.meta.lost_pack.get("def", "")) != "bloodbone_spike" or String(f.meta.lost_pack.get("status", "")) == "recovered", true, "骨刺那份已终止")
	Support.cleanup(Protect.PREFIX)


static func run_legacy_broken_item(t: TestCase) -> void:
	t.begin("QA-Recovery-Legacy 退回：嵌套原件位置坏了 / 没有编号 / 编号和键不符 —— 不迁移、不放置、不扣次，记录原样留着")
	var c = NodeScreens._content()
	var cases := {
		"位置是空数组": func(r: Dictionary) -> void: (r["item"] as Dictionary)["origin"] = [],
		"没有编号": func(r: Dictionary) -> void: (r["item"] as Dictionary).erase("uid"),
		"编号和键不符": func(r: Dictionary) -> void: (r["item"] as Dictionary)["uid"] = int((r["item"] as Dictionary)["uid"]) + 1,
		"状态不是字典": func(r: Dictionary) -> void: (r["item"] as Dictionary)["state"] = "x",
		"状态是数组": func(r: Dictionary) -> void: (r["item"] as Dictionary)["state"] = [],
		"序号是数组": func(r: Dictionary) -> void: (r["item"] as Dictionary)["seq"] = [],
		"朝向是数组": func(r: Dictionary) -> void: (r["item"] as Dictionary)["rot"] = [],
		"键换了来源局": func(r: Dictionary) -> void: r["key"] = P06LostPack.key_of("other_run", int((r["item"] as Dictionary)["uid"])),
	}
	t.eq(P06LostPack.item_why(_legacy(c)), "", "完整旧记录的原件：能用")
	for tag in cases:
		var old := _legacy(c)
		(cases[tag] as Callable).call(old)
		var json: Dictionary = JSON.parse_string(JSON.stringify(old))
		var got := P06LostPack.normalize(json, c.items)
		t.eq([got.get("status"), got.has("remaining")], ["active", false], "%s：旧记录不迁移" % tag)
		t.check(P06LostPack.why_bad(got, c.items) != "", "%s：判不能用" % tag)
		# 新格式（已迁过）里原件坏了：放置也拒绝、不扣次
		var fresh := _legacy(c)
		var migrated := P06LostPack.normalize(JSON.parse_string(JSON.stringify(fresh)), c.items)
		(cases[tag] as Callable).call(migrated)
		var s := Protect._start(c)
		var f: GameFlow = s["f"]
		if f == null:
			t.check(false, "%s：开局" % tag)
			continue
		(s["run"] as RunState).fail(&"qa_legacy_broken")
		f.resume()
		f.finish_result()
		f.meta.lost_pack = migrated.duplicate(true)
		var run := R._again(c, f)
		t.eq([f.last_recovery, P06Recovery.placed_node(run) if run != null else -2], ["closed", -1], "%s：不放置" % tag)
		t.eq(f.meta.lost_pack, migrated, "%s：记录原样、不扣次" % tag)
		Support.cleanup(Protect.PREFIX)


static func run_real_shop_sale(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity 真实商店：取进背包、存读、在商人那里真实卖出成交、离店、存读、撤离 → 取回、旧键终止，下一趟同键不再出现，卖价只入账一次")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var key := String(l["key"])
	var p := _pick_and_reload(c, f)
	t.check(not p.is_empty(), "走到点上、取进背包、存读")
	if p.is_empty():
		Support.cleanup(R.PREFIX)
		return
	var g: GameFlow = p["f"]
	var run := g.run
	var inst := run.board.get_item(int(p["uid"]))
	t.not_null(inst, "原件在背包里")
	run.events._open_shop(run.current_node())
	var shop := run.events.current_shop
	t.not_null(shop, "开店")
	if shop == null or inst == null:
		Support.cleanup(R.PREFIX)
		return
	t.eq(shop.refuse_reason(inst), "", "原件可以上桌")
	var before := run.wallet.balance
	var price := shop.sell_price_of(inst.def, inst)
	run.board.remove(inst.uid)
	# 商人的棋盘摆满了：像玩家那样在他棋盘里挪一挪货（不拿走），给胸甲腾出位置
	var goods := shop.board.items()
	for v in goods:
		shop.board.remove((v as ItemInstance).uid)
	t.check(shop.board.try_add(inst, true), "拖上商人的棋盘")
	var fit := true
	for v in goods:
		fit = shop.board.try_add(v as ItemInstance, true) and fit
	t.check(fit, "他的货全都挪回他棋盘上（没拿走一件）")
	shop.sync()
	t.check(shop.deal(), "真实卖出成交")
	t.check(run.holder_of(inst.uid) == null and shop.board.has_item(inst.uid), "成交后只在商人那里")
	t.eq(run.wallet.balance - before, price, "钱包按卖价进账一次")
	shop.leave()
	t.eq(P06Recovery.tagged(run), null, "离店后这一局里找不到它")
	g.save()
	var h := Support.flow(c, R.PREFIX, 10000.0, null, true)
	h.settings.p06_entrust = true
	h.lost_pack_rules = g.lost_pack_rules
	t.check(h.continue_run(), "离店后存读")
	if h.run == null:
		Support.cleanup(R.PREFIX)
		return
	t.check((h.run.get("p06_picked") as Dictionary).has(key) if h.run.get("p06_picked") is Dictionary else false, "读档后还记着取回过")
	t.eq(P06Recovery.tagged(h.run), null, "读档后也找不到它（没有复活）")
	t.eq(h.run.wallet.balance - before, price, "读档后钱包还是只多这一笔")
	var funds := h.meta.funds
	h.run.force_extract()
	h.resume()
	t.eq([h.result.recovery, R._status(h)[0]], ["picked", "recovered"], "撤离：取回、旧键终止")
	t.eq(h.meta.funds - funds, h.result.balance + h.result.star_funds, "局外资金只按结算余额入账一次")
	var settled := h.meta.funds
	h.finish_result()
	var m := Support.flow(c, R.PREFIX, 10000.0, null, true)
	t.eq(m.meta.funds, settled, "重读局外档：资金不重复入账")
	t.check(not m.continue_run(), "没有可续的局（不会再结一次）")
	m.lost_pack_rules = g.lost_pack_rules
	m.settings.p06_entrust = true
	for trip in 2:
		var again := R._again(c, m)
		t.check(again != null and P06Recovery.placed_node(again) < 0, "第 %d 趟：同键不再放" % (trip + 3))
		t.eq(String(m.meta.lost_pack.get("status", "")), "recovered", "第 %d 趟：记录还是 recovered" % (trip + 3))
		if again == null:
			break
		again.force_extract()
		m.resume()
		m.finish_result()
	Support.cleanup(R.PREFIX)
