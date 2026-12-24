## P05-3 蓝档（二）（Codex docs/collaboration/推进/P05-3-blue.md 方案 B、QA-Blue-Gem）：法师杖标准制作的宝石格必须用实物 ——
## 规则在 craft_rules real_only 里按配方、按材料格种类声明（[method StandardCraft.real_keys]），件数和最低品质照原配方读；
## 纯尘、缺量、锁定、低品质、同一件占两格、报价后换料都拒绝且零变化；混料只能补银锭、木棍，不送词条；补缺路线和别的宝石配方照旧能补。
## 另走法师杖、板甲、放血刀的实际发现 → 战败结算 → 重载 → 制作入仓
extends RefCounted

const C := preload("res://tests/run/test_p05_craft.gd")
const F := preload("res://tests/run/test_p04_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "p05_blue_gem"
const MAGE := "smith_mage_staff"
const GEMS: Array[StringName] = [&"smoky_crystal", &"mist_crystal"]     # 宝石格最低稀有度 1：这两件合格
const LOW_GEM := &"crystal_shards"     # 稀有度 0：品质不够
## 普通搜索第一个点搜三次就翻出（scan 1..800，同 test_p05_blue ROUTE_SEED 的找法）
const SEEDS := {"mage_staff": 63, "plate_cuirass": 25, "bloodletter": 127}


static func _mage_meta() -> MetaState:
	var m := C._ready_for(C._recipe(MAGE))
	m.found_defs["mage_staff"] = true
	return m


static func _state(m: MetaState) -> String:
	return C._state(m)


static func _count(m: MetaState, id: StringName) -> int:
	return m.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()


static func run_config(t: TestCase) -> void:
	t.begin("蓝档（二）· 配置：real_only 按配方和材料格种类声明，导入校验配方、格子、写法；写错的那张关着不退回尘补；旧配置（名单里没法师杖）不开")
	var items := C._items()
	var mage := C._recipe(MAGE)
	var all := SmithRecipeDef.load_all()
	t.eq(StandardCraft.validate_real_only(all), [] as Array[String], "现在的配置导入校验通过")
	t.eq(StandardCraft.real_keys(mage), ["slot:0"] as Array[String], "法师杖：宝石格（按种类对上第 0 格）")
	t.eq([int(mage.slots()[0]["count"]), int(mage.slots()[0]["min"])], [2, 1], "件数 2、最低稀有度 1 照原配方读")
	var m := _mage_meta()
	t.eq(StandardCraft.why_closed(m, mage, items), "", "法师杖已发现、铁匠铺 2 级、法杖工艺 2 级：开")
	var keep := StandardCraft.rules()
	var bad_cases := {
		"不存在的配方": {"smith_no_such": [{"slot": "gem"}]},
		"配方里没有的格": {MAGE: [{"slot": "metal"}]},
		"配方里没有的材料": {MAGE: [{"input": "steel_ingot"}]},
		"写法不对": {MAGE: [{"gem": 2}]},
		"空数组": {MAGE: []},
	}
	for k in bad_cases:
		var r := keep.duplicate(true)
		r["real_only"] = bad_cases[k]
		t.check(not StandardCraft.validate_real_only(all, r).is_empty(), "%s：导入报错（%s）" % [k, ", ".join(StandardCraft.validate_real_only(all, r))])
	for k in ["配方里没有的格", "配方里没有的材料", "写法不对"]:
		var r := keep.duplicate(true)
		r["real_only"] = bad_cases[k]
		t.eq(StandardCraft.why_closed(m, mage, items, r), UiText.t("craft.rule_bad"), "%s：法师杖关着，不退回尘补" % k)
	var old := keep.duplicate(true)
	old.erase("real_only")
	(old["tiers"]["2"]["recipes"] as Array).erase(MAGE)
	StandardCraft.set_rules_for_test(old)
	t.eq(StandardCraft.why_closed(m, mage, items), UiText.t("craft.not_listed"), "旧配置（名单里没有法师杖）：不开")
	StandardCraft.set_rules_for_test(StandardCraft.load_rules(StandardCraft.PATH))
	var other := C._recipe("forge_flame_meteor_maul")
	t.eq(StandardCraft.real_keys(other), [] as Array[String], "别的宝石配方（专属焰纹陨铁大锤）没声明：不受影响（大魔导杖 P05-3-gold 已声明）")
	t.check(Alchemy.line_cost(other, "slot:0", items) >= 0 and Alchemy.line_cost(mage, "slot:0", items) >= 0, "全局炼金规则没动：宝石格的尘价照旧")


static func run_rejects(t: TestCase) -> void:
	t.begin("蓝档（二）· 法师杖负例：纯尘、0 颗、1 颗、锁住、品质不够、同一件占两格、直接调铁匠铺尘补宝石 —— 报价给原因，提交不了，零变化")
	var items := C._items()
	var rec := C._recipe(MAGE)
	var gem_name := StandardCraft.line_name(rec, "slot:0", items)
	var need := UiText.t("craft.need_real") % gem_name
	t.check(gem_name != "gem" and gem_name != "", "提示里写种类名「%s」，不是内部键" % gem_name)
	var m := _mage_meta()
	var p := StandardCraft.plan(m, rec, StandardCraft.MODE_DUST, items)
	t.eq(String(p["why"]), need, "纯尘：要宝石实物")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)["why"]), need, "混料 · 0 颗宝石：要宝石实物")
	t.check(String(StandardCraft.plan(m, rec, StandardCraft.MODE_REAL, items)["why"]) != "", "全真料 · 什么都没有：做不了")
	var before := _state(m)
	for mode in StandardCraft.MODES:
		t.check(StandardCraft.craft(m, rec, mode, items) == null, "%s · 0 颗：提交不了" % mode)
	var full_dust := {"silver_ingot": 1, "wooden_stick": 1, "slot:0": 2}
	var empty := {"silver_ingot": [], "wooden_stick": [], "slot:0": []}
	t.eq(Smithy.can_forge(m, rec, items, full_dust, true), need, "直接调铁匠铺（standard）尘补宝石：拒")
	t.check(Smithy.forge(m, rec, items, full_dust, empty, true) == null, "直接调铁匠铺（standard）：做不出")
	t.eq(_state(m), before, "0 颗：资金、尘、仓库、次数、首制、图鉴都没动")
	var g1 := C._add(m, items, GEMS[0])
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)["why"]), need, "1 颗：混料不能用尘补第二颗")
	var dust_one := {"silver_ingot": 1, "wooden_stick": 1, "slot:0": 1}
	t.eq(Smithy.can_forge(m, rec, items, dust_one, true), need, "直接调铁匠铺补 1 颗宝石：拒")
	before = _state(m)
	t.check(StandardCraft.craft(m, rec, StandardCraft.MODE_MIXED, items) == null, "1 颗：提交不了")
	t.eq(_state(m), before, "1 颗：零变化")
	var g2 := C._add(m, items, GEMS[1])
	g2.set_locked(true)
	var locked := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
	t.eq([String(locked["why"]), int((locked["held"] as Dictionary).get(StandardCraft.HOLD_LOCKED, 0))], [need, 1], "第二颗锁住：自动配料不用、也不拿尘顶")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items, {"slot:0": [g1.uid, g2.uid]})["why"]), UiText.t("smithy.missing"), "手挑锁住的那颗：拒")
	before = _state(m)
	t.check(StandardCraft.craft(m, rec, StandardCraft.MODE_MIXED, items, {"slot:0": [g1.uid, g2.uid]}) == null, "锁住：提交不了")
	t.eq(_state(m), before, "锁住：零变化")
	g2.set_locked(false)
	m.warehouse.remove(g2.uid)
	var low := C._add(m, items, LOW_GEM)
	t.check(not Smithy.line_fits(rec, "slot:0", low), "%s 稀有度 %d 低于 1：不合格" % [LOW_GEM, low.def.rarity])
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)["why"]), need, "1 颗合格 + 1 颗品质不够：要宝石实物")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items, {"slot:0": [g1.uid, low.uid]})["why"]), UiText.t("smithy.missing"), "手挑品质不够的：拒")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items, {"slot:0": [g1.uid, g1.uid]})["why"]), UiText.t("smithy.missing"), "同一颗占两格：拒")
	before = _state(m)
	t.check(StandardCraft.craft(m, rec, StandardCraft.MODE_MIXED, items, {"slot:0": [g1.uid, g1.uid]}) == null, "同一颗占两格：提交不了")
	t.check(Smithy.forge(m, rec, items, {"silver_ingot": 1, "wooden_stick": 1}, {"silver_ingot": [], "wooden_stick": [], "slot:0": [g1.uid, g1.uid]}, true) == null, "直接调铁匠铺同一颗占两格：做不出")
	t.eq(_state(m), before, "品质不够、重复占用：零变化")


