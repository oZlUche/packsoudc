## MOD-348：参考配装的合法性和预算超限（独立物品库 + 正式木桩表 + 最小样例；全在副本上算）
extends RefCounted

const Q := preload("res://core/run/mod_348/mod348_scenario_audit.gd")


static func _items() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _all() -> Dictionary:
	return DummyBuilder.load_file(ArchetypeBuilder.DEFAULT_PATH)


static func _texts(p: Dictionary) -> Array:
	return (p["rows"] as Array).map(func(r): return String(r["text"]))


static func _details(p: Dictionary, code: String) -> Array:
	return (p["rows"] as Array).filter(func(r): return String(r["code"]) == code).map(func(r): return String(r["detail"]))


## 最小样例：无需包的 8x6，三件
static func _mini() -> Dictionary:
	return {"board_size": [8, 6], "requires_bag": false, "picked": ["club", "light_crossbow"],
		"layout": [{"id": "club", "origin": [0, 0], "rot": 0}, {"id": "light_crossbow", "origin": [2, 0], "rot": 0},
			{"id": "sealed_wine_jar", "origin": [4, 0], "rot": 0}], "left": []}


static func _unique_id(db: ItemDatabase) -> String:
	for id in db.all_ids():
		var d := db.get_def(id)
		if d.is_unique() and not d.is_bag and d.cell_count() <= 4:
			return String(id)
	return ""


static func run_real_table(t: TestCase) -> void:
	t.begin("MOD-348 · 正式木桩表：每份问题含原表全部、预算七项与原一致、批次合法数与原一致；表不变、编号流不变")
	var db := _items()
	var all := _all()
	t.check(all.size() > 0, "木桩表读得到（%d 份）" % all.size())
	var uid := ItemInstance._next_uid
	var res := Q.batch(all, db, 0, false)
	t.eq(ItemInstance._next_uid, uid, "物品编号流不变")
	t.check(bool(res["unchanged"]), "木桩表逐字不变")
	t.eq(res["legal"], res["original"]["legal"], "合法份数 = 原 check_all")
	t.eq(int(res["blocked"]) + int(res["legal"]) + int(res["waived"]), all.size(), "合法 + 挡住 + 放过 = 总数")
	var missing := 0
	var budget_differ := 0
	var extra := 0
	for k in res["rows"]:
		var row: Dictionary = res["rows"][k]
		missing += (row["problems"]["missing"] as Array).size()
		extra += (row["problems"]["extra"] as Array).size()
		if not bool(row["budget"]["same"]):
			budget_differ += 1
	t.eq(missing, 0, "原表的问题本表都有")
	t.eq(extra, 0, "正式表没有原表看不到的问题")
	t.eq(budget_differ, 0, "预算七项与原 budget_of 一致")
	var off := Q.batch(all, db, 0, true)
	t.eq(off["blocked"], 0, "放过丢件后正式表全过")
	t.eq(off["waived"], int(res["blocked"]), "被挡的那几份都是因为丢件")
	var key := "burst/2/1"
	if (all as Dictionary).has(key):
		var row: Dictionary = off["rows"][key]
		var w: Array = (row["blocking"]["rows"] as Array).map(func(r): return [String(r["text"]), String(r["waived"])])
		t.eq(w, [["core_missing:bonesteel_spear", "dropped_core"], ["dropped:bonesteel_spear", "dropped"]], "丢件那份：放过原因逐条")
		t.eq((res["rows"][key]["blocking"]["blocking"] as Array), ["core_missing:bonesteel_spear", "dropped:bonesteel_spear"], "不放过时两条都挡")
	var keys: Array = all.keys()
	keys.sort()
	var first: Dictionary = res["rows"][keys[0]]
	var b: Dictionary = first["budget"]
	t.eq(b["placed_cells"], b["cells"], "全部摆上：摆上格 = 原占格")
	t.check(int(b["on_bag"]) <= int(b["placed_cells"]) and int(b["on_bag"]) <= int(b["bag_cells"]), "内容物落在包上的格不超过包格与占格")


