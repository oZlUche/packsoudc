## GIFT-01：八个阵营各有自己味道的回礼 —— 攒到时就定好、连着两份同一行就不抽第三次、换表前欠的照旧表补
extends RefCounted


static var _shared: ItemDatabase


static func _db() -> ItemDatabase:
	if _shared == null:
		_shared = ItemDatabase.new()
		_shared.load_dir()
	return _shared


static func _meta(rep: Dictionary = {}) -> MetaState:
	var m := MetaState.new()
	for k in rep:
		m.commissions.rep[String(k)] = rep[k]
	return m


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func _rows(m: MetaState, fid: String) -> Array:
	return (m.commissions.gifts_drawn.get(fid, []) as Array).map(func(g: Dictionary) -> String: return String(g["row"]))


static func run_table(t: TestCase) -> void:
	t.begin("GIFT-01 · 八方各四行，每列权重合计 100，写的都是现有道具；使团没登场，不发")
	var db := _db()
	var n := 0
	for f in Commissions.factions():
		t.eq([f.gift_rows.size(), Commissions.gift_every(f)], [4, 25], "%s 四行、每 25 点一份" % f.id)
		for i in 3:
			t.eq(f.gift_rows.reduce(func(a: float, r: Dictionary) -> float: return a + float(r["weights"][i]), 0.0), 100.0, "%s 第 %d 列合计 100" % [f.id, i + 1])
		for r in f.gift_rows:
			n += 1
			for id in (r.get("items", {}) as Dictionary).keys() + r.get("from", []):
				t.check(db.get_def(StringName(String(id))) != null, "%s 的 %s 在" % [r["name"], id])
	t.eq(n, 32, "32 行")
	var m := _meta({"hunters": 100, "envoy": 100, "legion": 100})
	FactionGifts.sync(m, db, _rng(1))
	t.eq(m.commissions.gifts_drawn.keys(), ["legion", "hunters"], "使团没登场，不定；猎盟 GUILD-01 起登场")
	t.eq([FactionGifts.band(1), FactionGifts.band(2), FactionGifts.band(3), FactionGifts.band(4), FactionGifts.band(9)], [0, 1, 1, 2, 2], "第 1 份、第 2～3 份、第 4 份起")


static func run_lock(t: TestCase) -> void:
	t.begin("GIFT-01 · 攒到就定好：存读、晚领、之后带出了晶核都不改；一口气攒到和分几次攒到一样按序")
	var db := _db()
	var m := _meta({"society": 100})
	t.check(FactionGifts.sync(m, db, _rng(4)), "定下四份")
	t.check(not FactionGifts.sync(m, db, _rng(9)), "再调一次：没有新的")
	var plan: Array = m.commissions.gifts_drawn["society"].duplicate(true)
	t.eq(plan.size(), 4, "四份")
	t.check(plan.all(func(g: Dictionary) -> bool: return g["row"] != "kept_specimen"), "没带出过晶核：不抽保管样本")
	m.extracted_defs["fire_crystal_high"] = true
	m.commissions = CommissionBook.from_dict(JSON.parse_string(JSON.stringify(m.commissions.to_dict())))
	t.eq(m.commissions.gifts_drawn["society"], plan, "存档读回一样")
	var f := Commissions.faction(&"society")
	for i in 4:
		var got := Commissions.claim_gift(m, f, db, _rng(100 + i))
		t.eq([got["row"], got["got"]], [plan[i]["row"], plan[i]["got"]], "第 %d 份就是当时定的" % (i + 1))
	t.eq([Commissions.gifts_due(m, f), bool(Commissions.claim_gift(m, f, db)["ok"])], [0, false], "领完了")
	var a := _meta({"legion": 100})
	FactionGifts.sync(a, db, _rng(6))
	var b := _meta()
	var r := _rng(6)
	for rep in [30, 55, 80, 100]:
		b.commissions.rep["legion"] = rep
		FactionGifts.sync(b, db, r)
	t.eq(a.commissions.gifts_drawn, b.commissions.gifts_drawn, "一口气到 100 和一路攒到 100 一样")


