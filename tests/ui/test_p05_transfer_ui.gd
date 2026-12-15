## P05-6 词条转移 · 铁匠铺「词条转移」页签（程序驱动，中英文）：列件 → 选鸢盾第 2 位 → 来源列出两面同名钢圆盾并写仓库位置 →
## 预览「第 2 条：旧 → 新」、标明保留 / 整件消耗 → 查看消耗：锁位、随整件消失的词条、放弃的回收额、费用与付后余额、
## 「…将永久消失…无法撤销」排在最终键之前，默认焦点在取消 → 取消回到预览不扣 → 选错位（互斥）的那条压灰 →
## 付款 980 / 990、指定那面消失、另一面还在、锁第 2 位；三档字号按键不截字、提示和最终键在可视区
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const U := preload("res://tests/ui/test_p05_smithy_ui.gd")
const T := preload("res://tests/run/test_p05_transfer.gd")
const RU := preload("res://tests/ui/test_p05_refresh_ui.gd")


## 仓库：蓝色鸢盾（格挡 +1、贴边格挡 +1）、两面同名钢圆盾（一面格挡 +1、留白 +2，一面只有留白 +2）
static func _setup(f: GameFlow) -> Array:
	U._ready(f)
	f.meta.funds = 1000
	f.meta.dust = 1000
	var out: Array = []
	for inst in [T._shield(f.items, T.KITE, [["flat", 1], ["edge", 1]]), T._shield(f.items, T.STEEL, [["flat", 1], ["room", 2]]),
			T._shield(f.items, T.STEEL, [["room", 2]])]:
		(inst as ItemInstance).uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(inst, true)
		out.append(inst)
	f.save_meta()
	return out


static func _settle(box: Control) -> void:
	var top: Node = box
	while top.get_parent() is Control:
		top = top.get_parent()
	for _i in 6:
		RU._lay_out(top)


static func _line(inst: ItemInstance, id: String, value: int) -> String:
	return AffixRefresh.line_text(inst.def, String(ItemAffixes.of(inst)["src"]), id, value)


static func frame_transfer_flow(t: TestCase, root: Window) -> void:
	t.begin("P05-6 · 词条转移页签（中、英）：选位、来源带位置、预览、查看消耗提示在最终键前、默认取消、取消不扣、互斥那条压灰、付款后指定那面消失")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		ItemInstance.reset_uid_counter()
		var f := W178._flow()
		var got := _setup(f)
		var kite: ItemInstance = got[0]
		var steel: ItemInstance = got[1]
		var steel2: ItemInstance = got[2]
		var s: Control = W178._screen(f, root)
		s.show_tab("smithy")
		var p = s.smithy_panel()
		p.show_group("transfer")
		t.eq(p.selected_group(), "transfer", "%s：落在词条转移页签" % lang)
		var box: TransferBox = p.transfer_box()
		t.check(box.is_visible_in_tree() and not p.refresh_box().is_visible_in_tree() and not p.fill_box().is_visible_in_tree(), "%s：砧位上是转移纸" % lang)
		t.eq(p.transfer_items().map(func(i: ItemInstance) -> int: return i.uid), [kite.uid, steel.uid, steel2.uid], "%s：三面带词条的盾都列出来" % lang)
		t.check(RU._texts(box).contains(UiText.t("transfer.pick_item")), "%s：没选件写「先选要保留的装备」" % lang)
		box.pick_item(kite.uid)
		t.check(box.button("slot_0") != null and box.button("slot_1") != null and box.button("slot_2") == null, "%s：鸢盾两条各一颗选位键" % lang)
		t.check(box.button("take_%d_0" % steel.uid) == null, "%s：没选位前不列来源" % lang)
		box.pick_slot(1)
		var text := RU._texts(box)
		t.check(text.contains(UiText.t("transfer.pick_source")), "%s：选位后提示选来源" % lang)
		var wh := f.meta.warehouse
		for inst in [steel, steel2]:
			var where := UiText.t("transfer.where") % [wh.page_of(inst.uid) + 1, inst.origin.x + 1, inst.origin.y + 1]
			t.check(text.contains(where), "%s：同名钢圆盾写仓库位置 %s" % [lang, where])
		t.check(steel.origin != steel2.origin or wh.page_of(steel.uid) != wh.page_of(steel2.uid), "%s：两面位置不同，能区分" % lang)
		# 鸢盾第 2 位换「格挡 +1」：和第 1 条重复 → 那颗键压灰并写原因
		var dup := box.button("take_%d_0" % steel.uid)
		t.check(dup != null and dup.disabled and dup.tooltip_text == UiText.t("transfer.dup"), "%s：钢圆盾的格挡 +1 与保留的第 1 条重复：压灰、写原因" % lang)
		var take := box.button("take_%d_1" % steel.uid)
		t.check(take != null and not take.disabled, "%s：钢圆盾的留白 +2 能点" % lang)
		take.pressed.emit()
		text = RU._texts(box)
		t.check(text.contains(UiText.t("transfer.preview") % [2, _line(kite, "edge", 1), _line(kite, "room", 2)]), "%s：预览第 2 条：贴边 1 → 留白 2" % lang)
		t.check(text.contains(UiText.t("transfer.keep")) and text.contains(UiText.t("transfer.eaten")), "%s：标明保留 / 整件消耗" % lang)
		t.check(box.button("confirm") == null and box.button("review") != null, "%s：预览时没有付款键，先【查看消耗】" % lang)
		t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops], [1000, 1000, 0], "%s：预览不扣" % lang)
		box.button("review").pressed.emit()
		text = RU._texts(box)
		t.check(text.contains(UiText.t("transfer.lock_note") % 2), "%s：写付款后锁第 2 位" % lang)
		t.check(text.contains(UiText.t("transfer.lose_rolls") % _line(steel, "flat", 1)), "%s：写随整件消失的格挡 +1" % lang)
		var loss: Dictionary = AffixTransfer.plan(f.meta, kite.uid, 1, steel.uid, 1, f.items)["loss"]
		t.check(text.contains(UiText.t("transfer.lose_back") % [int(loss["funds"]), int(loss["dust"])]), "%s：写放弃的回收额" % lang)
		t.check(text.contains(UiText.t("transfer.fee") % [20, 10, 980, 990]), "%s：费用 20 金 10 尘、付后 980 / 990" % lang)
		var warn := RU._label_of(box, UiText.t("transfer.warn") % [Names.of_item(steel), Names.of_item(kite), 2, _line(kite, "edge", 1), _line(kite, "room", 2)])
		var ok := box.button("confirm")
		t.check(warn != null and ok != null and not ok.disabled and ok.text == UiText.t("transfer.confirm") % Names.of_item(steel), "%s：有不可撤销提示、最终键写「消耗…并转移」" % lang)
		var area := box.confirm_area()
		t.check(area != null and warn.get_parent() == area and ok.get_parent().get_parent() == area and warn.get_index() < ok.get_parent().get_index(),
			"%s：提示和最终键在同一块确认区，提示在前" % lang)
		t.eq(box.focus_key, "cancel", "%s：默认焦点交给取消" % lang)
		box.button("cancel").pressed.emit()
		t.check(box.button("confirm") == null and box.button("review") != null and box.source == steel.uid, "%s：取消回到预览" % lang)
		t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops, f.meta.transfer_ops, wh.has_item(steel.uid)], [1000, 1000, 0, 0, true], "%s：取消不扣、不吃" % lang)
		box.button("review").pressed.emit()
		box.button("confirm").pressed.emit()
		t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops, f.meta.transfer_ops], [980, 990, 1, 1], "%s：付了 20 金 10 尘，计数各 1" % lang)
		t.eq([wh.has_item(steel.uid), wh.has_item(steel2.uid), AffixRefresh.lock_of(kite)], [false, true, 1], "%s：指定那面消失、另一面还在、锁第 2 位" % lang)
		t.check(RU._texts(box).contains(UiText.t("transfer.done") % [Names.of_item(kite), 2, _line(kite, "room", 2)]), "%s：写出转移完成" % lang)
		t.check(box.button("slot_0").disabled and not box.button("slot_1").disabled, "%s：锁位后只亮第 2 位" % lang)
		t.eq(p.transfer_items().map(func(i: ItemInstance) -> int: return i.uid), [kite.uid, steel2.uid], "%s：列表少了被吃掉那面" % lang)
		s.queue_free()
		W178._cleanup()
	UiText.lang = keep_lang


