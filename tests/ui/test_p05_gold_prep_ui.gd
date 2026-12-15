## P05-3 金档准备（Codex tasks.md「P05-3 金档准备」）：隔离提案配置下程序驱动铁匠铺卷轴，中英文各一遍 ——
## 大魔导杖没带出过 → 说明写「还没带出过」、打造灰着；带出过、只有稀有度 2 的棱晶 → 「要宝石实物」、灰着；放进稀有度 3 的紫晶柱 → 混料报价 = 现算、能按、做出一件。
## 恢复正式配置后重画：大魔导杖不在名单（没有做法键）
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const U := preload("res://tests/ui/test_p05_smithy_ui.gd")
const G := preload("res://tests/run/test_p05_gold_prep.gd")


static func frame_grand_lock_and_quote(t: TestCase, root: Window) -> void:
	t.begin("金档准备 · 铁匠铺卷轴（提案规则，中、英）：大魔导杖没带出 → 原因；棱晶不够 → 要宝石实物；紫晶柱 → 混料报价、做出一件；恢复正式配置 → 不在名单")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		StandardCraft.set_rules_for_test(G._proposal())
		ItemInstance.reset_uid_counter()
		var f := W178._flow()
		U._ready(f)
		f.meta.tech_levels["staffcraft"] = 3
		f.derive_techs()
		f.meta.facility_levels[Smithy.ID] = 3
		f.meta.dust = 5000
		var s: Control = W178._screen(f, root)
		s.show_tab("smithy")
		var p = s.smithy_panel()
		p.show_group("staff")
		p.open_recipe(&"smith_grand_magus_staff")
		var sc: RecipeScroll = p.recipe_scroll()
		var rec := SmithRecipeDef.find(f.smith_recipes, &"smith_grand_magus_staff")
		t.check(sc.mode_key(StandardCraft.MODE_MIXED) != null and sc.mode_key(StandardCraft.MODE_MIXED).is_visible_in_tree(), "%s：提案规则下有做法键" % lang)
		p.pick_mode(StandardCraft.MODE_MIXED)
		t.eq(sc.notice_label().text, UiText.t("craft.not_extracted"), "%s：没带出过，说明写原因" % lang)
		t.check(sc.forge_key.disabled, "%s：灰着" % lang)
		f.meta.extracted_defs["grand_magus_staff"] = true
		var prism := ItemInstance.create(f.items.get_def(&"prism_crystal"))
		prism.uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(prism, true)
		p.rebuild()
		var need := UiText.t("craft.need_real") % StandardCraft.line_name(rec, "slot:1", f.items)
		t.eq(sc.notice_label().text, need, "%s：只有棱晶（稀有度 2），说明写「%s」" % [lang, need])
		t.check(sc.forge_key.disabled, "%s：还是灰着" % lang)
		var pillar := ItemInstance.create(f.items.get_def(&"amethyst_pillar"))
		pillar.uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(pillar, true)
		p.rebuild()
		t.check(not sc.forge_key.disabled, "%s：放进紫晶柱（稀有度 3），能按" % lang)
		t.eq(p.shown_quote(), StandardCraft.quote_key(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_MIXED, f.items)), "%s：卷轴报价 = 现算报价" % lang)
		p.request_forge(&"smith_grand_magus_staff")
		t.eq(U._count(f, &"grand_magus_staff"), 1, "%s：做出一件" % lang)
		t.check(not f.meta.warehouse.has_item(pillar.uid) and f.meta.warehouse.has_item(prism.uid), "%s：扣紫晶柱、棱晶还在" % lang)
		StandardCraft.set_rules_for_test(StandardCraft.load_rules(StandardCraft.PATH))
		p.rebuild()
		t.check(sc.mode_key(StandardCraft.MODE_MIXED) == null or not sc.mode_key(StandardCraft.MODE_MIXED).is_visible_in_tree(), "%s：恢复正式配置，没有做法键（金档关）" % lang)
		s.queue_free()
		W178._cleanup()
	UiText.lang = keep_lang
