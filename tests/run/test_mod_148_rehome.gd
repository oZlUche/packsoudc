extends RefCounted
## MOD-148：读档时原位放不回的物品对账（正常档、旧布局冲突、同名异件、地面已满、无钱袋、缺定义 / 冲突、重读同档、写回后再读、开关）。


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode")


static func _run(c: TestSupport.Content) -> RunState:
	for seed_ in range(1, 60):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], {},
			[] as Array[StringName], null, [], null, {}, &"", {RunState.SWITCH_INPUT: {}})
		if s != null:
			s.pick_spawn(s.map.entry_ids[0])
			return s
	return null


## 开局放两件口粮上板，返回 [存档字典, 两件 uid]
static func _save(c: TestSupport.Content) -> Array:
	var s := _run(c)
	var uids: Array = []
	for i in 2:
		var inst := ItemInstance.create(s.items.get_def(&"ration"))
		if s.board.try_add(inst, true):
			uids.append(inst.uid)
	s.wallet.earn(50, &"test")
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	s.dispose()
	return [d, uids]


static func _raw(d: Dictionary, key: String, uid: int) -> Dictionary:
	for r in (d[key] as Dictionary)["items"]:
		if int((r as Dictionary)["uid"]) == uid:
			return r
	return {}


## 把 [param uid] 挪到 [param onto] 的原位（旧布局冲突：原位被占）
static func _collide(d: Dictionary, uid: int, onto: int) -> void:
	_raw(d, "board", uid)["origin"] = (_raw(d, "board", onto)["origin"] as Array).duplicate()


static func _row(p: Dictionary, uid: int) -> Dictionary:
	for r in p["rows"]:
		if int((r as Dictionary)["uid"]) == uid:
			return r
	return {}


static func _whys(p: Dictionary) -> Array:
	var out: Array = []
	for r in p["pending"]:
		out.append(String((r as Dictionary)["why"]))
	out.sort()
	return out


static func run_normal(t: TestCase) -> void:
	t.begin("MOD-148 · 正常档：没有要安置的，原 from_dict 一次，UID 原样、钱包不变、报告空、不记流水")
	var c := _content()
	var got := _save(c)
	var d: Dictionary = got[0]
	t.eq((got[1] as Array).size(), 2, "两件口粮上板")
	var p := Mod148Rehome.preview(d, c.items)
	t.eq([(p["rows"] as Array).size(), (p["pending"] as Array).size(), int(p["refund"])], [0, 0, 0], "预演：无安置、无未决")
	var m := Mod148Run.attach()
	var rep := SaveReport.new()
	var res := m.restore(d, p["ticket"], c.chapter, c.items, c.enemies, c.sets, rep)
	t.check(bool(res["ok"]), "恢复：%s" % str(res.get("check", res.get("why", ""))))
	var run: RunState = res["run"]
	for uid in got[1]:
		t.check(run.board.has_item(int(uid)), "UID %d 原位回来" % int(uid))
	t.eq(run.wallet.balance, int(d["wallet"]["balance"]), "钱包不变")
	t.check(rep.is_empty(), "报告空")
	t.eq(m.flows.size(), 0, "没有安置不记流水")
	run.dispose()


static func run_collide_twins(t: TestCase) -> void:
	t.begin("MOD-148 · 旧布局冲突 + 同名异件：两件同名口粮原位被占，按 UID 分别预演去向，实收逐件一致、报告挪位两行")
	var c := _content()
	var got := _save(c)
	var d: Dictionary = got[0]
	var a := int(got[1][0])
	var b := int(got[1][1])
	# b 的原位改成 a 的：先放的占住，另一件原位放不回
	var spot := (_raw(d, "board", a)["origin"] as Array).duplicate()
	_raw(d, "board", b)["origin"] = spot.duplicate()
	var before := JSON.stringify(d)
	var p := Mod148Rehome.preview(d, c.items)
	t.eq(JSON.stringify(d), before, "预演不改存档")
	var rows: Array = p["rows"]
	t.eq(rows.size(), 1, "一件原位放不回（先放的占住）")
	var moved := int((rows[0] as Dictionary)["uid"]) if not rows.is_empty() else -1
	t.check(moved in [a, b], "按 UID 记：%d" % moved)
	t.eq(String((rows[0] as Dictionary).get("to", "")), Mod148Rehome.TO_HOME, "原容器找到空位")
	t.eq(String((rows[0] as Dictionary).get("def", "")), "ration", "同名")
	var rep := SaveReport.new()
	var m := Mod148Run.attach()
	var res := m.restore(d, p["ticket"], c.chapter, c.items, c.enemies, c.sets, rep)
	t.check(bool(res["ok"]), "恢复：%s" % str(res.get("check", res.get("why", ""))))
	var run: RunState = res["run"]
	t.check(run.board.has_item(a) and run.board.has_item(b), "两件都在棋盘上，UID 不变")
	t.eq(rep.rehomed.size(), 1, "报告挪位一行")
	t.eq(m.flows.size(), 1, "记一份流水")
	t.eq(int(((m.flows.values()[0] as Dictionary)["rows"] as Array)[0]["uid"]), moved, "流水按 UID")
	run.dispose()


