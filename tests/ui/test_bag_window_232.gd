## 232（作者 19:23 选 2、6）：背包窗换成一只背包（385 换成浅纸面，作者 12-25 又要回皮囊），腰带 1–6 格换弯皮带（圆心读表，超过 6 格退回直圆槽）
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const Astro := preload("res://tests/run/test_astro_more_01.gd")


static func frame_satchel(t: TestCase, root: Window) -> void:
	t.begin("背包窗 · 整套皮囊，普通难度只排属性，进阶难度可切换身体和双栏")
	var c := CS._content()
	var run := CS._start(c, CS._character(c, &"marcus"))
	if run == null:
		t.check(false, "开不了局")
		return
	var host := Control.new()
	host.size = Vector2(1600, 1000)
	root.add_child(host)
	var win := BagWindow.new()
	host.add_child(win)
	var clicks := [0]
	win.setup_bag(run, UiPalette.cjk_font(), func(): clicks[0] += 1)
	var w := win.window_size()
	t.check(win.show_fold, "棋盘和右栏之间有细折痕")
	t.check(win.panel.cell_px > 72.0 and w.x <= host.size.x and w.y <= host.size.y, "棋盘放大且不超出宿主")
	var leather := win.get_node_or_null("Satchel") as Satchel
	t.check(leather != null and leather.flap.texture != null, "整套皮囊")
	if leather != null:
		t.eq(Rect2(leather.position, leather.size), Rect2(Vector2.ZERO, w), "皮囊跟窗一样大")
		t.check(leather.get_index() < win._canvas.get_index(), "皮囊在画布底下")
	t.eq(UiTheme.tone_at(win.card), UiTheme.TONE_DARK, "属性面板深底浅字")
	t.eq(UiTheme.tone_at(win), UiTheme.TONE_LIGHT, "窗里是浅底（墨字）")
	t.eq(Rect2(win._header.position, win._header.size), Rect2(-40, -34, w.x + 80, 80), "拖动把手 = 整块翻盖")
	t.check(win.nameplate.get_theme_stylebox("panel") is StyleBoxEmpty, "名牌不叠框")
	t.check(win.body_board == null and win._tabs == null, "普通难度直接显示属性")
	t.check(win.card.visible and win.nameplate.visible, "普通难度显示角色信息")
	t.check(not win.views.visible, "普通状态不常驻工具栏")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	win._header.gui_input.emit(right)
	t.check(win.views.visible and win._trial_button.visible, "右键顶栏打开试摆和联动")
	win.set_view(InventoryView.VIEW_NORMAL)
	t.check(not win.views.visible, "回到普通模式收起操作")
	var edges := win.frame.get_rect().grow(-BoardFrame.RECESS_INSET)
	t.eq(win.attribute_rect().position.y, edges.position.y, "属性面板与凹槽上沿对齐")
	t.eq(win.attribute_rect().end.y, edges.end.y, "属性面板与凹槽下沿对齐")
	var tab := win.views.get_child(0) as StoneChip
	t.check(tab != null and (tab.get_theme_stylebox("normal") as StyleBoxTexture).texture == UiTheme.art_cached(UiTheme.ART_STONE_TAB)
		and (tab.get_theme_stylebox("pressed") as StyleBoxTexture).texture == UiTheme.art_cached(UiTheme.ART_STONE_TAB_ON), "页签：浅石 / 选中深石板")
	t.check(win.close_button is CrossKey, "收起键与其他局内叠层共用毛笔叉")
	for state in ["normal", "hover", "pressed"]:
		t.check(win.close_button.get_theme_stylebox(state) is StyleBoxEmpty, "%s 状态不绘制方底" % state)
	win.close_button.pressed.emit()
	t.eq(clicks[0], 1, "点击毛笔叉触发一次收起")
	win.move_to(Vector2(-500, -500))
	t.eq(win.position, Vector2(50, 100), "往左上拖出屏：提手和侧环贴着屏边，不被裁掉")
	t.check(win.card.get_rect().end.y < w.y, "属性和技能都在皮囊里")
	win.free()
	var advanced := DifficultyDef.new()
	advanced.level = 1
	var advanced_run := CS._start(c, CS._character(c, &"marcus"), advanced)
	var journal := BagWindow.new()
	host.add_child(journal)
	journal.setup_bag(advanced_run, UiPalette.cjk_font(), func(): pass)
	t.check(journal.body_board != null and journal._tabs != null, "进阶难度保留部位入口")
	t.eq(journal.sidebar, BagWindow.Sidebar.STATS, "默认查看属性")
	for mode in [BagWindow.Sidebar.BODY, BagWindow.Sidebar.BOTH, BagWindow.Sidebar.STATS]:
		(journal._tabs.get_child(mode) as Button).pressed.emit()
		t.eq(journal.body_board.visible, mode != BagWindow.Sidebar.STATS, "身体显示状态")
		t.eq(journal.card.visible, mode != BagWindow.Sidebar.BODY, "属性显示状态")
	host.free()


