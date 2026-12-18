## MOD-330 缺格棋盘边框与对角接触校验（[Mod330Contour] [Mod330Config] [Mod330Run]）：合成单格、长条、内孔、凹口、两种对角相接、外沿缺格，
## 原 BoardContour.pieces 与独立还原逐件对照，列首个错位顶点和拼件；盘外不取格、负坐标外框、缩放后接缝、重复计算稳定；
## 实盘（三名角色与带缺格的探针）照 shape_board 挖格后框认的格 = 能放的格，导入器对角报错条数 = pinch_points。
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")


## 用缺格列表造「可用格」判断
static func _usable(missing: Array) -> Callable:
	var m := {}
	for c in missing:
		m[c] = true
	return func(c: Vector2i) -> bool: return not m.has(c)


static func _cases() -> Dictionary:
	return {
		"单格 1×1": [Vector2i(1, 1), []],
		"横长条 5×1": [Vector2i(5, 1), []],
		"竖长条 1×5": [Vector2i(1, 5), []],
		"整块 4×3": [Vector2i(4, 3), []],
		"内孔 3×3 缺正中": [Vector2i(3, 3), [Vector2i(1, 1)]],
		"凹口 3×3 缺上沿中间": [Vector2i(3, 3), [Vector2i(1, 0)]],
		"外沿缺格 4×4 缺四角": [Vector2i(4, 4), [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)]],
		"对角 A 2×2 只剩左上右下": [Vector2i(2, 2), [Vector2i(1, 0), Vector2i(0, 1)]],
		"对角 B 2×2 只剩右上左下": [Vector2i(2, 2), [Vector2i(0, 0), Vector2i(1, 1)]],
		"对角 C 3×3 缺 (1,1)(2,2)": [Vector2i(3, 3), [Vector2i(1, 1), Vector2i(2, 2)]],
		"探针 7×7 四角加正中": [Vector2i(7, 7), [Vector2i(0, 0), Vector2i(6, 0), Vector2i(0, 6), Vector2i(6, 6), Vector2i(3, 3)]],
	}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-330 开关：缺省开；false 停明细；非布尔只停这一项（invalid）；未知键原样留；存读来回")
	t.eq(Mod330Config.from({}).why(), "", "缺省开")
	t.eq(Mod330Config.from({"board.contour_detail": false}).why(), "off", "关")
	t.eq(Mod330Config.from({"board.contour_detail": 1}).why(), "invalid", "写成 1 = invalid")
	t.eq(Mod330Config.from(null).why(), "", "不是字典当空")
	var c := Mod330Config.from({"board.contour_detail": false, "x.y": 3})
	t.eq(c.unknown, {"x.y": 3}, "未知键留着")
	t.eq(Mod330Run.restore(Mod330Run.save(c)).to_dict(), c.to_dict(), "存读来回")
	t.eq(Mod330Run.restore({}).why(), "", "旧档没有这一项 = 缺省开")
	t.eq(Mod330Run.restore({"mod330": 5}).why(), "", "坏的一项 = 缺省开")
	t.check(Mod330Run.HOST_POINTS.size() >= 4, "宿主接点列了")


static func run_synthetic(t: TestCase) -> void:
	t.begin("MOD-330 合成盘：原拼件 = 独立还原（多重集逐件比），对角相接顶点一致，顺序直边 → 凹角 → 凸角，重复两次一样，盘外不取格")
	var cases := _cases()
	for name in cases:
		var size: Vector2i = cases[name][0]
		var r := Mod330Contour.check(size, _usable(cases[name][1]))
		t.check(r["same"], "%s：拼件一致（首个错位：%s）" % [name, r["first"]])
		t.check(r["pinch_same"], "%s：对角顶点一致 %s" % [name, str(r["pinch"])])
		t.check(r["order_ok"], "%s：顺序直边 → 凹角 → 凸角" % name)
		t.check(r["stable"], "%s：算两次一样" % name)
		t.eq((r["asked_out"] as Array).size(), 0, "%s：不到盘外取格" % name)


