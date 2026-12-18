## MOD-107 集市刷新中断后的账实核对（[Mod107Recovery] [Mod107Run]），真实 GameFlow / Market 经 MOD-05 宿主，开关与报价沿用 MOD-99：
## 付费后中断、免费刷新先发生、同种子不同货列、余额另变、重读两次；与原 GameFlow 对照货列、锁位、余额、次数与随机序列；
## 明确没写才重试，矛盾待核不再扣；旧记录信息不足不误补成功，已跳过的趟不追抽。
extends RefCounted

const T99 := preload("res://tests/run/test_mod_99_market.gd")
const R := preload("res://core/run/mod_107/mod107_recovery.gd")
const S := "slot1"


static func _cfg(raw := {}) -> Mod99Config:
	return Mod99Config.from(raw)


static func _m(f: GameFlow) -> Array:
	return T99._m(f)


static func _lock(f: GameFlow, i: int) -> void:
	Market.toggle_lock(f.meta, i)


static func run_paid_match(t: TestCase) -> void:
	t.begin("MOD-107 · 付费换货：与原 GameFlow 同货列、锁位、余额、次数、随机；同号重发原回执；异参拒；另一存档同号各算各的")
	var p := T99._pair("m107a")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	for f in [a, b]:
		_lock(f, 1)
	var cfg := _cfg()
	var book := R.new_book()
	var q := Mod99Market.quote(b, cfg)
	var want := R.predict(b, "paid")
	var r := R.pay(b, cfg, book, S, q, "r1")
	t.eq(a.refresh_market(), "", "原服务换了")
	t.eq([r["why"], _m(b), R.digest(b.meta)["locks"]], ["", _m(a), [1]], "同货列、余额、种子、次数；锁位留着")
	t.eq(R.digest(b.meta), want, "副本预算 = 实落")
	var again := R.pay(b, cfg, book, S, q, "r1")
	t.eq([again["why"], _m(b)], [R.PREFIX + R.X_DONE, _m(a)], "同号重发：原回执、不再扣")
	t.eq(R.pay(b, cfg, book, S, {"ver": q["ver"], "cost": 1}, "r1")["why"], R.PREFIX + R.X_MISMATCH, "同号异参拒")
	var q2 := Mod99Market.quote(b, cfg)
	t.eq(R.pay(b, cfg, book, "slot2", q2, "r1")["why"], "", "另一存档同号：各算各的")
	a.refresh_market()
	t.eq(_m(b), _m(a), "随机序列仍与原服务同步")
	T99._done("m107a")


static func run_interrupt(t: TestCase) -> void:
	t.begin("MOD-107 · 付费后中断：重读两次后恢复认出已落账，补回执不再扣；原服务前断 = 明确没写，可重试且只扣一次")
	var p := T99._pair("m107b")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := R.new_book()
	var q := Mod99Market.quote(b, cfg)
	t.eq(R.pay(b, cfg, book, S, q, "r1", {"stop": "after"})["why"], R.PREFIX + R.X_PENDING, "落账后、写结论前断")
	var bk := Mod107Run.round_trip(Mod107Run.round_trip(book))
	t.eq(JSON.stringify(bk), JSON.stringify(Mod107Run.round_trip(bk)), "重读两次一致")
	a.refresh_market()
	t.eq(R.recover_all(b, bk, S), {R.key(S, "paid", "r1"): R.LANDED}, "恢复：已落账")
	t.eq([bk["ops"][R.key(S, "paid", "r1")]["state"], bk["ops"][R.key(S, "paid", "r1")]["recovered"], _m(b)], ["done", true, _m(a)], "补回执，只扣一次")
	t.eq([R.pay(b, cfg, bk, S, q, "r1")["why"], _m(b)], [R.PREFIX + R.X_DONE, _m(a)], "重发原号：原回执")
	var q2 := Mod99Market.quote(b, cfg)
	t.eq(R.pay(b, cfg, bk, S, q2, "r2", {"stop": "before"})["why"], R.PREFIX + R.X_PENDING, "原服务前断")
	var bk2 := Mod107Run.round_trip(Mod107Run.round_trip(bk))
	t.eq(_m(b), _m(a), "没动")
	t.eq(R.recover(b, bk2, S, "paid", "r2"), R.UNWRITTEN, "恢复：明确没写")
	t.check(not (bk2["ops"] as Dictionary).has(R.key(S, "paid", "r2")), "删掉这条，可重试")
	var bk3 := Mod107Run.round_trip(bk)
	t.eq(R.pay(b, cfg, bk3, S, q2, "r2")["why"], "", "不先恢复、同号直接重交：先认出没写再提交")
	a.refresh_market()
	t.eq(_m(b), _m(a), "只扣一次，随机同步")
	T99._done("m107b")


