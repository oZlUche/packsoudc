## 悬停小提示 B（作者 2026-10-31 16:05 选 B 木框小牌；游戏测试 v4.88 观察 1）：控件自带的 tooltip_text = 基地图例小签底、墨字 18 粗；
## 摆在被悬停那块正上方居中，上面放不下放下面，顶到屏边贴边，大块按鼠标摆；道具悬浮窗的深皮不动
extends RefCounted


static func run_style(t: TestCase) -> void:
	t.begin("悬停小提示 B：TooltipPanel 是木框小牌（plaque_chip）、内边距 18 / 9；TooltipLabel 墨字粗体 18（按字号档放大）；深浅小主题里也是墨字")
	var th := UiTheme.current()
	var box := th.get_stylebox("panel", "TooltipPanel")
	t.check(box is StyleBoxTexture and (box as StyleBoxTexture).texture == UiTheme.art_cached(UiTheme.ART_HOME_CHIP), "底是图例小签那张图")
	t.eq([box.content_margin_left, box.content_margin_right, box.content_margin_top, box.content_margin_bottom], [18.0, 18.0, 9.0, 9.0], "内边距")
	t.eq(th.get_color("font_color", "TooltipLabel"), UiTheme.INK, "墨字")
	t.check(th.get_font("font", "TooltipLabel") == UiPalette.cjk_font_bold() or th.get_font("font", "TooltipLabel").get_font_name() == UiPalette.cjk_font_bold().get_font_name(), "粗体")
	t.eq(th.get_font_size("font_size", "TooltipLabel"), UiTheme.sz(UiTheme.TIP_FONT_SIZE), "18 号（按档）")
	t.eq(UiTheme.text_theme(UiTheme.TONE_LIGHT).get_color("font_color", "TooltipLabel"), UiTheme.INK, "浅底小主题里的控件提示也是墨字（深底用全局主题，同上）")
	t.check(th.get_stylebox("panel", UiTheme.PANEL_TOOLTIP) != box, "道具悬浮窗的深皮不动")


static func run_spot(t: TestCase) -> void:
	t.begin("悬停小提示（作者 11-28）：TipAnchor.spot —— 上半屏出在那块下面、下半屏上面（留缝 4）；左半屏从鼠标往右、右半屏往左；贴边；高过 240 的按鼠标")
	var vr := Rect2(0, 0, 1600, 1000)
	var size := Vector2(100, 40)
	t.eq(TipAnchor.spot(Rect2(500, 600, 60, 40), size, vr, Vector2(520, 620)), Vector2(520, 556), "左下：上面，从鼠标往右")
	t.eq(TipAnchor.spot(Rect2(500, 200, 60, 40), size, vr, Vector2(520, 220)), Vector2(520, 244), "左上：下面")
	t.eq(TipAnchor.spot(Rect2(1000, 200, 60, 40), size, vr, Vector2(1020, 220)), Vector2(920, 244), "右上：下面，从鼠标往左")
	t.eq(TipAnchor.spot(Rect2(1560, 600, 40, 40), size, vr, Vector2(1590, 620)), Vector2(1490, 556), "右下：上面，往左")
	t.eq(TipAnchor.spot(Rect2(0, 600, 40, 40), size, vr, Vector2(1590, 620)), Vector2(1490, 556), "按鼠标算半屏")
	t.eq(TipAnchor.spot(Rect2(200, 100, 800, 600), size, vr, Vector2(600, 400)), Vector2(600, 400 + TipAnchor.GAP), "大块：按鼠标那一点")
	t.eq(TipAnchor.spot(Rect2(1550, 960, 60, 40), Vector2(100, 960), vr, Vector2(1599, 999)), Vector2(1499, 0), "放不下：夹回屏里")
	t.check(TipAnchor.goes_right(Vector2(799, 0), vr) and not TipAnchor.goes_right(Vector2(800, 0), vr), "左右以屏幕正中分")
	t.check(TipAnchor.goes_down(Vector2(0, 499), vr) and not TipAnchor.goes_down(Vector2(0, 500), vr), "上下以屏幕正中分")


