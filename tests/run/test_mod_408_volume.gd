## MOD-408：物品逐朝向实占格、外接矩形、体积档与称呼，对照 ItemVolume / ItemShape 缓存；体积筛选与按下限写的称呼
extends RefCounted

const X := preload("res://core/run/mod_408/mod408_volume.gd")


static func _def(rows: Array, id: String = "mod408_t") -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.shape = ItemShape.from_ascii(rows)
	return d


static func _line(n: int) -> ItemDef:
	return _def(["1".repeat(n)], "mod408_line%d" % n)


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原格数照出；未知键留；存读回")
	var d := _line(3)
	t.eq(String(X.look(d)["why"]), "", "缺省开")
	var off := X.look(d, {"items.volume_detail": false})
	t.check(off["why"] == "off" and int(off["cells"]) == 3 and not off.has("rots"), "关：原格数照出")
	t.eq(String(X.look(d, {"items.volume_detail": "yes"})["why"]), "invalid", "非布尔")
	var c := Mod408Config.from({"items.volume_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod408Run.restore(JSON.parse_string(JSON.stringify(Mod408Run.save(c)))).why(), "off", "存读回")


static func run_shapes(t: TestCase) -> void:
	t.begin("有孔、细长、旋转、同外框不同格数：独立占格 / 外框与原缓存一致，换向不改源形状")
	var ring := _def(["111", "101", "111"], "mod408_ring")
	var r := X.row(ring)
	t.check(int(r["real"]) == 8 and int(r["host_cells"]) == 8 and int(r["grade"]) == 2, "有孔：8 格、中档")
	t.eq(r["rots"][0]["bbox"], Vector2i(3, 3), "有孔外框 3x3")
	var thin := X.row(_line(6))
	t.eq([thin["rots"][0]["bbox"], thin["rots"][1]["bbox"]], [Vector2i(6, 1), Vector2i(1, 6)], "细长：横 6x1，转一次 1x6")
	t.check((thin["rots"] as Array).all(func(x): return x["bbox"] == x["host_bbox"] and bool(x["same_cells"])), "细长：四向与原缓存同格")
	var ell := _def(["10", "10", "11"], "mod408_l")
	var e := X.row(ell)
	t.check(bool(e["rot_stable"]) and bool(e["src_kept"]), "L 形：四向格数不变、源形状原样")
	t.check((e["rots"] as Array).all(func(x): return bool(x["same_cells"])), "L 形：四向与原缓存同格")
	var full := X.row(_def(["111", "111", "111"], "mod408_full"))
	t.check(full["rots"][0]["bbox"] == r["rots"][0]["bbox"] and int(full["real"]) == 9 and int(full["grade"]) == 3 and int(r["grade"]) == 2,
		"同外框 3x3：满 9 格大档、空心 8 格中档")
	var src_before: Array = Array(ell.shape.cells).duplicate()
	for k in 4:
		ell.shape.cells_rotated(k)
		X.occupy(Array(ell.shape.cells), k)
	t.eq(Array(ell.shape.cells), src_before, "反复取朝向后源形状不变")


static func run_bounds(t: TestCase) -> void:
	t.begin("1 / 2 / 5 / 9 / 13 各边界两侧：独立分档与原分档一致")
	for n in [0, 1, 2, 4, 5, 8, 9, 12, 13, 14, 30]:
		var want := X.grade(n)
		t.eq(ItemVolume.grade_of_cells(n), want, "%d 格" % n)
	t.eq([X.grade(1), X.grade(2), X.grade(4), X.grade(5), X.grade(8), X.grade(9), X.grade(12), X.grade(13)], [0, 1, 1, 2, 2, 3, 3, 4], "档表")
	for n in [1, 2, 4, 5, 8, 9, 12, 13]:
		var r := X.row(_line(n))
		t.check(int(r["real"]) == n and int(r["host_grade"]) == X.grade(n), "一行 %d 格" % n)


static func run_empty(t: TestCase) -> void:
	t.begin("空定义与有效一格：没形状给 0 格却同落极小档，有效一格也是极小；名字两边一样")
	var none := ItemDef.new()
	none.id = &"mod408_none"
	none.shape = null
	var nr := X.row(none)
	t.check(not bool(nr["has_shape"]) and int(nr["host_cells"]) == 0 and int(nr["host_grade"]) == 0, "无形状：0 格、档 0")
	var one := X.row(_line(1))
	t.check(int(one["host_cells"]) == 1 and int(one["host_grade"]) == 0, "一格：档 0")
	t.eq(nr["names"], one["names"], "称呼相同（分不出空定义）")
	t.check(not FaithTags.item_matches(none, [] as Array[StringName], 1, -1) and FaithTags.item_matches(none, [] as Array[StringName], 0, 0),
		"筛选：下限 1 能筛掉空定义，恰好极小档却放它进来")
	var dup := _def(["1"], "mod408_dup")
	var cs: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 0), Vector2i(1, 0)]
	dup.shape.cells = cs
	var dr := X.row(dup)
	t.check(int(dr["real"]) == 2 and int(dr["host_cells"]) == 3 and int(dr["dup"]) == 1, "重复格：原样算 3，实占 2")
	t.check(int(dr["rots"][0]["host_listed"]) == 3 and bool(dr["rots"][0]["same_cells"]), "原缓存不去重（列 3 个、去重后同格）")