static func run_conflicts(t: TestCase) -> void:
	t.begin("MOD-107 · 矛盾待核：免费补货先发生、同种子不同货列、货列对上余额另变 → check，不扣不抽；MOD-99 settle_pending 会误认成落账")
	var p := T99._pair("m107c")
	var b: GameFlow = p[1]
	var cfg := _cfg()
	# 1 付费前断，接着免费补货先发生
	var book := R.new_book()
	var q := Mod99Market.quote(b, cfg)
	R.pay(b, cfg, book, S, q, "r1", {"stop": "before"})
	b.after_run_market()
	var m1 := _m(b)
	var b99 := {"v": 1, "paid": {}, "runs": {}, "pending": {"kind": "paid", "rid": "r1", "ver": q["ver"], "cost": int(q["cost"]), "seed": int(book["ops"][R.key(S, "paid", "r1")]["before"]["seed"]), "funds": int(q["funds"])}}
	t.eq(Mod99Market.settle_pending(b, b99), "landed", "对照：MOD-99 只看种子，误认落账")
	t.eq(R.recover(b, book, S, "paid", "r1"), R.CHECK, "本层：待核")
	t.eq([R.pay(b, cfg, book, S, q, "r1")["why"], _m(b)], [R.PREFIX + R.X_CHECK, m1], "同号再交：拒，不扣不抽")
	t.eq(R.pay(b, cfg, book, S, Mod99Market.quote(b, cfg), "r1")["why"], R.PREFIX + R.X_MISMATCH, "同号新报价：也不放行")
	t.eq([R.pay(b, cfg, book, S, Mod99Market.quote(b, cfg), "r1b")["why"], _m(b)], [R.PREFIX + R.X_HELD, m1], "换号也拦：不扣不抽（dispatch116）")
	t.eq(R.resolve(book, S, "paid", "r1", "maybe"), R.PREFIX + R.X_VERDICT, "开发工具：不认识的裁决")
	t.eq(R.resolve(book, S, "paid", "r1", R.LANDED, "test"), "", "开发工具裁决 r1 已落账")
	t.eq(String(book["ops"][R.key(S, "paid", "r1")]["state"]), "done", "r1 = done，留防重标记")
	# 2 同种子不同货列：落账后断，有人买走一格
	var q2 := Mod99Market.quote(b, cfg)
	R.pay(b, cfg, book, S, q2, "r2", {"stop": "after"})
	var stock: Array = b.meta.market_stock
	stock[0]["sold"] = true
	var st := R.digest(b.meta)
	t.eq(int(st["seed"]), int(book["ops"][R.key(S, "paid", "r2")]["expect"]["seed"]), "种子与预期同")
	t.eq(R.recover(b, book, S, "paid", "r2"), R.CHECK, "货列不同：待核")
	R.resolve(book, S, "paid", "r2", R.LANDED)
	# 3 货列对上、余额另变
	var q3 := Mod99Market.quote(b, cfg)
	R.pay(b, cfg, book, S, q3, "r3", {"stop": "after"})
	b.meta.funds += 7
	var m3 := _m(b)
	t.eq(R.recover(b, book, S, "paid", "r3"), R.CHECK, "余额另变：待核")
	t.eq([R.pay(b, cfg, book, S, q3, "r3")["why"], _m(b)], [R.PREFIX + R.X_CHECK, m3], "不再扣")
	R.resolve(book, S, "paid", "r3", R.LANDED)
	# 4 货列没动但余额另变：排除不了扣费 → 待核（dispatch116），换号也拦；开发工具判没写后才可重报
	var q4 := Mod99Market.quote(b, cfg)
	R.pay(b, cfg, book, S, q4, "r4", {"stop": "before"})
	b.meta.funds -= 5
	var m4 := _m(b)
	t.eq(R.recover(b, book, S, "paid", "r4"), R.CHECK, "货列没动、余额另变：待核")
	t.eq([R.pay(b, cfg, book, S, Mod99Market.quote(b, cfg), "r4")["why"], _m(b)], [R.PREFIX + R.X_CHECK, m4], "同号再交（报价没变）：待核，拒")
	t.eq([R.pay(b, cfg, book, S, Mod99Market.quote(b, cfg), "r5")["why"], _m(b)], [R.PREFIX + R.X_HELD, m4], "换号：拦")
	t.eq(R.resolve(book, S, "paid", "r4", R.UNWRITTEN), "", "开发工具裁决 r4 没写")
	var f0 := b.meta.funds
	var r4 := R.pay(b, cfg, book, S, Mod99Market.quote(b, cfg), "r5")
	t.eq([r4["why"], f0 - b.meta.funds], ["", int(q4["cost"])], "重报价重交：扣一次")
	# 5 货列与余额都没动：明确没写，换号直接重报
	var q6 := Mod99Market.quote(b, cfg)
	R.pay(b, cfg, book, S, q6, "r6", {"stop": "before"})
	t.eq(R.recover(b, book, S, "paid", "r6"), R.UNWRITTEN, "货列种子次数余额都没动：没写")
	var f1 := b.meta.funds
	t.eq([R.pay(b, cfg, book, S, Mod99Market.quote(b, cfg), "r7")["why"], f1 - b.meta.funds], ["", int(q6["cost"])], "换号重报：扣一次")
	T99._done("m107c")


