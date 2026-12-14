## P05-3 白绿：铁匠铺卷轴接标准制作 —— 清单里的配方多一行做法键（补缺 / 尘制 / 真料 / 混料），两边分开报价；
## 补缺是原来的「仅补缺料」（默认，行为不变）；尘制不暗扣仓库真料；真料按价值最低补满；清单外的配方没有这一行；中英文、三档字号键不截字
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")


static func _ready(f: GameFlow) -> void:
	f.meta.tech_levels = {"bargain": 1, "warehouse": 1, "safe_box": 1, "pack": 1, "market": 0, "smithy": 0}
	f.derive_techs()
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 1000


static func _count(f: GameFlow, id: StringName) -> int:
	return f.meta.warehouse.items().filter(func(i) -> bool: return (i as ItemInstance).def.id == id).size()


static func frame_standard_modes(t: TestCase, root: Window) -> void:
	t.begin("P05-3 · 铁匠铺：清单里的配方有做法键，补缺默认不变；尘制不扣真料、扣尘；真料扣真料；清单外没有这一行")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	_ready(f)
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var p = s.smithy_panel()
	var rec := SmithRecipeDef.find(f.smith_recipes, &"smith_shortsword")
	t.check(StandardCraft.listed(rec, f.items), "短剑在白档清单里")
	p.open_recipe(&"smith_shortsword")
	var sc: RecipeScroll = p.recipe_scroll()
	t.check(sc.mode_key("") != null and sc.mode_key("").is_visible_in_tree(), "清单里的配方：做法键这一行露出来")
	t.check(sc.mode_key("").button_pressed and p.craft_mode() == "", "默认按下「补缺」（原来的仅补缺料）")
	t.check(not sc.notice_label().visible, "补缺不写标准制作说明")
	for id in [&"iron_ore", &"iron_ore", &"hardwood_plank"]:
		f.meta.warehouse.try_add(ItemInstance.create(f.items.get_def(id), 0), true)
	f.meta.dust = 0
	sc.mode_key(StandardCraft.MODE_DUST).pressed.emit()
	t.eq(p.craft_mode(), StandardCraft.MODE_DUST, "点「尘制」：换成尘制")
	t.check(sc.mode_key(StandardCraft.MODE_DUST).button_pressed and not sc.mode_key("").button_pressed, "按下的键跟着换")
	t.check(sc.forge_key.disabled and sc.notice_label().visible and sc.notice_label().text != "", "没尘：打造灰着，说明写原因（%s）" % sc.notice_label().text)
	var need := int(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_DUST, f.items)["dust_cost"])
	f.meta.dust = need + 5
	p.rebuild()
	t.check(not sc.forge_key.disabled, "尘够了：能按")
	t.eq(sc.notice_label().text, UiText.t("craft.dust_std"), "说明：尘制是标准版")
	t.eq(sc.material_lines(), ["0+1 / 1", "0+2 / 2"] as Array[String], "素材格：真料一件不用，全是尘补")
	p.request_forge(&"smith_shortsword")
	t.eq(_count(f, &"shortsword"), 1, "尘制出一把短剑")
	t.eq([_count(f, &"iron_ore"), _count(f, &"hardwood_plank")], [2, 1], "仓库里的真料一件没动")
	t.eq([f.meta.dust, f.meta.funds], [5, 1000 - rec.funds], "扣了尘和工钱")
	sc.mode_key(StandardCraft.MODE_REAL).pressed.emit()
	t.eq(sc.material_lines(), ["1 / 1", "2 / 2"] as Array[String], "真料：素材格是会扣的真料")
	t.check(sc.notice_label().text != "" and not sc.forge_key.disabled, "真料：说明一行（%s），能按" % sc.notice_label().text)
	p.request_forge(&"smith_shortsword")
	t.eq([_count(f, &"shortsword"), _count(f, &"iron_ore"), _count(f, &"hardwood_plank")], [2, 0, 0], "真料造出第二把，真料扣光")
	t.eq(f.meta.dust, 5, "真料不扣尘")
	sc.mode_key("").pressed.emit()
	t.eq(p.craft_mode(), "", "点回「补缺」")
	t.eq(sc.material_lines(), ["0 / 1", "0 / 2"] as Array[String], "补缺照原来：有几 / 要几")
	p.show_group("bow")
	for r in f.smith_recipes:
		var rd := r as SmithRecipeDef
		if rd.group == "bow" and not StandardCraft.listed(rd, f.items):
			p.open_recipe(rd.id)
			t.check(not sc.mode_key("").is_visible_in_tree(), "清单外的 %s：没有做法键" % rd.id)
			break
	t.eq(Bare.audit(s, "p05smithy"), [] as Array[String], "没有裸字")
	s.queue_free()
	W178._cleanup()


static func frame_mode_keys_fit(t: TestCase, root: Window) -> void:
	t.begin("P05-3 · 做法键中英文、小中大三档字号都不截字，说明一行在卷轴里")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			ItemInstance.reset_uid_counter()
			var f := W178._flow()
			_ready(f)
			var s: Control = W178._screen(f, root)
			s.show_tab("smithy")
			var p = s.smithy_panel()
			p.open_recipe(&"smith_shortsword")
			p.pick_mode(StandardCraft.MODE_REAL)
			var sc: RecipeScroll = p.recipe_scroll()
			for m in ["", StandardCraft.MODE_DUST, StandardCraft.MODE_REAL, StandardCraft.MODE_MIXED]:
				var key := sc.mode_key(m)
				var font := key.get_theme_font("font")
				var w := font.get_string_size(key.text, HORIZONTAL_ALIGNMENT_LEFT, -1, key.get_theme_font_size("font_size")).x
				t.check(w <= key.size.x, "%s %s「%s」：字宽 %.0f ≤ 键宽 %.0f" % [lang, tier, key.text, w, key.size.x])
			var lab := sc.notice_label()
			var rect := lab.get_global_rect()
			t.check(sc.get_global_rect().encloses(rect), "%s %s：说明一行在卷轴里（%s）" % [lang, tier, lab.text])
			s.queue_free()
			W178._cleanup()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
