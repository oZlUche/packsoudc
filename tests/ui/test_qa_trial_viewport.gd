## QA-Trial-Viewport P2：嵌入子窗不再用自带内容缩放（点击按缩放算、画面按原尺寸画再被裁），
## 改成面板按设计尺寸排、自己带倍率（[WindowFit]）；棋盘「全局坐标 → 格」按完整变换算
extends RefCounted

const CONVERT_TOOL := preload("res://tools/p07/earth_convert.gd")


## 面板画出来的框装得进 [param box]（无头跑时子窗不真弹出，窗尺寸用 WindowFit 算出的那个）
static func _inside(box: Vector2, c: Control) -> bool:
	var r := c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
	return Rect2(Vector2.ZERO, box).grow(0.5).encloses(r)


static func _box(design: Vector2i, k: float) -> Vector2:
	return (Vector2(design) * k).floor()


static func frame_fit_shrinks_panel(t: TestCase, root: Window) -> void:
	t.begin("WindowFit：设计尺寸比可用区大时，面板按设计尺寸排、整体缩小，整块在窗内；窗不用内容缩放")
	var vis := root.get_visible_rect().size
	var design := Vector2i((vis * 1.6).ceil())
	var w := Window.new()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS     # 旧写法留下的也要关掉
	root.add_child(w)
	var panel := PanelContainer.new()
	w.add_child(panel)
	var k := WindowFit.popup(w, design, panel)
	t.check(k < 1.0 and absf(k - WindowFit.MARGIN / 1.6) < 0.01, "倍率 %.3f ≈ 0.94 / 1.6" % k)
	t.eq(w.content_scale_mode, Window.CONTENT_SCALE_MODE_DISABLED, "窗不用内容缩放")
	t.eq(panel.size, Vector2(design), "面板按设计尺寸排")
	t.eq(panel.scale, Vector2.ONE * k, "面板自己带倍率")
	var box := _box(design, k)
	t.check(_inside(box, panel), "整块面板在窗内（窗 %s）" % box)
	t.check(box.x <= vis.x and box.y <= vis.y, "窗装得进可用区")
	w.free()
	var w2 := Window.new()
	root.add_child(w2)
	var small := Control.new()
	w2.add_child(small)
	t.eq(WindowFit.popup(w2, Vector2i(200, 100), small), 1.0, "装得下就不放大，倍率 1")
	t.eq(small.scale, Vector2.ONE, "面板不缩")
	w2.free()


static func frame_cell_under_scale(t: TestCase, root: Window) -> void:
	t.begin("InventoryView.cell_at_global：棋盘在缩放的面板里，按完整变换换算回格子")
	var holder := Control.new()
	holder.position = Vector2(100, 50)
	holder.scale = Vector2.ONE * 0.5
	root.add_child(holder)
	var g := InventoryView.new()
	g.cell_px = 40.0
	g.position = Vector2(20, 30)
	holder.add_child(g)
	for c in [Vector2i(0, 0), Vector2i(3, 1), Vector2i(5, 4)]:
		var at := g.get_global_transform() * ((Vector2(c) + Vector2(0.5, 0.5)) * g.cell_px)
		t.eq(g.cell_at_global(at), c, "缩 0.5 的面板里 %s 格中心 → %s" % [c, c])
	holder.scale = Vector2.ONE
	t.eq(g.cell_at_global(g.global_position + Vector2(85, 5)), Vector2i(2, 0), "不缩放时 = 减去 global_position")
	holder.free()


static func frame_windows_use_fit(t: TestCase, root: Window) -> void:
	t.begin("单盾试摆窗、三趟对照窗、大地转换演练窗都走 WindowFit：窗不用内容缩放，第一块面板按 1180×740 排")
	var host := Control.new()
	root.add_child(host)
	var db := ItemDatabase.new()
	db.load_dir()
	var w := EarthTrialWindow.open(host, db)
	t.check(w != null, "开出单盾试摆窗")
	if w != null:
		t.eq(w.content_scale_mode, Window.CONTENT_SCALE_MODE_DISABLED, "试摆窗不用内容缩放")
		t.check(w.panel == w.get_child(0) and w.panel.size == Vector2(w.DESIGN), "试摆窗面板按设计尺寸排")
		t.check(_inside(_box(w.DESIGN, w.panel.scale.x), w.panel) and w.panel.scale.x <= 1.0, "试摆窗面板整块在窗内（倍率 %.3f）" % w.panel.scale.x)
		w._close()
	var c := P07AndreusCombosWindow.open(host)
	t.check(c != null, "开出三趟对照窗")
	if c != null:
		t.eq(c.content_scale_mode, Window.CONTENT_SCALE_MODE_DISABLED, "三趟对照窗不用内容缩放")
		t.check(c.panel == c.get_child(0) and c.panel.size == Vector2(c.DESIGN), "三趟对照窗面板按设计尺寸排")
		t.check(_inside(_box(c.DESIGN, c.panel.scale.x), c.panel) and c.panel.scale.x <= 1.0, "三趟对照窗面板整块在窗内（倍率 %.3f）" % c.panel.scale.x)
		c.close_window()
	var v := P07EarthConvertWindow.open(host, CONVERT_TOOL.make_samples())
	t.check(v != null, "开出大地转换演练窗")
	if v != null:
		t.eq(v.content_scale_mode, Window.CONTENT_SCALE_MODE_DISABLED, "转换演练窗不用内容缩放")
		t.check(v.panel == v.get_child(0) and v.panel.size == Vector2(v.DESIGN), "转换演练窗面板按设计尺寸排")
		v.close_practice()
	host.free()
