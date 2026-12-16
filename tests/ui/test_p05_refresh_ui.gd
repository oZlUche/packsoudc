## P05-4 单槽刷新 · 铁匠铺「词条刷新」页签（程序驱动，中英文）：列带词条的件 → 选件看每条 → 选位看候选、概率、生效条件、费用、余额、锁位提示 →
## 取消不抽 → 付费 → 新旧并排 → 留旧 / 换新；有待选时回基地直接到这一页（恢复入口）；三档字号按键不截字
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const U := preload("res://tests/ui/test_p05_smithy_ui.gd")
const R := preload("res://tests/run/test_p05_refresh.gd")


static func _setup(f: GameFlow) -> ItemInstance:
	U._ready(f)
	f.meta.funds = 1000
	f.meta.dust = 1000
	var staff := R._staff(f.items, ["flat", "pct", "edge"])
	staff.uid = f.meta.allocate_uid()
	f.meta.warehouse.try_add(staff, true)
	f.save_meta()
	return staff


static func _texts(node: Node) -> String:
	var out: Array[String] = []
	for c in node.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	for c in node.find_children("*", "Button", true, false):
		out.append((c as Button).text)
	return "\n".join(out)


static func frame_refresh_flow(t: TestCase, root: Window) -> void:
	t.begin("P05-4 · 词条刷新页签（中、英）：列件、选位看报价、取消不抽、付费、新旧并排、留旧、同位再付、换新；回基地直接回到待选")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		ItemInstance.reset_uid_counter()
		var f := W178._flow()
		var staff := _setup(f)
		var s: Control = W178._screen(f, root)
		s.show_tab("smithy")
		var p = s.smithy_panel()
		p.show_group("refresh")
		var box: RefreshBox = p.refresh_box()
		t.check(box.is_visible_in_tree(), "%s：刷新页签砧位上是刷新纸" % lang)
		t.eq(p.refresh_items().map(func(i: ItemInstance) -> int: return i.uid), [staff.uid], "%s：格子区列出带词条的那一件" % lang)
		t.check(_texts(box).contains(UiText.t("refresh.pick_item")), "%s：没选件写「选一件」" % lang)
		box.pick_item(staff.uid)
		t.check(box.button("slot_0") != null and box.button("slot_2") != null, "%s：每条一颗【刷新】" % lang)
		box.button("slot_0").pressed.emit()
		t.eq(box.slot, 0, "%s：点第 1 条的刷新：看它的报价" % lang)
		t.check(_texts(box).contains(UiText.t("refresh.empty")) and box.button("confirm").disabled, "%s：flat 没有可换的 → 说明原因、付费键灰着" % lang)
		box.button("slot_2").pressed.emit()
		var text := _texts(box)
		t.check(text.contains(UiText.t("refresh.chance") % [AffixRefresh.line_text(staff.def, "loot", "room", 2), 100]), "%s：候选 room 100%%" % lang)
		t.check(text.contains(UiText.t("refresh.need") % AffixRefresh.need_text("room")), "%s：写生效条件（休眠说明）" % lang)
		t.check(text.contains(UiText.t("refresh.fee") % [80, 40]) and text.contains(UiText.t("refresh.balance") % [1000, 1000]), "%s：费用、余额" % lang)
		t.check(text.contains(UiText.t("refresh.warn")), "%s：首次锁位、留旧也收费的提示" % lang)
		t.check(not box.button("confirm").disabled, "%s：能付" % lang)
		box.button("cancel").pressed.emit()
		t.eq([box.slot, f.meta.funds, f.meta.process_ops], [-1, 1000, 0], "%s：取消直接回去，没抽没扣" % lang)
		box.button("slot_2").pressed.emit()
		box.button("confirm").pressed.emit()
		t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops], [920, 960, 1], "%s：付了 80 金 40 尘" % lang)
		text = _texts(box)
		t.check(text.contains(UiText.t("refresh.old")) and text.contains(UiText.t("refresh.new")), "%s：新旧并排" % lang)
		t.check(text.contains(UiText.t("refresh.src_orig")) and text.contains(UiText.t("refresh.src_process")), "%s：写来源" % lang)
		t.check(text.contains(UiText.t("refresh.paid") % [80, 40]), "%s：写已付" % lang)
		t.check(box.button("keep") != null and box.button("take") != null and not box.button("take").disabled, "%s：两颗选择键" % lang)
		# 恢复入口：关掉重开基地 → 直接到铁匠铺刷新页签、还是这笔待选
		s.queue_free()
		var s2: Control = W178._screen(f, root)
		t.eq(s2.page(), "smithy", "%s：有待选，回基地直接到铁匠铺" % lang)
		var p2 = s2.smithy_panel()
		t.eq(p2.selected_group(), "refresh", "%s：落在刷新页签" % lang)
		var box2: RefreshBox = p2.refresh_box()
		t.check(box2.button("keep") != null, "%s：还是那笔待选（没代选）" % lang)
		box2.button("keep").pressed.emit()
		t.eq([f.meta.process_pending, AffixRefresh.lock_of(staff), f.meta.funds], [{}, 2, 920], "%s：留旧：待选清掉、锁位在、不退费" % lang)
		box2.pick_item(staff.uid)
		t.check(box2.button("slot_0").disabled and not box2.button("slot_2").disabled, "%s：锁了第 3 位：别的位灰着" % lang)
		box2.button("slot_2").pressed.emit()
		box2.button("confirm").pressed.emit()
		box2.button("take").pressed.emit()
		t.eq(String(((ItemAffixes.of(staff)["rolls"] as Array)[2] as Dictionary)["id"]), "room", "%s：换新：第 3 位是 room" % lang)
		t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops], [840, 920, 2], "%s：同位第二次又扣一次" % lang)
		s2.queue_free()
		W178._cleanup()
	UiText.lang = keep_lang


