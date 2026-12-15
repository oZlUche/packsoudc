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
