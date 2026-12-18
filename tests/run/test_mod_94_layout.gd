## MOD-94 关借包后直接摆放自有装备（[Mod94Config] [Mod94Layout] [Mod94Run]），全部在 L2-18 原布局副本与账户模拟（MOD-32 之上）上跑：
## 新借关着开页不造借件（构造 0 次，固定物 UID 与原样相同）；自有包、自有物按 UID 与位置直接摆，用原物品库与占位规则；
## 空仓、同名不同件、满格、占位冲突、重复放入、失败重试，逐步核仓库、背包与出发清单；拒绝不取号、不动副本；
## 推荐初摆关 = 借包在卸下栏可放回；全开 = 原 open 一字不差；已出发的借包照原规则归还；两轮存读原物守恒。
extends RefCounted

const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")
const NO_NEW := {"loan.new": false}


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _ch(id: String) -> CharacterDef:
	return load("res://data/characters/%s.tres" % id) as CharacterDef


static func _cfg(raw := {}) -> Mod94Config:
	return Mod94Config.from(raw)


## 布鲁图斯老档 + 买了一只皮包：货架三只皮包（同名不同件），仓库四件
static func _acc() -> Dictionary:
	return T.account(_ch("brutus"), true, [&"bag_leather"])


static func _own(acc: Dictionary) -> Array:
	var out: Array = []
	for e in acc["rack"]:
		out.append(int(e["uid"]))
	for e in acc["store"]:
		out.append(int(e["uid"]))
	return out


static func _once(acc: Dictionary, uids: Array) -> bool:
	var w := Mod94Layout.whereabouts(acc, uids)
	for u in w:
		if (w[u] as Array).size() != 1:
			return false
	return true


static func run_config(t: TestCase) -> void:
	t.begin("MOD-94 · 配置：推荐初摆默认开；坏值只停本项；loan.new / loan.restore 交 MOD-32；未知键留")
	t.check(Mod94Keys.present(), "L2-18 原服务与 MOD-32 在")
	t.eq(_cfg().off_keys(), [] as Array[String], "默认全开")
	var bad := _cfg({"loan.plan": 2, "loan.new": false, "zz": 1})
	t.eq([bad.why_off(Mod94Keys.PLAN), bad.on(Mod32Keys.NEW), bad.on(Mod32Keys.RESTORE), bad.unknown], ["invalid", false, true, {"zz": 1}], "坏值只停推荐初摆；新借交 MOD-32")
	t.eq(Mod94Config.from({}, false).why_off(Mod94Keys.PLAN), "absent", "原服务不在")
	t.eq(Mod94Config.from_dict(JSON.parse_string(JSON.stringify(_cfg({"loan.plan": false, "loan.new": false}).to_dict()))).off_keys(), ["loan.new", "loan.plan"] as Array[String], "读回一致")


static func run_default(t: TestCase) -> void:
	t.begin("MOD-94 · 全开：开页、出发、撤离与原服务一字不差；三只借包照原规则收回")
	var db := _db()
	var book := Mod94Layout.new_book()
	var a: Dictionary = Mod94Layout.open(_acc(), _cfg(), book)["acc"]
	var b: Dictionary = T.open(_acc())["acc"]
	t.eq([var_to_str(a), int(book["loan_builds"])], [var_to_str(b), 1], "开页 = 原 open")
	a = Mod94Layout.depart(a, _cfg(), db)["acc"]
	b = T.depart(b)["acc"]
	a = T.settle(a, db, T.EXTRACT)["acc"]
	b = T.settle(b, db, T.EXTRACT)["acc"]
	t.eq([var_to_str(a) == var_to_str(b), (a["back"] as Array).size()], [true, 3], "出发、撤离 = 原；三只借包收回")