static func frame_refresh_fit(t: TestCase, root: Window) -> void:
	t.begin("P05-4 · 刷新纸中英文、小中大三档字号：按键不截字，纸在页面里")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			ItemInstance.reset_uid_counter()
			var f := W178._flow()
			var staff := _setup(f)
			var s: Control = W178._screen(f, root)
			s.show_tab("smithy")
			var p = s.smithy_panel()
			p.show_group("refresh")
			var box: RefreshBox = p.refresh_box()
			box.pick_item(staff.uid)
			box.pick_slot(2)
			_fit(t, [box.button("slot_2"), box.button("confirm"), box.button("cancel")], "%s %s" % [lang, tier])
			box.confirm()
			_fit(t, [box.button("keep"), box.button("take")], "%s %s" % [lang, tier])
			t.check(s.get_global_rect().encloses(box.get_global_rect()), "%s %s：刷新纸在页面里" % [lang, tier])
			s.queue_free()
			W178._cleanup()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)


static func _fit(t: TestCase, keys: Array, tag: String) -> void:
	for raw in keys:
		var key := raw as Button
		var fnt := key.get_theme_font("font")
		var w := fnt.get_string_size(key.text, HORIZONTAL_ALIGNMENT_LEFT, -1, key.get_theme_font_size("font_size")).x
		t.check(key.size.x > 0.0 and w <= key.size.x + 0.5,
			"%s「%s」：字宽 %.0f ≤ 键宽 %.0f" % [tag, key.text, w, key.size.x])