static func run_after_run(t: TestCase) -> void:
	t.begin("MOD-107 · 返营补货：与原 after_run_market 同；同趟只一次；关项那趟 skipped，开回来不追抽；补货后中断恢复")
	var p := T99._pair("m107d")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := R.new_book()
	b.refresh_market()
	a.refresh_market()
	var r := R.after_run(b, cfg, book, S, "run1")
	a.after_run_market()
	t.eq([r["why"], r["ran"], _m(b)], ["", true, _m(a)], "与原服务同（次数归零）")
	t.eq([R.after_run(b, cfg, book, S, "run1")["why"], _m(b)], [R.PREFIX + R.X_DONE, _m(a)], "同趟再来：不抽")
	var off := _cfg({"market.after_run_restock": false})
	var s2 := R.after_run(b, off, book, S, "run2")
	t.eq([s2["ran"], s2["op"]["state"], _m(b)], [false, "skipped", _m(a)], "关项：记跳过，不抽")
	t.eq([R.after_run(b, cfg, book, S, "run2")["why"], _m(b)], [R.PREFIX + R.X_SKIPPED, _m(a)], "开回来：已跳过的趟不追抽")
	t.eq(R.after_run(b, cfg, book, S, "run3", {"stop": "after"})["why"], R.PREFIX + R.X_PENDING, "补货后断")
	a.after_run_market()
	var bk := Mod107Run.round_trip(Mod107Run.round_trip(book))
	t.eq([R.after_run(b, cfg, bk, S, "run3")["why"], _m(b)], [R.PREFIX + R.X_DONE, _m(a)], "重读两次后再来：认出已落账，不再抽")
	t.check(bool(bk["ops"][R.key(S, "run", "run3")]["recovered"]), "补回执")
	T99._done("m107d")


static func run_legacy(t: TestCase) -> void:
	t.begin("MOD-107 · 旧记录：MOD-99 回执本读进来，付费 / 补过 = done，跳过 = skipped，未结清 pending = 待核（不误补成功）；都没有 = 空账本")
	var p := T99._pair("m107e")
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var cfg99 := _cfg()
	var b99 := Mod99Market.new_book()
	var q := Mod99Market.quote(b, cfg99)
	Mod99Market.pay(b, cfg99, b99, q, "old1")
	Mod99Market.after_run(b, _cfg({"market.after_run_restock": false}), b99, "runA")
	b99["pending"] = {"kind": "paid", "rid": "old2", "ver": "x", "cost": 60, "seed": b.meta.market_seed, "funds": b.meta.funds}
	var saved := JSON.parse_string(JSON.stringify(Mod99Run.save(cfg99, b99))) as Dictionary
	var bk := Mod107Run.restore(saved, S)
	var st := func(kind: String, id: String) -> String: return String(bk["ops"][R.key(S, kind, id)]["state"])
	t.eq([st.call("paid", "old1"), st.call("run", "runA"), st.call("paid", "old2")], ["done", "skipped", "check"], "旧记录转进来")
	var m0 := _m(b)
	t.eq([R.after_run(b, cfg, bk, S, "runA")["why"], _m(b)], [R.PREFIX + R.X_SKIPPED, m0], "旧跳过的趟不追抽")
	t.eq([R.pay(b, cfg, bk, S, {"ver": "x", "cost": 60}, "old2")["why"], _m(b)], [R.PREFIX + R.X_CHECK, m0], "旧 pending：待核，不扣")
	t.eq(R.classify(b.meta, {"state": "pending", "before": {}}), R.CHECK, "缺预期摘要：待核")
	t.eq(Mod107Run.restore({}), R.new_book(), "都没有：空账本")
	T99._done("m107e")


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-107 · 拒绝零消耗：无存档号、无请求号、旧报价、关付费、余额不足；不记账")
	var p := T99._pair("m107f", 30)
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := R.new_book()
	var m0 := _m(b)
	var q := Mod99Market.quote(b, cfg)
	t.eq(R.pay(b, cfg, book, "", q, "r")["why"], R.PREFIX + R.X_NO_SAVE, "无存档号")
	t.eq(R.pay(b, cfg, book, S, q, "")["why"], R.PREFIX + R.X_NO_ID, "无请求号")
	t.eq(R.pay(b, cfg, book, S, q, "r")["why"], R.PREFIX + Mod99Market.X_POOR, "余额不足")
	b.meta.funds = 1000
	var q2 := Mod99Market.quote(b, cfg)
	b.after_run_market()
	var m1 := _m(b)
	t.eq(R.pay(b, cfg, book, S, q2, "r")["why"], R.PREFIX + Mod99Market.X_STALE, "旧报价")
	t.eq(R.pay(b, _cfg({"market.paid_refresh": false}), book, S, Mod99Market.quote(b, cfg), "r")["why"], R.PREFIX + Mod99Market.X_OFF + ":disabled", "关付费")
	t.eq([_m(b), (book["ops"] as Dictionary).size(), m0 != m1], [m1, 0, true], "都没扣、没记")
	T99._done("m107f")