static func run_no_loan_open(t: TestCase) -> void:
	t.begin("MOD-94 · 新借关：开页不造借件；固定物 UID 与原样相同；货架、仓库照列；重开同一副本；路上开页拒")
	var book := Mod94Layout.new_book()
	var acc := _acc()
	var r := Mod94Layout.open(acc, _cfg(NO_NEW), book)
	var s: Dictionary = r["acc"]["trip"]["lay"]
	var orig: Dictionary = T.open(_acc())["acc"]["trip"]["lay"]
	var pins_o: Array = (orig["items"] as Array).map(func(e: Dictionary) -> int: return int(e["uid"]))
	var pins_e: Array = (s["items"] as Array).map(func(e: Dictionary) -> int: return int(e["uid"]))
	t.eq([r["ok"], int(book["loan_builds"]), (s["bags"] as Array).size(), (s["off"] as Array).size(), var_to_str(r["acc"]).contains("t1:")], [true, 0, 0, 0, false], "没有借件，借件标签一个都没出现")
	t.eq([pins_e, int(s["next"]), (s["own"] as Array).size()], [pins_o, int(orig["next"]), 3], "固定物同号；下一个号与原样相同；三只自有包可摆")
	var m := Mod94Layout.manifest(r["acc"])
	t.eq([m["bags"], m["own_items"], (m["rack"] as Array).size(), (m["store"] as Array).size(), m["loans_any"]], [[], [], 3, 4, false], "出发清单：空背包；货架 3、仓库 4")
	var again := Mod94Layout.open(r["acc"], _cfg(NO_NEW), book)
	t.eq([again["ok"], var_to_str(again["acc"]) == var_to_str(r["acc"])], [true, true], "重开：同一副本")


static func run_place(t: TestCase) -> void:
	t.begin("MOD-94 · 直接摆：同名不同件、占位冲突、满格、重复放入、失败重试；拒绝不取号、不动副本；逐步核清单")
	var db := _db()
	var book := Mod94Layout.new_book()
	var acc: Dictionary = Mod94Layout.open(_acc(), _cfg(NO_NEW), book)["acc"]
	var bags: Array = (acc["rack"] as Array).map(func(e: Dictionary) -> int: return int(e["uid"]))
	var items: Array = (acc["store"] as Array).map(func(e: Dictionary) -> int: return int(e["uid"]))
	var own0 := _own(acc)
	var next0 := int(acc["next"])
	var lnext := int(acc["trip"]["lay"]["next"])
	var r1 := Mod94Layout.place(acc, db, book, int(bags[0]), Vector2i(0, 1))
	acc = r1["acc"]
	var bad := Mod94Layout.place(acc, db, book, int(bags[1]), Vector2i(1, 1))
	t.eq([r1["ok"], bad["ok"], bad["why"], var_to_str(bad["acc"]) == var_to_str(acc)], [true, false, L.WHY_OVERLAP, true], "第一只皮包上板；第二只压住它 = overlap，原样")
	var r2 := Mod94Layout.place(acc, db, book, int(bags[1]), Vector2i(3, 1), 0, {"rid": "b2"})
	acc = r2["acc"]
	var rr := Mod94Layout.place(acc, db, book, int(bags[1]), Vector2i(3, 1), 0, {"rid": "b2"})
	t.eq([r2["ok"], rr.get("replay", false), var_to_str(rr["acc"]) == var_to_str(acc)], [true, true, true], "失败后换位重试：成；同号重发 = 原回执，不再摆")
	t.eq(Mod94Layout.place(acc, db, book, int(bags[1]), Vector2i(6, 1))["why"], Mod94Layout.WHY_PLACED, "重复放入：placed")
	var ids := [String(acc["trip"]["lay"]["bags"][0]["id"]), String(acc["trip"]["lay"]["bags"][1]["id"])]
	t.eq([ids[0] == ids[1], int(acc["trip"]["lay"]["bags"][0]["uid"]) != int(acc["trip"]["lay"]["bags"][1]["uid"])], [true, true], "同名不同件：两只 %s 各自 UID" % ids[0])
	var out := Mod94Layout.place(acc, db, book, int(bags[2]), Vector2i(7, 1))
	t.eq([out["ok"], out["why"]], [false, L.WHY_OUT], "第三只放不下（出界）")
	var r3 := Mod94Layout.place(acc, db, book, int(bags[2]), Vector2i(6, 1))
	acc = r3["acc"]
	t.eq(r3["ok"], true, "第三只摆到 (6,1)")
	var it := Mod94Layout.place(acc, db, book, int(items[1]), Vector2i(0, 1))
	acc = it["acc"]
	var clash := Mod94Layout.place(acc, db, book, int(items[2]), Vector2i(0, 1))
	t.eq([it["ok"], clash["ok"], clash["why"]], [true, false, L.WHY_CANT], "自有物进包；同一格再放 = cant_place")
	t.eq(Mod94Layout.place(acc, db, book, 123, Vector2i(1, 1))["why"], T.WHY_NO_THING, "不是自有物：拒")
	var filled := acc
	var placed := 1
	for u in items:
		if int(u) == int(items[1]):
			continue
		for y in range(1, 4):
			for x in range(0, 9):
				var rp := Mod94Layout.place(filled, db, book, int(u), Vector2i(x, y))
				if bool(rp["ok"]):
					filled = rp["acc"]
					placed += 1
					break
			if L._item_at(filled["trip"]["lay"], int(u)) >= 0:
				break
	acc = filled
	t.eq([placed, int(acc["next"]), int(acc["trip"]["lay"]["next"])], [4, next0, lnext], "四件都进包；摆放与拒绝都不取号")
	var m := Mod94Layout.manifest(acc)
	t.eq([(m["bags"] as Array).size(), (m["own_items"] as Array).size(), m["loans_any"], _once(acc, own0)], [3, 4, false, true], "出发前清单：三只自有包、四件自有物、无借件；每件自有物各在一处")
	var d := Mod94Layout.depart(acc, _cfg(NO_NEW), db)
	acc = d["acc"]
	var rec: Dictionary = acc["issues"].back()
	t.eq([d["ok"], rec["loans"], rec["left"], (acc["rack"] as Array).size(), (acc["store"] as Array).size(), _once(acc, own0)], [true, [], [], 0, 0, true], "出发：借出记录为空；货架、仓库搬空；守恒")
	acc = T.settle(acc, db, T.EXTRACT)["acc"]
	t.eq([(acc["rack"] as Array).size(), (acc["back"] as Array).size()], [3, 0], "撤离：三只自有包回货架，没有借件可收")