## QA-Refresh-Warn：首次付费的锁位 / 留旧也收费提示排在【付费刷新】之前，选位后连同付款键一起滚进可视区。
## 中英文 × 三档字号逐一核实际可见（全局矩形在滚动区视口内）；反例 = 把滚动拉回顶，付款键仍可点但提示落在视口外时判不可见。
## 另：取消零扣、切语言后重选、同位再刷（已锁位：不再提示）、待选重进
static func frame_refresh_warn_visible(t: TestCase, root: Window) -> void:
	t.begin("QA-Refresh-Warn · 首次付费提示在付款键前、选位后提示与付款键都在可视区（中英 × 小中大）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			var tag := "%s %s" % [lang, tier]
			ItemInstance.reset_uid_counter()
			var f := W178._flow()
			var staff := _setup(f)
			var s: Control = W178._screen(f, root)
			s.show_tab("smithy")
			var p = s.smithy_panel()
			p.show_group("refresh")
			var box: RefreshBox = p.refresh_box()
			box.pick_item(staff.uid)
			box.pick_slot(2)
			_settle(box)
			box.reveal()     # rebuild 已用 call_deferred 排上这一步；同步用例在这里执行它
			_settle(box)
			var warn := _label_of(box, UiText.t("refresh.warn"))
			var ok := box.button("confirm")
			t.check(warn != null and ok != null and not ok.disabled, "%s：有提示、付款键可点" % tag)
			if warn == null or ok == null:
				s.queue_free()
				W178._cleanup()
				continue
			var area := box.confirm_area()
			t.check(area != null and warn.get_parent() == area and ok.get_parent().get_parent() == area, "%s：提示与付款键在同一块确认区" % tag)
			t.check(warn.get_index() < ok.get_parent().get_index(), "%s：提示排在付款键那一行之前" % tag)
			t.check(warn.get_global_rect().end.y <= ok.get_global_rect().position.y + 0.5, "%s：提示画在付款键上方" % tag)
			var view := box.scroll_box().get_global_rect()
			t.check(_inside(view, warn) and _inside(view, ok), "%s：提示与付款键都在可视区（视口 %s，提示 %s，付款键 %s）" % [tag, view, warn.get_global_rect(), ok.get_global_rect()])
			# 反例：判据本身能抓到「付款键可点但提示在视口外」——把纸撑高、滚回顶后再看
			var pad := Control.new()
			pad.custom_minimum_size = Vector2(0, view.size.y * 2.0)
			var right := area.get_parent()
			right.add_child(pad)
			right.move_child(pad, area.get_index())
			_settle(box)
			box.scroll_box().scroll_vertical = 0
			_settle(box)
			t.eq(_inside(box.scroll_box().get_global_rect(), warn), false, "%s：反例：撑高滚回顶 → 判提示不可见" % tag)
			box.reveal()
			_settle(box)
			t.check(_inside(box.scroll_box().get_global_rect(), warn) and _inside(box.scroll_box().get_global_rect(), ok), "%s：再调 reveal → 提示与付款键回到可视区" % tag)
			# 取消零扣
			box.button("cancel").pressed.emit()
			t.eq([box.slot, f.meta.funds, f.meta.dust, f.meta.process_ops], [-1, 1000, 1000, 0], "%s：取消：没扣没抽" % tag)
			s.queue_free()
			W178._cleanup()
	# 切语言后重选、同位再刷、待选重进
	UiTheme.set_text_size(&"large")
	UiText.lang = "en"
	ItemInstance.reset_uid_counter()
	var f2 := W178._flow()
	var staff2 := _setup(f2)
	var s2: Control = W178._screen(f2, root)
	s2.show_tab("smithy")
	s2.smithy_panel().show_group("refresh")
	var b2: RefreshBox = s2.smithy_panel().refresh_box()
	b2.pick_item(staff2.uid)
	b2.pick_slot(2)
	UiText.lang = "zh"
	b2.rebuild()
	_settle(b2)
	b2.reveal()
	_settle(b2)
	var w2 := _label_of(b2, UiText.t("refresh.warn"))
	t.check(w2 != null and _inside(b2.scroll_box().get_global_rect(), w2) and _inside(b2.scroll_box().get_global_rect(), b2.button("confirm")), "切到中文重画：提示（中文）与付款键仍在可视区")
	t.eq(b2.confirm(), "", "切语言后付费")
	t.eq(b2.choose(false), "", "留旧收尾")
	t.eq(b2.uid, staff2.uid, "留旧后还停在这件")
	b2.pick_slot(2)
	_settle(b2)
	b2.reveal()
	_settle(b2)
	t.eq(_label_of(b2, UiText.t("refresh.warn")), null, "同位再刷（已锁位）：不再出首次提示")
	t.check(_inside(b2.scroll_box().get_global_rect(), b2.button("confirm")), "同位再刷：付款键在可视区")
	t.eq(b2.confirm(), "", "同位再刷付费")
	s2.queue_free()
	var s3: Control = W178._screen(f2, root)
	var b3: RefreshBox = s3.smithy_panel().refresh_box()
	t.check(b3.button("keep") != null and b3.button("take") != null, "待选重进：回到新旧并排的两颗选择键")
	t.eq([f2.meta.funds, f2.meta.dust, f2.meta.process_ops], [840, 920, 2], "两次付费各扣一次")
	s3.queue_free()
	W178._cleanup()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)


