## P05-5 补空槽 · 铁匠铺「补一条」页签（程序驱动，中英文）：列件（零条件也列）→ 选件看容量、候选、概率、生效条件 →
## 确认区先写费用、余额、「随机追加一条，直接生效，不能重选」再是付款键 → 取消不扣 → 付费直接写上 → 满槽、空池、刷新待选压灰付款键；
## 三档字号按键不截字、确认区在可视区
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const U := preload("res://tests/ui/test_p05_smithy_ui.gd")
const R := preload("res://tests/run/test_p05_refresh.gd")
const F := preload("res://tests/run/test_p05_fill.gd")
const RU := preload("res://tests/ui/test_p05_refresh_ui.gd")


## 仓库：零条绿装（尘制）、锁首条的蓝装、3 / 4 的金杖（补不满）
static func _setup(f: GameFlow) -> Array:
	U._ready(f)
	f.meta.funds = 1000
	f.meta.dust = 1000
	var out: Array = []
	for inst in [F._bare(f.items, F.GREEN), F._blue_locked(f.items), R._staff(f.items, ["flat", "pct", "edge"])]:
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


static func frame_fill_flow(t: TestCase, root: Window) -> void:
	t.begin("P05-5 · 补一条页签（中、英）：零条件在列、看报价、提示在付款键前、取消不扣、付费直接写上、满槽灰键、刷新待选时拒绝")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		ItemInstance.reset_uid_counter()
		var f := W178._flow()
		var got := _setup(f)
		var axe: ItemInstance = got[0]
		var blue: ItemInstance = got[1]
		var staff: ItemInstance = got[2]
		var s: Control = W178._screen(f, root)
		s.show_tab("smithy")
		var p = s.smithy_panel()
		p.show_group("fill")
		t.eq(p.selected_group(), "fill", "%s：落在补一条页签" % lang)
		var box: FillBox = p.fill_box()
		t.check(box.is_visible_in_tree() and not p.refresh_box().is_visible_in_tree(), "%s：砧位上是补槽纸" % lang)
		t.eq(p.fill_items().map(func(i: ItemInstance) -> int: return i.uid), [axe.uid, blue.uid, staff.uid], "%s：零条绿装也列出来" % lang)
		t.check(not p.refresh_items().has(axe), "%s：刷新页签不列零条件（两边各列各的）" % lang)
		t.check(RU._texts(box).contains(UiText.t("fill.pick_item")), "%s：没选件写「选一件」" % lang)
		box.pick_item(axe.uid)
		var text := RU._texts(box)
		t.check(text.contains(UiText.t("fill.slots") % [0, 1]) and text.contains(UiText.t("fill.none")), "%s：词条 0 / 1、还没有词条" % lang)
		t.check(text.contains(UiText.t("fill.fee") % [20, 10]) and text.contains(UiText.t("refresh.balance") % [1000, 1000]), "%s：费用、余额" % lang)
		t.check(text.contains(UiText.t("refresh.chance") % [AffixRefresh.line_text(axe.def, "dust", "flat", 1), 31]), "%s：候选带概率" % lang)
		t.check(text.contains(UiText.t("refresh.need") % AffixRefresh.need_text("edge")), "%s：条件词条写生效条件" % lang)
		var warn := RU._label_of(box, UiText.t("fill.warn"))
		var ok := box.button("confirm")
		t.check(warn != null and ok != null and not ok.disabled, "%s：有提示、付款键可点" % lang)
		var area := box.confirm_area()
		t.check(area != null and warn.get_parent() == area and ok.get_parent().get_parent() == area and warn.get_index() < ok.get_parent().get_index(),
			"%s：费用、提示、付款键在同一块确认区，提示在前" % lang)
		box.button("cancel").pressed.emit()
		t.eq([box.uid, f.meta.funds, f.meta.dust, f.meta.process_ops, axe.state.has(ItemAffixes.KEY)], [-1, 1000, 1000, 0, false], "%s：取消：没扣、没抽、没建词条" % lang)
		box.pick_item(axe.uid)
		box.button("confirm").pressed.emit()
		t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops, f.meta.fill_ops], [980, 990, 1, 1], "%s：付了 20 金 10 尘" % lang)
		var roll: Dictionary = (ItemAffixes.of(axe)["rolls"] as Array)[0]
		text = RU._texts(box)
		t.check(text.contains(UiText.t("fill.added") % AffixRefresh.line_text(axe.def, "dust", String(roll["id"]), int(roll["value"]))), "%s：写出补上了哪条" % lang)
		t.check(text.contains(UiText.t("fill.full")) and box.button("confirm").disabled, "%s：补满：已达槽位上限、付款键灰" % lang)
		box.pick_item(staff.uid)
		t.check(RU._texts(box).contains(UiText.t("fill.empty")) and box.button("confirm").disabled, "%s：金杖：仍有空位但没有可添加的词条" % lang)
		# 锁首条的蓝装：补后锁位还在
		box.pick_item(blue.uid)
		box.button("confirm").pressed.emit()
		t.eq([AffixRefresh.lock_of(blue), (ItemAffixes.of(blue)["rolls"] as Array).size(), f.meta.funds], [0, 2, 940], "%s：蓝装补到 2 条、锁位不动、扣 40" % lang)
		# 刷新待选期间：补槽拒绝
		p.show_group("refresh")
		var rb: RefreshBox = p.refresh_box()
		rb.pick_item(staff.uid)
		rb.pick_slot(2)
		rb.confirm()
		t.check(not f.meta.process_pending.is_empty(), "%s：刷新留着待选" % lang)
		p.show_group("fill")
		var funds := f.meta.funds
		box.cancel()
		box.pick_item(blue.uid)
		t.check(RU._texts(box).contains(UiText.t("fill.pending")) and box.button("confirm").disabled, "%s：有刷新待选：说明原因、付款键灰" % lang)
		t.eq(f.meta.funds, funds, "%s：没扣" % lang)
		s.queue_free()
		W178._cleanup()
	UiText.lang = keep_lang


static func frame_fill_fit(t: TestCase, root: Window) -> void:
	t.begin("P05-5 · 补槽纸中英文、小中大三档字号：按键不截字，费用、提示、付款键在可视区，纸在页面里")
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
			var s: Control = W178._screen(f, root)
			s.show_tab("smithy")
			var p = s.smithy_panel()
			p.show_group("fill")
			var box: FillBox = p.fill_box()
			box.pick_item((got[1] as ItemInstance).uid)
			_settle(box)
			RU._fit(t, [box.button("confirm"), box.button("cancel")], tag)
			var view := (box.get_child(0) as ScrollContainer).get_global_rect()
			for c in [RU._label_of(box, UiText.t("fill.fee") % [40, 20]), RU._label_of(box, UiText.t("fill.warn")), box.button("confirm")]:
				t.check(RU._inside(view, c), "%s：%s 在可视区（视口 %s）" % [tag, (c as Control).get("text") if c != null else "缺", view])
			t.check(s.get_global_rect().encloses(box.get_global_rect()), "%s：补槽纸在页面里" % tag)
			s.queue_free()
			W178._cleanup()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