static func run_empty_store(t: TestCase) -> void:
	t.begin("MOD-94 · 空仓：新存档（无货架包）新借关，开页空板；没有包可放东西，自有物放不下")
	var db := _db()
	var book := Mod94Layout.new_book()
	var acc := T.account(_ch("brutus"), false)
	acc["store"] = []
	var r := Mod94Layout.open(acc, _cfg(NO_NEW), book)
	var m := Mod94Layout.manifest(r["acc"])
	t.eq([m["bags"], m["rack"], m["store"], int(book["loan_builds"])], [[], [], [], 0], "空仓：什么都没有，借件 0")
	var a2 := T.account(_ch("brutus"), false)
	var r2: Dictionary = Mod94Layout.open(a2, _cfg(NO_NEW), book)["acc"]
	var p := Mod94Layout.place(r2, db, book, int(r2["store"][0]["uid"]), Vector2i(0, 1))
	t.eq([p["ok"], int(r2["next"]) == int(p["acc"]["next"])], [false, true], "无包：自有物放不下（%s），不取号" % String(p["why"]))
	var dep := Mod94Layout.depart(r2, _cfg(NO_NEW), db)
	t.eq([dep["ok"], dep["acc"]["issues"].back()["loans"]], [true, []], "空背包也能出发，借出记录为空")


