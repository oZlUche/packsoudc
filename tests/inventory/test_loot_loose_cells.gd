## 作者 12-10「拾取不能把东西扔在空格子里单独拿包」：掉了包的尸体容器（棋盘模式）空格也能直接放东西 ——
## 包上的东西挪到空格，包就能单独拿走；玩家自己的背包不变（没包的格子照旧 = 地上，见 test_bagless_cell_drop）
extends RefCounted


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 5x3 的尸体：皮包在 (0,0)（3x3），匕首摆在包上
static func _corpse(db: ItemDatabase) -> GridInventory:
	var content := {"enemy": "raider", "strength": 0, "board": [5, 3],
		"items": [{"id": "bag_leather", "at": [0, 0], "rot": 0}, {"id": "knife", "at": [0, 0], "rot": 0}]}
	var rolled := {"dropped": [&"bag_leather", &"knife"] as Array[StringName], "treasure": [] as Array[StringName]}
	return DropResolver.corpse_of(content, rolled, db)


static func _find(inv: GridInventory, id: StringName) -> ItemInstance:
	for inst in inv.items():
		if (inst as ItemInstance).def.id == id:
			return inst
	return null


static func run_core_loose_cells(t: TestCase) -> void:
	t.begin("12-10 · 尸体容器：没包的空格也能放；放在空格的不算包里，包拿走它留下；存档读回原位")
	var db := _db()
	var corpse := _corpse(db)
	t.check(corpse.requires_bag and corpse.loose_cells, "掉了包：棋盘模式 + 空格能放")
	var bag := _find(corpse, &"bag_leather")
	var knife := _find(corpse, &"knife")
	t.check(bag != null and knife != null, "包和匕首都在")
	if bag == null or knife == null:
		return
	t.check(corpse.is_covered(Vector2i(4, 0)), "(4,0) 没包也算能放")
	corpse.remove(knife.uid)
	t.check(corpse.place(knife, Vector2i(4, 0), 0), "匕首挪到包外的空格")
	t.check(corpse.contents_of(bag.uid).is_empty(), "包上空了")
	var saved := corpse.to_dict()
	t.check(bool(saved.get("loose_cells", false)), "存档记下开关")
	var back := GridInventory.from_dict(saved, db)
	var k2 := _find(back, &"knife")
	t.check(back.loose_cells and k2 != null and k2.origin == Vector2i(4, 0), "读回来：匕首还在空格 (4,0)")
	t.check(corpse.remove(bag.uid) != null, "包单独拿走")
	t.check(corpse.has_item(knife.uid) and corpse.get_item(knife.uid).origin == Vector2i(4, 0), "匕首留在容器里")
	# 玩家的背包不开这个开关
	var board := GridInventory.new(Vector2i(6, 6), 1, true)
	t.check(not board.loose_cells and not board.is_covered(Vector2i(0, 0)), "玩家背包：没包的格子照旧不能放")
	t.check(not GridInventory.from_dict(board.to_dict(), db).loose_cells and not board.to_dict().has("loose_cells"), "别的容器存档字节不变")


static func frame_drag_to_empty_cell_then_take_bag(t: TestCase, root: Window) -> void:
	t.begin("12-10 · 战利品屏：包上的东西拖到容器空格就留在容器里；再拿包只拿走包")
	var db := _db()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var f := GameFlow.new(db, enemies, sets, MetaState.new())
	f.chapters = [chapter] as Array[ChapterDef]
	var run: RunState = null
	var seed_ := 1
	while run == null and seed_ < 30:
		run = RunState.start(chapter, seed_, db, enemies, sets, [&"bag_leather"] as Array[StringName])
		seed_ += 1
	t.not_null(run, "开得了局")
	if run == null:
		return
	f.run = run
	var corpse := _corpse(db)
	var bag := _find(corpse, &"bag_leather")
	var knife := _find(corpse, &"knife")
	var screen = load("res://ui/game/container_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.LOOT
	root.add_child(screen)
	screen.open({"container": corpse})
	var view: LootView = screen.loot_view()
	view.reveal_all()
	var drag: DragLayer = screen._drag
	view.grab_requested.emit(view, knife.uid, view.cell_origin_px(knife.origin) + Vector2(10, 10))
	t.check(drag.is_dragging(), "拿起匕首")
	var at := view.global_position + view.cell_origin_px(Vector2i(4, 0)) + Vector2(10, 10)
	t.check(not drag.bagless_cell_at(at), "容器的空格不算地上")
	t.check(drag.drop_at(at), "放下")
	t.check(corpse.has_item(knife.uid) and not run.storage.has_item(knife.uid), "匕首留在容器里，没掉到地上")
	t.eq(corpse.get_item(knife.uid).origin, Vector2i(4, 0), "落在放手的那格")
	screen.quick_take(bag.uid)
	t.check(not corpse.has_item(bag.uid), "包被拿走")
	t.check(corpse.has_item(knife.uid), "匕首没跟着包走")
	screen.queue_free()