static func run_counts(t: TestCase) -> void:
	t.begin("MOD-330 合成盘的件数与外框：单格 4 边 4 凸；内孔多 4 边 4 凹；凹口 2 凹 2 凸（缺格两侧顶点各只剩一格）；对角两格出 1 个顶点、2 个压格的凸角；左上可用时外框从 (-20,-20) 起")
	var cases := _cases()
	var want := {
		"单格 1×1": {"edge": 4, "inner": 0, "outer": 4},
		"横长条 5×1": {"edge": 12, "inner": 0, "outer": 4},
		"整块 4×3": {"edge": 14, "inner": 0, "outer": 4},
		"内孔 3×3 缺正中": {"edge": 16, "inner": 4, "outer": 4},
		"凹口 3×3 缺上沿中间": {"edge": 14, "inner": 2, "outer": 6},
		"外沿缺格 4×4 缺四角": {"edge": 16, "inner": 4, "outer": 8},
		"对角 A 2×2 只剩左上右下": {"edge": 8, "inner": 0, "outer": 8},
		"探针 7×7 四角加正中": {"edge": 32, "inner": 8, "outer": 8},
	}
	for name in want:
		var r := Mod330Contour.check(cases[name][0], _usable(cases[name][1]))
		t.eq(r["counts"], want[name], "%s：件数" % name)
	var single := Mod330Contour.check(Vector2i(1, 1), _usable([]))
	t.eq(single["bounds"], [Vector2(-20, -20), Vector2(80, 80)], "单格外框负坐标起，四边各出 20")
	var notch := Mod330Contour.check(Vector2i(4, 4), _usable([Vector2i(0, 0)]))
	t.eq((notch["bounds"] as Array)[0], Vector2(-20, -20), "左上缺格时外框仍从 (-20,-20) 起（旁边两格的边伸出去）")
	for name in ["对角 A 2×2 只剩左上右下", "对角 B 2×2 只剩右上左下", "对角 C 3×3 缺 (1,1)(2,2)"]:
		var r := Mod330Contour.check(cases[name][0], _usable(cases[name][1]))
		t.eq((r["pinch"] as Array).size(), 1, "%s：一个对角顶点" % name)
		t.eq((r["overlap"] as Array).size(), 2, "%s：两个凸角压到可用格（%s）—— 导入器拦的就是这个" % [name, str(r["overlap"])])
	for name in ["单格 1×1", "内孔 3×3 缺正中", "凹口 3×3 缺上沿中间", "外沿缺格 4×4 缺四角", "探针 7×7 四角加正中"]:
		var r := Mod330Contour.check(cases[name][0], _usable(cases[name][1]))
		t.eq((r["overlap"] as Array).size(), 0, "%s：没有拼件压到可用格" % name)
		t.eq((r["pinch"] as Array).size(), 0, "%s：没有对角顶点" % name)
	var probe := Mod330Contour.check(Vector2i(7, 7), _usable(cases["探针 7×7 四角加正中"][1]))
	var has_inner := false
	for k in probe["vertices"]:
		has_inner = has_inner or (k == Vector2i(1, 1) and probe["vertices"][k]["kind"] == "inner")
	t.check(has_inner, "探针 (1,1) 顶点是凹角（左上缺格那一角）")


