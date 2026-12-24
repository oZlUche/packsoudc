## P04-1 · 词条合法性（Q113，A2）、确定性（A3）、实例存读与临时层互斥（A6 的数据部分）
extends RefCounted

const Base := preload("res://tests/run/test_p00_baseline.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const Baseline := preload("res://tests/run/test_p04_baseline.gd")
const Preview := preload("res://tests/run/test_action_preview.gd")

const SEEDS := 400


static func _all_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for group in Baseline.AFFIX_ITEMS:
		for id in Baseline.AFFIX_ITEMS[group]:
			out.append(id)
	return out


static func run_catalog(t: TestCase) -> void:
	t.begin("P04-1 · 清单 20 件逐件列合法候选与排除理由")
	var db := Bags._db()
	var r := ItemAffixes.rules()
	t.check(not r.is_empty(), "规则表读到")
	t.eq((r.get("items", {}) as Dictionary).size(), 20, "规则表 20 件")
	for id in _all_ids():
		var d := db.get_def(id)
		t.eq(ItemAffixes.exclusion(d), "", "%s 可以有词条" % id)
		var c := ItemAffixes.candidates(d, db)
		var ok: Array = c["ok"]
		t.check(ok.has(ItemAffixes.FLAT) and ok.has(ItemAffixes.EDGE), "%s 固定、贴边合法" % id)
		if Baseline.AFFIX_ITEMS[&"block"].has(id):
			t.check(String((c["excluded"] as Dictionary).get(ItemAffixes.PCT, "")).contains("305"), "%s 格挡不出比例（305 只许整数加减）" % id)
		else:
			t.check(ok.has(ItemAffixes.PCT), "%s 比例合法" % id)
		if id == &"tower_shield":
			t.check(not ok.has(ItemAffixes.ROOM), "塔盾 12 格，没有包能留两格空")
			t.check(String((c["excluded"] as Dictionary).get(ItemAffixes.ROOM, "")).contains("包"), "说明原因")
		elif id == &"bone_spear":     # 12-24 占格从 4 格变 5 格：普通包最长 4 格，够长的只有四种怪包、租来的长架和展示柜，都不算
			t.check(not ok.has(ItemAffixes.ROOM), "骨矛 5 格长，没有普通包整件装得下")
			t.check(String((c["excluded"] as Dictionary).get(ItemAffixes.ROOM, "")).contains("包"), "骨矛说明原因")
		else:
			t.check(ok.has(ItemAffixes.ROOM), "%s 留白有包能成立" % id)
	t.eq(ItemAffixes.value_of(ItemAffixes.FLAT, db.get_def(&"scimitar")), 1, "伤害固定 +1")
	t.eq(ItemAffixes.value_of(ItemAffixes.FLAT, db.get_def(&"chain_mail")), 8, "护甲固定 +8")
	t.eq(ItemAffixes.value_of(ItemAffixes.EDGE, db.get_def(&"chain_mail")), 12, "护甲贴边 +12")
	t.eq(ItemAffixes.value_of(ItemAffixes.ROOM, db.get_def(&"riposte_buckler")), 2, "格挡留白 +2")
	t.eq(ItemAffixes.value_of(ItemAffixes.PCT, db.get_def(&"knife")), 5, "比例 5%")
	for bad in [&"studded_satchel", &"bandage", &"duanshui", &"poisoned_knife"]:
		var d := db.get_def(bad)
		if d != null:
			t.check(not ItemAffixes.exclusion(d).is_empty(), "%s 不入池：%s" % [bad, ItemAffixes.exclusion(d)])
			t.eq(ItemAffixes.roll(d, 1, "search", db), {}, "%s 抽不出" % bad)


static func run_bounds(t: TestCase) -> void:
	t.begin("P04-1 · 各档上下界、复杂上限、互斥、无重复、白装无条")
	var db := Bags._db()
	var r := ItemAffixes.rules()
	var hit_low := {}
	var hit_high := {}
	var miss_seen := 0
	var gold_four := 0
	var gold_four_miss := 0
	for id in _all_ids():
		var d := db.get_def(id)
		var span := ItemAffixes.slot_range(d.rarity)
		var cap := ItemAffixes.complex_cap(d.rarity)
		# 合法候选能凑出的最多条数：数值类各一条 + 空间类（贴边、留白互斥）至多 1 条且不超过复杂上限
		var ok: Array = ItemAffixes.candidates(d, db).get("ok", [])
		var numeric_n := int(ok.has(ItemAffixes.FLAT)) + int(ok.has(ItemAffixes.PCT))
		var space_n := mini(cap, 1 if (ok.has(ItemAffixes.EDGE) or ok.has(ItemAffixes.ROOM)) else 0)
		var most := numeric_n + space_n
		for s in SEEDS:
			var got := ItemAffixes.roll(d, s, "search", db)
			if span.y == 0:
				if s == 0:
					t.eq(got, {}, "%s 白装无随机条" % id)
				continue
			var rolls: Array = got.get("rolls", [])
			var slots := int(got.get("slots", 0))
			if slots < span.x or slots > span.y:
				t.check(false, "%s 槽数 %d 越界 %s" % [id, slots, span])
			if slots == span.x:
				hit_low[d.rarity] = true
			if slots == span.y:
				hit_high[d.rarity] = true
			var complex := 0
			var seen := {}
			for row in rolls:
				var rid := StringName(String(row["id"]))
				if seen.has(rid):
					t.check(false, "%s 重复 %s" % [id, rid])
				seen[rid] = true
				if rid == ItemAffixes.EDGE or rid == ItemAffixes.ROOM:
					complex += 1
			if complex > cap:
				t.check(false, "%s 复杂条 %d 超上限 %d" % [id, complex, cap])
			if seen.has(ItemAffixes.EDGE) and seen.has(ItemAffixes.ROOM):
				t.check(false, "%s 贴边和留白同时出现" % id)
			if rolls.size() + int(got.get("miss", 0)) != slots:
				t.check(false, "%s 缺条没记" % id)
			miss_seen += int(got.get("miss", 0))
			if rolls.size() != mini(slots, most):
				t.check(false, "%s %d 槽：合法候选能给 %d 条，实际给了 %d 条（不许少抽）" % [id, slots, most, rolls.size()])
			if d.rarity == 4 and slots == 4:
				gold_four += 1
				gold_four_miss += int(got.get("miss", 0))
				if id == &"grand_magus_staff" and most == 3 and (rolls.size() != 3 or int(got.get("miss", 0)) != 1):
					t.check(false, "金杖四槽、候选齐全：应正好三条缺一条（实际 %d 条、缺 %d）" % [rolls.size(), int(got.get("miss", 0))])
			var why := ItemAffixes.problems(d, got, db)
			if not why.is_empty():
				t.check(false, "%s 抽出的不合法：%s" % [id, why])
	for rarity in [1, 2, 3, 4]:
		t.check(hit_low.has(rarity) and hit_high.has(rarity), "稀有度 %d 抽到过上下界" % rarity)
	t.check(miss_seen > 0, "抽不满时如实记缺")
	t.check(gold_four > 0, "金档抽到过四槽（%d 次）" % gold_four)
	t.eq(gold_four_miss, gold_four, "金档四槽每次正好缺一条（缺 %d / %d 次）" % [gold_four_miss, gold_four])
	var staff_ok: Array = ItemAffixes.candidates(db.get_def(&"grand_magus_staff"), db).get("ok", [])
	for want in [ItemAffixes.FLAT, ItemAffixes.PCT, ItemAffixes.EDGE, ItemAffixes.ROOM]:
		t.check(staff_ok.has(want), "金杖合法候选齐全：有 %s" % want)
	t.eq(ItemAffixes.complex_cap(4, r), 1, "金档首测至多 1 条复杂")


static func run_illegal_config(t: TestCase) -> void:
	t.begin("P04-1 · 注入非法配置：报出物品与原因，空池终止")
	var db := Bags._db()
	var good := ItemAffixes.rules().duplicate(true)
	var bad := good.duplicate(true)
	(bad["items"] as Dictionary)["round_shield"] = "damage"     # 主属性不被消费
	(bad["items"] as Dictionary)["studded_satchel"] = "block"     # 包
	(bad["candidates"] as Dictionary)["weird"] = {"category": "mystery"}
	var shield := db.get_def(&"round_shield")
	t.check(ItemAffixes.exclusion(shield, bad).contains("damage"), "圆盾报主属性不被消费")
	t.check(ItemAffixes.exclusion(db.get_def(&"studded_satchel"), bad).contains("包"), "报是包")
	var c := ItemAffixes.candidates(db.get_def(&"kite_shield"), db, bad)
	t.check(String((c["excluded"] as Dictionary).get(&"weird", "")).contains("类别"), "报候选类别")
	var empty := good.duplicate(true)
	empty["candidates"] = {}
	var got := ItemAffixes.roll(db.get_def(&"grand_magus_staff"), 9, "search", db, empty)
	t.eq((got.get("rolls", []) as Array).size(), 0, "空池一条不给")
	t.eq(int(got.get("miss", 0)), int(got.get("slots", -1)), "空池全记缺")
	var ctx := ContentImporter.Context.new()
	for id in db.all_ids():
		ctx.items[id] = db.get_def(id)
	var report := ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, report, good)
	t.check(report.ok(), "正式规则表导入校验通过")
	(bad["items"] as Dictionary)["no_such_item"] = "damage"
	report = ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, report, bad)
	var text := report.to_text()
	for word in ["round_shield", "studded_satchel", "no_such_item"]:
		t.check(text.contains(word), "导入校验点名 %s" % word)
	var bad_bags := good.duplicate(true)
	bad_bags["search_bags"] = ["lone_king_pack", "bag_small", "knife", "no_such_bag"]
	report = ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, report, bad_bags)
	text = report.to_text()
	for word in ["'bag_small'", "'knife'", "no_such_bag"]:
		t.check(text.contains(word), "放行包名单校验点名 %s（不同档 / 不是包 / 不存在）" % word)
	var broken := good.duplicate(true)
	broken["slots_by_rarity"][2] = [3, 1]
	broken["complex_cap_by_rarity"][1] = -1
	broken["category_weights"]["space"] = -5
	broken["candidates"]["flat"]["values"]["block"] = 1.5
	broken["candidates"]["pct"]["percent"] = 0
	broken["candidates"]["edge"]["excludes"] = ["nothing_here"]
	broken["items"]["knife"] = "speed"
	report = ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, report, broken)
	text = report.to_text()
	for where in ["slots_by_rarity[2]", "complex_cap_by_rarity[1]", "category_weights.space", "candidates.flat.values.block",
			"candidates.pct.percent", "candidates.edge.excludes", "items.knife"]:
		t.check(text.contains(where), "结构错误定位到 %s" % where)
	# 复验 8642eefc3：声明了 pct 却缺 percent、flat / edge / room 缺 values、不认识的候选 id —— 运行时会悄悄当 0 / 抽不中，导入要拦
	var holes := good.duplicate(true)
	(holes["candidates"]["pct"] as Dictionary).erase("percent")
	for id in ["flat", "edge", "room"]:
		(holes["candidates"][id] as Dictionary).erase("values")
	holes["candidates"]["flatt"] = {"category": "numeric", "values": {"damage": 1}}
	report = ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, report, holes)
	text = report.to_text()
	t.check(not report.ok(), "三种漏检都拦下")
	for where in ["candidates.pct.percent", "candidates.flat.values", "candidates.edge.values", "candidates.room.values", "candidates.flatt"]:
		t.check(text.contains(where), "定位到 %s" % where)
	var empty_ok := good.duplicate(true)
	empty_ok["candidates"] = {}
	report = ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, report, empty_ok)
	t.check(report.ok(), "空候选池合法（%s）" % report.to_text())
	var one_stat := good.duplicate(true)
	one_stat["candidates"]["flat"]["values"] = {"damage": 1}
	report = ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, report, one_stat)
	t.check(report.ok(), "只给一种主属性合法（按主属性筛）")
	var shield_c := ItemAffixes.candidates(db.get_def(&"kite_shield"), db, one_stat)
	t.check(not (shield_c["ok"] as Array).has(&"flat") and not (shield_c["ok"] as Array).has("flat"), "格挡类的盾抽不到只给了伤害值的定值条")
	var forged := {"v": 1, "src": "search", "slots": 2, "rolls": [{"id": "flat", "value": 1}, {"id": "flat", "value": 1}, {"id": "edge", "value": 1}, {"id": "room", "value": 2}]}
	var why := ItemAffixes.problems(db.get_def(&"riposte_buckler"), forged, db)
	for word in ["重复", "互斥", "超过"]:
		t.check(why.any(func(w: String) -> bool: return w.contains(word)), "伪造词条报%s：%s" % [word, why])


