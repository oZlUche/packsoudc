extends RefCounted
## MOD-146：首次取得与临时占位分开登记（真货拖入后撤单 / 成交、同名两件、卖出回购、包内换位、拾取、重复对账、读档、开关）。

const M := preload("res://tests/run/test_mod_07_run.gd")
const Shop := preload("res://tests/run/test_shop_barter_290.gd")


static func _run(seed_from := 1) -> RunState:
	var c := TestSupport.load_content("free_mode")
	for seed_ in range(seed_from, seed_from + 60):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], {},
			[] as Array[StringName], null, [], null, {}, &"", {RunState.SWITCH_INPUT: {}})
		if s != null:
			s.pick_spawn(s.map.entry_ids[0])
			s.wallet.earn(100000, &"test")
			return s
	return null


static func _shop(s: RunState) -> ShopSession:
	s.events._open_shop(s.current_node())
	return s.events.current_shop


static func _row(d: Dictionary, uid: int) -> Dictionary:
	for r in d["rows"]:
		if int((r as Dictionary)["uid"]) == uid:
			return r
	return {}


static func _fresh_uids(d: Dictionary) -> Array:
	var out: Array = []
	for r in d["fresh"]:
		out.append(int((r as Dictionary)["uid"]))
	return out


## 局面快照：实物、资金、已知来源、已对账、首见定义、信仰点数
static func _snap(s: RunState) -> Array:
	var mine: Array = []
	for v in s._owned_now():
		mine.append([(v as ItemInstance).uid, String((v as ItemInstance).def.id)])
	mine.sort()
	var owned := s.owned_uids.keys()
	owned.sort()
	var defs := s.acquired_ids.keys()
	defs.sort()
	return [mine, s.wallet.balance, JSON.stringify(s.item_sources), owned, defs, JSON.stringify(s.faith_power.points), s.trades.size()]


static func run_drag_cancel_commit(t: TestCase) -> void:
	t.begin("MOD-146 · 商人货拖上板：未成交 = 临时占位不入账，撤单不入账；成交后才待对账、来源 shop、只登记一次")
	var s := _run()
	t.not_null(s, "开局")
	if s == null:
		return
	var shop := _shop(s)
	t.not_null(shop, "开店")
	if shop == null:
		return
	var m := Mod146Run.attach(s)
	var ware := Shop._cheapest(shop)
	var uid := ware.uid
	t.check(Shop._take(shop, ware), "拖上自己的棋盘")
	var d := m.diff()
	t.eq(String(_row(d, uid).get("status", "")), Mod146Owned.ST_MERCHANT, "未成交 = 商人的临时占位")
	t.check(not _fresh_uids(d).has(uid), "不在待对账")
	t.check((d["merchant"] as Array).has(uid), "列在临时占位")
	var r0 := m.register("a0", d["ticket"])
	t.check(bool(r0["ok"]), "登记：%s" % str(r0))
	t.check(not s.owned_uids.has(uid), "临时占位没入账")
	t.check(not s.item_sources.has(str(uid)), "没记来源")
	t.eq(m.notices.size(), 0, "没有通知")
	shop.cancel_table()
	t.check(shop.board.has_item(uid) and not s.board.has_item(uid), "撤单回商人")
	t.eq(_row(m.diff(), uid), {}, "撤单后手上没有它")
	t.eq(s.trades.size(), 0, "撤单不记交易")
	t.check(Shop._take(shop, ware), "再拖上")
	t.check(shop.deal(), "成交")
	var d2 := m.diff()
	var row := _row(d2, uid)
	t.eq(String(row.get("status", "")), Mod146Owned.ST_NEW, "成交后待对账")
	t.eq(String(row.get("source", "")), "shop", "最初来源 shop（成交时原规则记的）")
	t.check(bool(row.get("first_def", false)), "这种定义头一回见")
	t.check((d2["trades"]["bought"] as Array).has(uid), "成交记录只读列出")
	var n_tr := s.trades.size()
	var r1 := m.register("a1", d2["ticket"])
	t.check(bool(r1["ok"]), "登记：%s" % str(r1))
	t.eq(int(r1["count"]), (d2["fresh"] as Array).size(), "原对账件数 = 预览")
	t.check(s.owned_uids.has(uid), "入账")
	t.eq(int(r1["notices"]), (d2["fresh"] as Array).size(), "通知行 = 新对上的件数")
	t.check(m.noticed(uid), "这件有通知")
	t.eq(s.trades.size(), n_tr, "不重做交易")
	var again := m.register("a1", d2["ticket"])
	t.check(bool(again.get("replay", false)), "同号回放")
	t.eq(String(m.register("a2", d2["ticket"])["why"]), Mod146Owned.WHY_STALE, "新号旧凭据 = stale")
	var r2 := m.register("a3", m.diff()["ticket"])
	t.eq([int(r2["count"]), int(r2["notices"])], [0, 0], "重复对账：0 件、0 通知")
	s.dispose()


