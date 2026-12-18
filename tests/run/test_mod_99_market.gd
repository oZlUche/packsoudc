## MOD-99 集市付费换货与返营补货分开结算（[Mod99Config] [Mod99Market] [Mod99Run]），真实 GameFlow / Market 经 MOD-05 宿主：
## 同趟两次返营、换货后用旧报价确认、余额不足、两键分别关、读回重发、提交中断；对照原 GameFlow 的货列、余额与随机序列；
## 拒绝零消耗，免费不扣钱且只补一次，关项不碍已有商品买卖。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod99_"


static func _flow(c: TestSupport.Content, tag: String, funds := 100000) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.meta.funds = funds
	f.meta.facility_levels[Market.ID] = 1
	return f


static func _pair(tag: String, funds := 100000) -> Array:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var a := _flow(c, tag + "a", funds)
	ItemInstance.reset_uid_counter()
	var b := _flow(c, tag + "b", funds)
	a.after_run_market()
	b.after_run_market()
	return [a, b]


static func _done(tag: String) -> void:
	Support.cleanup(PREFIX + tag + "a")
	Support.cleanup(PREFIX + tag + "b")


static func _cfg(raw := {}) -> Mod99Config:
	return Mod99Config.from(raw)


static func _m(f: GameFlow) -> Array:
	return [JSON.stringify(f.meta.market_stock), f.meta.funds, f.meta.market_seed, f.meta.market_refreshes]


static func run_config(t: TestCase) -> void:
	t.begin("MOD-99 · 配置：两键默认开；坏值只停本项；camp.* 交 MOD-05 快照；未知键留")
	t.check(Mod99Keys.present(), "MOD-05 在")
	t.eq(_cfg().off_keys(), [] as Array[String], "默认全开")
	var bad := _cfg({"market.paid_refresh": "x", "camp.barter": false, "zz": 1})
	t.eq([bad.why_off(Mod99Keys.PAID), bad.on(Mod99Keys.RESTOCK), Mod05CampKeys.on(bad.s05, Mod05CampKeys.BARTER), bad.unknown], ["invalid", true, false, {"zz": 1}], "坏值只停付费；换货交 MOD-05")
	t.eq(Mod99Config.from({}, false).why_off(Mod99Keys.RESTOCK), "absent", "MOD-05 不在")
	t.eq(Mod99Config.from_dict(JSON.parse_string(JSON.stringify(_cfg({"market.after_run_restock": false}).to_dict()))).off_keys(), ["market.after_run_restock"] as Array[String], "读回一致")


static func run_paid(t: TestCase) -> void:
	t.begin("MOD-99 · 付费换货：报价只读；提交与原 GameFlow 同货列、同扣款、同随机；同号重发原回执；同号异参拒")
	var p := _pair("p")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := Mod99Market.new_book()
	var before := _m(b)
	var q := Mod99Market.quote(b, cfg)
	t.eq([q["ok"], q["cost"], _m(b)], [true, Market.refresh_cost(b.meta, b.market()), before], "报价不扣不抽")
	t.eq(a.refresh_market(), "", "原 GameFlow 换货")
	var r := Mod99Market.pay(b, cfg, book, q, "r1")
	t.eq([r["why"], _m(b)], ["", _m(a)], "货列、余额、种子、次数与原一样")
	t.eq([r["receipt"]["funds_before"] - r["receipt"]["funds_after"], r["receipt"]["cost"]], [q["cost"], q["cost"]], "回执记实扣")
	var again := Mod99Market.pay(b, cfg, book, q, "r1")
	t.eq([again["why"], _m(b)], [Mod99Market.PREFIX + Mod99Market.X_DONE, _m(a)], "同号重发：原回执，不再扣")
	t.eq(Mod99Market.pay(b, cfg, book, {"ver": q["ver"], "cost": 1}, "r1")["why"], Mod99Market.PREFIX + Mod99Market.X_MISMATCH, "同号异参")
	_done("p")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-99 · 换货后用旧报价确认、改价、余额不足：拒且零消耗")
	var p := _pair("s")
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := Mod99Market.new_book()
	var q1 := Mod99Market.quote(b, cfg)
	Mod99Market.pay(b, cfg, book, q1, "r1")
	var m1 := _m(b)
	t.eq([Mod99Market.pay(b, cfg, book, q1, "r2")["why"], _m(b)], [Mod99Market.PREFIX + Mod99Market.X_STALE, m1], "换过之后旧报价：stale，零消耗")
	var q2 := Mod99Market.quote(b, cfg)
	Market.toggle_lock(b.meta, 0)
	t.eq([Mod99Market.pay(b, cfg, book, q2, "r3")["why"], Market.is_locked(b.meta, 0)], [Mod99Market.PREFIX + Mod99Market.X_STALE, true], "报价后锁了一格：摊位变了")
	Market.toggle_lock(b.meta, 0)
	var q3 := Mod99Market.quote(b, cfg)
	t.eq(Mod99Market.pay(b, cfg, book, {"ver": q3["ver"], "cost": int(q3["cost"]) - 20}, "r4")["why"], Mod99Market.PREFIX + Mod99Market.X_PRICE, "费用不对：price_changed")
	t.eq(int(q3["cost"]), int(q1["cost"]) + b.market().refresh_step, "换一次贵一档（原规则）")
	b.meta.funds = int(q3["cost"]) - 1
	var m3 := _m(b)
	var poor := Mod99Market.pay(b, cfg, book, q3, "r5")
	t.eq([poor["why"], _m(b), Mod99Market.quote(b, cfg)["ok"]], [Mod99Market.PREFIX + Mod99Market.X_POOR, m3, false], "余额不足：拒，零消耗；报价也标不可")
	t.eq([(book["paid"] as Dictionary).keys(), book["pending"]], [["r1"], {}], "拒绝都不记回执、不留 pending")
	_done("s")


