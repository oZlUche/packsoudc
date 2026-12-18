## MOD-337 旋转异形包时内容物的局部坐标还原（[Mod337Local] [Mod337Config] [Mod337Run]）：实包（麻袋 + 鹿角 L 形 + 复合弓非原点形状）与
## 不对称小图（原点无格、带孔的包）测四向组合、负相对转角、偏移后贴边与四次旋转回原位；按 UID 核朝向、左上角、格集合与存读；
## 数学可变换与实际不可摆放分开，试算不写原棋盘。
extends RefCounted


static func _def(id: String, rows: Array, bag := false) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.from_ascii(rows)
	d.is_bag = bag
	return d


## 合成：包原点无格、带孔（.111 / 11.1 / 1111）；L 三格、竖两格、原始格不含原点的横两格
static func _synth_db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.register(_def("m337_bag", [".111", "11.1", "1111"], true))
	db.register(_def("m337_l", ["11", "1."]))
	db.register(_def("m337_bar", ["1", "1"]))
	var off := _def("m337_off", ["1"])
	off.shape.cells = [Vector2i(1, 1), Vector2i(2, 1)] as Array[Vector2i]     # 原始格不含原点
	db.register(off)
	return db


static func _inst(db: ItemDatabase, id: String) -> ItemInstance:
	return ItemInstance.create(db.get_def(StringName(id)), 0)


## 包放在 at、朝向 bag_rot，再按包当前朝向下的格放内容物。返回 {board, bag, items}
static func _synth_board(bag_rot: int, at := Vector2i(2, 2)) -> Dictionary:
	ItemInstance.reset_uid_counter()
	var db := _synth_db()
	var b := GridInventory.new(Vector2i(9, 9), 1, true)
	var bag := _inst(db, "m337_bag")
	b.place(bag, at, bag_rot)
	var cells: Array = []
	for c in bag.def.cells_rotated(bag_rot):
		cells.append(at + c)
	var items: Array = []
	for spec in [["m337_l", 0], ["m337_l", 3], ["m337_bar", 1], ["m337_off", 2]]:
		var it := _inst(db, spec[0])
		var done := false
		for k in 4:
			for c in cells:
				if not done and b.place(it, c, posmod(int(spec[1]) + k, 4)):
					items.append(it)
					done = true
	
	return {"board": b, "bag": bag, "items": items, "db": db}


static func _real() -> Dictionary:
	ItemInstance.reset_uid_counter()
	var db := ItemDatabase.new()
	db.load_dir()
	var b := GridInventory.new(Vector2i(8, 6), 1, true)
	var bag := ItemInstance.create(db.get_def(&"sack"), 0)
	b.place(bag, Vector2i(3, 1), 0)
	var antler := ItemInstance.create(db.get_def(&"antler"), 0)
	var cleaver := ItemInstance.create(db.get_def(&"cleaver"), 0)
	var a_ok := b.place(antler, Vector2i(3, 1), 0)
	var b_ok := b.place(cleaver, Vector2i(3, 2), 2)
	return {"board": b, "bag": bag, "items": [antler, cleaver], "db": db, "ok": a_ok and b_ok}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-337 开关：缺省开；false 停明细；非布尔只停这一项；未知键原样留；存读来回")
	t.eq(Mod337Config.from({}).why(), "", "缺省开")
	t.eq(Mod337Config.from({"bag.local_cells_detail": false}).why(), "off", "关")
	t.eq(Mod337Config.from({"bag.local_cells_detail": []}).why(), "invalid", "数组 = invalid")
	var c := Mod337Config.from({"bag.local_cells_detail": false, "z": 1})
	t.eq(c.unknown, {"z": 1}, "未知键留着")
	t.eq(Mod337Run.restore(Mod337Run.save(c)).why(), "off", "存读后仍关")
	t.check(Mod337Run.HOST_POINTS.size() >= 4, "宿主接点列了")