static func run_twins_and_pickup(t: TestCase) -> void:
	t.begin("MOD-146 · 同名两件与拾取：各算首次取得实例，只有第一件算首次见到定义；已有来源不被覆盖")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var m := Mod146Run.attach(s)
	m.register("pre", m.diff()["ticket"])
	var def := s.items.get_def(&"ration")
	var a := ItemInstance.create(def)
	var b := ItemInstance.create(def)
	s.record_source(a, "search")     # 原规则：搜索翻出来时先记来源
	t.check(s.board.try_add(a, true), "一件上板")
	t.check(s.storage.admit(b), "一件在地上（拾取未入包）")
	var d := m.diff()
	var ra := _row(d, a.uid)
	var rb := _row(d, b.uid)
	t.eq([ra["status"], rb["status"]], [Mod146Owned.ST_NEW, Mod146Owned.ST_NEW], "两件都待对账")
	t.eq([ra["where"], rb["where"]], ["board", "ground"], "位置")
	t.eq([ra["source"], rb["source"]], ["search", "found"], "已有来源照旧，没有的按 found")
	t.eq([bool(ra["first_def"]) or bool(rb["first_def"]), bool(ra["first_def"]) and bool(rb["first_def"])], [not s.acquired_ids.has("ration"), false],
		"定义首见只有一件")
	var r := m.register("t1", d["ticket"])
	t.check(bool(r["ok"]), "登记：%s" % str(r))
	t.eq(int(r["count"]), 2, "两件各一次")
	t.eq(String(s.item_sources[str(a.uid)]["source"]), "search", "来源没被覆盖")
	var firsts := 0
	for n in m.notices:
		if int(n["uid"]) in [a.uid, b.uid] and bool(n["first_def"]):
			firsts += 1
	t.eq(firsts, 1, "通知里定义首见一次")
	s.dispose()


static func run_move_sell_buyback(t: TestCase) -> void:
	t.begin("MOD-146 · 包内换位 / 地上拿回 / 卖出回购：同一实例不算新物，来源保持最初")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var m := Mod146Run.attach(s)
	var sw := ItemInstance.create(s.items.get_def(&"ration"))
	s.storage.admit(sw)
	m.register("p", m.diff()["ticket"])
	t.check(s.owned_uids.has(sw.uid), "地上那件入账")
	var src0 := JSON.stringify(s.item_sources[str(sw.uid)])
	var tk: Dictionary = m.diff()["ticket"]
	s.storage.remove(sw.uid)
	t.check(s.board.try_add(sw, true), "从地上拿进包")
	var d := m.diff()
	t.eq(String(_row(d, sw.uid)["status"]), Mod146Owned.ST_OWNED, "已对账")
	t.eq(String(d["ticket"]["stamp"]), String(tk["stamp"]), "搬动不改待对账（凭据不变）")
	t.eq((d["fresh"] as Array).size(), 0, "没有新物")
	var shop := _shop(s)
	if shop == null:
		t.check(false, "开店")
		return
	t.check(Shop._give(shop, sw), "放上商人桌")
	var dd := m.diff()
	t.check((dd["gone"] as Array).has(sw.uid), "桌上 = 不在手上（已对账、不在手上）")
	if not shop.deal():
		t.uncovered("商人钱袋不够收：跳过卖出回购")
		s.dispose()
		return
	t.check(shop.is_merchants(sw.uid), "卖出后归商人")
	t.check((m.diff()["trades"]["sold"] as Array).has(sw.uid), "成交记录列出卖出")
	t.check(Shop._take(shop, sw), "回购拖回")
	t.eq(String(_row(m.diff(), sw.uid)["status"]), Mod146Owned.ST_MERCHANT, "回购未成交 = 临时占位")
	t.check(shop.deal(), "回购成交")
	var d3 := m.diff()
	t.eq(String(_row(d3, sw.uid)["status"]), Mod146Owned.ST_OWNED, "回购的是同一实例：已对账")
	t.eq(JSON.stringify(s.item_sources[str(sw.uid)]), src0, "来源保持最初，不改成 shop")
	var r := m.register("b", d3["ticket"])
	t.eq([int(r["count"]), m.noticed(sw.uid)], [0, true], "回购不再登记，通知只有最初那一行")
	var count := 0
	for n in m.notices:
		if int(n["uid"]) == sw.uid:
			count += 1
	t.eq(count, 1, "同一 UID 一行")
	s.dispose()