static func run_clamp(t: TestCase) -> void:
	t.begin("越界显示钳制与实际筛选：档 -1 / 5 显示成极小 / 极大，筛选 5 谁也不中，-1 等于不筛")
	var items := [_line(1), _line(3), _line(13)]
	var hi := X.clamp_case(5, items)
	var top := X.clamp_case(4, items)
	t.eq(hi["label"], top["label"], "档 5 显示同极大")
	t.check(int(hi["hits"]) == 0 and int(top["hits"]) == 1, "档 5 筛中 0，极大筛中 1")
	var lo := X.clamp_case(-1, items)
	t.eq(lo["label"], X.clamp_case(0, items)["label"], "档 -1 显示同极小")
	t.check(int(lo["hits"]) == 3 and int(X.clamp_case(0, items)["hits"]) == 1, "档 -1 = 不筛（3 件全中），极小只中 1")
	var keep := UiText.lang
	X.row(_line(2))
	t.eq(UiText.lang, keep, "取双语称呼后语言复原")


static func run_floor(t: TestCase) -> void:
	t.begin("按下限写的称呼：下限 5 正在中档起点；下限 7 也叫中，但 5、6 格的中档物件筛不进")
	var a := X.floor_label(5)
	t.check(bool(a["on_floor"]) and int(a["excluded_in_band"]) == 0, "下限 5")
	var b := X.floor_label(7)
	t.check(not bool(b["on_floor"]) and int(b["grade"]) == 2 and int(b["excluded_in_band"]) == 2 and b["label_zh"] == a["label_zh"], "下限 7 同叫中档")
	t.check(not FaithTags.item_matches(_line(6), [] as Array[StringName], 7, -1) and ItemVolume.grade_of_cells(6) == 2, "6 格是中档但下限 7 筛不进")
	t.check(bool(X.floor_label(0)["on_floor"]), "下限 0 不算错位")


static func run_real(t: TestCase) -> void:
	t.begin("真实物品表：逐件独立占格 / 外框 / 档位与原一致，无重复格，四向稳定")
	var db := ItemDatabase.new()
	db.load_dir()
	var s := X.scan(db)
	t.check(int(s["n"]) > 100, "物品数 %d" % int(s["n"]))
	t.eq(s["differ"], [], "独立与原一致")
	t.eq(s["dup"], [], "无重复格")
	t.eq(s["unstable"], [], "四向稳定、源不变")
	var total := 0
	for v in s["bands"]:
		total += int(v)
	t.eq(total, int(s["n"]), "五档合计 = 物品数")
