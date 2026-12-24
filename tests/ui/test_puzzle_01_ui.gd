## PUZZLE-01 小题册那一页：直接开营地，不走一局
extends RefCounted

const B := preload("res://tests/ui/test_array_bench_ui.gd")
const Base := preload("res://tests/ui/test_setup_180.gd")


static func _open(game: Node) -> Node:
	(game.flow as GameFlow)._go(GameFlow.Screen.META)
	game.base().show_tab("puzzles")
	return game.base().puzzle_panel()


## 双击把样品一件件摆上去是自动找位置，这里直接按答案摆
static func _solve(p: Node, id: String, key: String = "answer") -> void:
	p.choose(id)
	p._deal(BenchPuzzles.find(id)[key])
	p.go()


static func frame_page(t: TestCase, root: Window) -> void:
	t.begin("PUZZLE-01 · 小题册：没到 50 声望也有；打输不扣什么、马上再来；做成记星；样品带不走")
	var game := B._game(root)
	var f: GameFlow = game.flow
	f.meta.commissions.rep["society"] = 0
	var p := _open(game)
	t.check(p != null and p.is_visible_in_tree(), "开着")
	if p == null:
		game.queue_free()
		return
	t.check(game.base()._sub_listed("puzzles") and not game.base()._sub_listed("bench"), "试阵台那一页照旧要 50 声望")
	t.eq(p.puzzle["id"], "near_1", "翻到第一道没做成的")
	t.check(p._book.find_child("hold", true, false).find_child("Locked", true, false) != null, "后两组还没翻开")
	p.choose("hold_1")
	t.eq(p.puzzle["id"], "near_1", "没翻开的点不进")
	var had := f.meta.warehouse.to_dict()
	var funds := f.meta.funds
	t.check(p.go_btn.disabled, "什么都没摆：开打是灰的")
	var sword: ItemInstance = p.tray.items()[0]
	t.check(p.quick_move(p.tray_view, sword.uid) and p.board.has_item(sword.uid), "双击摆上")
	t.check(p.quick_move(p.board_view, sword.uid) and p.tray.has_item(sword.uid), "再双击拿下来")
	t.check(not p.drag.drop_filter.call(sword, f.meta.warehouse.page(0)), "拖不进仓库")
	_solve(p, "near_1", "trap")
	t.check(not p.last["ok"] and p._lines.get_child_count() == 1, "看着对的那种：没成")
	t.eq(BenchPuzzles.stars(f.meta, "near_1"), 0, "没有星")
	t.eq(RunReplays.list(f.puzzle_dir()).size(), 1, "有战记可看")
	t.check(not p.go_btn.disabled, "马上再来")
	_solve(p, "near_1")
	t.eq(BenchPuzzles.stars(f.meta, "near_1"), 2, "做成了，两颗星")
	t.eq(f.meta.warehouse.to_dict(), had, "仓库一件没动")
	t.eq(f.meta.funds, funds, "钱也没动")
	var dir := f.puzzle_dir()
	game.base().free()
	t.check(not DirAccess.dir_exists_absolute(dir), "离开：回放清掉")
	game.queue_free()
	Base.Support.cleanup(B.PREFIX)


static func frame_keep(t: TestCase, root: Window) -> void:
	t.begin("PUZZLE-01 · 摆到一半离开，再来还在；换一道再换回来也在；清空就空了")
	var game := B._game(root)
	var f: GameFlow = game.flow
	var p := _open(game)
	p.choose("near_4")
	p._deal(BenchPuzzles.find("near_4")["trap"])
	p._touch()
	var rows := BenchPuzzles.rows_of(p.board)
	p.choose("near_5")
	t.eq(BenchPuzzles.used(p.board), 0, "另一道是空的")
	p.choose("near_4")
	t.eq(BenchPuzzles.rows_of(p.board), rows, "换回来还在")
	t.eq(p.tray.items().size() + p.board.items().size(), 4, "样品不多不少")
	game.base().free()
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(f.meta_path))
	t.eq(BenchPuzzles.from_save((saved as Dictionary).get("puzzles") if saved is Dictionary else null).get("laid", {}).get("near_4"), rows, "离开那一下就写进存档了")
	p = _open(game)
	p.choose("near_4")
	t.eq(BenchPuzzles.rows_of(p.board), rows, "重新翻开还在")
	p.clear()
	t.eq(BenchPuzzles.kept(f.meta, "near_4"), [], "清空")
	t.eq(p.tray.items().size(), 4, "都回样品盘")
	game.queue_free()
	Base.Support.cleanup(B.PREFIX)


static func frame_gift(t: TestCase, root: Window) -> void:
	t.begin("PUZZLE-01 · 做完一组弹「获得」、东西进仓库，只一次；二十道做完木桩戴帽，试阵台那边也看得见")
	var game := B._game(root)
	var f: GameFlow = game.flow
	f.meta.core_kills = {"desert": {"butcher": 1}}
	var p := _open(game)
	var meta = game.base()
	var had := f.meta.warehouse.item_count()
	for one: Dictionary in BenchPuzzles.in_group("near"):
		t.check(meta._camp_gift_popup == null, "还没做完不弹")
		_solve(p, one["id"])
	t.check(meta._camp_gift_popup != null, "弹出来了")
	t.eq(f.meta.warehouse.item_count(), had + 1, "多了一件")
	meta.close_camp_gift()
	_solve(p, "near_5")
	t.check(meta._camp_gift_popup == null and f.meta.warehouse.item_count() == had + 1, "重做不再给")
	t.check(not (p._foe_host.get_node("BenchDummy") as BenchDummy).hat, "还没戴帽")
	for one: Dictionary in BenchPuzzles.all():
		_solve(p, one["id"])
	meta.close_camp_gift()
	t.check((p._foe_host.get_node("BenchDummy") as BenchDummy).hat, "戴上了")
	t.eq(f.meta.warehouse.item_count(), had + 4, "一共四件")
	meta.show_tab("bench")
	t.check(meta.bench_panel()._head.has_node("BenchDummy"), "试阵台那边也有")
	game.queue_free()
	Base.Support.cleanup(B.PREFIX)