static func run_restore(t: TestCase) -> void:
	t.begin("MOD-146 · 读档：已对账、来源、通知随档；读回后差异一致，同号回放，不重复登记")
	var s := _run()
	if s == null:
		t.check(false, "开局")
		return
	var c := TestSupport.load_content("free_mode")
	var m := Mod146Run.attach(s)
	var a := ItemInstance.create(s.items.get_def(&"ration"))
	s.storage.admit(a)
	var r := m.register("r1", m.diff()["ticket"])
	t.check(bool(r["ok"]), "登记")
	var b := ItemInstance.create(s.items.get_def(&"ration"))
	s.storage.admit(b)
	var before := m.diff()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "读回")
	if back == null:
		return
	var m2 := Mod146Run.attach(back, saved.get("cfg", {}), saved)
	var after := m2.diff()
	t.eq(after["fresh"], before["fresh"], "待对账一致（同名第二件仍待对账、定义已见过）")
	t.eq(String(after["ticket"]["stamp"]), String(before["ticket"]["stamp"]), "凭据一致")
	t.check(bool(m2.register("r1", {}).get("replay", false)), "同号回放")
	t.eq(m2.notices, m.notices, "通知行随档（整数归一）")
	var r2 := m2.register("r2", after["ticket"])
	t.eq([int(r2["count"]), int(r2["notices"])], [1, 1], "读回后登记剩下那一件")
	t.check(not bool((r2["fresh"] as Array)[0]["first_def"]), "定义不再算首见")
	s.dispose()
	back.dispose()


static func run_switch_off(t: TestCase) -> void:
	t.begin("MOD-146 · 关附属登记：原对账照走，实物、资金、已知来源、已对账与信仰点数和开着一样；只是不写通知")
	var a := _run(3)
	var b := _run(3)
	if a == null or b == null:
		t.check(false, "开局")
		return
	var ma := Mod146Run.attach(a)
	var mb := Mod146Run.attach(b, {"stats.first_acquired": false})
	for pair in [[a, ma], [b, mb]]:
		var s: RunState = pair[0]
		var m: Mod146Run = pair[1]
		s.storage.admit(ItemInstance.create(s.items.get_def(&"ration")))
		var shop := _shop(s)
		Shop._take(shop, Shop._cheapest(shop))
		shop.deal()
		m.register("x", m.diff()["ticket"])
	var sa := _snap(a)
	var sb := _snap(b)
	sa[0] = (sa[0] as Array).map(func(x): return x[1])
	sb[0] = (sb[0] as Array).map(func(x): return x[1])
	t.eq(sb[1], sa[1], "资金一样")
	t.eq(sb[0], sa[0], "实物一样（按定义）")
	t.eq((b.owned_uids.size()), a.owned_uids.size(), "已对账件数一样")
	t.eq(sb[4], sa[4], "首见定义一样")
	t.eq(sb[5], sa[5], "信仰点数一样")
	t.eq(b.item_sources.size(), a.item_sources.size(), "已知来源件数一样")
	t.check(ma.notices.size() > 0, "开着有通知")
	t.eq(mb.notices.size(), 0, "关着没有通知")
	var c1 := Mod146Config.from({"stats.first_acquired": 1})
	t.eq([c1.enabled, c1.reason], [false, "invalid"], "非布尔 = invalid，只停这一项")
	t.check(Mod146Config.from({}).enabled, "未写 = 开")
	t.eq(String(Mod146Owned.register(a, {})["why"]), Mod146Owned.WHY_BAD, "没凭据 = bad_request")
	a.dispose()
	b.dispose()
