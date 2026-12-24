## 251（作者 2026-10-24）：基地铁匠铺 —— 默认 1 级（262），科技「高级配方」再升两级（会打绿 / 蓝 / 紫的配方）；配方是数据（素材各几件 + 钱 → 一件武器 / 防具）；
## 只吃仓库里没锁的，产物进仓库、图鉴点亮；级不够 / 缺素材 / 钱不够 / 仓库满都不打、什么也不动；导入器拦产物不是装备、id 不存在的配方
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")


## 铁匠铺第 [param lv] 级（262：默认就是 1 级）
static func _meta(lv: int) -> MetaState:
	var m := T110._meta()
	m.facility_levels[Smithy.ID] = lv
	return m


static func _recipe(out: StringName, inputs: Dictionary, funds: int, lv: int = 1) -> SmithRecipeDef:
	var r := SmithRecipeDef.new()
	r.id = StringName("t_" + String(out))
	r.output = out
	r.inputs = inputs
	r.funds = funds
	r.level = lv
	return r


static func run_content(t: TestCase) -> void:
	t.begin("251 §三 / 262：内容 —— 科技「高级配方」（id 还是 smithy）两级、319 起是机制树的根（没有前置）；首批 14 张配方，产物都是装备、素材都在、级 1 ～ 3")
	var def := load(ContentPaths.asset_file("techs", "smithy")) as TechDef
	t.not_null(def, "科技资产在")
	if def == null:
		return
	t.eq(def.max_level(), 2, "两级（262：铁匠铺默认就有）")
	t.eq(Smithy.level(T110._meta()), 1, "262：没点科技，铁匠铺 1 级")
	t.eq(def.requires, [] as Array[StringName], "319：机制树的根，没有前置")
	t.check(def.is_mechanism(), "319：在机制树上")
	t.check(def.effect is TechFacility and (def.effect as TechFacility).facility == Smithy.ID, "tech_facility(smithy)")
	var db := T110._db()
	var all := SmithRecipeDef.load_all()
	t.eq(all.size(), 88, "THROW-01 五件扔的；INSTR-01 五件乐器；14 张 + 252 的 6 张，10-31 棉甲那张删了；310 金武材料打造 15 张；改造 D 拆了 82 张砧升级；346 加铜锭冶炼；MAP03-D 加避雷针；MAP04-D 根银矿冶炼 + 矿灯；MAP05-E 手炉；GEAR-01 新地图七件；GEAR-02 渡口五件；MAP06-E 修枝刀；EXTRACT-01 信号烟；MAP07-E 系缆棒、货网；SHIELD-01 五面盾；FLASK-01 瓶罐四样；ARROW-01 四种箭；GLOVE-01 手套靴子七件")
	var ok := true
	for r in all:
		var o := db.get_def(r.output)
		var kinds := [&"material"] if r.group == SmithRecipeDef.SMELT else [&"weapon", &"armor", &"shield", &"gear_plug", &"component", &"trinket", &"ammo", &"charm"]     # MAP04-D：矿灯是饰物；ARROW-01：箭是弹药
		ok = ok and o != null and (o.is_bag or kinds.any(func(tag): return o.tags.has(tag)))     # MAP07-E：货网是包
		ok = ok and r.level >= 1 and r.level <= 3 and (r.funds > 0 or r.group == SmithRecipeDef.CHARM) and not (r.inputs.is_empty() and r.slots().is_empty())
		for k in r.inputs:
			ok = ok and db.get_def(StringName(String(k))) != null and int(r.inputs[k]) >= 1
	t.check(ok, "产物都是装备（冶炼的是素材）、素材都在、级 1 ～ 3")