static func run_quote_changed(t: TestCase) -> void:
	t.begin("蓝档（二）· 报价后换料、锁料：旧报价提交原子拒绝，资金、尘、物品、制作次数都不变；刷新后的报价照常能做")
	var c := P00._route_content()
	var items := c.items
	var rec := C._recipe(MAGE)
	var f := S.flow(c, SLOT, 0.0)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta = _mage_meta()
	var a := C._add(f.meta, items, GEMS[0])
	var b := C._add(f.meta, items, GEMS[1])
	var q := StandardCraft.quote_key(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_MIXED, items))
	b.set_locked(true)
	var before := _state(f.meta)
	t.eq(f.standard_craft(&"smith_mage_staff", StandardCraft.MODE_MIXED, q), UiText.t("craft.quote_changed"), "报价后锁住一颗：旧报价提交不了")
	t.eq(_state(f.meta), before, "锁料：零变化")
	b.set_locked(false)
	f.meta.warehouse.remove(b.uid)
	var c2 := C._add(f.meta, items, &"prism_crystal")
	before = _state(f.meta)
	t.eq(f.standard_craft(&"smith_mage_staff", StandardCraft.MODE_MIXED, q), UiText.t("craft.quote_changed"), "报价后换了一颗宝石：旧报价提交不了")
	t.eq(_state(f.meta), before, "换料：零变化")
	var fresh := StandardCraft.plan(f.meta, rec, StandardCraft.MODE_MIXED, items)
	t.eq(String(fresh["why"]), "", "刷新后的报价能做")
	t.eq(f.standard_craft(&"smith_mage_staff", StandardCraft.MODE_MIXED, StandardCraft.quote_key(fresh)), "", "按新报价提交")
	t.check(not f.meta.warehouse.has_item(a.uid) and not f.meta.warehouse.has_item(c2.uid), "两颗宝石都扣了")
	S.cleanup(SLOT)


