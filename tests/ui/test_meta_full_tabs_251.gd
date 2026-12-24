## 251 补充二 §12（作者 10-25 14:20「集市里不需要显示仓库，铁匠铺里也不需要，重来」；14:21「铁匠铺的合成界面应该是铁砧配色的」）：
## 集市 / 铁匠铺两页整页（右列仓库收起、中列吃满，切回别的页恢复；买下 / 打好照样进仓库，告示说「进了仓库」）；
## 铁匠铺：左列大类、中间格子、底下详情、右边选料（12-24 草图）
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const Shops := preload("res://tests/ui/test_base_shops_ui_251.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")


static func frame_full_tabs(t: TestCase, root: Window) -> void:
	t.begin("251 补充二 §12.1：集市 / 铁匠铺整页 —— 不露仓库、吃满整宽；买一件进仓库、告示说「进了仓库」")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	Shops._levels(f, 1, 1)
	f.meta.funds = 100000
	var s: Control = W178._screen(f, root)
	for tab in ["market", "smithy"]:
		s.show_tab(tab)
		s.layout()
		t.check(not s._right.visible and not s.shelf().is_visible_in_tree(), "%s：不露仓库" % tab)
		t.eq(s.middle_width(Vector2(1600, 1000)), 1600.0 - 2.0 * s.MARGIN, "%s：吃满整宽" % tab)
	s.show_tab("market")
	var p = s.market_panel()
	var n := f.meta.warehouse.item_count()
	t.eq(p.buy(0), "", "买第一格")
	t.eq(f.meta.warehouse.item_count(), n + 1, "看不见仓库也照样进仓库")
	t.check(s.notice_layer().current_text().contains("进了仓库"), "告示说进了仓库（%s）" % s.notice_layer().current_text())
	s.queue_free()
	W178._cleanup()


static func frame_smithy_stage(t: TestCase, root: Window) -> void:
	t.begin("铁匠铺按 12-24 草图：默认全部；点一格底下出详情、铺子不换页；【仓库选料】→【补齐缺料】→【打造】，有更便宜的没用上才先核对；Esc 一层一层退；打好告示说「进了仓库」")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	Shops._levels(f, 0, 1)
	f.meta.funds = 1000
	f.smith_recipes = SmithRecipeDef.load_all()
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var p = s.smithy_panel()
	t.eq(p.selected_group(), "all", "默认全部")
	t.check((p.group_key("staff") as CatKey).dim and not p.group_key("staff").disabled, "252：法杖科技没点：压灰、还能点")
	var id := &"smith_shortsword"
	var key: Button = p.forge_button(id)
	t.check(p.drawer().visible and not p.picker().visible and p.opened() == id, "点一格：底下出详情")
	t.eq(key.text, UiText.t("smithy.pick_title"), "主键先是【仓库选料】")
	t.check(key.disabled, "一样料都没有：灰着")
	var cheap: Array = []
	for m in [&"iron_ore", &"iron_ore", &"hardwood_plank"]:
		var it := ItemInstance.create(f.items.get_def(m), f.meta.allocate_uid())
		f.meta.warehouse.try_add(it, true)
		cheap.append(it)
	t.check(not (p.group_key("blade") as CatKey).dim and not key.disabled, "齐了：刀剑不再压灰、主键亮")
	p.press_main()
	t.check(p.picker().visible and p.picker().line() != "", "右边出选料")
	t.eq(key.text, UiText.t("smithy.fill"), "主键变【补齐缺料】")
	t.eq(Bare.audit(s, "smithy_pick"), [] as Array[String], "没有裸字")
	p.press_main()
	t.eq(key.text, UiText.t("smithy.forge"), "补齐了、没有更便宜的剩着：直接【打造】")
	t.check(s.escape() and not p.picker().visible and p.opened() == id, "Esc：先收选料")
	t.check(s.escape() and p.opened() == &"" and s.page() == "smithy", "再 Esc：收详情，还在铁匠铺")
	p.open_recipe(id)
	p.press_main()
	p.press_main()
	p.press_main()
	t.check(cheap.all(func(it: ItemInstance) -> bool: return not f.meta.warehouse.has_item(it.uid)), "打了：料扣了")
	t.check(s.notice_layer().current_text().contains("进了仓库"), "告示说进了仓库（%s）" % s.notice_layer().current_text())
	s.queue_free()
	W178._cleanup()
