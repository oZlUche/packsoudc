## P05-3 蓝档（二）（Codex P05-3-blue.md 第 4 条）：程序驱动铁匠铺卷轴 —— 法师杖没发现时说明写原因、打造键灰着；
## 发现以后按做法报价：混料素材格写「真宝石 2 件、银锭木棍尘补」，尘制写「要实物」灰着；按混料提交做出一把
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const U := preload("res://tests/ui/test_p05_smithy_ui.gd")


static func frame_mage_staff_lock_and_quote(t: TestCase, root: Window) -> void:
	t.begin("蓝档（二）· 铁匠铺卷轴：法师杖没发现 → 说明写「还没发现」、打造灰着；发现后混料能按，尘制写「要实物」；混料提交扣 2 颗真宝石")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	U._ready(f)
	f.meta.tech_levels["staffcraft"] = 2
	f.meta.facility_levels[Smithy.ID] = 2
	f.meta.dust = 5000
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var p = s.smithy_panel()
	p.show_group("staff")
	p.open_recipe(&"smith_mage_staff")
	var sc: RecipeScroll = p.recipe_scroll()
	t.check(sc.mode_key(StandardCraft.MODE_MIXED) != null and sc.mode_key(StandardCraft.MODE_MIXED).is_visible_in_tree(), "法师杖在蓝档清单里：有做法键")
	p.pick_mode(StandardCraft.MODE_MIXED)
	t.eq(sc.notice_label().text, UiText.t("craft.not_found"), "没发现：说明写原因")
	t.check(sc.forge_key.disabled, "没发现：打造灰着")
	f.meta.found_defs["mage_staff"] = true
	for id in [&"smoky_crystal", &"mist_crystal"]:
		f.meta.warehouse.try_add(ItemInstance.create(f.items.get_def(id), 0), true)
	p.rebuild()
	t.eq(sc.notice_label().text, UiText.t("craft.mixed"), "发现后混料：说明写混料")
	t.check(not sc.forge_key.disabled, "混料能按")
	var lines := sc.material_lines()
	t.check(lines.has("2 / 2"), "宝石格：2 颗真宝石（%s）" % ", ".join(lines))
	t.eq(lines.filter(func(l: String) -> bool: return l == "0+1 / 1").size(), 2, "银锭、木棍：尘补（%s）" % ", ".join(lines))
	var quote: String = p.shown_quote()
	var rec := SmithRecipeDef.find(f.smith_recipes, &"smith_mage_staff")
	t.eq(quote, StandardCraft.quote_key(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_MIXED, f.items)), "卷轴报价 = 现算报价")
	sc.mode_key(StandardCraft.MODE_DUST).pressed.emit()
	t.eq(sc.notice_label().text, UiText.t("craft.need_real") % StandardCraft.line_name(rec, "slot:0", f.items), "尘制：说明写要实物")
	t.check(sc.forge_key.disabled, "尘制灰着")
	sc.mode_key(StandardCraft.MODE_MIXED).pressed.emit()
	p.request_forge(&"smith_mage_staff")
	t.eq(U._count(f, &"mage_staff"), 1, "混料做出一把法师杖")
	t.eq([U._count(f, &"smoky_crystal"), U._count(f, &"mist_crystal")], [0, 0], "两颗宝石扣了")
	s.queue_free()
	W178._cleanup()