static func run_ground_full(t: TestCase) -> void:
	t.begin("MOD-148 · 地面已满：原容器没位、地上满，按实例价值折钱一次；流水与钱包增量 = 预演")
	var c := _content()
	var got := _save(c)
	var d: Dictionary = got[0]
	var a := int(got[1][0])
	var b := int(got[1][1])
	_raw(d, "board", b)["origin"] = (_raw(d, "board", a)["origin"] as Array).duplicate()
	(d["board"] as Dictionary)["size"] = [1, 1]     # 旧档布局整块失效：棋盘只剩一格
	var g := ItemInstance.create(c.items.get_def(&"ration"))
	var stash: Dictionary = d["storage"]
	(stash["items"] as Array).append(JSON.parse_string(JSON.stringify(g.to_dict())))
	stash["capacity"] = (stash["items"] as Array).size()     # 地上读回刚好满
	var p := Mod148Rehome.preview(d, c.items)
	var refunds := 0
	for r in p["rows"]:
		if String((r as Dictionary)["to"]) == Mod148Rehome.TO_REFUND:
			refunds += 1
	t.check(refunds >= 2, "至少两件口粮折钱：%d" % refunds)
	t.eq(_whys(p), [], "没有未决")
	var value := ItemValue.of_instance(g)
	t.check(int(p["refund"]) >= 2 * value, "折钱合计 %d" % int(p["refund"]))
	var rep := SaveReport.new()
	var m := Mod148Run.attach()
	var res := m.restore(d, p["ticket"], c.chapter, c.items, c.enemies, c.sets, rep)
	t.check(bool(res["ok"]), "恢复：%s" % str(res.get("check", res.get("why", ""))))
	var run: RunState = res["run"]
	t.eq(run.wallet.balance - int(d["wallet"]["balance"]), int(p["refund"]), "钱包增量 = 折钱合计")
	t.eq(rep.refunded.size(), refunds, "报告折钱行 = 预演")
	t.eq(rep.refund_total(), int(p["refund"]), "报告金额 = 预演")
	t.check(run.holder_of(a) == null and run.holder_of(b) == null, "折了钱的不在手上")
	t.eq(m.refund_total(), int(p["refund"]), "流水一次")
	# 重读同档：再来一次，流水不再记
	var rep2 := SaveReport.new()
	var res2 := m.restore(d, p["ticket"], c.chapter, c.items, c.enemies, c.sets, rep2)
	t.check(bool(res2["ok"]) and not bool(res2["first_time"]), "重读同档：照样恢复，标为已记过")
	t.eq(m.refund_total(), int(p["refund"]), "流水仍只一次")
	t.eq((res2["run"] as RunState).wallet.balance, run.wallet.balance, "两次读回钱包一样（同一份档）")
	# 写回后再读：新档没东西要安置
	var d2: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var p2 := Mod148Rehome.preview(d2, c.items)
	t.eq([(p2["rows"] as Array).size(), int(p2["refund"])], [0, 0], "写回后再读：无安置、无折钱")
	var res3 := m.restore(d2, p2["ticket"], c.chapter, c.items, c.enemies, c.sets, SaveReport.new())
	t.check(bool(res3["ok"]), "写回的档恢复")
	t.eq((res3["run"] as RunState).wallet.balance, run.wallet.balance, "钱不再加")
	t.eq(m.flows.size(), 1, "流水仍一份")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	var m2 := Mod148Run.attach(saved.get("cfg", {}), saved)
	t.eq(m2.refund_total(), int(p["refund"]), "本层存档读回（整数归一）")
	t.check(not bool(m2.restore(d, p["ticket"], c.chapter, c.items, c.enemies, c.sets, SaveReport.new())["first_time"]), "读回后重读同档仍算记过")
	for x in [run, res2["run"], res3["run"]]:
		(x as RunState).dispose()