static func frame_star_page(t: TestCase, root: Window) -> void:
	t.begin("占星师右栏有【星轨】页：成了的能停能开，停上去棋盘跟着亮；拆开就挪去别的段")
	var run := Astro._start(t, [])
	for x in 2:
		Astro._put(t, run, &"bandage", Vector2i(x, 0))
	var host := Control.new()
	host.size = Vector2(1600, 1000)
	root.add_child(host)
	var win := BagWindow.new()
	host.add_child(win)
	win.setup_bag(run, UiPalette.cjk_font(), func(): pass)
	var shown := win._tabs.get_children().filter(func(b: Control) -> bool: return b.visible)
	t.eq(shown.size(), 2, "普通难度只有属性和星轨两签")
	(shown[1] as Button).pressed.emit()
	t.eq([win.stars.visible, win.card.visible, win.nameplate.visible], [true, false, false], "切过去只剩星轨")
	t.eq(win.stars.ids("on"), ["BB"], "两枚水成了")
	t.eq(win.panel.board_view.element_of.call(run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"bandage")[0]), "B", "棋盘上盖元素圆章")
	var line := win.stars.find_child("StarBB", true, false) as Control
	line.mouse_entered.emit()
	t.eq((win.panel.board_view.star_line.get("uids", []) as Array).size(), 2, "棋盘亮这两件")
	for off in [true, false]:
		(win.stars.find_child("StarBB", true, false).find_child("Flip", true, false) as Button).pressed.emit()
		t.eq(run.star_core.disabled.has("BB"), off, "停用再恢复")
	run.board.remove(run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"bandage")[1].uid)
	win._refresh_views(run)
	t.eq([win.stars.ids("on"), win.stars.ids("near").has("BB")], [[], true], "拿走一枚：差一枚")
	host.free()
	Astro._end(run)


static func frame_curved_belt(t: TestCase, root: Window) -> void:
	t.begin("232 · 腰带：1–6 格一整张弯皮带，圆心 = 表里的、半径 36 命中；7 格退回一排直圆槽")
	var c := CS._content()
	var run := CS._start(c, CS._character(c, &"marcus"))
	var belt := BeltModule.of(run) if run != null else null
	if belt == null:
		t.check(false, "这一局有腰带")
		return
	var slots := BeltSlots.new()
	root.add_child(slots)
	slots.bind(belt)
	for n in range(1, 7):
		belt.slots = n
		belt.changed.emit()
		var lay: Dictionary = BeltSlots.belt_layouts().get(str(n), {})
		t.check(slots.curved(), "%d 格：弯皮带" % n)
		t.eq(slots.custom_minimum_size, Vector2(lay["size"][0], lay["size"][1]), "%d 格：大小是图的" % n)
		for i in n:
			var want := Vector2(float(lay["centers"][i][0]), float(lay["centers"][i][1]))
			t.eq(slots.slot_center(i), want, "%d 格第 %d 个圆心" % [n, i])
			t.eq(slots.slot_at(want + Vector2(35, 0)), i, "%d 格第 %d 个：半径 36 内命中" % [n, i])
	belt.slots = 7
	belt.changed.emit()
	t.check(not slots.curved(), "7 格：退回直圆槽")
	t.eq(slots.slot_center(6), Vector2(BeltSlots.SLOT * 0.5 + 6 * (BeltSlots.SLOT + BeltSlots.GAP), BeltSlots.SLOT * 0.5), "7 格一排直的")
	slots.free()
