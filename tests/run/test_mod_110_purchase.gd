## MOD-110 摊位购买与仓库入库（[Mod110Config] [Mod110Purchase] [Mod110Run]），真实 GameFlow / Market / 仓库 / 包架经 MOD-05 宿主：
## 固定摊单件 / 按数量、散货摊一格与原 GameFlow 逐项对照（货格、余额、仓库 UID 与位置）；同名补货、刷新后旧报价、余额不足、仓满、
## 入库中断与读回重试；货格、余额、仓库 UID 只变一次；关集市照估价、卖出按原权限；关付费换货不碍购买。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const P := preload("res://core/run/mod_110/mod110_purchase.gd")
const PREFIX := "mod110_"


static func _flow(c: TestSupport.Content, tag: String, funds: int) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.meta.funds = funds
	f.meta.facility_levels[Market.ID] = 1
	return f


static func _pair(tag: String, funds := 5000) -> Array:
	var c := TestSupport.load_content("free_mode")
	var out: Array = []
	for side in ["a", "b"]:
		ItemInstance.reset_uid_counter()
		var f := _flow(c, tag + side, funds)
		f.after_run_market()
		out.append(f)
	return out


static func _done(tag: String) -> void:
	Support.cleanup(PREFIX + tag + "a")
	Support.cleanup(PREFIX + tag + "b")


static func _cfg(raw := {}) -> Mod110Config:
	return Mod110Config.from(raw)


static func _m(f: GameFlow) -> Array:
	return [f.meta.funds, JSON.stringify(f.meta.warehouse.to_dict()), JSON.stringify(f.meta.rack.to_save()), JSON.stringify(f.meta.market_stock), f.meta.market_seed]


static func _listed(f: GameFlow) -> Dictionary:
	var id := Market.catalogue(f.market(), f.items, Market.stall(&"remedy"), 1)[0]
	return {"kind": "listed", "stall": "remedy", "id": String(id)}


static func _loose_slot(f: GameFlow) -> int:
	for i in f.meta.market_stock.size():
		var d := Market.def_at(f.meta, f.items, i)
		if d != null and not d.is_bag and not Market.is_sold(f.meta, i):
			return i
	return -1


static func run_config(t: TestCase) -> void:
	t.begin("MOD-110 · 配置：只认 camp.market（默认开）；非布尔只停购买；其余 camp.* 交 MOD-05；未知键留")
	t.check(Mod110Config.present() and _cfg().on(), "默认开")
	t.eq(_cfg({"camp.market": false}).why_off(), Mod05CampKeys.WHY_OFF, "关")
	var bad := _cfg({"camp.market": "x", "camp.barter": false, "zz": 1})
	t.eq([bad.why_off(), Mod05CampKeys.on(bad.s05, Mod05CampKeys.BARTER), bad.unknown], ["invalid", false, {"zz": 1}], "坏值只停购买")
	t.eq(Mod110Config.from({}, false).why_off(), "absent", "MOD-05 不在")
	t.check(not Mod110Config.from_dict(JSON.parse_string(JSON.stringify(_cfg({"camp.market": false}).to_dict()))).on(), "读回一致")


