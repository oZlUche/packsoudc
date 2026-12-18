## MOD-95 进度提交回执（[Mod95Config] [Mod95Receipts] [Mod95Run]），在 MOD-09 原进度账上跑：
## 连续 600 场后重发第 1 场（原账本已裁掉）只认回执不再写；同号异参、旧版本回写、别的存档都拒；关经验期间入账不补发；
## 整趟结算超过 settled_runs 上限后重发也只结一次；旧档缺明细按旧账本与 settled_runs 立底，不推断可再领；
## 写入失败回滚重交只入一次；两轮存读一致；回执开关关着 = 原 MOD-09 行为（对照：原账本裁掉后会再写一次）。
extends RefCounted


static func _cfg(raw := {}) -> Mod95Config:
	return Mod95Config.from(raw)


## 一组计数写手（替代回放簿、统计行、经验）
static func _writers(box: Dictionary) -> Dictionary:
	for k in ["replay", "stats", "xp"]:
		box[k] = 0
	return {"replay": func() -> void: box["replay"] = int(box["replay"]) + 1,
		"stats": func() -> void: box["stats"] = int(box["stats"]) + 1,
		"xp": func() -> void: box["xp"] = int(box["xp"]) + 1}


static func _pay(i: int, xp: int = 3) -> Dictionary:
	return {"index": i, "enemy": "wolf", "won": true, "xp": xp}


static func _result(run_id: String) -> RunResult:
	var r := RunResult.new()
	r.run_id = run_id
	r.outcome = &"extracted"
	r.battles_won = 1
	return r


static func run_config(t: TestCase) -> void:
	t.begin("MOD-95 · 配置：回执默认开；坏值只停本项；MOD-09 七项交 Mod09Config；未知键留")
	t.check(Mod95Keys.present(), "MOD-09 在")
	t.eq(_cfg().off_keys(), [] as Array[String], "默认全开")
	var bad := _cfg({"progress.receipts": "x", "progress.xp": false, "zz": 1})
	t.eq([bad.why_off(Mod95Keys.RECEIPTS), bad.on(Mod09Keys.XP), bad.on(Mod09Keys.REPLAY), bad.unknown], ["invalid", false, true, {"zz": 1}], "坏值只停回执；经验交 MOD-09")
	t.eq(Mod95Config.from({}, false).why_off(Mod95Keys.RECEIPTS), "absent", "MOD-09 不在")
	t.eq(Mod95Config.from_dict(JSON.parse_string(JSON.stringify(_cfg({"progress.receipts": false}).to_dict()))).off_keys(), ["progress.receipts"] as Array[String], "读回一致")


static func run_trimmed(t: TestCase) -> void:
	t.begin("MOD-95 · 连续 600 场：原账本只剩 512 个号；重发第 1 场只认回执、不再写；关回执 = 原行为会再写一次")
	var box := {}
	var w := _writers(box)
	var ledger := Mod09Ledger.new()
	var book := Mod95Receipts.new_book("s1")
	for i in range(1, 601):
		Mod95Receipts.commit_battle(book, ledger, _cfg(), "s1", "r1", i, _pay(i), w)
	t.eq([ledger.seen.size(), ledger.has(Mod09Ledger.battle_id("r1", 1)), int(box["replay"]), int(box["xp"]), Mod95Receipts.look(book)["battles"]], [512, false, 600, 600, 600], "600 场各写一次；原账本裁到 512，第 1 场的号已不在")
	var r := Mod95Receipts.commit_battle(book, ledger, _cfg(), "s1", "r1", 1, _pay(1), w)
	t.eq([r["why"], r["wrote"], int(box["replay"]), int(box["stats"]), int(box["xp"]), int(r["receipt"]["ver"])], [Mod95Receipts.X_DONE, [], 600, 600, 600, 1], "重发第 1 场：原回执（版本 1），回放、统计、经验都不再写")
	var box2 := {}
	var w2 := _writers(box2)
	var l2 := Mod09Ledger.new()
	var b2 := Mod95Receipts.new_book("s1")
	for i in range(1, 601):
		Mod95Receipts.commit_battle(b2, l2, _cfg({"progress.receipts": false}), "s1", "r1", i, _pay(i), w2)
	var r2 := Mod95Receipts.commit_battle(b2, l2, _cfg({"progress.receipts": false}), "s1", "r1", 1, _pay(1), w2)
	t.eq([r2["why"], int(box2["replay"])], ["", 601], "对照：关回执 = 原 MOD-09，原账本裁掉后第 1 场又写一次")


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-95 · 拒因：同号异参 mismatch；旧版本回写 stale_version；别的存档 other_save；拒了都不写")
	var box := {}
	var w := _writers(box)
	var ledger := Mod09Ledger.new()
	var book := Mod95Receipts.new_book("s1")
	var v0 := int(Mod95Receipts.look(book)["ver"])
	Mod95Receipts.commit_battle(book, ledger, _cfg(), "s1", "r1", 1, _pay(1), w, {"ver": v0})
	var a := Mod95Receipts.commit_battle(book, ledger, _cfg(), "s1", "r1", 1, _pay(1, 9), w)
	var b := Mod95Receipts.commit_battle(book, ledger, _cfg(), "s1", "r1", 2, _pay(2), w, {"ver": v0})
	var c := Mod95Receipts.commit_battle(book, ledger, _cfg(), "s2", "r1", 2, _pay(2), w)
	t.eq([a["why"], b["why"], c["why"], int(box["replay"]), int(box["xp"]), int(book["ver"])], [Mod95Receipts.X_MISMATCH, Mod95Receipts.X_STALE, Mod95Receipts.X_OTHER_SAVE, 1, 1, 1], "三种拒因，只写了第一笔")
	var d := Mod95Receipts.commit_battle(book, ledger, _cfg(), "s1", "r1", 2, _pay(2), w, {"ver": 1})
	t.eq([d["why"], int(box["replay"]), int(book["ver"])], ["", 2, 2], "按当前版本重交：成")