static func run_math(t: TestCase) -> void:
	t.begin("MOD-337 独立变换：原点无格带孔的包四个朝向，任一本地点 fwd / back 与原 transform_point / untransform_point 一致，转回原位")
	var s := ItemShape.from_ascii([".111", "11.1", "1111"])
	t.check(not s.cells.has(Vector2i.ZERO), "包原点无格")
	var bad := 0
	for r in 4:
		for y in range(-1, 4):
			for x in range(-1, 5):
				var p := Vector2i(x, y)
				if Mod337Local.fwd(s, p, r) != s.transform_point(p, r) or Mod337Local.back(s, Mod337Local.fwd(s, p, r), r) != p \
						or s.untransform_point(s.transform_point(p, r), r) != p:
					bad += 1
		var shaped: Array = []
		for c in s.cells:
			shaped.append(Mod337Local.fwd(s, c, r))
		shaped.sort()
		t.eq(shaped, Array(s.cells_rotated(r)), "朝向 %d：原始格正变换 = cells_rotated" % r)
	t.eq(bad, 0, "4 向 × 30 点（含格外、负坐标）正逆一致")
	var bow := ItemShape.new()
	bow.cells = [Vector2i(1, 1), Vector2i(1, 2)] as Array[Vector2i]
	t.eq(bow.cells_rotated(0), [Vector2i(0, 0), Vector2i(0, 1)] as Array[Vector2i], "非原点形状规范化到 (0,0)")
	t.eq(bow.untransform_point(Vector2i(0, 0), 0), Vector2i(1, 1), "逆变换回原始坐标 (1,1)")


static func run_synth_turns(t: TestCase) -> void:
	t.begin("MOD-337 合成包：起始四个朝向 × 转 1 / 2 / 3 / -1 步，逐件本地坐标、朝向（含负相对转角）、格集合与副本实转一致，原棋盘不动")
	for start in 4:
		var st := _synth_board(start)
		var b: GridInventory = st["board"]
		var bag: ItemInstance = st["bag"]
		t.check((st["items"] as Array).size() >= 3, "朝向 %d：放进 %d 件（逐格先到先放）" % [start, (st["items"] as Array).size()])
		for steps in [1, 2, 3, -1]:
			var tri := Mod337Local.trial(b, st["db"], bag.uid, steps)
			t.check(tri["math_ok"], "朝向 %d 转 %d：数学还原一致" % [start, steps])
			t.check(tri["fit"] and tri["attached"] and tri["match"], "朝向 %d 转 %d：副本实转与推算逐件一致 %s" % [start, steps, str(tri["rows"]) if not tri["match"] else ""])
			t.check(tri["board_untouched"], "朝向 %d 转 %d：原棋盘不动" % [start, steps])
			t.eq(tri["fallen"], [], "朝向 %d 转 %d：内容物不脱落" % [start, steps])
	var neg := _synth_board(3)
	var first: ItemInstance = neg["items"][0]
	var lk := Mod337Local.look(neg["bag"], first)
	t.eq(int(lk["orig"]["rot"]), posmod(first.rotation - 3, 4), "包朝向 3：本地相对转角 = 内容物朝向 − 3 折回 0..3（%d）" % first.rotation)
	var rels := {}
	for st2 in [_synth_board(0), _synth_board(1), _synth_board(2), neg]:
		for it in st2["items"]:
			rels[int(Mod337Local.look(st2["bag"], it)["orig"]["rot"])] = true
	t.check(rels.size() >= 3, "合成里出现的相对朝向 %s" % str(rels.keys()))
	t.check(lk["same"] and lk["shape_ok"] and lk["inside"], "负转角：本地格在包原始轮廓里")