static func run_match(t: TestCase) -> void:
	t.begin("MOD-110 · 与原 GameFlow 同：固定摊单件、按数量三件、散货摊一格；报价只读，预算的新 UID 与位置 = 实落；同号重发原回执")
	var p := _pair("m")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := P.new_book()
	var line := _listed(b)
	var m0 := _m(b)
	var q := P.quote(b, cfg, line)
	t.eq([q["ok"], _m(b)], [true, m0], "报价只读")
	var r := P.confirm(b, cfg, book, q["ticket"], "b1")
	t.eq(a.buy_listed(&"remedy", StringName(line["id"])), "", "原服务买了")
	t.eq([r["why"], _m(b)], ["", _m(a)], "固定摊单件：同")
	var it: Dictionary = q["items"][0]
	var got := b.meta.warehouse.get_item(int(it["uid"])) if it["where"] == "warehouse" else b.meta.rack.get_item(int(it["uid"]))
	t.check(got != null and String(got.def.id) == String(line["id"]), "预算 UID %d 实落" % int(it["uid"]))
	if it["where"] == "warehouse":
		t.eq([b.meta.warehouse.page_of(got.uid), [got.origin.x, got.origin.y]], [int(it["page"]), it["at"]], "位置同预算")
	var l3 := line.duplicate()
	l3["n"] = 3
	var q3 := P.quote(b, cfg, l3)
	t.eq(P.confirm(b, cfg, book, q3["ticket"], "b2")["why"], "", "按数量三件")
	t.eq(a.buy_listed_n(&"remedy", StringName(line["id"]), 3), 3, "原服务三件")
	t.eq(_m(b), _m(a), "同")
	var i := _loose_slot(b)
	var ql := P.quote(b, cfg, {"kind": "loose", "slot": i})
	t.eq(P.confirm(b, cfg, book, ql["ticket"], "b3")["why"], "", "散货摊一格")
	t.eq(a.buy_market(i), "", "原服务买那格")
	t.eq(_m(b), _m(a), "同（货格标卖掉）")
	var m1 := _m(b)
	t.eq([P.confirm(b, cfg, book, q["ticket"], "b1")["why"], _m(b)], [P.PREFIX + P.X_DONE, m1], "同号重发：原回执，不再买")
	t.eq(P.confirm(b, cfg, book, ql["ticket"], "b1")["why"], P.PREFIX + P.X_MISMATCH, "同号异单拒")
	var back := MetaSave.from_text(FileAccess.get_file_as_string(String(Support.paths(PREFIX + "mb")["meta"])), b.items, b.meta_rules)
	t.check(back != null and back.funds == b.meta.funds, "原服务存了档")
	_done("m")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-110 · 旧报价不替代确认：同名补货、付费刷新后、余额另变、仓库另变都过期；余额不足、仓满原话拒；拒绝零消耗")
	var p := _pair("s")
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := P.new_book()
	var i := _loose_slot(b)
	var q := P.quote(b, cfg, {"kind": "loose", "slot": i})
	b.meta.market_seed += 1     # 同一格补上同名的货（种子换了，格子内容一样）
	var m := _m(b)
	t.eq([P.confirm(b, cfg, book, q["ticket"], "s1")["why"], _m(b), book["buys"].size()], [P.PREFIX + P.X_STALE, m, 0], "同名补货：过期，零消耗")
	var q2 := P.quote(b, cfg, {"kind": "loose", "slot": i})
	t.eq(b.refresh_market(), "", "付费刷新")
	m = _m(b)
	t.eq([P.confirm(b, cfg, book, q2["ticket"], "s2")["why"], _m(b)], [P.PREFIX + P.X_STALE, m], "刷新后旧报价：过期")
	var line := _listed(b)
	var q3 := P.quote(b, cfg, line)
	b.meta.funds -= 1
	m = _m(b)
	t.eq([P.confirm(b, cfg, book, q3["ticket"], "s3")["why"], _m(b)], [P.PREFIX + P.X_STALE, m], "余额另变：过期")
	var q4 := P.quote(b, cfg, line)
	var extra := ItemInstance.create(b.items.get_def(&"iron_ore"), 0)
	extra.uid = b.meta.allocate_uid()
	b.meta.warehouse.try_add(extra)
	m = _m(b)
	t.eq([P.confirm(b, cfg, book, q4["ticket"], "s4")["why"], _m(b)], [P.PREFIX + P.X_STALE, m], "仓库另变：过期")
	b.meta.funds = 0
	t.check(String(P.quote(b, cfg, line)["why"]).begins_with(P.PREFIX + P.X_REFUSED + ":"), "余额不足：原话拒")
	t.eq(P.quote(b, cfg, line)["why"], P.PREFIX + P.X_REFUSED + ":" + Market.can_buy_listed(b.meta, b.market(), b.items, Market.stall(&"remedy"), StringName(line["id"])), "与原 can_buy_listed 同话")
	b.meta.funds = 100000
	var n := 0
	while b.meta.warehouse.can_admit(b.items.get_def(StringName(line["id"]))) and n < 2000:
		var x := ItemInstance.create(b.items.get_def(StringName(line["id"])), 0)
		x.uid = b.meta.allocate_uid()
		if not b.meta.warehouse.try_add(x):
			break
		n += 1
	m = _m(b)
	t.eq([P.quote(b, cfg, line)["why"], _m(b)], [P.PREFIX + P.X_REFUSED + ":" + UiText.t("market.full"), m], "仓满：原话拒，零消耗")
	_done("s")


