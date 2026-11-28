## 412（作者 11-28「高稀有度的道具应该有更大的范围」，确认台四点按推荐）：史诗 4 到 6 格、传说 8 格，形状按家族；每格给的不变
extends RefCounted


static func run_cells(t: TestCase) -> void:
	t.begin("412 · ① 八件史诗 / 传说的增益格数与形状")
	var db := ItemDatabase.new()
	db.load_dir()
	var want := {
		"molten_scale": [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)],
		"permafrost_marrow": [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)],
		"thunder_plume": [Vector2i(0, -1), Vector2i(0, -2), Vector2i(0, 2), Vector2i(0, 3)],
		"bonesplit_claw": [Vector2i(0, -1), Vector2i(0, 2), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(1, 1)],
		"undying_ember": [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)],
		"frigid_tear": [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)],
		"thunder_marrow": [Vector2i(0, -1), Vector2i(0, -2), Vector2i(0, 1), Vector2i(0, 2), Vector2i(-1, 0), Vector2i(-2, 0), Vector2i(1, 0), Vector2i(2, 0)],
		"unclotting_blood": [Vector2i(-1, 0), Vector2i(-2, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)],
	}
	for id in want:
		var d := db.get_def(StringName(id))
		var got: Array = d.adjacency.grant_cells.duplicate()
		var exp_: Array = (want[id] as Array).duplicate()
		got.sort()
		exp_.sort()
		t.eq(got, exp_, "%s：%d 格" % [id, exp_.size()])
	t.eq(db.get_def(&"fire_gland").adjacency.grant_cells.size(), 2, "稀有的火焰腺不动")
	t.eq(db.get_def(&"charm_brute").adjacency.grant_cells.size(), 4, "蛮神的护符不动")


static func run_lit(t: TestCase) -> void:
	t.begin("412 · ② 斜角、隔一格的增益格点得亮（每把武器一份，不因压住两格多给）")
	var db := ItemDatabase.new()
	db.load_dir()
	var board := GridInventory.new(Vector2i(7, 7), 1)
	var tear := ItemInstance.create(db.get_def(&"frigid_tear"))
	board.place(tear, Vector2i(3, 3), 0)
	var diag := ItemInstance.create(db.get_def(&"knife"))
	board.place(diag, Vector2i(5, 5), 0)     # (2, 2)：隔一格的斜角
	var side := ItemInstance.create(db.get_def(&"knife"))
	board.place(side, Vector2i(4, 2), 0)     # 压住 (1, -1)… 只算一份
	var spec := BattleCompiler.compile(board, CompileInput.new())
	t.check(spec.item_of(diag.uid).linked_uids.has(tear.uid), "隔一格斜角的匕首连上了")
	t.check(spec.item_of(side.uid).linked_uids.has(tear.uid), "贴着斜角的匕首连上了")
