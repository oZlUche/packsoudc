## MOD-32 借包两个开关（[Mod32Config] [Mod32Loan] [Mod32Run]），全部在 L2-18 原布局副本与原账户模拟上跑：
## 默认全开与原服务逐字一致；三角色推荐 3 包 17/17/22，马库斯军功牌移入 17 → 16；恢复推荐关着手摆、卸包、换包照常，旧恢复按钮拒；
## 新借关着不发借件、自有包照用（同款自有、老档首赠），放回 / 恢复 / 撤销都补不出借件；卸不下的东西让出发拒绝且原样；
## 已出发的借件按本趟记录走到底（存读、丢包、战败、撤离先判内容物再收空借包）；下一趟；两次存读。
extends RefCounted

const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _ch(id: String) -> CharacterDef:
	return load("res://data/characters/%s.tres" % id) as CharacterDef


static func _cfg(off: Array) -> Mod32Config:
	return Mod32Config.without(off)


static func _loans(acc: Dictionary) -> Array:
	return (acc["trip"]["lay"]["bags"] as Array).filter(func(e: Dictionary) -> bool: return String(e["kind"]) == L.LOAN).map(func(e: Dictionary) -> String: return String(e["slot"]))


static func run_config(t: TestCase) -> void:
	t.begin("MOD-32 · 配置：未设置全开；false 关；非布尔只停本项；原服务不在全关；未知键留")
	t.check(Mod32Keys.present(), "L2-18：布局副本与账户模拟在")
	t.eq(_cfg([]).off_keys(), [] as Array[String], "默认全开")
	var c := Mod32Config.from({"loan.restore": 0, "zz": "x"})
	t.eq([c.off_keys(), c.reasons[Mod32Keys.RESTORE], c.on(Mod32Keys.NEW), c.unknown], [["loan.restore"] as Array[String], "invalid", true, {"zz": "x"}], "恢复坏值只停本项；新借照开")
	t.eq(Mod32Config.from({}, false).off_keys().size(), 2, "原服务不在：两项全关")
	t.eq(Mod32Config.from_dict(c.to_dict()).reasons[Mod32Keys.RESTORE], "invalid", "读回一致")


static func run_default_parity(t: TestCase) -> void:
	t.begin("MOD-32 · 默认全开：三角色开页、卸包、放回、换包、恢复、出发、路上、离场与原服务逐字一致；推荐 3 包 17/17/22，军功牌移入 16")
	var db := _db()
	var on := _cfg([])
	var caps := {}
	for id in L.ORDER:
		var a := T.account(_ch(id), true)
		var b := a.duplicate(true)
		a = Mod32Loan.open(a, on, db)["acc"]
		b = T.open(b)["acc"]
		caps[id] = [(a["trip"]["lay"]["bags"] as Array).size(), int(L.room(a["trip"]["lay"], db)["raw"])]
		for st in [["unload", ["B"]], ["put_back", ["B"]], ["swap", ["A", int(a["rack"][0]["uid"])]], ["restore", []], ["undo", []]]:
			var ra := Mod32Loan.lay_step(a, on, db, String(st[0]), st[1])
			var rb := T.lay(b, db, String(st[0]), st[1])
			t.eq([ra["ok"], ra["why"]], [rb["ok"], rb["why"]], "%s %s：同原" % [id, st[0]])
			a = ra["acc"]
			b = rb["acc"]
		a = Mod32Loan.depart(a, on, db)["acc"]
		b = T.depart(b)["acc"]
		if id == "marcus":
			a = T.move_pin(a, db)["acc"]
			b = T.move_pin(b, db)["acc"]
			caps["marcus_moved"] = int(L.room(a["trip"]["lay"], db)["free"])
		var sa := T.settle(a, db, T.EXTRACT)
		var sb := T.settle(b, db, T.EXTRACT)
		t.eq(var_to_str(sa["acc"]), var_to_str(sb["acc"]), "%s：离场后账户逐字一致" % id)
		t.check(T.diff_empty(T.diff(sa["acc"], 1, sa["note"]["rows"], sa["note"]["want"])), "%s：差集为空" % id)
	t.eq(caps, {"andreus": [3, 17], "marcus": [3, 17], "brutus": [3, 22], "marcus_moved": 16}, "三角色 3 包 17/17/22；军功牌移入 17 → 16")


