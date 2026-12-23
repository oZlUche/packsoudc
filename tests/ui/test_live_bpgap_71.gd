## LIVE-BPGAP-71：从出征背包（BagWindow 的「试摆」入口）打开试摆窗，不加任何启动参数就有缺件追踪。
## 记布局 → 一件离开背包 → 重开看到缺哪件、补在哪 → 找到同款亲手补上并确认；取消不改真实背包
extends RefCounted

const B := preload("res://tests/run/test_blueprint.gd")


static func _open(bag: BagWindow, s: RunState) -> Window:
	bag._open_trial(s)
	return bag.get_child(-1) as Window


static func _shut(w: Window) -> void:
	w._close()
	if is_instance_valid(w):
		w.free()


static func frame_live_gap(t: TestCase, root: Window) -> void:
	t.begin("LIVE-BPGAP-71 · 出征背包打开试摆即可追踪缺件并亲手补位")
	t.check(not OS.get_cmdline_user_args().has("--bp-gap-71"), "没有候选启动参数")
	var c := B.Base._content()
	var s := B.Preview._run(c, 5)
	t.check(s.pick_spawn(s.map.entry_ids[0]), "出生")
	s.board.clear()
	B.Bags._put(s.board, c.items, &"bag_leather", Vector2i.ZERO)
	var old := B.Bags._put(s.board, c.items, &"salve", Vector2i.ZERO)
	var other := B.Bags._put(s.board, c.items, &"salve", Vector2i.RIGHT)
	var odd := B.Bags._put(s.board, c.items, &"antler", Vector2i.ONE, 1)
	var bag := BagWindow.new()
	bag.setup_bag(s, UiPalette.cjk_font(), func(): pass)
	root.add_child(bag)

	var w := _open(bag, s)
	t.check(w._gap_list != null and w._gap_mode != null, "缺件追踪控件默认就有")
	t.check(w._gap_mode.disabled, "没记布局时同款开关不可用")
	t.eq(w._gap_note.text, w._bp("请先记住布局。", "Remember a layout first."), "没记布局时提示先记")
	t.check(B._press(w, "记布局"), "记布局")
	t.eq(w._rows.size(), 4, "四格都在追踪表里")
	t.check(w._rows.all(func(row): return row.status == "placed"), "刚记时全部已就位")
	_shut(w)

	var ground := LootPacker.board_of([] as Array[StringName], Vector2i(5, 5), c.items)
	t.check(InventoryService.transfer_auto(s.board, old.uid, ground), "伤药 1 离开背包")
	w = _open(bag, s)
	var miss := -1
	for i in w._rows.size():
		if w._rows[i].status == "missing":
			miss = i
	t.check(miss >= 0, "重开就看到缺件")
	t.eq(w._rows[miss].kind, &"salve", "缺的是伤药")
	t.eq(w._rows[miss].at, Vector2i.ZERO, "缺在原格")
	t.eq(w._gap_list.selected, miss, "默认选中缺位")
	t.check(w._gap_list.get_item_text(miss).contains(Names.of(old.def)), "列表写出缺哪件")
	t.check(w._gap_note.text.contains("1"), "提示此款缺 1 件")
	w._gap_list.item_selected.emit(miss)
	t.eq(Dictionary(s.get_meta(&"bp_gap_71", {})).get("uid", 0), old.uid, "选中的缺位跟着本局")
	_shut(w)

	var fresh := ItemInstance.create(old.def)
	fresh.set_quality(2)
	t.check(s.storage.admit(fresh), "找到同款")
	var before := RunSave.to_text(s)
	w = _open(bag, s)
	t.eq(w._gap_list.selected, miss, "重开仍选着那个缺位")
	w._gap_mode.button_pressed = true
	t.eq(w._rows[miss].status, "ready", "允许同款后可补")
	t.eq(w._rows[miss].actual, fresh.uid, "可补的是刚找到的那件")
	var pos: Vector2 = w.grid.global_position + w.grid.cell_origin_px(Vector2i.ZERO) + Vector2.ONE * 10
	w._pick(fresh.uid)
	w._drop(pos)
	t.eq(w._rows[miss].status, "placed", "亲手摆到虚影处后已就位")
	_shut(w)
	t.eq(RunSave.to_text(s), before, "取消不改真实背包")
	t.check(s.storage.has_item(fresh.uid) and not s.board.has_item(fresh.uid), "取消后同款仍在原处")

	w = _open(bag, s)
	w._gap_mode.button_pressed = true
	w._pick(fresh.uid)
	w._drop(pos)
	w._undo()
	t.eq(w._rows[miss].status, "ready", "撤销回到可补")
	w._pick(fresh.uid)
	w._drop(pos)
	t.check(B._press(w, UiText.t("trial.apply")), "确认")
	t.check(s.board.get_item(fresh.uid) == fresh, "同款进了背包原格")
	t.eq(fresh.quality(), 2, "品质不变")
	t.check(not s.storage.has_item(fresh.uid), "不重复持有")
	t.check(s.board.has_item(other.uid) and s.board.get_item(odd.uid) == odd and odd.rotation == 1, "其余物品和旋转不变")
	t.check(ground.has_item(old.uid), "离开的那件还在原处")
	if is_instance_valid(w):
		_shut(w)
	w = _open(bag, s)
	t.check(w._rows.all(func(row): return row.status == "placed"), "确认后再开全部已就位")
	t.check(B._press(w, "记布局"), "重记布局")
	t.check(not s.has_meta(&"bp_gap_71"), "重记清除缺位标记")
	_shut(w)
	bag.free()
	s.dispose()