static func run_forge(t: TestCase) -> void:
	t.begin("251 §三：打造 —— 级不够不打；缺一件不打；齐了：素材按数扣、钱扣、仓库多一件产物、图鉴点亮；锁住的素材不算有")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var r := _recipe(&"shortsword", {"iron_ore": 2, "hardwood_plank": 1}, 40)
	var m := _meta(0)     # 0 级只有手改存档 / 开发区才有
	m.funds = 100
	t.eq(Smithy.can_forge(m, r, db), UiText.t("smithy.need_level") % 1, "0 级：级不够")
	m.facility_levels[Smithy.ID] = 1
	var ore1 := T110._add(m, db, &"iron_ore")
	T110._add(m, db, &"hardwood_plank")
	t.eq(Smithy.can_forge(m, r, db), UiText.t("smithy.missing"), "铁矿石只有一件：缺素材")
	t.is_null(Smithy.forge(m, r, db), "缺素材：不打")
	var ore2 := T110._add(m, db, &"iron_ore")
	ore2.set_locked(true)
	t.eq(int(Smithy.have(m, r)["iron_ore"]), 1, "锁住的不算有")
	t.eq(Smithy.can_forge(m, r, db), UiText.t("smithy.missing"), "锁住的那件不吃")
	ore2.set_locked(false)
	m.funds = 39
	t.eq(Smithy.can_forge(m, r, db), UiText.t("smithy.no_funds"), "钱不够")
	m.funds = 100
	t.eq(Smithy.can_forge(m, r, db), "", "齐了")
	var got := Smithy.forge(m, r, db)
	t.not_null(got, "打出来了")
	t.eq(m.funds, 60, "扣了 40 币")
	t.check(not m.warehouse.has_item(ore1.uid) and not m.warehouse.has_item(ore2.uid), "两件铁矿石扣了")
	t.eq(m.warehouse.items().filter(func(i): return (i as ItemInstance).def.id == &"hardwood_plank").size(), 0, "硬木板扣了")
	t.check(got != null and m.warehouse.has_item(got.uid) and got.def.id == &"shortsword", "仓库里多了一把短剑")
	t.check(m.codex_lit(&"shortsword"), "图鉴点亮")
	var hi := _recipe(&"longbow", {"oak_log": 1}, 1, 2)
	T110._add(m, db, &"oak_log")
	t.eq(Smithy.can_forge(m, hi, db), UiText.t("smithy.need_level") % 2, "1 级打不了 2 级的配方")
	t.check(Smithy.knows(m, r) and r.level <= Smithy.level(m) and Smithy.knows(m, hi) and hi.level > Smithy.level(m), "分成会打的 / 还不会的")


static func run_full(t: TestCase) -> void:
	t.begin("251 §三：仓库满（产物放不下）不打、不扣素材、不扣钱")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var r := _recipe(&"warhammer", {"oak_log": 1}, 10)
	var m := _meta(1)
	m.funds = 100
	T110._add(m, db, &"oak_log")
	while T110._add(m, db, &"rope_coil") != null:
		pass
	var n := m.warehouse.item_count()
	if m.warehouse.can_admit(db.get_def(&"warhammer")):
		t.check(false, "仓库没塞满")
		return
	t.eq(Smithy.can_forge(m, r, db), UiText.t("smithy.full"), "说放不下")
	t.is_null(Smithy.forge(m, r, db), "不打")
	t.check(m.funds == 100 and m.warehouse.item_count() == n, "钱与素材都不动")


static func run_import(t: TestCase) -> void:
	t.begin("251 §三：导入器 —— 产物不是武器 / 防具 / 盾 / 插件、产物或素材 id 不存在、级不在 1 ～ 3、件数 < 1 都报错")
	var ctx := ContentImporter.Context.new()
	var db := T110._db()
	for id in db.ids():
		ctx.items[id] = db.get_def(id)
	var cases := [
		[{"id": "a", "output": "oak_log", "inputs": {"iron_ore": 1}, "funds": 1}, "产物不是装备"],
		[{"id": "b", "output": "no_such_251", "inputs": {"iron_ore": 1}, "funds": 1}, "产物 id 不存在"],
		[{"id": "c", "output": "shortsword", "inputs": {"no_such_251": 1}, "funds": 1}, "素材 id 不存在"],
		[{"id": "d", "output": "shortsword", "inputs": {"iron_ore": 0}, "funds": 1}, "件数 0"],
		[{"id": "e", "output": "shortsword", "inputs": {}, "funds": 1}, "没有素材"],
		[{"id": "g", "output": "shortsword", "inputs": {"iron_ore": 2}, "funds": 40}, "补充一：没写大类"],
		[{"id": "h", "output": "shortsword", "inputs": {"iron_ore": 2}, "funds": 40, "group": "spear"}, "补充一：大类不在六个里"],
	]
	for c in cases:
		var rep := ImportReport.new()
		ContentImporter.import_smith_recipe(c[0], ctx, rep)
		t.check(not rep.ok(), "%s：报错" % c[1])
	var good := ImportReport.new()
	ContentImporter.import_smith_recipe({"id": "f", "output": "shortsword", "inputs": {"iron_ore": 2}, "funds": 40, "group": "blade"}, ctx, good)
	t.check(good.ok(), "正常的不报错")