static func run_restore_off(t: TestCase) -> void:
	t.begin("MOD-32 · 恢复推荐关着：旧恢复按钮拒（原样）；手摆、卸包、放回、换包、撤销照常")
	var db := _db()
	var off := _cfg([Mod32Keys.RESTORE])
	var acc: Dictionary = Mod32Loan.open(T.account(_ch("andreus"), true), _cfg([]), db)["acc"]
	acc = Mod32Loan.lay_step(acc, off, db, "unload", ["C"])["acc"]
	var r := Mod32Loan.lay_step(acc, off, db, "restore")
	t.eq([r["ok"], r["why"], r["acc"] == acc], [false, "disabled", true], "恢复拒，账户原样")
	t.eq(Mod32Loan.page(acc, off)["restore"], "disabled", "按钮读到 disabled")
	for st in [["put_back", ["C"]], ["unload", ["B"]], ["undo", []], ["move_bag", ["C", Vector2i(5, 3)]], ["swap", ["B", int(acc["rack"][0]["uid"])]]]:
		var x := Mod32Loan.lay_step(acc, off, db, String(st[0]), st[1])
		var y := T.lay(acc, db, String(st[0]), st[1])
		t.eq([x["ok"], x["why"]], [y["ok"], y["why"]], "%s：同原" % st[0])


static func run_new_off(t: TestCase) -> void:
	t.begin("MOD-32 · 新借关着：不发借件，自有包照用；放回、恢复、撤销补不出借件；自有件不因撤销变借件")
	var db := _db()
	var off := _cfg([Mod32Keys.NEW])
	var acc := T.account(_ch("andreus"), false, [&"bag_small"])
	var own_uid := int(acc["rack"][0]["uid"])
	acc = Mod32Loan.open(acc, off, db)["acc"]
	t.eq([_loans(acc), (acc["trip"]["lay"]["hist"] as Array).size()], [[], 0], "开页：板上没有借包，撤销无可回")
	var pg := Mod32Loan.page(acc, off)
	t.eq([pg["off_loans"], pg["put_back"], pg["restore"]], [["A", "B", "C"], "disabled", "disabled"], "放回与恢复都读到 disabled")
	for st in [["put_back", ["A"]], ["restore", []], ["undo", []]]:
		var r := Mod32Loan.lay_step(acc, off, db, String(st[0]), st[1])
		t.eq([r["ok"], _loans(r["acc"])], [false, []], "%s：拒，补不出借件" % st[0])
	var o := Mod32Loan.own_in(acc, db, own_uid, "B")
	t.eq([o["ok"], _loans(o["acc"]), (o["acc"]["trip"]["lay"]["bags"] as Array).map(func(e: Dictionary) -> int: return int(e["uid"]))], [true, [], [own_uid]], "同款自有小包进 B 位")
	var u := Mod32Loan.lay_step(o["acc"], off, db, "undo")
	t.eq([u["ok"], _loans(u["acc"]), (u["acc"]["trip"]["lay"]["own"] as Array).map(func(e: Dictionary) -> int: return int(e["uid"]))], [true, [], [own_uid]], "撤销：自有包回待选，借包不回板，自有件没变借件")
	var bad := Mod32Loan.own_in(acc, db, own_uid, "A")
	t.eq([bad["ok"], bad["why"], bad["acc"] == acc], [false, L.WHY_OTHER_DEF, true], "不同款的位：原服务拒，原样")
	var d := Mod32Loan.depart(o["acc"], off, db)
	var dep: Dictionary = d["acc"]
	t.eq([d["ok"], dep["issues"][0]["loans"], dep["issues"][0]["left"], dep["back"], (dep["rack"] as Array).size()], [true, [], [], [], 0], "出发：本趟借出记录空，没有归还行，自有包离开货架")
	var s := T.settle(dep, db, T.EXTRACT)
	t.eq([(s["acc"]["rack"] as Array).map(func(e: Dictionary) -> int: return int(e["uid"])), s["acc"]["back"]], [[own_uid], []], "撤离：自有包回货架，没有要收的借包")
	t.check(T.diff_empty(T.diff(s["acc"], 1, s["note"]["rows"], s["note"]["want"])), "差集为空")
	var old := T.account(_ch("brutus"), true)
	var gift := int(old["rack"][0]["uid"])
	old = Mod32Loan.open(old, off, db)["acc"]
	var g := Mod32Loan.own_in(old, db, gift, "A")
	t.eq([g["ok"], _loans(g["acc"])], [true, []], "老档首赠皮包进 A 位，不是借件")