static func run_repeat(t: TestCase) -> void:
	t.begin("GIFT-01 · 连着两份同一行，第三份不抽它；只剩它能发时照发；抽中的机会和表上差不多")
	var db := _db()
	var f := Commissions.faction(&"cartographers")
	var triple := 0
	var twice := 0
	var first := {}
	for s in 60:
		var m := _meta({"cartographers": 500})
		FactionGifts.sync_one(m, f, db, _rng(s))
		var rows := _rows(m, "cartographers")
		first[rows[0]] = int(first.get(rows[0], 0)) + 1
		for i in range(2, rows.size()):
			twice += int(rows[i - 1] == rows[i - 2])
			triple += int(rows[i] == rows[i - 1] and rows[i] == rows[i - 2])
	t.check(twice > 50 and triple == 0, "连着两份 %d 次，没有一次连三份" % twice)
	t.check(not first.has("silver_report") and int(first["old_claim"]) > int(first["salt_rubbing"]), "第 1 份：没有银脉报告，旧矿标最多：%s" % str(first))
	var one := FactionDef.new()
	one.id = &"t_one"
	one.gift_every = 25
	one.gift_rows.assign([{"id": "only", "name": "只有它", "weights": [1, 1, 1], "funds": 5}])
	var m1 := _meta({"t_one": 100})
	FactionGifts.sync_one(m1, one, db, _rng(1))
	t.eq(_rows(m1, "t_one"), ["only", "only", "only", "only"], "只有一行：照发")


static func run_gates(t: TestCase) -> void:
	t.begin("GIFT-01 · 发不出的行先去掉、其余按比例重算：晶核要带出过，花房留种要苗圃开了")
	var db := _db()
	var m := _meta()
	var soc := Commissions.faction(&"society")
	var odds := FactionGifts.odds(m, soc, 4, db)
	t.eq(odds.map(func(x: float) -> int: return roundi(x * 9500.0)), [4000, 2500, 3000, 0], "40、25、30 除以 95")
	m.extracted_defs["ice_crystal_high"] = true
	t.eq(roundi(FactionGifts.odds(m, soc, 4, db)[3] * 100.0), 5, "带出过一种晶核：5%")
	t.eq(FactionGifts.choices(m, soc.gift_rows[3], db), [&"ice_crystal_high"] as Array[StringName], "只抽带出过的那种")
	var gr := Commissions.faction(&"growers")
	t.eq(FactionGifts.odds(m, gr, 4, db)[3], 0.0, "苗圃没开：不发花房留种")
	m.commissions.grants["nursery"] = true
	t.check(FactionGifts.odds(m, gr, 4, db)[3] > 0.19, "苗圃开了：20%")
	var none := FactionDef.new()
	none.id = &"t_shut"
	none.gift_every = 25
	none.gift_rows.assign([{"id": "x", "name": "x", "weights": [1, 1, 1], "pick": 1, "from": ["ice_crystal_high"], "extracted": true}])
	var m2 := _meta({"t_shut": 25})
	t.check(not bool(Commissions.claim_gift(m2, none, db)["ok"]) and Commissions.gifts_due(m2, none) == 1, "一行都发不出：份数留着")
	m2.extracted_defs["ice_crystal_high"] = true
	t.eq(Commissions.claim_gift(m2, none, db)["got"], {"ice_crystal_high": 1}, "发得出了再领")
	var plan := {"row": "gone", "funds": 0, "got": {"no_such_item": 1}, "open": ["only"]}
	var one := FactionDef.new()
	one.id = &"t_gone"
	one.gift_every = 25
	one.gift_rows.assign([{"id": "other", "name": "o", "weights": [1, 1, 1], "funds": 9}, {"id": "only", "name": "o", "weights": [1, 1, 1], "funds": 5}])
	var m3 := _meta({"t_gone": 25})
	m3.commissions.gifts_drawn["t_gone"] = [plan]
	t.eq(Commissions.claim_gift(m3, one, db)["funds"], 5, "定好的东西撤下了：换当时能发的那一行")