static func run_after_run(t: TestCase) -> void:
	t.begin("MOD-99 · 返营补货：同趟两次只补一次、不扣钱；与原 after_run_market 同货列同随机；换货价从头算")
	var p := _pair("r")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := Mod99Market.new_book()
	Mod99Market.pay(b, cfg, book, Mod99Market.quote(b, cfg), "r1")
	a.refresh_market()
	var funds := b.meta.funds
	var r1 := Mod99Market.after_run(b, cfg, book, "run7")
	a.after_run_market()
	t.eq([r1["ran"], _m(b), b.meta.funds], [true, _m(a), funds], "补一次：与原同，不扣钱，换货次数归零")
	var r2 := Mod99Market.after_run(b, cfg, book, "run7")
	t.eq([r2["why"], r2["ran"], _m(b)], [Mod99Market.PREFIX + Mod99Market.X_DONE, false, _m(a)], "同趟第二次返营：不再抽")
	var r3 := Mod99Market.after_run(b, cfg, book, "run8")
	a.after_run_market()
	t.eq([r3["ran"], _m(b)], [true, _m(a)], "新一趟照补")
	_done("r")


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-99 · 两键分别关：另一项照常；关付费仍能买卖；关补货那一趟记跳过，开回来不补；MOD-05 关换货两项都停")
	var p := _pair("k")
	var b: GameFlow = p[1]
	var off_paid := _cfg({"market.paid_refresh": false})
	var book := Mod99Market.new_book()
	var q := Mod99Market.quote(b, off_paid)
	var m0 := _m(b)
	t.eq([q["ok"], Mod99Market.pay(b, off_paid, book, q, "r1")["why"], _m(b)], [false, "mod99:off:disabled", m0], "关付费：拒，零消耗")
	t.eq(Mod99Market.after_run(b, off_paid, book, "run1")["ran"], true, "关付费：返营照补")
	var h := Mod05CampHost.new(b, off_paid.s05)
	var id := Market.catalogue(b.market(), b.items, Market.stall(&"remedy"), 1)[0]
	t.eq(h.buy_listed(&"remedy", id), "", "关付费：固定摊照买")
	var off_run := _cfg({"market.after_run_restock": false})
	var seed0 := b.meta.market_seed
	var r := Mod99Market.after_run(b, off_run, book, "run2")
	t.eq([r["ran"], r["receipt"]["why"], b.meta.market_seed], [false, "mod99:off:disabled", seed0], "关补货：不抽，记跳过")
	t.eq([Mod99Market.after_run(b, _cfg(), book, "run2")["why"], b.meta.market_seed], [Mod99Market.PREFIX + Mod99Market.X_DONE, seed0], "开回来重发同一趟：不补")
	var q2 := Mod99Market.quote(b, off_run)
	t.eq(Mod99Market.pay(b, off_run, book, q2, "r2")["why"], "", "关补货：付费照换")
	var both := _cfg({"market.paid_refresh": false, "market.after_run_restock": false})
	t.eq(Mod05CampHost.new(b, both.s05).buy_listed(&"remedy", Market.catalogue(b.market(), b.items, Market.stall(&"remedy"), 1)[0]), "", "两键都关：买照常")
	var bar := _cfg({"camp.barter": false})
	var m2 := _m(b)
	t.eq([Mod99Market.quote(b, bar)["why"], Mod99Market.after_run(b, bar, book, "run3")["receipt"]["why"], _m(b)],
		[Mod05CampHost.PREFIX + Mod05CampKeys.WHY_OFF, Mod05CampHost.PREFIX + Mod05CampKeys.WHY_OFF, m2], "MOD-05 关换货：两项都按原规则停，零消耗")
	_done("k")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-99 · 读回重发：回执本存读一字不差；读回后重发付费 / 返营 = 原回执")
	var p := _pair("v")
	var b: GameFlow = p[1]
	var cfg := _cfg({"market.after_run_restock": true})
	var book := Mod99Market.new_book()
	var q := Mod99Market.quote(b, cfg)
	Mod99Market.pay(b, cfg, book, q, "r1")
	Mod99Market.after_run(b, cfg, book, "run1")
	var back := Mod99Run.round_trip(cfg, book)
	var bk: Dictionary = back[1]
	t.eq([bk, (back[0] as Mod99Config).to_dict()], [book, cfg.to_dict()], "一字不差（整数不变浮点）")
	var m := _m(b)
	t.eq([Mod99Market.pay(b, back[0], bk, q, "r1")["why"], Mod99Market.after_run(b, back[0], bk, "run1")["why"], _m(b)],
		[Mod99Market.PREFIX + Mod99Market.X_DONE, Mod99Market.PREFIX + Mod99Market.X_DONE, m], "读回后重发：都不再动")
	var old := Mod99Run.restore({})
	t.eq([(old[0] as Mod99Config).off_keys(), old[1]], [[] as Array[String], Mod99Market.new_book()], "旧档无 mod99：全开、空回执本")
	_done("v")