static func run_old_routes(t: TestCase) -> void:
	t.begin("蓝档（二）· 只限标准制作的法师杖：补缺路线（真料首制过）照旧能用尘补宝石；别的宝石配方照旧；放血刀石头格标准制作照旧能尘补")
	var items := C._items()
	var rec := C._recipe(MAGE)
	var m := C._ready_for(rec)
	t.eq(Smithy.can_forge(m, rec, items, {"slot:0": 2, "silver_ingot": 1, "wooden_stick": 1}), UiText.t("smithy.dust_not_forged"), "补缺路线没真料打过：照原规则不能补")
	m.forged_recipes.append(rec.id)
	t.eq(Smithy.can_forge(m, rec, items, {"slot:0": 2, "silver_ingot": 1, "wooden_stick": 1}), "", "补缺路线真料首制过：宝石格照旧能用尘补（既得权益）")
	var made := Smithy.forge(m, rec, items, {"slot:0": 2, "silver_ingot": 1, "wooden_stick": 1})
	t.check(made != null and made.def.id == &"mage_staff", "补缺路线全尘做出法师杖")
	var magus := C._recipe("smith_magus_staff")
	var m2 := C._ready_for(magus)
	m2.forged_recipes.append(magus.id)
	var d2 := {}
	for key in Smithy.line_keys(magus):
		d2[key] = Smithy.line_need(magus, key)
	t.eq(Smithy.can_forge(m2, magus, items, d2), "", "大法师杖（别的宝石配方）补缺路线照旧能补宝石")
	var blood := C._recipe("smith_bloodletter")
	var m3 := C._ready_for(blood)
	m3.found_defs["bloodletter"] = true
	var p3 := StandardCraft.plan(m3, blood, StandardCraft.MODE_DUST, items)
	t.eq([String(p3["why"]), int((p3["dust"] as Dictionary).get("slot:0", 0))], ["", 1], "放血刀石头格：标准制作尘制照旧能补")