static func run_old_saves(t: TestCase) -> void:
	t.begin("GIFT-01 · 换表前的档：领过的不重领，欠的按旧表补，之后的走新表；万神院一次补齐")
	var db := _db()
	var was := _meta({"cartographers": 80, "pantheon": 60})
	was.commissions.gifts_claimed["cartographers"] = 1
	var d := was.commissions.to_dict()
	d.erase("gifts_old")
	d.erase("gifts_drawn")
	var m := _meta()
	m.commissions = CommissionBook.from_dict(d)
	var f := Commissions.faction(&"cartographers")
	var pan := Commissions.faction(&"pantheon")
	FactionGifts.sync(m, db, _rng(2))
	t.eq([Commissions.gifts_due(m, f), Commissions.gifts_due(m, pan)], [2, 2], "协会欠两份，万神院补两份")
	t.eq([_rows(m, "cartographers").size(), _rows(m, "pantheon").size()], [0, 2], "协会的不进新表，万神院的定好了")
	m.commissions.rep["cartographers"] = 100
	FactionGifts.sync(m, db, _rng(2))
	t.eq([_rows(m, "cartographers").size(), FactionGifts.old_rep(m, f)], [1, 80], "攒到 100：多的一份走新表；旧的几份声望锁在 80")
	var again := CommissionBook.from_dict(m.commissions.to_dict())
	t.eq(again.gifts_old, m.commissions.gifts_old, "分界只记一次")
	for i in 3:
		t.eq([FactionGifts.next_is_old(m, f), Commissions.claim_gift(m, f, db, _rng(i)).has("row")], [i < 2, i == 2], "第 %d 次领" % (i + 1))
	t.eq(Commissions.gifts_due(m, f), 0, "一共三份")
	t.eq(_meta().commissions.gifts_old, {}, "新档没有旧份数")


## 作者 2026-12-23 派单：新旧两表的平均可售价值差在两成以内（使团没登场，旧表里混着失效品和剧情信物，不比）
static func run_value(t: TestCase) -> void:
	t.begin("GIFT-01 · 平均可售价值：和旧表差在两成以内；万神院是灰灯的七到九成")
	var db := _db()
	var worth := func(got: Dictionary) -> float:
		var v := 0.0
		for id in got:
			v += float(ItemValue.of(db.get_def(StringName(String(id)))) * int(got[id]))
		return v
	var row_worth := func(r: Dictionary) -> float:
		var v: float = worth.call(r.get("items", {})) + float(r.get("funds", 0))
		var from := {}
		for id in r.get("from", []):
			from[id] = 1
		return v + (float(worth.call(from)) / from.size() * int(r["pick"]) * int(r.get("each", 1)) if not from.is_empty() else 0.0)
	var lamp := []
	for f in Commissions.factions():
		if f.id == &"envoy":
			continue
		for no: int in [1, 2, 4]:
			var fresh := 0.0
			for r in f.gift_rows:
				fresh += float(row_worth.call(r)) * float(r["weights"][FactionGifts.band(no)]) / 100.0
			if f.id == &"greylamp":
				lamp.append(fresh)
			if f.gift_pool.is_empty():
				continue
			var old := 0.0
			var rng := _rng(5)
			for _i in 250:
				for d in Commissions.gift_roll(f.gift_pool[0], no * 25, db, rng):
					old += ItemValue.of(d) / 250.0
			t.check(fresh / old > 0.8 and fresh / old < 1.2, "%s 第 %d 份：旧 %.0f，新 %.0f" % [f.id, no, old, fresh])
	var pan := Commissions.faction(&"pantheon")
	for i in 3:
		var v := 0.0
		for r in pan.gift_rows:
			v += float(row_worth.call(r)) * float(r["weights"][i]) / 100.0
		t.check(v / lamp[i] >= 0.7 and v / lamp[i] <= 0.9, "万神院第 %d 列 %.0f，灰灯 %.0f" % [i + 1, v, lamp[i]])


static func run_words(t: TestCase) -> void:
	t.begin("GIFT-01 · 界面的字：礼名、内容、落款中英都有")
	var db := _db()
	var m := _meta()
	var was := UiText.lang
	for lang: String in ["zh", "en"]:
		UiText.lang = lang
		for f in Commissions.factions():
			for r in f.gift_rows:
				var line := UiText.t("gift.row") % [FactionGifts.row_name(r), 10, FactionGifts.row_text(m, r, db)]
				t.check(not line.contains("gift.") and (lang == "zh" or not _cjk(line)), "%s：%s" % [lang, line])
		var signs := {}
		for h: Array in [[], [{"faith": {}}], [{"faith": {"id": "sun"}, "converted": true}]]:
			m.history.assign(h)
			signs[FactionGifts.signature(m)] = true
		t.eq(signs.size(), 3, "%s 三种落款" % lang)
	UiText.lang = was


static func _cjk(s: String) -> bool:
	for i in s.length():
		if s.unicode_at(i) >= 0x4E00 and s.unicode_at(i) < 0xA000:
			return true
	return false