static func frame_transfer_fit(t: TestCase, root: Window) -> void:
	t.begin("P05-6 · 转移纸中英文、小中大三档字号：按键不截字，最终确认时费用、提示、最终键在可视区，纸在页面里")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			var tag := "%s %s" % [lang, tier]
			ItemInstance.reset_uid_counter()
			var f := W178._flow()
			var got := _setup(f)
			var kite: ItemInstance = got[0]
			var steel: ItemInstance = got[1]
			var s: Control = W178._screen(f, root)
			s.show_tab("smithy")
			var p = s.smithy_panel()
			p.show_group("transfer")
			var box: TransferBox = p.transfer_box()
			box.pick_item(kite.uid)
			box.pick_slot(1)
			_settle(box)
			RU._fit(t, [box.button("slot_1"), box.button("take_%d_1" % steel.uid)], tag)
			box.pick_source(steel.uid, 1)
			_settle(box)
			RU._fit(t, [box.button("review"), box.button("cancel")], tag)
			box.review()
			_settle(box)
			box._reveal_keys()     # 排版收敛后再滚一次（游戏里由 resized / 滚动范围 changed 信号触发），再排一遍让位置跟上
			_settle(box)
			RU._fit(t, [box.button("confirm"), box.button("cancel")], tag)
			var view := box.scroll_box().get_global_rect()
			var warn := RU._label_of(box, UiText.t("transfer.warn") % [Names.of_item(steel), Names.of_item(kite), 2, _line(kite, "edge", 1), _line(kite, "room", 2)])
			for c in [RU._label_of(box, UiText.t("transfer.fee") % [20, 10, 980, 990]), warn, box.button("confirm"), box.button("cancel")]:
				t.check(RU._inside(view, c), "%s：%s 在可视区（视口 %s，控件 %s，滚到 %d / %d）" % [tag, (c as Control).get("text") if c != null else "缺", view,
					(c as Control).get_global_rect() if c != null else Rect2(), box.scroll_box().scroll_vertical, int(box.scroll_box().get_v_scroll_bar().max_value)])
			t.check(s.get_global_rect().encloses(box.get_global_rect()), "%s：转移纸在页面里" % tag)
			s.queue_free()
			W178._cleanup()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
