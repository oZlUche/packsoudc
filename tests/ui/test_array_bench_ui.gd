## BENCH-01：试阵台那一页和出征页的【试阵台那套】（单环节：直接开营地和出征页，不走一局）
extends RefCounted

const Base := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "array_bench_ui"
const SLOTS := "user://test_array_bench_slots"


static func _game(root: Window) -> Node:
	var game := Base._game(root, PREFIX, true)
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.slots = SaveSlots.new(SLOTS)
	f.slot = 1
	f.meta.commissions.rep["society"] = 50
	f.meta.gallery.wins = {"butcher": 1, "raider": 1}
	return game


static func _own(f: GameFlow, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id))
	inst.uid = f.meta.allocate_uid()
	f.meta.warehouse.try_add(inst, true)
	return inst


static func _on(p: Node, side: int, uid: int) -> bool:
	p.choose_side(side)
	return p.quick_move(p.stocks[side].view, uid)


static func frame_page(t: TestCase, root: Window) -> void:
	t.begin("BENCH-01 · 试阵台页：摆两套、打、看结果、存预设；出征页一键摆上；离开不留回放")
	var game := _game(root)
	var f: GameFlow = game.flow
	var had := f.meta.warehouse.item_count()
	var sword := _own(f, &"shortsword")
	var stone := _own(f, &"whetstone")
	var bow := _own(f, &"shortbow")
	f.meta.commissions.rep["society"] = 49
	f._go(GameFlow.Screen.META)
	var meta = game.base()
	t.check(not meta._sub_listed("bench"), "49 声望：没有这一页")
	f.meta.commissions.rep["society"] = 50
	meta.show_tab("bench")
	var p = meta.bench_panel()
	t.check(p != null and p.is_visible_in_tree(), "50 声望：有")
	if p == null:
		game.queue_free()
		return
	p.go()
	t.check(p.bench.results[0].is_empty(), "没摆东西不打")
	t.check(_on(p, 0, sword.uid) and _on(p, 0, stone.uid) and _on(p, 1, bow.uid), "双击摆上")
	t.check(p.stocks[1].visible and not p.stocks[0].visible, "右边是正在摆的那一套的")
	t.check(not p._drop_ok(p.bench.stocks[1].get_item(sword.uid), p.bench.boards[0]), "B 的东西放不进 A")
	t.check(not p._drop_ok(p.bench.stocks[1].get_item(sword.uid), f.meta.warehouse.page(0)), "也放不回真的仓库")
	t.eq(f.meta.warehouse.item_count(), had + 3, "仓库一件没动")
	p.go()
	for i in 2:
		t.check(p.bench.fresh(i) and p._lines[i].get_child_count() >= 3, "%d：结果写出来了" % i)
		t.eq(RunReplays.list(f.bench_dir(i)).size(), 1, "%d：一场回放" % i)
	p.save_side(0)
	var rows: Array = p.bench.rows(0)
	t.eq(MetaState._bench_carry_of(f.meta.to_dict()["bench_carry"])["rows"], rows, "存好了")
	p.quick_move(p.views[0], stone.uid)
	p._sync()
	t.eq(p._lines[0].get_child_count(), 0, "改了摆法，旧结果收起")
	var who: StringName = p.bench.character.id
	f._go(GameFlow.Screen.SETUP)
	meta.free()
	t.check(not DirAccess.dir_exists_absolute(f.bench_dir(0)), "离开：回放清掉")
	var s = game.base()
	t.check(s.find_child("BenchCarryButton", true, false) != null, "出征页有这一键")
	t.eq(s.lay_bench(), 0, "一件不少")
	t.eq(s.character().id, who, "换成那个角色")
	for row: Dictionary in rows:
		var got: ItemInstance = s.board.get_item(int(row["uid"]))
		if got != null:
			t.eq([got.origin.x, got.origin.y, got.rotation], row["origin"] + [row["rot"]], "%s 在原位" % row["id"])
		else:
			t.check(f.items.get_def(StringName(row["id"])).is_bag, "%s 摆上了" % row["id"])
	t.eq(f.meta.warehouse.item_count(), had + 1, "只剩弓在仓库")
	t.eq(s.lay_bench(), 0, "再点一次也一样")
	t.eq(f.meta.warehouse.item_count(), had + 1, "没有多出来")
	game.queue_free()
	Base.Support.cleanup(PREFIX)