static func run_groups(t: TestCase) -> void:
	t.begin("251 补充一 §10.2：配方分六个大类（刀剑 / 斧锤 / 弓 / 法杖 / 盾 / 护甲）—— 首批 14 张各归各的，法杖暂空")
	var by := {}
	for g in SmithRecipeDef.GROUPS:
		by[g] = []
	for r in SmithRecipeDef.load_all():
		t.check(SmithRecipeDef.GROUPS.has(r.group), "%s 有大类（%s）" % [r.id, r.group])
		if by.has(r.group) and not String(r.id).begins_with("anvil_") and not String(r.id).begins_with("forge_"):     # 279 的升蓝另有测试；310 的金武打造见 test_smith_counts_310
			(by[r.group] as Array).append(String(r.output))
	for g in by:
		(by[g] as Array).sort()
	t.eq(by["blade"], ["antler_pike", "bloodletter", "cleaver", "festering_blade", "fish_spear", "longsword", "mithril_sword", "pincer_shears", "pruning_knife", "returning_blade", "shortsword"], "刀剑")
	t.eq(by["hammer"], ["belaying_pin", "juggling_axes", "pendulum_blade", "storm_maul", "warhammer"], "斧锤")
	t.eq(by["bow"], ["gravel_arrows", "hook_arrows", "longbow", "ram_horn_bow", "shortbow", "sling_stones", "swift_darts", "threaded_arrows", "whistling_arrows"], "弓")
	t.eq(by["staff"], ["frost_wand", "grand_magus_staff", "mage_staff", "magic_staff", "magus_staff", "struck_staff"], "252：法杖")
	t.eq(by["smelt"], ["copper_ingot", "mithril_ingot", "silver_ingot", "silver_ingot"], "252：冶炼两张；346 加铜锭；MAP04-D 根银矿也炼银锭")
	t.eq(by["shield"], ["antler_guard", "crab_shield", "oilskin_umbrella", "ring_shield", "round_shield", "spiked_board", "spring_buckler", "wax_shield"], "盾")
	t.eq(by["armor"], ["down_vest", "leather_armor", "plate_cuirass"], "护甲（10-31 棉甲删了）")
	t.eq(by["charm"], ["charm_guard", "charm_haste", "charm_silence"], "CHARM-01 写符")
	t.eq(by["trinket"], ["acid_vial", "bone_flute", "caltrops", "cargo_net", "ember_box", "falconer_glove", "felt_boots", "fire_jar", "hand_bell", "hand_warmer", "hide_drum", "horn_lute", "last_resort", "left_glove", "lime_pouch", "mailed_fists", "miners_lamp", "nailed_boots", "reed_pipe", "rope_gloves", "signal_smoke", "soft_soles", "spore_sachet"], "饰物：THROW-01 扔包、GLOVE-01 手套靴子七件、EXTRACT-01 信号烟、MAP07-E 货网、MAP04-D 矿灯、MAP05-E 手炉、GEAR-01 孢子香囊、GEAR-02 炭盒、FLASK-01 瓶罐四样")
	for g in SmithRecipeDef.GROUPS:
		t.check(UiText.t("smithy.group_" + g) != "smithy.group_" + g, "%s 有名字" % g)


## 游戏测试 v4.45：铺子里法杖排成 魔法杖、法师杖、大魔导杖、魔导杖（同级按文件名）—— 同级按产物档次排
static func run_sorted_by_tier(t: TestCase) -> void:
	t.begin("游戏测试 v4.45 · 铁匠铺配方顺序：先按铺子级数，同级按产物稀有度（魔导杖在大魔导杖前），再按 id")
	var f := GameFlow.new()
	f.items = T110._db()
	f.smith_recipes = SmithRecipeDef.load_all()
	var staffs: Array[String] = []
	for r in f.sorted_smith_recipes():
		if r.group == "staff":
			staffs.append(String(r.output))
	t.eq(staffs, ["magic_staff", "struck_staff", "frost_wand", "mage_staff", "magus_staff", "grand_magus_staff"] as Array[String], "法杖：魔法杖 → 雷木杖（GEAR-01）→ 霜杖（GEAR-02）→ 法师杖 → 魔导杖 → 大魔导杖")
	var sorted := f.sorted_smith_recipes()
	var ok := true
	for i in range(1, sorted.size()):
		var a := sorted[i - 1]
		var b := sorted[i]
		ok = ok and (a.level < b.level or (a.level == b.level and f.items.get_def(a.output).rarity <= f.items.get_def(b.output).rarity))
	t.check(ok, "整张表：级数不降，同级稀有度不降")