static func run_determinism(t: TestCase) -> void:
	t.begin("P04-1 · 同输入同结果，与物品编号无关；换种子会变")
	var db := Bags._db()
	var d := db.get_def(&"grand_magus_staff")
	var seed_a := ItemAffixes.seed_of(5, "search", 7, 1, 0)
	t.eq(seed_a, ItemAffixes.seed_of(5, "search", 7, 1, 0), "种子可复现")
	var a := ItemInstance.create(d)
	ItemInstance.reserve_uid_above(a.uid + 1000)
	var b := ItemInstance.create(d)
	t.check(a.uid != b.uid, "两个实例编号不同")
	ItemAffixes.stamp(a, seed_a, "search", db)
	ItemAffixes.stamp(b, seed_a, "search", db)
	t.eq(ItemAffixes.of(a), ItemAffixes.of(b), "同种子同词条，不看编号")
	var before := ItemAffixes.of(a).duplicate(true)
	t.eq(ItemAffixes.stamp(a, seed_a + 1, "search", db), {}, "已有词条不重掷")
	t.eq(ItemAffixes.of(a), before, "原样")
	(ItemAffixes.of(b)["rolls"] as Array).clear()
	t.eq(ItemAffixes.of(a), before, "两个实例互不影响")
	var differ := 0
	for s in 50:
		if ItemAffixes.roll(d, ItemAffixes.seed_of(5, "search", 7, 1, s), "search", db) != ItemAffixes.roll(d, seed_a, "search", db):
			differ += 1
	t.check(differ > 0, "换序号会出不同结果")
	t.check(ItemAffixes.seed_of(5, "search", 7, 1, 0) != ItemAffixes.seed_of(5, "loot", 7, 1, 0), "来源进种子")
	t.check(ItemAffixes.seed_of(5, "search", 7, 1, 0) != ItemAffixes.seed_of(6, "search", 7, 1, 0), "局种进种子")