## 容器的排布是延迟的（frame_ 用例是同步的）：从最外层控件往下手动排几遍（自动换行的字要先有宽度才知道高度）
static func _settle(box: RefreshBox) -> void:
	var top: Node = box
	while top.get_parent() is Control:
		top = top.get_parent()
	for _i in 6:
		_lay_out(top)


static func _lay_out(n: Node) -> void:
	if n is Label:
		(n as Label).update_minimum_size()     # 自动换行的字：按眼下的宽度重算高度（缓存失效，排的时候现算）
	if n is Container:
		n.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for c in n.get_children():
		_lay_out(c)


static func _label_of(node: Node, text: String) -> Label:
	for c in node.find_children("*", "Label", true, false):
		if (c as Label).text == text:
			return c as Label
	return null


static func _inside(view: Rect2, c: Control) -> bool:
	if c == null:
		return false
	var r := c.get_global_rect()
	return r.size.y > 0.0 and r.position.y >= view.position.y - 0.5 and r.end.y <= view.end.y + 0.5


## QA-Refresh-Warn 复测退回 · 真实帧（运行器在所有套件之后单独跑 wait_ 用例）：窗口 1600×1000，建屏选件后等 6 帧，
## pressed 第 3 条的【刷新】，在第 12、30 帧读实际裁剪区域（滚动视口）—— 不代调 _settle / reveal、不改滚动值、不调尺寸。
## 费用、完整提示、付款键同时在视口里；付款键用真实鼠标点得动。中英 × 小中大、切语言、取消重选；读数打印到 [WARN-FRAMES] 行
static func wait_refresh_warn_frames(t: TestCase, root: Window) -> void:
	t.begin("QA-Refresh-Warn · 真实帧 1600×1000：选位后第 12、30 帧费用、提示、付款键都在视口里（中英 × 小中大、切语言、取消重选），不手动 reveal")
	t.check(root != null and root.is_inside_tree(), "有窗口可跑真实帧")
	t.hold()
	_warn_frames(t, root)