static func run_xp_off(t: TestCase) -> void:
	t.begin("MOD-95 · 关经验期间入账：不写经验；之后开经验重发同一笔 = 原回执，不补发；新的一场照写")
	var box := {}
	var w := _writers(box)
	var ledger := Mod09Ledger.new()
	var book := Mod95Receipts.new_book("s1")
	var off := _cfg({"progress.xp": false})
	var r1 := Mod95Receipts.commit_battle(book, ledger, off, "s1", "r1", 1, _pay(1), w)
	var r2 := Mod95Receipts.commit_battle(book, ledger, _cfg(), "s1", "r1", 1, _pay(1), w)
	var r3 := Mod95Receipts.commit_battle(book, ledger, _cfg(), "s1", "r1", 2, _pay(2), w)
	t.eq([r1["wrote"], r2["why"], r3["wrote"], int(box["xp"])], [["replay", "stats"], Mod95Receipts.X_DONE, ["replay", "stats", "xp"], 1], "关着入账不写经验、不补；第 2 场写")
	var r4 := Mod95Receipts.commit_battle(book, ledger, _cfg({"progress.replay": false}), "s1", "r1", 3, _pay(3), w)
	t.eq([r4["wrote"], int(box["replay"])], [["stats", "xp"], 2], "关回放：这一笔只写统计与经验")


static func run_settle(t: TestCase) -> void:
	t.begin("MOD-95 · 整趟结算：70 趟后（settled_runs 只留 64）重发第 1 趟只认回执；同一趟两次只结一次；同号异参拒")
	var meta := MetaState.new()
	var ledger := Mod09Ledger.new()
	var book := Mod95Receipts.new_book("s1")
	var first := Mod95Receipts.settle(book, ledger, _cfg(), meta, _result("run1"), null, "s1")
	var again := Mod95Receipts.settle(book, ledger, _cfg(), meta, _result("run1"), null, "s1")
	t.eq([first["why"], again["why"], meta.extractions, meta.runs], ["", Mod95Receipts.X_DONE, 1, 1], "同一趟两次：只结一次")
	for i in range(2, 71):
		Mod95Receipts.settle(book, ledger, _cfg(), meta, _result("run%d" % i), null, "s1")
	t.eq([meta.settled_runs.has("run1"), meta.runs], [false, 70], "70 趟后原 settled_runs 已忘了 run1")
	var late := Mod95Receipts.settle(book, ledger, _cfg(), meta, _result("run1"), null, "s1")
	t.eq([late["why"], meta.runs, meta.extractions], [Mod95Receipts.X_DONE, 70, 70], "重发 run1：原回执，不再结")
	var other := _result("run2")
	other.battles_won = 5
	t.eq(Mod95Receipts.settle(book, ledger, _cfg(), meta, other, null, "s1")["why"], Mod95Receipts.X_MISMATCH, "同一趟换了内容：mismatch")
	var m2 := MetaState.new()
	var b2 := Mod95Receipts.new_book("s1")
	var l2 := Mod09Ledger.new()
	for i in range(1, 71):
		Mod95Receipts.settle(b2, l2, _cfg({"progress.receipts": false}), m2, _result("run%d" % i), null, "s1")
	var off := Mod95Receipts.settle(b2, l2, _cfg({"progress.receipts": false}), m2, _result("run1"), null, "s1")
	t.eq([m2.settled_runs.has("run1"), off["why"], m2.runs], [false, Mod95Receipts.X_LEDGER, 70], "对照：关回执 = 原规则，settled_runs 已忘 run1，只剩原事件账（512 条内）挡住")