static func run_stuck(t: TestCase) -> void:
	t.begin("MOD-32 · 开页时借包已上板（新借开着）、出发前关新借：借包里的东西找不到位置 = 出发拒，布局、实例、内容不变")
	var db := _db()
	var acc: Dictionary = Mod32Loan.open(T.account(_ch("andreus"), false), _cfg([]), db)["acc"]
	var lay: Dictionary = acc["trip"]["lay"]
	var n := 0
	while true:
		var r := L.add_fit(lay, db, &"ration", L.KIT)
		if not bool(r["ok"]):
			break
		lay = r["state"]
		n += 1
	acc["trip"]["lay"] = lay
	var before := var_to_str(acc)
	var d := Mod32Loan.depart(acc, _cfg([Mod32Keys.NEW]), db)
	t.eq([d["ok"], d["why"], var_to_str(d["acc"]) == before, n > 0], [false, L.WHY_NO_ROOM, true, true], "装满 %d 件后关新借出发：拒 no_room，原样" % n)
	var empty: Dictionary = Mod32Loan.open(T.account(_ch("andreus"), false), _cfg([]), db)["acc"]
	var e := Mod32Loan.depart(empty, _cfg([Mod32Keys.NEW]), db)
	t.eq([e["ok"], e["acc"]["issues"][0]["loans"]], [true, []], "空借包：卸下后出发，借出记录空")


static func run_departed(t: TestCase) -> void:
	t.begin("MOD-32 · 已出发的借件按本趟记录：之后关两项不影响路上、存读、丢包、战败与撤离；下一趟按当时开关")
	var db := _db()
	for outcome in [T.EXTRACT, T.DEFEAT]:
		var acc: Dictionary = Mod32Loan.open(T.account(_ch("marcus"), true), _cfg([]), db)["acc"]
		acc = T.carry(acc, db, int(acc["store"][0]["uid"]))["acc"]
		acc = Mod32Loan.depart(acc, _cfg([]), db)["acc"]
		var all_off := _cfg(Mod32Keys.ORDER)
		acc = T.next_map(acc)["acc"]
		acc = T.save(acc)["acc"]
		acc = T.load_back(acc)["acc"]
		acc = T.drop(acc, db, "C")["acc"]
		var s := T.settle(acc, db, outcome)
		var dif := T.diff(s["acc"], 1, s["note"]["rows"], s["note"]["want"])
		t.check(T.diff_empty(dif), "%s：差集为空（%s）" % [outcome, JSON.stringify(dif)])
		t.eq((s["acc"]["back"] as Array).map(func(e: Dictionary) -> String: return String(e["to"])).size(), 3, "%s：三只借包都有去向（收回两只、地图丢一只）" % outcome)
		var again := T.settle(s["acc"], db, outcome)
		t.eq([again["ok"], again["acc"] == s["acc"]], [false, true], "%s：重复结算不变" % outcome)
		var next := Mod32Loan.open(s["acc"], all_off, db)
		t.eq([next["ok"], int(next["acc"]["trip"]["n"]), _loans(next["acc"])], [true, 2, []], "%s：下一趟按当时开关（关新借：不发）" % outcome)
		var next_on := Mod32Loan.open(s["acc"], _cfg([]), db)
		t.eq(_loans(next_on["acc"]), ["A", "B", "C"], "%s：开着则下一趟发新的一套" % outcome)


static func run_save(t: TestCase) -> void:
	t.begin("MOD-32 · 两次存读：账户与开关读回一致；旧档无 mod32 = 全开")
	var db := _db()
	var cfg := Mod32Config.from({"loan.new": false, "loan.restore": "x"})
	var acc: Dictionary = Mod32Loan.open(T.account(_ch("brutus"), true), cfg, db)["acc"]
	var got := Mod32Run.round_trip(acc, cfg)
	got = Mod32Run.round_trip(got[0], got[1])
	t.eq([var_to_str(got[0]) == var_to_str(acc), (got[1] as Mod32Config).off_keys(), (got[1] as Mod32Config).reasons[Mod32Keys.RESTORE]],
		[true, cfg.off_keys(), "invalid"], "读回一致")
	t.eq((Mod32Run.restore({"acc": var_to_str(acc)})[1] as Mod32Config).off_keys(), [] as Array[String], "旧档：全开")