static func _warn_frames(t: TestCase, root: Window) -> void:
	var tree := root.get_tree()
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var keep_win := root.size
	root.size = Vector2i(1600, 1000)
	for lang in ["en", "zh"]:
		for tier in [&"large", &"medium", &"small"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			var tag := "%s %s" % [lang, tier]
			var c := await _open(root)
			var box: RefreshBox = c["box"]
			box.button("slot_2").pressed.emit()     # 第 6 帧
			for _i in 6:
				await tree.process_frame
			_frame_read(t, box, "%s 第 12 帧" % tag)
			for _i in 18:
				await tree.process_frame
			_frame_read(t, box, "%s 第 30 帧" % tag)
			var f: GameFlow = c["flow"]
			t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops], [1000, 1000, 0], "%s：只看报价，没扣没抽" % tag)
			if lang == "en" and tier == &"large":
				# 付款键用真实鼠标点（不直接调 confirm）
				_click(root, box.button("confirm"))
				for _i in 2:
					await tree.process_frame
				t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops], [920, 960, 1], "%s：真实鼠标点付款键：扣 80 金 40 尘一次" % tag)
			(c["screen"] as Node).queue_free()
			W178._cleanup()
	# 切语言：英文大号选位后第 2 帧切中文重画（和设置页切语言一样整页重画），旧回调不抢滚动
	UiTheme.set_text_size(&"large")
	UiText.lang = "en"
	var c2 := await _open(root)
	var b2: RefreshBox = c2["box"]
	b2.button("slot_2").pressed.emit()
	for _i in 2:
		await tree.process_frame
	UiText.lang = "zh"
	b2.rebuild()
	for _i in 10:
		await tree.process_frame
	_frame_read(t, b2, "切到中文 第 10 帧")
	for _i in 18:
		await tree.process_frame
	_frame_read(t, b2, "切到中文 第 28 帧")
	# 取消重选：同一帧里选位又取消 → 旧回调作废，滚动不动；再选位 → 第 12、30 帧都可见；不预扣、不重复提交
	b2.button("cancel").pressed.emit()
	var sc := b2.scroll_box()
	var sv := sc.scroll_vertical
	b2.button("slot_2").pressed.emit()
	b2.button("cancel").pressed.emit()
	for _i in 12:
		await tree.process_frame
	t.check(b2.confirm_area() == null and sc.scroll_vertical <= sv, "选位后同帧取消：没有确认区，旧回调没把纸往下滚（%d → %d）" % [sv, sc.scroll_vertical])
	b2.button("slot_2").pressed.emit()
	for _i in 12:
		await tree.process_frame
	_frame_read(t, b2, "取消重选 第 12 帧")
	for _i in 18:
		await tree.process_frame
	_frame_read(t, b2, "取消重选 第 30 帧")
	var f2: GameFlow = c2["flow"]
	t.eq([f2.meta.funds, f2.meta.dust, f2.meta.process_ops, f2.meta.process_pending], [1000, 1000, 0, {}], "切语言、取消重选：没预扣、没提交")
	(c2["screen"] as Node).queue_free()
	W178._cleanup()
	root.size = keep_win
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	t.release()


## 建屏、到刷新页签、选那根金杖，再等 6 帧
static func _open(root: Window) -> Dictionary:
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	var staff := _setup(f)
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var p = s.smithy_panel()
	p.show_group("refresh")
	var box: RefreshBox = p.refresh_box()
	box.pick_item(staff.uid)
	for _i in 6:
		await root.get_tree().process_frame
	return {"flow": f, "screen": s, "box": box}


## 读实际裁剪区域：费用、提示（首次）、付款键都整块落在滚动视口里
static func _frame_read(t: TestCase, box: RefreshBox, tag: String) -> void:
	var sc := box.scroll_box()
	var view := sc.get_global_rect()
	var fee := _label_of(box, UiText.t("refresh.fee") % [80, 40])
	var warn := _label_of(box, UiText.t("refresh.warn"))
	var ok := box.button("confirm")
	var r := func(c: Control) -> String: return str(c.get_global_rect()) if c != null else "null"
	print("[WARN-FRAMES] %s · 视口 %s · 滚动 %d / %d（页 %.0f）· 费用 %s · 提示 %s · 付款键 %s" % [tag, view, sc.scroll_vertical,
		int(sc.get_v_scroll_bar().max_value), sc.get_v_scroll_bar().page, r.call(fee), r.call(warn), r.call(ok)])
	t.check(_inside(view, fee) and _inside(view, warn) and _inside(view, ok),
		"%s：费用、提示、付款键都在视口里（视口 %s，滚动 %d；费用 %s；提示 %s；付款键 %s）" % [tag, view, sc.scroll_vertical, r.call(fee), r.call(warn), r.call(ok)])


static func _click(root: Window, b: Button) -> void:
	if b == null:
		return
	var at := b.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e)