static func run_interrupt(t: TestCase) -> void:
	t.begin("MOD-110 · 入库中断与读回重试：原服务前断 → 读回重试买一次；落账后断 → 读回认出已落账不再买；其间余额另变 = 待核不买")
	var p := _pair("i")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := P.new_book()
	var line := _listed(b)
	var q := P.quote(b, cfg, line)
	var m0 := _m(b)
	t.eq([P.confirm(b, cfg, book, q["ticket"], "i1", {"stop": "before"})["why"], _m(b)], [P.PREFIX + P.X_PENDING, m0], "原服务前断：没动")
	var back := Mod110Run.round_trip(cfg, book)
	var back2 := Mod110Run.round_trip(back[0], back[1])
	t.eq(JSON.stringify(back2[1]), JSON.stringify(back[1]), "两轮存读一致")
	t.eq(P.confirm(b, back2[0], back2[1], q["ticket"], "i1")["why"], "", "读回重试：买")
	a.buy_listed(&"remedy", StringName(line["id"]))
	t.eq(_m(b), _m(a), "只买一次")
	book = back2[1]
	var q2 := P.quote(b, cfg, line)
	t.eq(P.confirm(b, cfg, book, q2["ticket"], "i2", {"stop": "after"})["why"], P.PREFIX + P.X_PENDING, "落账后断")
	a.buy_listed(&"remedy", StringName(line["id"]))
	var bk := Mod110Run.round_trip(cfg, book)
	var r := P.confirm(b, bk[0], bk[1], q2["ticket"], "i2")
	t.eq([r["why"], bool(r["receipt"]["recovered"]), _m(b)], ["", true, _m(a)], "读回：认出已落账，补回执，不再买")
	var q3 := P.quote(b, cfg, line)
	P.confirm(b, cfg, bk[1], q3["ticket"], "i3", {"stop": "before"})
	b.meta.funds += 9
	var m3 := _m(b)
	t.eq([P.confirm(b, cfg, bk[1], q3["ticket"], "i3")["why"], _m(b)], [P.PREFIX + P.X_CHECK, m3], "没落账但余额另变：待核，不买")
	t.eq(P.confirm(b, cfg, bk[1], q3["ticket"], "i3")["why"], P.PREFIX + P.X_CHECK, "再来仍待核")
	# dispatch116：换号重报同一单子也不能重买；开发工具裁决后才放
	var q4 := P.quote(b, cfg, line)
	t.eq([P.confirm(b, cfg, bk[1], q4["ticket"], "i4")["why"], _m(b)], [P.PREFIX + P.X_HELD, m3], "换号：拦，不买")
	t.eq(P.resolve(bk[1], "i3", "maybe"), P.PREFIX + P.X_VERDICT, "开发工具：不认识的裁决")
	t.eq(P.resolve(bk[1], "i3", "unwritten"), "", "开发工具裁决 i3 没写")
	a.meta.funds += 9
	t.eq(P.confirm(b, cfg, bk[1], q4["ticket"], "i4")["why"], "", "裁决后换号：买")
	a.buy_listed(&"remedy", StringName(line["id"]))
	t.eq(_m(b), _m(a), "只买一次")
	# 换号前另一号还 pending 且对不上：先对账成待核，再拦
	var q5 := P.quote(b, cfg, line)
	P.confirm(b, cfg, bk[1], q5["ticket"], "i5", {"stop": "before"})
	b.meta.funds -= 3
	var m5 := _m(b)
	t.eq([P.confirm(b, cfg, bk[1], P.quote(b, cfg, line)["ticket"], "i6")["why"], _m(b)], [P.PREFIX + P.X_HELD, m5], "另一号 pending 对不上：先判待核，换号拦")
	t.eq(String(bk[1]["buys"]["i5"]["state"]), "check", "i5 = check")
	_done("i")