static func frame_install(t: TestCase, root: Window) -> void:
	t.begin("悬停小提示 B：TipAnchor 接在树上（一次）；弹出来的 TooltipPanel 窗按半屏挪到主人上 / 下")
	var tree := root.get_tree()
	TipAnchor.install(tree)
	TipAnchor.install(tree)
	t.check(TipAnchor.installed(tree), "接上了")
	var host := Control.new()
	host.position = Vector2(300, 300)
	host.size = Vector2(80, 40)
	root.add_child(host)
	var w := PopupPanel.new()
	w.theme_type_variation = &"TooltipPanel"
	w.size = Vector2i(120, 36)
	host.add_child(w)
	w.popup(Rect2i(Vector2i(500, 500), w.size))
	var want := TipAnchor.spot(TipAnchor.owner_rect(host), Vector2(w.size), host.get_viewport().get_visible_rect(), host.get_viewport().get_mouse_position())
	t.eq(Vector2(w.position), want.round(), "挪到算好的位置（%s）" % want)
	host.queue_free()


static func frame_anchor_and_fold(t: TestCase, root: Window) -> void:
	t.begin("游戏测试 v4.91（1）（2）：铭牌这种两行小格的提示摆在整块铭牌外（上或下）；一行宽过 520（按字号档）就折行")
	TipAnchor.install(root.get_tree())
	var plate := StatSealPlate.new().setup("马库斯", [["生命", "55", "seal_hp"], ["体力", "5", "seal_vitality"], ["耐力", "65", "seal_stamina"], ["耐力回复", "5/秒", "seal_vigor"]])
	plate.position = Vector2(300, 300)
	root.add_child(plate)
	plate.size = plate.get_combined_minimum_size()
	var cell := plate.cells[plate.cells.size() - 1][0] as Control
	t.check(TipAnchor.anchor_of(cell) == plate, "铭牌里的格子：对着整块铭牌摆")
	var lone := Control.new()
	root.add_child(lone)
	t.check(TipAnchor.anchor_of(lone) == lone, "别的控件：对着它自己")
	var w := PopupPanel.new()
	w.theme_type_variation = &"TooltipPanel"
	var lab := Label.new()
	lab.theme_type_variation = &"TooltipLabel"
	lab.text = UiText.t("market.restock_tip") + UiText.t("market.restock_tip")
	w.add_child(lab)
	cell.add_child(w)
	w.size = Vector2i(w.get_contents_minimum_size())
	var one_line := w.size
	w.popup(Rect2i(Vector2i(500, 500), w.size))
	t.check(one_line.x > TipAnchor.max_w(), "这句一行宽 %d，过了 %d" % [one_line.x, TipAnchor.max_w()])
	t.check(w.size.x <= TipAnchor.max_w() + 1 and w.size.y > one_line.y, "折了行：%s（原来 %s）" % [w.size, one_line])
	t.check(lab.autowrap_mode != TextServer.AUTOWRAP_OFF, "按词折")
	var pr := TipAnchor.owner_rect(plate)
	t.check(float(w.position.y) + w.size.y <= pr.position.y + 0.5 or float(w.position.y) >= pr.end.y - 0.5, "摆在整块铭牌外（上或下，看鼠标在哪半屏），不盖上排的数")
	var short := PopupPanel.new()
	short.theme_type_variation = &"TooltipPanel"
	var sl := Label.new()
	sl.text = "体力"
	short.add_child(sl)
	lone.add_child(short)
	short.size = Vector2i(short.get_contents_minimum_size())
	var ss := short.size
	short.popup(Rect2i(Vector2i(10, 10), short.size))
	t.eq(short.size, ss, "短的不折")
	plate.queue_free()
	lone.queue_free()