## 实走：种子 [param seed] 普通搜索翻出 [param def_id] → 不带出就战败 → 结算 → 存盘 → 重载（铁匠铺 2 级）。返回重载后的 GameFlow；没走通返回 null
static func _walk(t: TestCase, c: TestSupport.Content, run_seed: int, def_id: StringName) -> GameFlow:
	var f := S.flow(c, SLOT, 0.0)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.chapters = GameFlow.load_chapters()
	f.meta.facility_levels[Smithy.ID] = 2
	f.meta.tech_levels["staffcraft"] = 2
	f.meta.funds = 10000
	f.meta.dust = 10000
	f.skip_prologue()
	var s := F._start(c, run_seed, true)
	if s == null:
		t.check(false, "开局")
		return null
	var hit := false
	for inst in F._dig(s):
		hit = hit or (inst as ItemInstance).def.id == def_id
	t.check(hit, "种子 %d：普通搜索翻出 %s" % [run_seed, def_id])
	s.events.current_search.leave()
	t.check(s.fail(&"test"), "没带出：战败")
	var r := RunResult.settle(s)
	t.check(r != null and r.found.has(String(def_id)), "战败结算里有这次发现")
	f.meta.absorb(r)
	t.check(f.save_meta(), "局外存盘")
	s.dispose()
	var g := S.flow(c, SLOT, 0.0, null, true)
	g.smith_recipes = SmithRecipeDef.load_all()
	g.chapters = GameFlow.load_chapters()
	g.meta.facility_levels[Smithy.ID] = 2     # 读档不带科技表时设施等级不读（测试替身），照原样补回
	g.meta.tech_levels["staffcraft"] = 2
	t.check(g.meta.found_defs.has(String(def_id)), "重载后还记得发现过 %s" % def_id)
	return g


## 报价里会扣的实物
static func _picked(m: MetaState, p: Dictionary) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for key in p["picks"]:
		for u in p["picks"][key]:
			out.append(m.warehouse.get_item(int(u)))
	return out