static func run_mini(t: TestCase) -> void:
	t.begin("MOD-348 · 最小样例：合法；预算拆开；容量临界值两侧")
	var db := _items()
	var d := _mini()
	var uid := ItemInstance._next_uid
	var p := Q.problems(d, db)
	t.eq(ItemInstance._next_uid, uid, "单份核对：编号流不变")
	t.eq(_texts(p), [], "合法")
	t.eq(p["original"], [] as Array[String], "原表也合法")
	var b := Q.budget(d, db)
	t.check(bool(b["same"]), "七项与原一致")
	t.eq([b["items"], b["bags"], b["unknown"], b["unplaced"], b["bag_cells"], b["on_bag"]], [3, 0, 0, 0, 0, 0], "三件、无包、无包格")
	var cap := d.duplicate(true)
	cap["budget"] = {"cells": int(b["cells"]), "weight": int(b["weight"]), "value": int(b["value"])}
	t.eq(_texts(Q.problems(cap, db)), [], "预算等于实际：不超")
	cap["budget"] = {"cells": int(b["cells"]) - 1}
	var over := Q.problems(cap, db)
	t.eq(_texts(over), ["over_budget:cells"], "格子少一：超")
	t.eq(_details(over, "over_budget"), ["cells %d/%d" % [int(b["cells"]), int(b["cells"]) - 1]], "细节记实际 / 上限")
	t.eq(_texts(Q.problems(d, db, int(b["weight"]))), [], "负重等于重量：不超")
	var heavy := Q.problems(d, db, int(b["weight"]) - 1)
	t.eq(_texts(heavy), ["overweight:%d/%d" % [int(b["weight"]), int(b["weight"]) - 1]], "负重少一：超重，写法同原")
	t.eq(heavy["missing"], [], "与原一致")


static func run_unknown_and_overlap(t: TestCase) -> void:
	t.begin("MOD-348 · 未知件 + 重叠同在：原表只报未知件；本表逐件列出未知、重叠与哪一件")
	var db := _items()
	var d := _mini()
	(d["layout"] as Array).append({"id": "no_such_item", "origin": [6, 4], "rot": 0})
	(d["layout"] as Array).append({"id": "club", "origin": [0, 0], "rot": 0})
	var p := Q.problems(d, db)
	t.eq(p["original"], ["unknown_item:no_such_item"] as Array[String], "原表：只有未知件，没摆")
	t.eq(_texts(p), ["unknown_item:no_such_item", "illegal_layout"], "本表：未知件 + 摆不回去")
	t.eq(_details(p, "illegal_layout"), ["4 club:overlap"], "第 4 件 club 压在已摆的件上")
	t.eq(p["extra"], ["illegal_layout"], "多出的就是原表看不到的那条")
	t.eq(p["missing"], [], "原表的都在")
	var built := Q.rebuild(d, db)
	t.eq((built["rows"] as Array).map(func(r): return r["put"]), ["ok", "ok", "ok", "unknown", "overlap"], "逐件摆放结果")
	var b := Q.budget(d, db, built)
	t.eq([b["unknown"], b["unplaced"]], [1, 1], "未知 1、没摆上 1")
	t.eq(b["cells"] - b["placed_cells"], db.get_def(&"club").cell_count(), "原占格算了没摆上的那把")
	t.check(bool(b["same"]), "七项仍照原口径")


static func run_layout_kinds(t: TestCase) -> void:
	t.begin("MOD-348 · 摆放原因：出界 / 不在包上 / 坏条目 / 没有棋盘；不停在第一件")
	var db := _items()
	var d := _mini()
	(d["layout"] as Array).append({"id": "club", "origin": [7, 5], "rot": 0})
	(d["layout"] as Array).append("bad")
	var p := Q.problems(d, db)
	t.eq(_details(p, "illegal_layout"), ["3 club:out_of_board", "4 :bad_entry"], "两件各自原因")
	t.eq(p["original"], ["illegal_layout"] as Array[String], "原表一条")
	t.eq(Q.blocking(p, false)["blocking"], ["illegal_layout"], "挡住的仍是一条（同原写法去重）")
	var bag := _mini()
	bag["requires_bag"] = true
	var bp := Q.problems(bag, db)
	t.eq(_details(bp, "illegal_layout"), ["0 club:no_bag", "1 light_crossbow:no_bag", "2 sealed_wine_jar:no_bag"], "要包的棋盘没包：三件都列")
	t.eq(bp["missing"], [], "原表的都在")
	var none := {"layout": []}
	var np := Q.problems(none, db)
	t.eq(_details(np, "illegal_layout"), ["no_layout"], "没有棋盘尺寸")
	t.eq(np["missing"], [], "原表同样报摆不回去")