static func run_interrupt(t: TestCase) -> void:
	t.begin("MOD-99 · 提交中断：已落账没记回执 = 补记，不再扣；没落账 = 丢掉重来，只扣一次")
	var p := _pair("i")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := Mod99Market.new_book()
	var q := Mod99Market.quote(b, cfg)
	book["pending"] = {"kind": "paid", "rid": "r1", "ver": q["ver"], "cost": int(q["cost"]), "seed": b.meta.market_seed, "funds": b.meta.funds}
	b.refresh_market()     # 落账了、回执没记（中断在记回执前）
	a.refresh_market()
	var saved := Mod99Run.round_trip(cfg, book)
	var bk: Dictionary = saved[1]
	var r := Mod99Market.pay(b, cfg, bk, q, "r1")
	t.eq([r["why"], bk["paid"]["r1"]["recovered"], _m(b), bk["pending"]], [Mod99Market.PREFIX + Mod99Market.X_DONE, true, _m(a), {}], "补记回执；重发原号 = done，只扣一次")
	var q2 := Mod99Market.quote(b, cfg)
	bk["pending"] = {"kind": "paid", "rid": "r2", "ver": q2["ver"], "cost": int(q2["cost"]), "seed": b.meta.market_seed, "funds": b.meta.funds}
	var m := _m(b)
	t.eq([Mod99Market.settle_pending(b, bk), _m(b), (bk["paid"] as Dictionary).has("r2")], ["dropped", m, false], "没落账（中断在扣钱前）：丢掉")
	t.eq(Mod99Market.pay(b, cfg, bk, q2, "r2")["why"], "", "重来一次照常")
	a.refresh_market()
	t.eq(_m(b), _m(a), "两次付费，与原两次一样")
	bk["pending"] = {"kind": "run", "run": "run9", "seed": b.meta.market_seed, "funds": b.meta.funds}
	b.after_run_market()
	a.after_run_market()
	t.eq([Mod99Market.after_run(b, cfg, bk, "run9")["why"], _m(b)], [Mod99Market.PREFIX + Mod99Market.X_DONE, _m(a)], "返营补货中断后重发：补记，不补第二次")
	_done("i")