static func run_mage_route(t: TestCase) -> void:
	t.begin("蓝档（二）· 法师杖实走：种子 63 搜到 → 战败解锁 → 重载 → 混料（2 颗真宝石 + 尘补银锭木棍）、全真料各一次 → 扣料、成品、存读、卖炼价差、带着再出发")
	var c := P00._route_content()
	var g := _walk(t, c, int(SEEDS["mage_staff"]), &"mage_staff")
	if g == null:
		S.cleanup(SLOT)
		return
	var items := g.items
	var rec := C._recipe(MAGE)
	t.eq(String(StandardCraft.plan(g.meta, rec, StandardCraft.MODE_DUST, items)["why"]), UiText.t("craft.need_real") % StandardCraft.line_name(rec, "slot:0", items), "发现了也不能纯尘")
	var gems: Array[ItemInstance] = []
	for id in GEMS:
		gems.append(C._add(g.meta, items, id))
	var mixed := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_MIXED, items)
	t.eq([String(mixed["why"]), bool(mixed["full_real"]), bool(mixed["roll"]), (mixed["dust"] as Dictionary).has("slot:0")], ["", false, false, false], "混料：宝石用实物，不算全真料、不送词条")
	t.eq((mixed["dust"] as Dictionary).keys().size(), 2, "尘只补银锭和木棍")
	var used := _picked(g.meta, mixed)
	var paid_funds := g.meta.funds
	var paid_dust := g.meta.dust
	t.eq(g.standard_craft(&"smith_mage_staff", StandardCraft.MODE_MIXED, StandardCraft.quote_key(mixed)), "", "混料法师杖")
	t.eq([paid_funds - g.meta.funds, paid_dust - g.meta.dust], [rec.funds, int(mixed["dust_cost"])], "扣工钱 %d、尘 %d（= 报价）" % [rec.funds, int(mixed["dust_cost"])])
	t.check(gems.all(func(i: ItemInstance) -> bool: return not g.meta.warehouse.has_item(i.uid)), "两颗宝石实物扣了")
	var staffs := g.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"mage_staff")
	t.eq(staffs.size(), 1, "法师杖进了仓库")
	var mix_staff: ItemInstance = staffs[0] if not staffs.is_empty() else null
	t.check(mix_staff != null and not mix_staff.state.has(ItemAffixes.KEY), "混料：没有随机词条")
	# 卖炼价差（原覆盖保留：报价口径）
	if mix_staff != null:
		var ratio := g.meta_rules.sell_ratio if g.meta_rules != null else 0.5
		var back := Alchemy.preview(g.meta, [mix_staff.uid], ratio, null, items)
		var gem_sell := 0
		var gem_dust := 0
		var p_loss := Alchemy.loss(g.meta)
		for it in used:
			gem_sell += MetaState.sell_price_of(it, ratio)
			gem_dust += Alchemy.dust_of_one(it, p_loss, items)
		t.check(int(back["funds"]) < rec.funds + gem_sell + int(mixed["dust_cost"]), "报价口径 · 卖：%d 金 < 工钱 %d + 宝石卖价 %d + 尘 %d" % [int(back["funds"]), rec.funds, gem_sell, int(mixed["dust_cost"])])
		t.check(int(back["dust"]) < int(mixed["dust_cost"]) + gem_dust, "报价口径 · 炼：%d 尘 < 花的尘 %d + 宝石炼得 %d" % [int(back["dust"]), int(mixed["dust_cost"]), gem_dust])
	# QA-Blue-Gem 测试证据：真实卖出、真实炼化两条分支，各从同一起点（两颗宝石在仓）混料造一把再兑现，
	# 资金、尘、每种实物分开记账，期望独立手算（定义价值、规则表里的折损和回收比例），不用被测报价函数
	_mage_cycle(t, g, rec, "sell")
	_mage_cycle(t, g, rec, "dissolve")
	for id in GEMS:
		C._add(g.meta, items, id)
	for id in [&"silver_ingot", &"wooden_stick"]:
		C._add(g.meta, items, id)
	var real := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_REAL, items)
	t.eq([String(real["why"]), bool(real["full_real"]), bool(real["roll"]), int(real["dust_cost"])], ["", true, true, 0], "全真料：不扣尘、送一次初始词条")
	t.eq(g.standard_craft(&"smith_mage_staff", StandardCraft.MODE_REAL, StandardCraft.quote_key(real)), "", "全真料法师杖")
	t.eq([_count(g.meta, &"smoky_crystal"), _count(g.meta, &"mist_crystal"), _count(g.meta, &"silver_ingot"), _count(g.meta, &"wooden_stick")], [0, 0, 0, 0], "全真料：两颗宝石、银锭、木棍都扣了")
	t.eq(_count(g.meta, &"mage_staff"), 2, "仓库两把法师杖")
	var uids: Array = []
	var affixed := 0
	for inst in g.meta.warehouse.items():
		if (inst as ItemInstance).def.id == &"mage_staff":
			uids.append((inst as ItemInstance).uid)
			affixed += 1 if (inst as ItemInstance).state.has(ItemAffixes.KEY) else 0
	t.eq(affixed, 1, "只有全真料那把带词条")
	t.check(g.save_meta(), "存盘")
	var h := S.flow(c, SLOT, 0.0, null, true)
	h.smith_recipes = SmithRecipeDef.load_all()
	h.chapters = GameFlow.load_chapters()
	var again: Array = []
	for inst in h.meta.warehouse.items():
		if (inst as ItemInstance).def.id == &"mage_staff":
			again.append((inst as ItemInstance).uid)
	uids.sort()
	again.sort()
	t.eq(again, uids, "存读：两把法师杖原样在")
	t.check(h.meta.found_defs.has("mage_staff"), "存读：发现记录在")
	h.skip_prologue()
	var carry: Array[int] = []
	if mix_staff != null:
		carry.append(mix_staff.uid)
	var s2 := h.begin(c.chapter, null, 1406, carry)
	t.not_null(s2, "带着混料法师杖再出发")
	if s2 != null:
		var carried := false
		for inst in s2._owned_now():
			var row: Dictionary = s2.item_sources.get(str((inst as ItemInstance).uid), {})
			if row.get("source") == "warehouse" and mix_staff != null and int(row.get("source_uid", -1)) == mix_staff.uid:
				carried = (inst as ItemInstance).def.id == &"mage_staff"
		t.check(carried, "局里有这把法师杖，来源记着仓库编号")
		t.check(not s2.found_ids.has("mage_staff"), "仓库带进来的不算新发现")
		s2.dispose()
	S.cleanup(SLOT)