static func run_edges_and_blocked(t: TestCase) -> void:
	t.begin("MOD-337 偏移：挪到贴左上 / 右下边照样一致；出界或压到别的包 = 数学可变换但放不下，副本不改，原棋盘不动")
	var st := _synth_board(0)
	var b: GridInventory = st["board"]
	var bag: ItemInstance = st["bag"]
	var tl := Mod337Local.trial(b, st["db"], bag.uid, 1, Vector2i(0, 0))
	t.check(tl["fit"] and tl["match"], "贴左上：一致")
	var sz: Vector2i = bag.def.shape.size_rotated(1)
	var br := Mod337Local.trial(b, st["db"], bag.uid, 1, Vector2i(9, 9) - sz)
	t.check(br["fit"] and br["match"], "贴右下：一致")
	var out := Mod337Local.trial(b, st["db"], bag.uid, 1, Vector2i(9, 9) - sz + Vector2i(1, 0))
	t.check(out["math_ok"], "出界一格：数学照样可变换")
	t.check(not out["fit"] and not out["attached"], "出界一格：放不下")
	t.check(out["board_untouched"], "放不下：原棋盘不动")
	var neg := Mod337Local.plan_turn(b, bag.uid, 1, Vector2i(-1, 0))
	t.check(neg["math_ok"], "负坐标落点：数学可变换（坐标里有负数）")
	t.check((neg["rows"][0]["to"]["origin"] as Vector2i).x < 3, "落点跟着左移 %s" % str(neg["rows"][0]["to"]["origin"]))


static func run_spin_and_reload(t: TestCase) -> void:
	t.begin("MOD-337 四次旋转回原位：每一步副本实转都与推算一致，第四次按 UID 朝向、左上角、格集合回到原样；存读后不变")
	for start in 4:
		var st := _synth_board(start)
		var sp := Mod337Local.spin_round(st["board"], st["db"], (st["bag"] as ItemInstance).uid)
		t.eq(int(sp["stuck_at"]), 0, "朝向 %d：四步都转得动" % start)
		t.check(sp["back"], "朝向 %d：转一圈回原位" % start)
		var all_ok := true
		for s in sp["steps"]:
			all_ok = all_ok and s["match"] and s["math_ok"]
		t.check(all_ok, "朝向 %d：每一步一致" % start)
		t.check(Mod337Local.reload_same(st["board"], st["db"]), "朝向 %d：存读后按 UID 不变" % start)


static func run_real_bag(t: TestCase) -> void:
	t.begin("MOD-337 实包：麻袋 2×3 装满鹿角（L，朝向 0）与砍刀（L，朝向 2），四向转、四次回原位、存读；实包都是矩形（异形只在合成里）")
	var st := _real()
	t.check(st["ok"], "鹿角、复合弓放进麻袋")
	if not st["ok"]:
		return
	var b: GridInventory = st["board"]
	var bag: ItemInstance = st["bag"]
	for steps in [1, 2, 3, -1]:
		var tri := Mod337Local.trial(b, st["db"], bag.uid, steps)
		t.check(tri["math_ok"] and tri["match"] and tri["board_untouched"], "转 %d：一致、原棋盘不动" % steps)
	var sp := Mod337Local.spin_round(b, st["db"], bag.uid)
	t.check(sp["back"], "四次回原位")
	t.check(Mod337Local.reload_same(b, st["db"]), "存读按 UID 不变")
	var cl: ItemInstance = st["items"][1]
	var lk := Mod337Local.look(bag, cl)
	t.eq([lk["orig"]["origin"], lk["orig"]["rot"]], [Vector2i(0, 1), 2], "砍刀本地左上角 (0,1)、相对朝向 2")
	var full := Mod337Local.trial(b, st["db"], bag.uid, 1, Vector2i(5, 3))
	t.check(full["fit"] and full["match"], "装满的包挪到右下贴边转 1：一致")
	var rect := 0
	var db: ItemDatabase = st["db"]
	for id in db.all_ids():
		var d := db.get_def(id)
		if d.is_bag:
			var sz := d.shape.size_rotated(0)
			rect += int(d.shape.cells.size() == sz.x * sz.y)
	t.check(rect > 10, "实包 %d 个都是矩形" % rect)