static func run_legacy(t: TestCase) -> void:
	t.begin("MOD-95 · 旧档缺明细：按旧账本与 settled_runs 立底；旧号、不大于旧最大场次的号、旧结算一律 legacy；新号照常")
	var ledger := Mod09Ledger.new()
	for i in [1, 2, 4, 5]:
		ledger.claim(Mod09Ledger.battle_id("r1", i))
	var meta := MetaState.new()
	meta.settled_runs.append("old_run")
	var back := Mod95Run.restore({"ledger": ledger.to_dict()}, "s1", meta)
	var l2: Mod09Ledger = back[0]
	var book: Dictionary = back[2]
	var box := {}
	var w := _writers(box)
	var a := Mod95Receipts.commit_battle(book, l2, back[1], "s1", "r1", 4, _pay(4), w)
	var b := Mod95Receipts.commit_battle(book, l2, back[1], "s1", "r1", 3, _pay(3), w)
	var c := Mod95Receipts.commit_battle(book, l2, back[1], "s1", "r1", 6, _pay(6), w)
	var d := Mod95Receipts.settle(book, l2, back[1], meta, _result("old_run"), null, "s1")
	t.eq([a["why"], b["why"], c["why"], d["why"], int(box["replay"]), meta.runs], [Mod95Receipts.X_LEGACY, Mod95Receipts.X_LEGACY, "", Mod95Receipts.X_LEGACY, 1, 0],
		"旧的 4 号、没记过但不大于 5 的 3 号、旧结算都拒；6 号照写")


static func run_retry(t: TestCase) -> void:
	t.begin("MOD-95 · 写入失败重试：回到存前再交 = 只入一次；没回滚就重交 = 原回执")
	var box := {}
	var w := _writers(box)
	var ledger := Mod09Ledger.new()
	var book := Mod95Receipts.new_book("s1")
	var meta := MetaState.new()
	Mod95Receipts.commit_battle(book, ledger, _cfg(), "s1", "r1", 1, _pay(1), w)
	var saved := JSON.stringify(Mod95Run.save(ledger, _cfg(), book))
	var box0 := box.duplicate()
	var meta0 := meta.settled_runs.duplicate()
	Mod95Receipts.commit_battle(book, ledger, _cfg(), "s1", "r1", 2, _pay(2), w)
	Mod95Receipts.settle(book, ledger, _cfg(), meta, _result("r1"), null, "s1")
	var after_box := box.duplicate()
	var after_book := JSON.stringify(book)
	var bk := Mod95Run.restore(JSON.parse_string(saved), "s1", meta)
	var meta2 := MetaState.new()
	meta2.settled_runs.assign(meta0)
	for k in box0:
		box[k] = box0[k]
	Mod95Receipts.commit_battle(bk[2], bk[0], bk[1], "s1", "r1", 2, _pay(2), w)
	Mod95Receipts.settle(bk[2], bk[0], bk[1], meta2, _result("r1"), null, "s1")
	t.eq([box, meta2.runs, JSON.stringify(bk[2])], [after_box, 1, after_book], "回滚后重交：写手计数、结算次数、回执本与第一次一样")
	var r := Mod95Receipts.commit_battle(bk[2], bk[0], bk[1], "s1", "r1", 2, _pay(2), w)
	var s := Mod95Receipts.settle(bk[2], bk[0], bk[1], meta2, _result("r1"), null, "s1")
	t.eq([r["why"], s["why"], box, meta2.runs], [Mod95Receipts.X_DONE, Mod95Receipts.X_DONE, after_box, 1], "没回滚就重交：原回执，不再写")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-95 · 两轮存读：战后、整趟后存读一字不差；读回后重发仍认得，接着交与不存档相同")
	var box := {}
	var w := _writers(box)
	var ledger := Mod09Ledger.new()
	var book := Mod95Receipts.new_book("s1")
	var meta := MetaState.new()
	var cfg := _cfg({"progress.stats": false})
	Mod95Receipts.commit_battle(book, ledger, cfg, "s1", "r1", 1, _pay(1), w)
	var a := Mod95Run.round_trip(ledger, cfg, book, meta)
	var b := Mod95Run.round_trip(a[0], a[1], a[2], meta)
	t.eq([JSON.stringify(Mod95Run.save(b[0], b[1], b[2])), (b[1] as Mod95Config).off_keys()], [JSON.stringify(Mod95Run.save(ledger, cfg, book)), ["progress.stats"]], "战后两轮读回一致")
	t.eq(Mod95Receipts.commit_battle(b[2], b[0], b[1], "s1", "r1", 1, _pay(1), w)["why"], Mod95Receipts.X_DONE, "读回后重发：认得")
	Mod95Receipts.settle(b[2], b[0], b[1], meta, _result("r1"), null, "s1")
	var c := Mod95Run.round_trip(b[0], b[1], b[2], meta)
	var d := Mod95Run.round_trip(c[0], c[1], c[2], meta)
	t.eq([JSON.stringify(Mod95Run.save(d[0], d[1], d[2])) == JSON.stringify(Mod95Run.save(b[0], b[1], b[2])), Mod95Receipts.settle(d[2], d[0], d[1], meta, _result("r1"), null, "s1")["why"], meta.runs],
		[true, Mod95Receipts.X_DONE, 1], "整趟后两轮读回一致；重发认得")
