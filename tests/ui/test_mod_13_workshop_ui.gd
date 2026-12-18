## MOD-13 工作台开关 · 铁匠铺界面：按钮与直调同判。开发覆盖关补一条 / 转移收起页签键；首次锁位关时刷新纸写「首次锁定位暂未开放」、付费键灰着、
## 不提锁位警告，和直调给的一句相同；去掉覆盖都回来
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const RU := preload("res://tests/ui/test_p05_refresh_ui.gd")
const RB := preload("res://tests/ui/test_p05_rollback_ui.gd")
const SW := preload("res://core/meta/mod_11/mod11_workshop_switches.gd")


static func frame_workshop_entries(t: TestCase, root: Window) -> void:
	t.begin("MOD-13 · 铁匠铺：开发覆盖关补一条、转移 → 页签收起、点不开；首次锁位关 → 刷新纸写原因、付费键灰、与直调同一句；去掉覆盖回来")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		ItemInstance.reset_uid_counter()
		var f := W178._flow()
		var staff := RU._setup(f)
		var s: Control = W178._screen(f, root)
		s.show_tab("smithy")
		var p = s.smithy_panel()
		t.eq(RB._shown(p), [true, true, true], "%s：全开三个入口都在" % lang)
		f.workshop_dev = {SW.FILL: false, SW.TRANSFER: false}
		p.rebuild()
		t.eq(RB._shown(p), [true, false, false], "%s：关补一条、转移：两个页签收起" % lang)
		p.show_group("transfer")
		t.check(p.selected_group() != "transfer", "%s：点不开关着的转移" % lang)
		f.workshop_dev = {"items.affix_lock": false}
		p.rebuild()
		t.eq(RB._shown(p), [true, true, true], "%s：只关首次锁位（旧名）：入口都在" % lang)
		p.show_group("refresh")
		var box: RefreshBox = p.refresh_box()
		box.pick_item(staff.uid)
		box.pick_slot(2)
		var text := RU._texts(box)
		var why := UiText.t("refresh.first_lock_off")
		t.check(text.contains(why) and box.button("confirm").disabled, "%s：刷新纸写「%s」，付费键灰" % [lang, why])
		t.check(not text.contains(UiText.t("refresh.warn")), "%s：不再提锁位警告" % lang)
		var funds := f.meta.funds
		t.eq([f.refresh_affix(staff.uid, 2, box.quote), f.meta.funds], [why, funds], "%s：直调同一句，没扣钱" % lang)
		f.workshop_dev = {}
		box.rebuild()
		t.check(not box.button("confirm").disabled and RU._texts(box).contains(UiText.t("refresh.warn")), "%s：去掉覆盖：能付，警告回来" % lang)
		s.queue_free()
		W178._cleanup()
	UiText.lang = keep_lang