static func run_plate_bloodletter(t: TestCase) -> void:
	t.begin("蓝档（二）· 板甲、放血刀实走：搜到 → 战败解锁 → 重载 → 全真料有效制作入仓（放血刀石头格用实物）；放血刀另做一把混料（石头格尘补）")
	var c := P00._route_content()
	for def_id in [&"plate_cuirass", &"bloodletter"]:
		var g := _walk(t, c, int(SEEDS[String(def_id)]), def_id)
		if g == null:
			continue
		var rec := C._recipe("smith_" + String(def_id))
		C._stock(g.meta, rec, g.items)
		var real := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_REAL, g.items)
		t.eq([String(real["why"]), bool(real["full_real"])], ["", true], "%s 全真料能做" % def_id)
		var used := _picked(g.meta, real)
		if def_id == &"bloodletter":
			var stone := (real["picks"] as Dictionary).get("slot:0", []) as Array
			t.check(stone.size() == 1 and SmithRecipeDef.slot_fits(rec.slots()[0], g.meta.warehouse.get_item(int(stone[0])).def), "放血刀石头格：挑了 1 件合格的石料（%s）" % (String(g.meta.warehouse.get_item(int(stone[0])).def.id) if stone.size() == 1 else "无"))
		var funds := g.meta.funds
		t.eq(g.standard_craft(StringName(rec.id), StandardCraft.MODE_REAL, StandardCraft.quote_key(real)), "", "%s 全真料提交" % def_id)
		t.eq(funds - g.meta.funds, rec.funds, "%s 扣工钱 %d" % [def_id, rec.funds])
		t.check(used.all(func(i: ItemInstance) -> bool: return not g.meta.warehouse.has_item(i.uid)), "%s：报价里的 %d 件实物都扣了" % [def_id, used.size()])
		t.eq(_count(g.meta, def_id), 1, "%s 进了仓库" % def_id)
		if def_id == &"bloodletter":
			for inst in g.meta.warehouse.items():     # 仓库里别的合格石料先拿走，好让石头格走尘补
				if Smithy.line_fits(rec, "slot:0", inst as ItemInstance):
					g.meta.warehouse.remove((inst as ItemInstance).uid)
			var mixed := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_MIXED, g.items)
			t.eq([String(mixed["why"]), int((mixed["dust"] as Dictionary).get("slot:0", 0))], ["", 1], "放血刀混料：石头格用尘补 1 件")
			t.eq(g.standard_craft(StringName(rec.id), StandardCraft.MODE_MIXED, StandardCraft.quote_key(mixed)), "", "放血刀混料提交")
			t.eq(_count(g.meta, def_id), 2, "仓库两把放血刀")
		t.check(g.save_meta(), "%s 存盘" % def_id)
		S.cleanup(SLOT)


## 仓库账：资金、尘、每种实物的件数
static func _book(m: MetaState) -> Dictionary:
	var counts := {}
	for raw in m.warehouse.items():
		var it := raw as ItemInstance
		counts[String(it.def.id)] = int(counts.get(String(it.def.id), 0)) + it.stack_count()
	return {"funds": m.funds, "dust": m.dust, "items": counts}