static func run_unique_and_core(t: TestCase) -> void:
	t.begin("MOD-348 · 独一件重复；同名核心件缺一（逐种记几件）")
	var db := _items()
	var uniq := _unique_id(db)
	if uniq == "":
		t.skip("物品库没有小于 5 格的独一件")
	else:
		var twice := {"board_size": [8, 6], "requires_bag": false, "layout": [{"id": uniq, "origin": [0, 0], "rot": 0}, {"id": uniq, "origin": [4, 3], "rot": 0}]}
		var p := Q.problems(twice, db)
		t.check(_texts(p).has("unique_repeat:%s" % uniq), "独一的放了两件")
		t.eq(p["missing"], [], "与原一致")
	var d := _mini()
	d["core"] = ["club", "club", "light_crossbow"]
	var p2 := Q.problems(d, db)
	t.eq(_texts(p2), ["core_missing:club"], "只缺 club")
	t.eq(_details(p2, "core_missing"), ["club 1/2"], "放了 1 把，要 2 把")
	var gap := Q.core_gap(d, Q.rebuild(d, db)["rows"])
	t.eq(gap.map(func(g): return [g["id"], g["want"], g["placed"], g["short"]]), [["club", 2, 1, 1], ["light_crossbow", 1, 1, 0]], "逐种缺额")
	var listed := _mini()
	listed["core"] = ["club"]
	(listed["layout"] as Array)[0] = {"id": "club", "origin": [7, 5], "rot": 0}
	var g2 := Q.core_gap(listed, Q.rebuild(listed, db)["rows"])
	t.eq([g2[0]["listed"], g2[0]["placed"]], [1, 0], "列了但没摆上不算放了")
	t.check(_texts(Q.problems(listed, db)).has("core_missing:club"), "照样报缺")


static func run_dropped(t: TestCase) -> void:
	t.begin("MOD-348 · 已声明丢件：切 allow_dropped 逐项核放过原因与剩余阻断；原棋盘不变")
	var db := _items()
	var d := _mini()
	d["picked"] = ["club", "light_crossbow", "warhammer", "longsword"]
	d["left"] = ["warhammer"]
	var before := JSON.stringify(d, "", true)
	var p := Q.problems(d, db)
	t.eq(_texts(p), ["core_missing:warhammer", "core_missing:longsword", "dropped:warhammer"], "三条")
	var hard := Q.blocking(p, false)
	t.eq(hard["blocking"], ["core_missing:warhammer", "core_missing:longsword", "dropped:warhammer"], "不放过：三条都挡")
	t.eq(hard["blocking"], hard["original"] as Array, "同原 blocking")
	var soft := Q.blocking(p, true)
	t.eq((soft["rows"] as Array).map(func(r): return [r["text"], r["waived"], r["blocks"]]),
		[["core_missing:warhammer", "dropped_core", false], ["core_missing:longsword", "", true], ["dropped:warhammer", "dropped", false]], "逐项放过原因")
	t.eq(soft["blocking"], ["core_missing:longsword"], "剩余阻断：别的核心件")
	t.eq(soft["blocking"], soft["original"] as Array, "同原 blocking")
	var res := Q.batch({"a": d, "b": _mini()}, db, 0, true)
	t.eq([res["legal"], res["blocked"], res["waived"], res["passed"]], [1, 1, 0, 1], "批次：1 合法、1 仍挡")
	d["picked"] = ["club", "light_crossbow", "warhammer"]
	var res2 := Q.batch({"a": d, "b": _mini()}, db, 0, true)
	t.eq([res2["legal"], res2["blocked"], res2["waived"], res2["passed"]], [1, 0, 1, 2], "只缺丢的那件：放过后批次全过")
	t.eq(res2["original"], {"legal": 1, "illegal": 1}, "原 check_all 不看放过")
	t.check(bool(res2["unchanged"]), "批次输入不变")
	d["picked"] = ["club", "light_crossbow", "warhammer", "longsword"]
	t.eq(JSON.stringify(d, "", true), before, "原棋盘不变")
