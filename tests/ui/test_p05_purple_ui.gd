## P05-3 紫档第一批（Codex P05-3-purple.md）：程序驱动铁匠铺卷轴，中英文各一遍 —— 铁匠铺 3 级、溃烂之刃没带出过 → 说明写「还没带出过」、打造灰着；
## 认证带出后按做法报价：尘制能按、说明写尘制标准版、卷轴报价 = 现算报价；按尘制提交做出一把
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const U := preload("res://tests/ui/test_p05_smithy_ui.gd")


static func frame_festering_lock_and_quote(t: TestCase, root: Window) -> void:
	t.begin("紫档第一批 · 铁匠铺卷轴（中、英）：溃烂之刃没带出过 → 说明写原因、打造灰着；带出过 → 尘制报价、能按，提交做出一把")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		ItemInstance.reset_uid_counter()
		var f := W178._flow()
		U._ready(f)
		f.meta.facility_levels[Smithy.ID] = 3
		f.meta.dust = 5000
		var s: Control = W178._screen(f, root)
		s.show_tab("smithy")
		var p = s.smithy_panel()
		p.show_group("blade")
		p.open_recipe(&"smith_festering_blade")
		var sc: RecipeScroll = p.recipe_scroll()
		t.check(sc.mode_key(StandardCraft.MODE_DUST) != null and sc.mode_key(StandardCraft.MODE_DUST).is_visible_in_tree(), "%s：溃烂之刃在紫档清单里，有做法键" % lang)
		p.pick_mode(StandardCraft.MODE_DUST)
		t.eq(sc.notice_label().text, UiText.t("craft.not_extracted"), "%s：没带出过，说明写原因（%s）" % [lang, sc.notice_label().text])
		t.check(sc.forge_key.disabled, "%s：打造灰着" % lang)
		f.meta.extracted_defs["festering_blade"] = true
		p.rebuild()
		t.eq(sc.notice_label().text, UiText.t("craft.dust_std"), "%s：带出过，尘制说明" % lang)
		t.check(not sc.forge_key.disabled, "%s：能按" % lang)
		var rec := SmithRecipeDef.find(f.smith_recipes, &"smith_festering_blade")
		t.eq(p.shown_quote(), StandardCraft.quote_key(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_DUST, f.items)), "%s：卷轴报价 = 现算报价" % lang)
		p.request_forge(&"smith_festering_blade")
		t.eq(U._count(f, &"festering_blade"), 1, "%s：尘制做出一把" % lang)
		s.queue_free()
		W178._cleanup()
	UiText.lang = keep_lang