static func run_other_line(t: TestCase) -> void:
	t.begin("MOD-110 · 补件（四线 #1986）：别的货照现有资格重新报价照常买；某笔待核的扣款确认不了（余额既非买前也非买后）= 共享余额不可确认，任何新单都拦，裁决后放")
	var p := _pair("x")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := P.new_book()
	var line := _listed(b)
	var loose := {"kind": "loose", "slot": _loose_slot(b)}
	t.check(int(loose["slot"]) >= 0, "有散货格")
	# A：落账后断，再拿走一件新货 → 待核，但余额 = 买后（扣款确认得了）
	var q1 := P.quote(b, cfg, line)
	t.eq(P.confirm(b, cfg, book, q1["ticket"], "x1", {"stop": "after"})["why"], P.PREFIX + P.X_PENDING, "落账后断")
	a.buy_listed(&"remedy", StringName(line["id"]))
	var got: Array = (book["buys"]["x1"] as Dictionary)["items"]
	b.meta.warehouse.remove(int(got[0]["uid"]))
	a.meta.warehouse.remove(int(got[0]["uid"]))
	t.eq(P.confirm(b, cfg, book, q1["ticket"], "x1")["why"], P.PREFIX + P.X_CHECK, "货少一件：待核")
	t.eq(bool(book["buys"]["x1"]["funds_doubt"]), false, "扣款确认得了")
	var m1 := _m(b)
	t.eq([P.confirm(b, cfg, book, P.quote(b, cfg, line)["ticket"], "x2")["why"], _m(b)], [P.PREFIX + P.X_HELD, m1], "同一单子换号：拦")
	var ql := P.quote(b, cfg, loose)
	t.check(bool(ql["ok"]), "别的货：照现有资格重新报价")
	t.eq(P.confirm(b, cfg, book, ql["ticket"], "x3")["why"], "", "别的货：照常买")
	a.buy_market(int(loose["slot"]))
	t.eq(_m(b), _m(a), "别的货只买一次、与原 GameFlow 一致")
	# B：原服务前断，其间余额另变 → 待核，且扣款确认不了
	var ids := Market.catalogue(b.market(), b.items, Market.stall(&"remedy"), 1)
	t.check(ids.size() >= 2, "药摊至少两样货")
	var line2 := {"kind": "listed", "stall": "remedy", "id": String(ids[1])}
	var q4 := P.quote(b, cfg, line2)
	P.confirm(b, cfg, book, q4["ticket"], "x4", {"stop": "before"})
	b.meta.funds += 7
	a.meta.funds += 7
	t.eq(P.confirm(b, cfg, book, q4["ticket"], "x4")["why"], P.PREFIX + P.X_CHECK, "余额另变：待核")
	t.eq(bool(book["buys"]["x4"]["funds_doubt"]), true, "扣款确认不了")
	var m4 := _m(b)
	var loose2 := {"kind": "loose", "slot": _loose_slot(b)}
	var q5 := P.quote(b, cfg, loose2)
	t.check(bool(q5["ok"]), "报价只读照出")
	var r5 := P.confirm(b, cfg, book, q5["ticket"], "x5")
	t.eq([r5["why"], _m(b)], [P.PREFIX + P.X_FUNDS_HELD, m4], "别的货：共享余额不可确认，不扣")
	t.eq(String(r5["receipt"]["hold"]), P.X_FUNDS_HELD, "回执说明拦因")
	t.eq([P.confirm(b, cfg, book, q5["ticket"], "x6")["why"], _m(b)], [P.PREFIX + P.X_FUNDS_HELD, m4], "再换号：仍拦，不重扣")
	t.eq(P.resolve(book, "x4", "unwritten"), "", "开发工具裁决 x4 没写")
	var q7 := P.quote(b, cfg, loose2)
	t.eq(P.confirm(b, cfg, book, q7["ticket"], "x7")["why"], "", "裁决后：别的货照常买")
	a.buy_market(int(loose2["slot"]))
	t.eq(_m(b), _m(a), "只扣一次")
	# x1 仍待核但扣款确认得了：不碍别的货；同一单子仍拦
	t.eq(P.confirm(b, cfg, book, P.quote(b, cfg, line)["ticket"], "x8")["why"], P.PREFIX + P.X_HELD, "x1 同一单子仍拦")
	_done("x")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-110 · 关集市：报价、确认都拒、零消耗；估价照算；卖出按原权限（MOD-05 宿主）不变；关付费换货不碍购买")
	var p := _pair("o")
	var b: GameFlow = p[1]
	var book := P.new_book()
	var line := _listed(b)
	var q := P.quote(b, _cfg(), line)
	var off := _cfg({"camp.market": false})
	var m := _m(b)
	t.eq([P.confirm(b, off, book, q["ticket"], "o1")["why"], _m(b), book["buys"].size()], [P.PREFIX + P.X_OFF + ":" + Mod05CampKeys.WHY_OFF, m, 0], "关后确认拒")
	t.eq(P.quote(b, off, line)["why"], P.PREFIX + P.X_OFF + ":" + Mod05CampKeys.WHY_OFF, "关着报价拒")
	var def := b.items.get_def(StringName(line["id"]))
	t.check(P.estimate(b, def) > 0 and P.estimate(b, def) == Market.price_of(b.market(), def), "估价照算")
	var sw := ItemInstance.create(b.items.get_def(&"broadsword"), 0)
	sw.uid = b.meta.allocate_uid()
	b.meta.warehouse.try_add(sw)
	var host := Mod05CampHost.new(b, off.s05)
	t.eq(host.sell_item(sw.uid), -1, "卖出按 MOD-05 原权限（camp.market 关 = 拒）")
	t.check(Mod05CampHost.new(b, _cfg().s05).sell_item(sw.uid) > 0, "开着照卖")
	t.eq(P.confirm(b, _cfg({"camp.barter": false}), book, P.quote(b, _cfg({"camp.barter": false}), line)["ticket"], "o2")["why"], "", "关付费换货：照买")
	t.eq(P.quote(b, _cfg({"camp.market": 3}), line)["why"], P.PREFIX + P.X_OFF + ":invalid", "坏值只停购买")
	t.eq(Mod110Run.restore({})[1], P.new_book(), "旧档：空本")
	_done("o")