static func run_plan_off(t: TestCase) -> void:
	t.begin("MOD-94 · 推荐初摆关：借包照借但在卸下栏；放回照原 put_back；不放回出发 = 原规则当场归还")
	var db := _db()
	var book := Mod94Layout.new_book()
	var cfg := _cfg({"loan.plan": false})
	var acc: Dictionary = Mod94Layout.open(_acc(), cfg, book)["acc"]
	var s: Dictionary = acc["trip"]["lay"]
	t.eq([(s["bags"] as Array).size(), (s["off"] as Array).size(), int(book["loan_builds"])], [0, 3, 1], "借包在卸下栏")
	var pb := Mod94Layout.lay_step(acc, cfg, db, "put_back", ["A"])
	t.eq([pb["ok"], (pb["acc"]["trip"]["lay"]["bags"] as Array).size()], [true, 1], "放回 A")
	var d := Mod94Layout.depart(pb["acc"], cfg, db)
	var rec: Dictionary = d["acc"]["issues"].back()
	t.eq([(rec["loans"] as Array).size(), (rec["left"] as Array).size(), (d["acc"]["back"] as Array).size()], [1, 2, 2], "出发：借出 1，另两只当场归还")
	var both := _cfg({"loan.plan": false, "loan.restore": false})
	t.eq(Mod94Layout.lay_step(acc, both, db, "restore")["why"], "disabled", "恢复推荐另由 MOD-32 管")


static func run_old_loans(t: TestCase) -> void:
	t.begin("MOD-94 · 旧借物：第 1 趟借着出发、路上关新借，撤离照原规则收回；第 2 趟新借关开页不借")
	var db := _db()
	var book := Mod94Layout.new_book()
	var acc: Dictionary = Mod94Layout.open(_acc(), _cfg(), book)["acc"]
	acc = Mod94Layout.depart(acc, _cfg(), db)["acc"]
	t.eq(Mod94Layout.open(acc, _cfg(NO_NEW), book)["why"], T.WHY_IN_RUN, "路上开页：原规则拒")
	acc = T.settle(acc, db, T.EXTRACT)["acc"]
	t.eq((acc["back"] as Array).size(), 3, "第 1 趟三只借包收回")
	var r := Mod94Layout.open(acc, _cfg(NO_NEW), book)
	t.eq([r["ok"], int(r["acc"]["trip"]["n"]), Mod94Layout.manifest(r["acc"])["loans_any"], int(book["loan_builds"])], [true, 2, false, 1], "第 2 趟：不借，借件构造仍只有第 1 趟那次")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-94 · 两轮存读：摆到一半存读一字不差；读回后接着摆、出发、撤离与不存档相同；原物守恒；旧档无 mod94 = 全开")
	var db := _db()
	var book := Mod94Layout.new_book()
	var cfg := _cfg(NO_NEW)
	var acc: Dictionary = Mod94Layout.open(_acc(), cfg, book)["acc"]
	var own0 := _own(acc)
	acc = Mod94Layout.place(acc, db, book, int(acc["rack"][0]["uid"]), Vector2i(0, 1), 0, {"rid": "a"})["acc"]
	var a := Mod94Run.round_trip(acc, cfg, book)
	var b := Mod94Run.round_trip(a[0], a[1], a[2])
	t.eq([var_to_str(b[0]) == var_to_str(acc), (b[1] as Mod94Config).off_keys(), (b[2]["reqs"] as Dictionary).has("a")], [true, ["loan.new"], true], "两轮读回：账户、开关、回执一致")
	var go := func(x: Dictionary, bk: Dictionary) -> Dictionary:
		var y: Dictionary = Mod94Layout.place(x, db, bk, int(x["store"][0]["uid"]), Vector2i(0, 1))["acc"]
		y = Mod94Layout.depart(y, cfg, db)["acc"]
		return T.settle(y, db, T.EXTRACT)["acc"]
	var p1: Dictionary = go.call(acc, book)
	var p2: Dictionary = go.call(b[0], b[2])
	t.eq([var_to_str(p1) == var_to_str(p2), _once(p2, own0)], [true, true], "读回后接着走一样；每件自有物各在一处")
	var old := Mod94Run.restore(JSON.parse_string(JSON.stringify(Mod32Run.save(acc, cfg.c32))))
	t.eq((old[1] as Mod94Config).off_keys(), [] as Array[String], "旧档：全开")
