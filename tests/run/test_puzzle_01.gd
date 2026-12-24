## PUZZLE-01 小题册的规则：二十道的答案和错法、标准件数、星星、给东西、存档
extends RefCounted

const Check := preload("res://tools/puzzle_check.gd")


static func _items() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _meta() -> MetaState:
	return MetaState.new(GameFlow.load_meta_rules())


static func run_answers(t: TestCase) -> void:
	t.begin("PUZZLE-01 · 二十道：答案打得成、看着对的那种打不成、答案的件数就是标准")
	var db := _items()
	t.eq(BenchPuzzles.all().size(), 20, "二十道")
	for g: Dictionary in BenchPuzzles.groups():
		t.eq(BenchPuzzles.in_group(g["id"]).size(), 5, "%s 五道" % g["id"])
		var gift := db.get_def(StringName(g["reward"]))
		t.check(gift != null and gift.rarity == 1, "%s 给的是优良的" % g["id"])
		t.check(BenchPuzzles.in_group(g["id"]).any(func(p: Dictionary) -> bool: return (p["items"] as Array).has(g["reward"])), "%s 给的是这组里用到的" % g["id"])
	for p: Dictionary in BenchPuzzles.all():
		t.eq(Check.check(p, db, false), [] as Array[String], p["id"])
		t.check(String(p["text"]["zh"]).length() <= 20 and String(p["text"]["en"]) != "", "%s 题面不超过二十个字" % p["id"])
		var tray := GridInventory.new(preload("res://ui/game/puzzle_panel.gd").TRAY, 2)
		t.check(BenchPuzzles.samples(p, db).all(func(i: ItemInstance) -> bool: return tray.try_add(i, true)), "%s 样品盘放得下" % p["id"])


static func run_par(t: TestCase) -> void:
	t.begin("PUZZLE-01 · 每组挑一道：少一件怎么摆都不成（全部二十道由 tools/puzzle_check.gd 查）")
	var db := _items()
	for id in ["near_3", "timing_2", "hold_2", "odd_3"]:
		t.eq(Check.check(BenchPuzzles.find(id), db), [] as Array[String], id)


static func run_checker(t: TestCase) -> void:
	t.begin("PUZZLE-01 · 数值变了，验证脚本说得出哪一道、为什么")
	var db := _items()
	var p := BenchPuzzles.find("near_1").duplicate(true)
	p["foe"]["hp"] = 91
	t.check(not Check.check(p, db).is_empty(), "木桩变厚：答案打不成了")
	p["foe"]["hp"] = 80
	t.check(not Check.check(p, db).is_empty(), "木桩变薄：错的也打成了")
	p = BenchPuzzles.find("near_3").duplicate(true)
	p["par"] = 4
	t.check(not Check.check(p, db).is_empty(), "标准件数写错了")


static func run_same_fight(t: TestCase) -> void:
	t.begin("PUZZLE-01 · 同一种摆法打几次都一样，不暴击，不占用道具编号")
	var db := _items()
	var p := BenchPuzzles.find("timing_2")
	var mark := ItemInstance._next_uid
	var a := BenchPuzzles.fight(p, BenchPuzzles.laid(p, p["answer"], db), db)
	var b := BenchPuzzles.fight(p, BenchPuzzles.laid(p, p["answer"], db), db, 7)
	t.eq(a["seconds"], b["seconds"], "换种子也一样")
	t.eq(BenchPuzzles.dealt(a), BenchPuzzles.dealt(b), "伤害也一样")
	t.check(not (a["result"] as BattleResult).log.any(func(e: BattleEvent) -> bool: return bool(e.payload.get("crit", false))), "没有暴击")
	t.eq(ItemInstance._next_uid, mark, "编号没往前走")
	var bread := BenchPuzzles.find("near_1")
	t.eq(BenchPuzzles.dealt(BenchPuzzles.fight(bread, BenchPuzzles.laid(bread, [{"i": 3, "at": [0, 0], "rot": 0}], db), db)), 0.0, "只摆口粮：打不出伤害")