static func run_save_roundtrip(t: TestCase) -> void:
	t.begin("P04-1 · 词条随实例存读，读不懂的整份拿掉、物品保留，旧档字节不变")
	var db := Bags._db()
	var staff := ItemInstance.create(db.get_def(&"grand_magus_staff"))
	ItemAffixes.stamp(staff, 3, "loot", db)
	t.check(not ItemAffixes.of(staff).is_empty(), "金杖有词条")
	var text := JSON.stringify(staff.to_dict())
	var back := ItemInstance.from_dict(JSON.parse_string(text), db)
	t.eq(JSON.stringify(back.to_dict()), text, "JSON 往返逐字节一致（值是整数）")
	var plain := ItemInstance.create(db.get_def(&"knife"))
	t.check(not plain.state.has(ItemAffixes.KEY), "没词条不写键")
	var weird := staff.to_dict()
	(weird["state"] as Dictionary)[ItemAffixes.KEY] = {"v": 99, "rolls": []}
	(weird["state"] as Dictionary)["future_field"] = 7
	var kept := ItemInstance.from_dict(weird, db)
	t.not_null(kept, "未知版本时物品照读")
	t.check(not kept.state.has(ItemAffixes.KEY), "未知版本的词条拿掉")
	t.eq(kept.state.get("future_field"), 7, "不认识的其他字段原样保留")
	weird = staff.to_dict()
	(weird["state"] as Dictionary)[ItemAffixes.KEY] = "garbage"
	t.check(not ItemInstance.from_dict(weird, db).state.has(ItemAffixes.KEY), "坏数据拿掉")
	# 改了规则表的数：已抽的值照留
	var changed := staff.to_dict()
	var rolls: Array = (changed["state"] as Dictionary)[ItemAffixes.KEY]["rolls"]
	rolls[0]["value"] = 999
	t.eq(int(ItemAffixes.of(ItemInstance.from_dict(changed, db))["rolls"][0]["value"]), 999, "已抽值不追改")