static func run_hold_and_restock(t: TestCase) -> void:
	t.begin("MOD-107 补件 · 同档待核期间拦新的付费刷新（付费或返营待核都算，换号绕不过）；返营免费补货按趟去重、独立进行，不冲销旧待核；别档不受影响")
	var p := T99._pair("m107h")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := _cfg()
	var book := R.new_book()
	# 付费换货断在调原服务前，余额另变 → 待核
	var q := Mod99Market.quote(b, cfg)
	R.pay(b, cfg, book, S, q, "p1", {"stop": "before"})
	b.meta.funds -= 3
	a.meta.funds -= 3
	t.eq(R.recover(b, book, S, "paid", "p1"), R.CHECK, "p1 待核")
	var held_op: Dictionary = (book["ops"][R.key(S, "paid", "p1")] as Dictionary).duplicate(true)
	var m0 := _m(b)
	t.eq([R.pay(b, cfg, book, S, Mod99Market.quote(b, cfg), "p2")["why"], _m(b)], [R.PREFIX + R.X_HELD, m0], "换号新付费：拦，不扣不抽")
	t.eq(R.pay(b, cfg, book, "slot2", Mod99Market.quote(b, cfg), "p2")["why"], "", "别档不受这条待核影响")
	R.resolve(book, "slot2", "paid", "p2", R.LANDED)
	a.refresh_market()     # 对照方照原服务走同一笔别档付费
	t.eq(_m(b), _m(a), "别档那笔 = 原服务一次")
	# 返营补货：不被待核拦，照原服务一次；待核条目一字不动
	var r := R.after_run(b, cfg, book, S, "trip1")
	a.after_run_market()
	t.eq([r["why"], r["ran"], _m(b)], ["", true, _m(a)], "返营补货独立进行 = 原服务一次")
	t.eq(book["ops"][R.key(S, "paid", "p1")], held_op, "旧待核不被冲销（state / seen / expect 全同）")
	t.eq(R.checks(book, S), [R.key(S, "paid", "p1")], "同档待核仍是那一条")
	t.eq([R.after_run(b, cfg, book, S, "trip1")["why"], _m(b)], [R.PREFIX + R.X_DONE, _m(a)], "同趟再来：按趟去重，不再抽")
	t.eq([R.pay(b, cfg, book, S, Mod99Market.quote(b, cfg), "p3")["why"], _m(b)], [R.PREFIX + R.X_HELD, _m(a)], "补货后再换号付费：仍拦")
	# 返营补货自己待核：同样拦新的付费刷新
	var book2 := R.new_book()
	R.after_run(b, cfg, book2, S, "trip2", {"stop": "before"})
	b.meta.market_stock[0]["sold"] = true
	t.eq(R.recover(b, book2, S, "run", "trip2"), R.CHECK, "返营那趟货列对不上：待核")
	var m2 := _m(b)
	t.eq([R.pay(b, cfg, book2, S, Mod99Market.quote(b, cfg), "p9")["why"], _m(b)], [R.PREFIX + R.X_HELD, m2], "返营待核也拦新的付费刷新")
	# pending 的付费换货（其实已落账）遇到返营补货：先对账成 done，不被补货盖成待核
	var book3 := R.new_book()
	R.pay(b, cfg, book3, S, Mod99Market.quote(b, cfg), "p10", {"stop": "after"})
	R.after_run(b, cfg, book3, S, "trip3")
	t.eq(String(book3["ops"][R.key(S, "paid", "p10")]["state"]), "done", "补货前先对账：已落账的付费换货 = done")
	T99._done("m107h")