static func run_groups(t: TestCase) -> void:
	t.begin("PUZZLE-01 · 前两组从头就开，后两组打赢过核心首领才开")
	var meta := _meta()
	t.eq(BenchPuzzles.groups().map(func(g: Dictionary) -> bool: return BenchPuzzles.group_open(meta, g["id"])), [true, true, false, false], "刚开始")
	meta.core_kills = {"thunder_ridge": {"someone": 1}}
	t.check(BenchPuzzles.groups().all(func(g: Dictionary) -> bool: return BenchPuzzles.group_open(meta, g["id"])), "随便哪张主图的都算")


static func run_stars(t: TestCase) -> void:
	t.begin("PUZZLE-01 · 做成一颗，件数不多于标准再一颗，只涨不掉；一组做完给一次；全做完戴帽")
	var db := _items()
	var meta := _meta()
	var had := meta.warehouse.item_count()
	var first := BenchPuzzles.find("near_1")
	t.eq(BenchPuzzles.settle(meta, first, 3, db)["stars"], 1, "多用一件：一颗")
	t.eq(BenchPuzzles.settle(meta, first, 2, db)["stars"], 2, "件数对：两颗")
	var again := BenchPuzzles.settle(meta, first, 4, db)
	t.check(again["stars"] == 2 and not again["more"], "再用多了也不掉")
	var gave := 0
	for p: Dictionary in BenchPuzzles.in_group("near"):
		gave += int(BenchPuzzles.settle(meta, p, 9, db)["def"] != null)
	t.eq(gave, 1, "第五道做完给一件")
	t.eq(meta.warehouse.item_count(), had + 1, "进了仓库")
	for p: Dictionary in BenchPuzzles.in_group("near"):
		t.check(BenchPuzzles.settle(meta, p, 1, db)["def"] == null, "重做不再给")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(meta.to_dict())), db)
	t.check(BenchPuzzles.settle(back, first, 1, db)["def"] == null, "读档以后也不再给")
	t.eq(back.warehouse.item_count(), had + 1, "还是一件")
	var hats := 0
	for p: Dictionary in BenchPuzzles.all():
		t.check(not BenchPuzzles.all_done(meta), "没做完没有帽子")
		hats += int(BenchPuzzles.settle(meta, p, 9, db)["hat"])
	t.check(hats == 1 and BenchPuzzles.all_done(meta), "二十道做完戴上")
	t.eq(meta.warehouse.item_count(), had + 4, "四组四件")


static func run_save(t: TestCase) -> void:
	t.begin("PUZZLE-01 · 存档：没碰过不写键；星、摆法、给过的组读回来一样；坏的丢掉")
	var db := _items()
	var meta := _meta()
	t.check(not meta.to_dict().has("puzzles"), "没碰过不写键")
	var p := BenchPuzzles.find("near_3")
	BenchPuzzles.keep(meta, "near_3", BenchPuzzles.rows_of(BenchPuzzles.laid(p, p["trap"], db)))
	BenchPuzzles.settle(meta, BenchPuzzles.find("near_1"), 2, db)
	var text := JSON.stringify(meta.to_dict())
	var back := MetaState.from_dict(JSON.parse_string(text), db)
	t.eq(back.puzzles, meta.puzzles, "一样")
	t.eq(JSON.stringify(back.to_dict()["puzzles"]), JSON.stringify(meta.to_dict()["puzzles"]), "再写一遍一个字不差")
	t.eq(BenchPuzzles.rows_of(BenchPuzzles.laid(p, BenchPuzzles.kept(back, "near_3"), db)), BenchPuzzles.kept(meta, "near_3"), "摆出来也一样")
	t.eq(BenchPuzzles.from_save({"done": {"a": "x", "b": 9.0}, "laid": {"a": 3, "b": [{"i": 1}]}, "paid": [3, "near", "near"]}), {"done": {"b": 2}, "paid": ["near"]}, "坏的丢掉")
	t.eq(BenchPuzzles.from_save("x"), {}, "整份坏了当没碰过")
	BenchPuzzles.keep(meta, "near_3", [])
	t.check(not meta.puzzles.has("laid"), "清空就忘掉")
	var bad := BenchPuzzles.laid(p, [{"i": 99, "at": [0, 0]}, {"i": 0, "at": [50, 0]}, {"i": 3, "at": [0, 0]}], db)
	t.eq(BenchPuzzles.used(bad), 1, "放不下、认不出的跳过")