static func run_pending(t: TestCase) -> void:
	t.begin("MOD-148 · 未决：缺定义、同一 UID 两处、无钱袋、没有流水报告时拒绝，不碰原档；明说接受才恢复")
	var c := _content()
	var got := _save(c)
	var d: Dictionary = got[0]
	var a := int(got[1][0])
	var b := int(got[1][1])
	var miss: Dictionary = d.duplicate(true)
	_raw(miss, "board", a)["def"] = "no_such_item"
	var pm := Mod148Rehome.preview(miss, c.items)
	t.eq(_whys(pm), ["missing_def"], "缺定义")
	var before := JSON.stringify(miss)
	var rm := Mod148Rehome.restore(miss, pm["ticket"], c.chapter, c.items, c.enemies, c.sets, SaveReport.new())
	t.eq(String(rm["why"]), Mod148Rehome.WHY_PENDING, "拒绝")
	t.check(not rm.has("run"), "没恢复")
	t.eq(JSON.stringify(miss), before, "原档没动")
	var dup: Dictionary = d.duplicate(true)
	((dup["storage"] as Dictionary)["items"] as Array).append(_raw(d, "board", b).duplicate(true))
	t.eq(_whys(Mod148Rehome.preview(dup, c.items)), ["conflict"], "同一 UID 棋盘与地上各一份 = 冲突")
	var nowal: Dictionary = d.duplicate(true)
	nowal.erase("wallet")
	_raw(nowal, "board", b)["origin"] = (_raw(nowal, "board", a)["origin"] as Array).duplicate()
	(nowal["board"] as Dictionary)["size"] = [1, 1]
	(nowal["storage"] as Dictionary)["capacity"] = 1
	var g := ItemInstance.create(c.items.get_def(&"ration"))
	((nowal["storage"] as Dictionary)["items"] as Array).append(JSON.parse_string(JSON.stringify(g.to_dict())))
	var pw := Mod148Rehome.preview(nowal, c.items)
	t.eq(_whys(pw), ["no_wallet"], "存档没有钱袋")
	t.eq(String(Mod148Rehome.restore(nowal, pw["ticket"], c.chapter, c.items, c.enemies, c.sets, SaveReport.new())["why"]), Mod148Rehome.WHY_PENDING, "无钱袋拒绝")
	var acc := Mod148Rehome.restore(nowal, pw["ticket"], c.chapter, c.items, c.enemies, c.sets, SaveReport.new(), true)
	t.check(bool(acc["ok"]), "明说接受：恢复 %s" % str(acc.get("check", "")))
	t.eq((acc["run"] as RunState).wallet.balance, int(pw["refund"]), "新钱袋只有折钱")
	(acc["run"] as RunState).dispose()
	var pr := Mod148Rehome.preview(nowal.merged({"wallet": {"balance": 0}}), c.items, false)
	t.eq(_whys(pr), ["no_report"], "要折钱但没有流水报告 = 补偿服务缺失")
	var st := Mod148Rehome.restore(d, pm["ticket"], c.chapter, c.items, c.enemies, c.sets, SaveReport.new())
	t.eq(String(st["why"]), Mod148Rehome.WHY_STALE, "别的档拿旧凭据 = stale")
	t.eq(String(Mod148Rehome.restore(d, {}, c.chapter, c.items, c.enemies, c.sets)["why"]), Mod148Rehome.WHY_BAD, "没凭据 = bad_request")


static func run_switch_off(t: TestCase) -> void:
	t.begin("MOD-148 · 关附属记录：合法档照样恢复、结果与开着一样，只是不写流水；预演不占 UID 号段")
	var c := _content()
	var got := _save(c)
	var d: Dictionary = got[0]
	_raw(d, "board", int(got[1][1]))["origin"] = (_raw(d, "board", int(got[1][0]))["origin"] as Array).duplicate()
	var next := ItemInstance._next_uid
	var p := Mod148Rehome.preview(d, c.items)
	t.eq(ItemInstance._next_uid, next, "预演不占号")
	var on := Mod148Run.attach().restore(d, p["ticket"], c.chapter, c.items, c.enemies, c.sets, SaveReport.new())
	var moff := Mod148Run.attach({"save.rehome_log": false})
	var off := moff.restore(d, p["ticket"], c.chapter, c.items, c.enemies, c.sets, SaveReport.new())
	t.check(bool(off["ok"]), "关着恢复")
	t.eq(moff.flows.size(), 0, "不写流水")
	var ra: RunState = on["run"]
	var rb: RunState = off["run"]
	t.eq(JSON.stringify(rb.board.to_dict()), JSON.stringify(ra.board.to_dict()), "棋盘一样")
	t.eq(rb.wallet.balance, ra.wallet.balance, "钱包一样")
	var bad := Mod148Config.from({"save.rehome_log": "no"})
	t.eq([bad.enabled, bad.reason], [false, "invalid"], "非布尔 = invalid，只停这一项")
	t.check(Mod148Config.from({}).enabled, "未写 = 开")
	ra.dispose()
	rb.dispose()