static func run_temp_layer(t: TestCase) -> void:
	t.begin("P04-1 · 大地守护：只发一次、来源与旧派生互斥、存读、回营与快照不带")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	Blessings.derive_all(c.items, c.faiths)
	var issued := {}
	var buckler := ItemInstance.create(c.items.get_def(&"riposte_buckler"))
	t.check(not TempLayers.refusal(buckler, TempLayers.EARTH_GUARD, "search", &"", issued).is_empty(), "没奉大地不发")
	t.check(TempLayers.refusal(buckler, TempLayers.EARTH_GUARD, "departure", &"earth", issued).contains("来源"), "出发物不发")
	t.check(TempLayers.refusal(buckler, TempLayers.EARTH_GUARD, "demo", &"earth", issued).contains("来源"), "演示物不发")
	var sword := ItemInstance.create(c.items.get_def(&"scimitar"))
	t.check(not TempLayers.grant(sword, TempLayers.EARTH_GUARD, "search", &"earth", issued), "不是盾不发")
	var kite := ItemInstance.create(c.items.get_def(&"kite_shield"))
	var blessed := Blessings.variant_of(c.items, &"kite_shield", &"earth")
	if blessed != null:
		var old := ItemInstance.create(blessed)
		t.check(TempLayers.refusal(old, TempLayers.EARTH_GUARD, "search", &"earth", issued).contains("旧"), "旧派生只走旧路径")
	t.check(TempLayers.grant(buckler, TempLayers.EARTH_GUARD, "loot", &"earth", issued), "首件合格盾发放")
	t.eq(int(issued["earth_guard"]["uid"]), buckler.uid, "记下目标")
	t.check(not TempLayers.grant(kite, TempLayers.EARTH_GUARD, "search", &"earth", issued), "每次远征一次")
	t.check(TempLayers.held(buckler), "挂上")
	t.is_null(Blessings.bless_instance(buckler, c.items, &"earth"), "挂了临时层不再派生")
	var board := GridInventory.new(Vector2i(4, 4), 1, false)
	t.check(board.place(buckler, Vector2i.ZERO), "摆上")
	t.is_null(Blessings.best_candidate(board, c.items, &"earth"), "不当赐福候选")
	var row: Dictionary = RunState.layout_of(board)[0]
	t.check(not (row.get("state", {}) as Dictionary).has(TempLayers.MARK_KEY), "快照不带")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(buckler.to_dict())), c.items)
	t.check(TempLayers.held(back), "局内存读保留")
	buckler.close_run()
	t.check(not TempLayers.held(buckler), "回营摘掉")
	t.check(not TempLayers.clear(buckler), "摘过不重复")
	if blessed != null:
		var dual := ItemInstance.create(blessed)
		dual.state[TempLayers.MARK_KEY] = {"kind": "earth_guard", "faith": "earth"}
		t.check(TempLayers.sanitize(dual).contains("旧"), "异常双标保留旧路径并诊断")
		t.check(not TempLayers.held(dual), "摘掉新层")


static func run_run_save(t: TestCase) -> void:
	t.begin("P04-1 · 局内存档：发放记录与标记存读，没有时不写键")
	var c := Base._content()
	var s := Preview._run(c, 5)
	t.not_null(s, "开局")
	if s == null:
		return
	t.check(not s.to_dict().has("temp_issued"), "没发过不写键")
	s.board.clear()
	Bags._put(s.board, c.items, &"studded_satchel", Vector2i.ZERO)
	var buckler := Bags._put(s.board, c.items, &"riposte_buckler", Vector2i.ZERO)
	t.check(TempLayers.grant(buckler, TempLayers.EARTH_GUARD, "search", &"earth", s.temp_issued), "发放")
	var back := RunSave.from_text(RunSave.to_text(s), s.items, s.enemies, s.sets)
	t.not_null(back, "读回")
	if back != null:
		t.eq(int(back.temp_issued["earth_guard"]["uid"]), buckler.uid, "发放记录")
		t.check(TempLayers.held(back.board.get_item(buckler.uid)), "标记")
		back.dispose()
	s.dispose()