## 两份账的差（后 - 前），资金、尘、每种实物；0 的不列
static func _delta(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {"funds": int(b["funds"]) - int(a["funds"]), "dust": int(b["dust"]) - int(a["dust"]), "items": {}}
	var ids := {}
	for k in a["items"]:
		ids[k] = true
	for k in b["items"]:
		ids[k] = true
	for k in ids:
		var d := int(b["items"].get(k, 0)) - int(a["items"].get(k, 0))
		if d != 0:
			out["items"][k] = d
	return out


## QA-Blue-Gem：一圈「两颗宝石在仓 → 混料造法师杖（尘补银锭木棍）→ 真卖（基地出售）/ 真炼（炼金台）」，逐资源记差额并和手算对照。
## 没有任何资源增加 = 没有闭环；若出现一增一减，这里直接判失败并写明，须补可重复的反向兑换验证（不按汇率抵销）
static func _mage_cycle(t: TestCase, g: GameFlow, rec: SmithRecipeDef, branch: String) -> void:
	var items := g.items
	for id in GEMS:
		C._add(g.meta, items, id)
	var start := _book(g.meta)
	var had: Array = g.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"mage_staff").map(func(i: ItemInstance) -> int: return i.uid)
	var plan := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_MIXED, items)
	t.eq(g.standard_craft(&"smith_mage_staff", StandardCraft.MODE_MIXED, StandardCraft.quote_key(plan)), "", "%s 分支：混料造一把" % branch)
	var made: ItemInstance = null
	for raw in g.meta.warehouse.items():
		var it := raw as ItemInstance
		if it.def.id == &"mage_staff" and not had.has(it.uid):
			made = it
	t.not_null(made, "%s 分支：新造的法师杖进仓" % branch)
	if made == null:
		return
	# 手算：定义价值（ItemValue.of 按定义，不是实例报价）、规则表的出售比例 / 炼金折损
	var v_staff := ItemValue.of(made.def)
	t.eq(ItemValue.of_instance(made), v_staff, "%s 分支：混料成品无词条，实例价值 = 定义价值 %d" % [branch, v_staff])
	var dust_in := ItemValue.of(items.get_def(&"silver_ingot")) + ItemValue.of(items.get_def(&"wooden_stick"))     # 尘补银锭 + 木棍，各按定义价值
	var fee := rec.funds
	var want := {"funds": -fee, "dust": -dust_in, "items": {"smoky_crystal": -1, "mist_crystal": -1}}
	if branch == "sell":
		var ratio := g.meta_rules.sell_ratio if g.meta_rules != null else 0.5
		var hand := int(floor(float(v_staff) * ratio))
		t.eq(g.sell_item(made.uid), hand, "真卖：到手 %d（= 价值 %d × %.2f 向下取整）" % [hand, v_staff, ratio])
		want["funds"] = hand - fee
	else:
		var r := Alchemy.load_rules()
		var hand := int(floor(float(v_staff) * (1.0 - r.loss) + 0.0001))
		var inputs_value := dust_in + ItemValue.of(items.get_def(GEMS[0])) + ItemValue.of(items.get_def(GEMS[1]))
		t.check(hand <= inputs_value, "炼得 %d 不超过料的价值合计 %d（封顶不起作用，手算成立）" % [hand, inputs_value])
		var got := g.dissolve_items([made.uid]) if g.alchemy_open() else Alchemy.dissolve(g.meta, [made.uid], null, items)
		t.eq(int(got["dust"]), hand, "真炼：得尘 %d（= 价值 %d × (1 - %.2f) 向下取整）" % [hand, v_staff, r.loss])
		want["dust"] = hand - dust_in
	var d := _delta(start, _book(g.meta))
	t.eq(d, want, "%s 分支：一圈下来资金 %d、尘 %d、宝石各 -1、法师杖 0（手算）" % [branch, int(want["funds"]), int(want["dust"])])
	var up: Array = []
	var down: Array = []
	for k in ["funds", "dust"]:
		if int(d[k]) > 0:
			up.append(k)
		elif int(d[k]) < 0:
			down.append(k)
	for k in d["items"]:
		if int(d["items"][k]) > 0:
			up.append(k)
		elif int(d["items"][k]) < 0:
			down.append(k)
	t.eq(up, [], "%s 分支：没有任何一种资源增加（%s 减少）—— 不构成闭环；若有一增一减须补反向兑换验证" % [branch, ", ".join(down)])
	t.check(not down.is_empty(), "%s 分支：至少一种资源减少" % branch)
