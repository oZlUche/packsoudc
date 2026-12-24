extends RefCounted
## MAP07-A 界面：背包和战前准备能切三种船身，战前先看这一场真用的；盖着的那层拿得起真背包里的东西，放下后盖回去；顶栏读数写对。

const T := preload("res://tests/run/test_map07_hull.gd")
const PANEL := preload("res://ui/game/inventory_panel.gd")
const WIDGET := preload("res://ui/hud/widgets/hull_widget.gd")


static func frame_view(t: TestCase, root: Window) -> void:
	t.begin("MAP07-A · 背包页切换三种船身")
	var rs := T._start().run
	rs.board.clear()
	rs.board.place(ItemInstance.create(rs.items.get_def(&"bag_leather")), Vector2i.ZERO, 0)
	var blade := ItemInstance.create(rs.items.get_def(&"shortsword"))
	rs.board.place(blade, Vector2i(1, 0), 0)
	var panel := PANEL.new()
	root.add_child(panel)
	panel.setup(rs, UiPalette.cjk_font())
	panel.enable_hull(BoardSlide.FLAT)
	var v: HullView = panel.hull_view
	t.eq(v.shown_board(), null, "放平：看到的就是背包")
	var xs := []
	for low in HullView.LOWS:
		v.show_low(low)
		xs.append(v.shown_board().get_item(blade.uid).origin.x if v.shown_board() != null else blade.origin.x)
	t.eq(xs, [0, 1, 2], "左倾、放平、右倾各在哪一列")
	t.eq(blade.origin, Vector2i(1, 0), "真背包不动")
	var cell := panel.board_view.cell_px
	v._over.grab_requested.emit(v._over, blade.uid, Vector2(2.5, 1.5) * cell)
	t.check(panel.drag_layer().is_dragging() and not rs.board.has_item(blade.uid) and v.shown_board() == null, "在滑过的那层上拿起来：真背包里拿起，露出真背包")
	panel.drag_layer().cancel()
	t.check(rs.board.get_item(blade.uid) == blade and blade.origin == Vector2i(1, 0) and v.shown_board() != null, "放弃：回原位，盖回去")
	rs.board.remove(blade.uid)
	t.eq(v.shown_board().item_count(), 1, "背包变了，那层跟着变")
	panel.queue_free()
	var plain := PANEL.new()
	root.add_child(plain)
	rs.modules.erase(HullModule.ID)
	plain.setup(rs, UiPalette.cjk_font())
	plain.enable_hull(BoardSlide.FLAT)
	t.eq(plain.hull_view, null, "没有船身的图：没有这一行")
	plain.queue_free()
	T.S.cleanup(T.PREFIX)


static func frame_widget(t: TestCase, root: Window) -> void:
	t.begin("MAP07-A · 顶栏船身读数、点的悬浮窗")
	var rs := T._start().run
	var w := WIDGET.new()
	root.add_child(w)
	T._at(rs, 5)
	w.setup(rs, null)
	t.eq([w.text(), w._now.low, w._next[0].low, w._next[1].low], ["3", 0, 1, 0], "放平，再过 3 时右倾，然后放平")
	t.check(w.tip_text().contains(UiText.t("hull.now") % [UiText.t("hull.flat"), 3, UiText.t("hull.right")]), "悬浮窗写清楚")
	T._at(rs, 9)
	for id: int in rs.map.node_ids():
		var n := rs.map.get_node(id)
		if PaidExtracts.is_ladder(n):
			t.check(NodeTooltip._hull_line(rs, n, "").contains(UiText.t("hull.ladder_out")), "右倾：绳梯写够不着")
		elif n.type == &"search" and not n.is_visited():
			var side := int(n.layout["side"])
			var line := NodeTooltip._hull_line(rs, n, "")
			t.check(line == "" if side == 0 else line.contains(UiText.t("hull.search_more" if side > 0 else "hull.search_less") % 1), "搜索点在 %d：%s" % [side, line])
	w.queue_free()
	T.S.cleanup(T.PREFIX)