static func run_mismatch_report(t: TestCase) -> void:
	t.begin("MOD-330 错位能报出来：把还原里的一件挪 1 像素，对照能指出首个错位顶点和拼件")
	var size := Vector2i(3, 3)
	var cells := Mod330Contour.snapshot(size, _usable([Vector2i(1, 1)]))
	var mine: Array = Mod330Contour.rebuild(size, cells)["pieces"]
	t.eq(mine.size(), BoardContour.pieces(size, _usable([Vector2i(1, 1)])).size(), "还原件数 = 原件数")
	var moved: Dictionary = (mine[0] as Dictionary).duplicate()
	moved["rect"] = Rect2((moved["rect"] as Rect2).position + Vector2(1, 0), (moved["rect"] as Rect2).size)
	t.ne(Mod330Contour._key(moved), Mod330Contour._key(mine[0]), "挪过的一件键不同")
	var v: Dictionary = Mod330Contour.rebuild(size, cells)["vertices"]
	t.eq(v[Vector2i(1, 1)]["kind"], "inner", "内孔左上顶点是凹角")
	t.eq(v[Vector2i(0, 0)]["kind"], "outer", "外框左上顶点是凸角")
	t.eq(v[Vector2i(1, 0)]["kind"], "straight", "上沿中间顶点是直边")


static func run_seams(t: TestCase) -> void:
	t.begin("MOD-330 缩放后接缝：照界面 k = cell / 60 缩放平移原拼件，与按 k 直接还原逐件比，最大坐标差 < 0.001，没有对不上的件")
	var cases := _cases()
	for name in ["单格 1×1", "内孔 3×3 缺正中", "凹口 3×3 缺上沿中间", "外沿缺格 4×4 缺四角", "对角 A 2×2 只剩左上右下", "探针 7×7 四角加正中"]:
		for k in [0.5, 0.75, 4.0 / 3.0, 48.0 / 60.0]:
			var r := Mod330Contour.seams(cases[name][0], _usable(cases[name][1]), k, Vector2(6, 6))
			t.check(float(r["worst"]) < 0.001, "%s k=%.3f：最大差 %.5f" % [name, k, float(r["worst"])])
			t.eq(int(r["unmatched"]), 0, "%s k=%.3f：每件都对得上" % [name, k])


static func run_real_boards(t: TestCase) -> void:
	t.begin("MOD-330 实盘：三名角色与带缺格的探针照 shape_board 挖格，框认的格 = 能放的格，拼件一致，导入器对角报错条数 = 对角顶点数")
	var c := CS._content()
	var seen := 0
	for ch in c.characters:
		var r := Mod330Contour.board_cells(ch, c.items)
		seen += 1
		t.eq(int(r["frame_cells"]), int(r["placeable"]), "%s：框认的格 = 能放的格" % r["id"])
		t.check(r["check"]["same"], "%s：拼件一致（%s）" % [r["id"], r["check"]["first"]])
		t.eq(int(r["pinch_errors"]), (r["check"]["pinch"] as Array).size(), "%s：导入器对角报错 = 对角顶点" % r["id"])
	t.check(seen >= 3, "读到 %d 名角色" % seen)
	var base: CharacterDef = c.characters[0]
	var probe := base.duplicate(true) as CharacterDef
	probe.id = &"probe_330"
	probe.board_size = Vector2i(5, 4)
	probe.board_mask = [Vector2i(0, 0), Vector2i(4, 3), Vector2i(2, 1)] as Array[Vector2i]
	probe.fixed_items = [] as Array[FixedItem]
	var pr := Mod330Contour.board_cells(probe, c.items)
	t.eq(int(pr["frame_cells"]), 17, "探针 5×4 缺 3 格：17 格可用")
	t.eq(int(pr["placeable"]), 17, "探针：17 格能放")
	t.check(pr["check"]["same"], "探针：拼件一致（%s）" % pr["check"]["first"])
	t.eq(int(pr["pinch_errors"]), 0, "探针：没有对角报错")
	var bad := probe.duplicate(true) as CharacterDef
	bad.board_mask = [Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 1), Vector2i(4, 0)] as Array[Vector2i]
	var br := Mod330Contour.board_cells(bad, c.items)
	t.eq((br["check"]["pinch"] as Array).size(), 3, "对角探针：(2,2)(3,2)(4,1) 三个对角顶点 %s" % str(br["check"]["pinch"]))
	t.eq(int(br["pinch_errors"]), 3, "对角探针：导入器报 3 条")
	t.check(br["check"]["same"], "对角探针：拼件仍逐件一致（%s）" % br["check"]["first"])
