## 共用送键辅助 tests/support/headless_window.gd（QA-Trial-Viewport#shared-input，推进/验证方式.md#window-input）：
## 无头退化窗恢复、正常窄窗保持、无效变换拒绝、关闭重开、焦点与真实按下释放，禁用恢复时能抓到退化。
extends RefCounted

const HW := preload("res://tests/support/headless_window.gd")
const DESIGN := Vector2i(1180, 740)


## A trial-style window: content scaled from DESIGN, two keys, opened like the P07 trial windows
class Sample extends Window:
	var a: Button
	var b: Button
	var hits := 0

	func _init() -> void:
		content_scale_size = Vector2i(1180, 740)
		content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		var box := VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(box)
		a = Button.new()
		a.text = "A"
		b = Button.new()
		b.text = "B"
		for k in [a, b]:
			k.focus_mode = Control.FOCUS_ALL
			box.add_child(k)
		b.pressed.connect(func(): hits += 1)
		close_requested.connect(queue_free)

	static func open(host: Node) -> Sample:
		var w := Sample.new()
		host.add_child(w)
		var vp := host.get_viewport()
		var avail := Vector2(vp.get_visible_rect().size)
		var d := Vector2(1180, 740)
		w.popup_centered(Vector2i(d * minf(1.0, minf(avail.x / d.x, avail.y / d.y) * HW.SHRINK)))
		w.a.grab_focus()
		return w


static func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


static func frame_headless_window(t: TestCase, root: Window) -> void:
	t.begin("共用送键辅助：无头退化窗恢复到 open() 尺寸；正常窄窗不放大；退化或已关的窗拒绝送键并写明尺寸与变换；关闭重开；Tab 移焦点、回车按下释放触发一次；全程无 det == 0")
	var tap := HW.ErrorTap.new()
	OS.add_logger(tap)
	# 1 退化：无头下 popup_centered 停在 1×1；禁用恢复时 keys_ok 必须抓到
	var w := Sample.open(root)
	if _headless():
		t.check(not HW.keys_ok(w), "无头刚打开：判为不能送键（%s）" % w.size)
		t.check(HW.why(w).contains(str(w.size)) and HW.why(w).contains("det"), "原因写明尺寸与变换：%s" % HW.why(w))
		t.check(not HW.key(w, "ui_focus_next"), "未恢复：拒绝送键")
		t.eq(tap.det_errors(), 0, "拒绝时不触发变换求逆")
	var want := HW.wanted(w, DESIGN)
	t.eq(HW.ready(w, DESIGN), "", "恢复后可送键")
	if _headless():
		t.eq(w.size, want, "恢复到 open() 要的尺寸 %s" % want)
	t.check(HW.wanted(w) == want, "不给设计尺寸时用 content_scale_size，结果相同")
	# 2 焦点与真实按下释放
	t.check(w.a.has_focus(), "焦点在 A")
	t.check(HW.key(w, "ui_focus_next") and w.b.has_focus(), "Tab：焦点到 B")
	t.check(HW.key(w, "ui_accept") and w.hits == 1, "回车：按下、释放后 B 触发一次")
	t.check(HW.key(w, "ui_focus_prev") and w.a.has_focus(), "Shift+Tab：回到 A")
	# 3 关闭重开
	w.free()
	t.check(not HW.keys_ok(w) and not HW.key(w, "ui_accept") and HW.why(w) == "no window", "已关的窗：拒绝送键")
	var again := Sample.open(root)
	t.eq(HW.ready(again, DESIGN), "", "重开：再恢复，可送键")
	t.check(again.a.has_focus() and HW.key(again, "ui_focus_next") and again.b.has_focus(), "重开：焦点从 A 起，Tab 到 B")
	again.free()
	# 4 正常窄窗：已有实际尺寸（无头或图形）一律不动，不放大
	var narrow := Sample.new()
	root.add_child(narrow)
	narrow.popup()
	narrow.size = Vector2i(400, 260)
	t.eq(HW.ready(narrow, DESIGN), "", "窄窗 400×260 可送键")
	t.eq(narrow.size, Vector2i(400, 260), "窄窗保持原尺寸，不被放大")
	narrow.free()
	# 5 无效：无设计尺寸可依、不在树里
	var bare := Window.new()
	t.check(not HW.fit(bare) and HW.why(bare).contains("in tree false"), "不在树里：不恢复，写明原因")
	root.add_child(bare)
	if _headless():
		bare.popup_centered(Vector2i(300, 200))
		bare.size = Vector2i(1, 1)
		t.check(not HW.fit(bare) and not HW.key(bare, "ui_accept"), "无内容缩放尺寸可依的 1×1 窗：不猜尺寸，拒绝送键")
	bare.free()
	t.eq(tap.det_errors(), 0, "全程 det == 0 为零（%s）" % ", ".join(tap.errors))
	OS.remove_logger(tap)
