## P05-3 金档标准制作 · 正式开发（Codex docs/collaboration/推进/P05-3-gold.md）：实际配置 craft_rules.json 开金档 ——
## 门槛 extracted、名单只有大魔导杖、宝石格（第二格，1 颗稀有度 ≥ 3）必须实物，木头格、秘银锭照原补缺；15 张 forge_ 专属按前缀排除。
## 金档准备（test_p05_gold_prep，main e414e86fa / 1f5e0d58e 已验）的用例全部改在实际配置上跑（开放正例不注入名单）；
## 原「金档关着」的断言迁到 [method run_off]（关档场景：关 → 不开、不抹资格 → 恢复实际配置 → 照常能做），逐条映射见简报
extends RefCounted

const C := preload("res://tests/run/test_p05_craft.gd")
const B := preload("res://tests/run/test_p05_purple_batch.gd")
const GRAND := "smith_grand_magus_staff"
const TAG := "金档正式"


## 关档场景：实际配置复制一份，只把金档关掉（名单、real_only 不动）
static func _off() -> Dictionary:
	var r := StandardCraft.load_rules(StandardCraft.PATH).duplicate(true)
	(r["tiers"]["4"] as Dictionary)["on"] = false
	return r


static func run_config(t: TestCase) -> void:
	t.begin("金档正式 · 实际配置（冷读文件）：金档开、extracted、名单只有大魔导杖；宝石格必须实物；工钱 400；全库校验无错，16 张稀有度 4 里大魔导杖放行、15 张 forge_ 专属排除；导入 = 运行时名单")
	var items := C._items()
	var disk := StandardCraft.load_rules(StandardCraft.PATH)
	t.eq(JSON.stringify(StandardCraft.rules()), JSON.stringify(disk), "运行时规则 = 冷读文件（没有测试注入）")
	var row := StandardCraft.tier_row(4)
	t.eq([bool(row.get("on", false)), String(row.get("gate", "")), row.get("recipes", [])], [true, StandardCraft.GATE_EXTRACTED, [GRAND]], "金档开、extracted、只有大魔导杖")
	var grand := C._recipe(GRAND)
	t.eq([StandardCraft.real_keys(grand), grand.funds], [["slot:1"] as Array[String], 400], "宝石格（第二格）必须实物；工钱 400")
	var all := SmithRecipeDef.load_all()
	var audit := CraftCatalog.audit(all, items, disk)
	t.eq(audit["errors"], [] as Array[String], "全库校验无错（导入用的同一个函数）")
	var gold := {}
	for rec in all:
		var out := items.get_def(rec.output)
		if out != null and out.rarity == 4:
			gold[String(rec.id)] = CraftCatalog.exclusion_of(rec, out, disk) if not StandardCraft.listed(rec, items) else "listed"
	t.eq(gold.size(), 16, "稀有度 4 的铁匠配方 16 张")
	t.eq(gold.get(GRAND, ""), "listed", "大魔导杖：运行时放行")
	var forge: Array = gold.keys().filter(func(k: String) -> bool: return k.begins_with("forge_"))
	t.eq(forge.size(), 15, "forge_ 专属 15 张")
	t.check(forge.all(func(k: String) -> bool: return gold[k] == CraftCatalog.WHY_FORGE), "forge_ 都给「专属 forge」")
	var runtime: Array = []
	for rec in all:
		if StandardCraft.listed(rec, items) and items.get_def(rec.output).rarity == 4:
			runtime.append(String(rec.id))
	t.eq(runtime, (disk["tiers"]["4"] as Dictionary)["recipes"], "运行时金档名单 = 配置名单（双向差集空）")
	var m := B._ready(GRAND)
	t.eq(StandardCraft.why_closed(m, grand, items), "", "科技、铺级、带出都齐：实际配置下能做")


## 关档场景（原「金档关着」断言迁来）：关 → 给「这一档还没开」、三种做法都做不出、零变化、不抹带出资格；恢复实际配置 → 照常能做
static func run_off(t: TestCase) -> void:
	t.begin("金档正式 · 关档场景：关掉金档 → 还没开、做不出、零变化、资格还在；恢复实际配置 → 能做（原 test_p05_craft / blue / purple / gold_prep「金档关着」迁到这里）")
	var items := C._items()
	var grand := C._recipe(GRAND)
	var m := B._ready(GRAND)
	B._stock(m, grand, items, Smithy.line_keys(grand))
	StandardCraft.set_rules_for_test(_off())
	t.check(not bool(StandardCraft.tier_row(4).get("on", true)), "关档：金档关着")
	t.eq(StandardCraft.why_closed(m, grand, items), UiText.t("craft.tier_off"), "关档：大魔导杖给「还没开」")
	var before := C._state(m)
	for mode in StandardCraft.MODES:
		t.check(StandardCraft.craft(m, grand, mode, items) == null, "关档 · %s：做不出" % mode)
	t.eq(C._state(m), before, "关档：零变化")
	var excl := ""
	for row in CraftCatalog.audit(SmithRecipeDef.load_all(), items, StandardCraft.rules())["rows"]:
		if String(row["id"]) == GRAND:
			excl = String(row["reason"])
	t.eq(excl, CraftCatalog.WHY_TIER_OFF, "关档：全库校验给「档关着」")
	t.check(m.extracted_defs.has("grand_magus_staff"), "关档不抹带出资格")
	StandardCraft.set_rules_for_test(StandardCraft.load_rules(StandardCraft.PATH))
	t.eq(StandardCraft.why_closed(m, grand, items), "", "恢复实际配置：照常能做")


## QA-Gold-Off：旧场景对照（原 ae7416a2b test_p05_gold_prep.run_config「金档关、名单空 → 不在名单」，2e144f48b 改写 run_off 时没迁过来）。
## 规则 = 实际 craft_rules 副本，金档改回 {on: false, gate: extracted, recipes: []}，real_only 去掉大魔导杖；run_off（只关开关、留名单 → 还没开）不动
static func run_off_legacy(t: TestCase) -> void:
	t.begin("金档正式 · 旧场景对照：金档关、名单空、没有宝石实物规则 → 大魔导杖给「不在名单」、三种做法都做不出、零变化、资格还在；恢复实际配置 → 能做")
	var items := C._items()
	var grand := C._recipe(GRAND)
	var m := B._ready(GRAND)
	B._stock(m, grand, items, Smithy.line_keys(grand))
	var r := StandardCraft.load_rules(StandardCraft.PATH).duplicate(true)
	r["tiers"]["4"] = {"on": false, "gate": StandardCraft.GATE_EXTRACTED, "recipes": []}
	(r["real_only"] as Dictionary).erase(GRAND)
	StandardCraft.set_rules_for_test(r)
	var row := StandardCraft.tier_row(4)
	t.eq([bool(row.get("on", true)), row.get("recipes", null)], [false, []], "旧场景：金档关、名单空")
	t.eq(StandardCraft.why_closed(m, grand, items), UiText.t("craft.not_listed"), "旧场景：科技、铺级、带出都齐，大魔导杖给「不在名单」")
	t.eq(StandardCraft.real_keys(grand), [] as Array[String], "旧场景：没有必须实物的行（原 run_differences 旧值）")
	var before := C._state(m)
	var held := JSON.stringify(m.warehouse.items().map(func(i: ItemInstance) -> Array: return [i.uid, String(i.def.id), i.stack_count(), i.is_locked_by_player()]))
	for mode in StandardCraft.MODES:
		t.check(StandardCraft.craft(m, grand, mode, items) == null, "旧场景 · %s：做不出" % mode)
	t.eq(C._state(m), before, "旧场景：金、尘、仓库账零变化")
	t.eq(JSON.stringify(m.warehouse.items().map(func(i: ItemInstance) -> Array: return [i.uid, String(i.def.id), i.stack_count(), i.is_locked_by_player()])), held, "旧场景：仓库逐件（编号、定义、数量、锁）不变")
	t.check(m.extracted_defs.has("grand_magus_staff"), "旧场景：带出资格还在")
	StandardCraft.set_rules_for_test(StandardCraft.load_rules(StandardCraft.PATH))
	t.eq(StandardCraft.why_closed(m, grand, items), "", "恢复实际配置：照常能做")
	t.eq(StandardCraft.real_keys(grand), ["slot:1"] as Array[String], "恢复实际配置：宝石格（第 1 格）回到必须实物（旧值为空，见上）")


static func run_differences(t: TestCase) -> void:
	t.begin("金档正式 · 和紫档的差异：大魔导杖铺 3 级 + 法杖工艺 3 级（同魔导杖）；宝石格在第 1 格、1 颗、最低稀有度 3（紫档最低 2）；木头格 2 件最低 2、秘银锭 2 块能用尘补")
	var items := C._items()
	var grand := C._recipe(GRAND)
	t.eq([grand.level, String(grand.tech), grand.tech_level], [3, "staffcraft", 3], "铺 3 级、法杖工艺 3 级")
	var slots := grand.slots()
	t.eq([String(slots[1]["material"]), int(slots[1]["count"]), int(slots[1]["min"])], ["gem", 1, 3], "宝石格：第 1 格、1 颗、最低 3")
	t.eq([String(slots[0]["material"]), int(slots[0]["count"]), int(slots[0]["min"])], ["wood", 2, 2], "木头格：2 件、最低 2")
	t.eq(int(grand.inputs.get("mithril_ingot", grand.inputs.get(&"mithril_ingot", 0))), 2, "秘银锭 2 块")
	var prism := ItemInstance.create(items.get_def(B.GEM_OK))
	var pillar := ItemInstance.create(items.get_def(B.GEM_HIGH))
	t.check(not Smithy.line_fits(grand, "slot:1", prism) and Smithy.line_fits(grand, "slot:1", pillar), "稀有度 2 的棱晶紫档够、金档不够；稀有度 3 的紫晶柱够")
	t.check(Alchemy.line_cost(grand, "slot:0", items) >= 0 and Alchemy.line_cost(grand, "mithril_ingot", items) >= 0, "木头格、秘银锭能用尘补")
	t.eq(StandardCraft.real_keys(grand), ["slot:1"] as Array[String], "实际配置：宝石格（按种类对上第 1 格）必须实物，木头格不锁")


## 共用用例：实际配置下跑金档行（不注入）
static func run_shared(t: TestCase) -> void:
	B.check_authorize(t, B.GOLD_CASES, TAG)
	B.check_dust(t, B.GOLD_CASES, TAG)
	B.check_mixed(t, B.GOLD_CASES, TAG)
	B.check_real(t, B.GOLD_CASES, TAG)
	B.check_rollback(t, B.GOLD_CASES, TAG)
	B.check_quote_changed(t, B.GOLD_CASES, TAG)


static func run_catalog(t: TestCase) -> void:
	t.begin("金档正式 · 全库校验（实际配置）：15 张 forge_ 专属逐 ID 排除（不靠关档）；误列专属、误列材料锭报错；新增没归类的金配方报错")
	var items := C._items()
	var all := SmithRecipeDef.load_all()
	var r := StandardCraft.load_rules(StandardCraft.PATH)
	var got := CraftCatalog.audit(all, items, r)
	t.eq(got["errors"], [] as Array[String], "实际配置无错")
	var forge_ids: Array[String] = []
	for rec in all:
		var out := items.get_def(rec.output)
		if out != null and out.rarity == 4 and String(rec.id).begins_with("forge_"):
			forge_ids.append(String(rec.id))
	forge_ids.sort()
	var by_reason: Array[String] = []
	var grand_status := ""
	for row in got["rows"]:
		if int(row["rarity"]) == 4 and String(row["reason"]) == CraftCatalog.WHY_FORGE:
			by_reason.append(String(row["id"]))
		if String(row["id"]) == GRAND:
			grand_status = String(row["status"])
	by_reason.sort()
	t.eq(by_reason, forge_ids, "金档开着时专属集合 = 实际给「专属 forge」的集合（%d 张）" % forge_ids.size())
	t.eq(grand_status, "listed", "大魔导杖：放行")
	var neg := {}
	var r1 := r.duplicate(true)
	(r1["tiers"]["4"]["recipes"] as Array).append("forge_imperial_sword")
	neg["误列专属 forge_imperial_sword"] = [all, r1]
	var r2 := r.duplicate(true)
	(r2["tiers"]["3"]["recipes"] as Array).append("smith_mithril_ingot")
	neg["误列材料锭 smith_mithril_ingot（进紫档）"] = [all, r2]
	var extra := all.duplicate()
	var fake := C._recipe(GRAND).duplicate() as SmithRecipeDef
	fake.id = &"smith_gold_unsorted"
	extra.append(fake)
	neg["新增没归类的金配方"] = [extra, r]
	for k in neg:
		var errs: Array = CraftCatalog.audit(neg[k][0], items, neg[k][1])["errors"]
		t.check(not errs.is_empty(), "%s：报错（%s）" % [k, "；".join(errs.slice(0, 1))])


static func run_grand_gems(t: TestCase) -> void:
	t.begin("金档正式 · 大魔导杖宝石：只有稀有度 2 的棱晶 → 要宝石实物；稀有度 3 的锁着 → 不用也不拿尘顶；纯尘拒绝；解锁后混料只补木头格、秘银锭，扣那颗紫晶柱，棱晶不动、无词条")
	var items := C._items()
	var rec := C._recipe(GRAND)
	var need := UiText.t("craft.need_real") % StandardCraft.line_name(rec, "slot:1", items)
	var m := B._ready(GRAND)
	var prism := C._add(m, items, B.GEM_OK)
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)["why"]), need, "只有棱晶（稀有度 2）：要宝石实物")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items, {"slot:1": [prism.uid]})["why"]), UiText.t("smithy.missing"), "手挑棱晶：拒")
	var pillar := C._add(m, items, B.GEM_HIGH)
	pillar.set_locked(true)
	var lp := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
	t.eq([String(lp["why"]), int((lp["held"] as Dictionary).get(StandardCraft.HOLD_LOCKED, 0))], [need, 1], "紫晶柱锁着：要宝石实物，提示锁着 1 件")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_DUST, items)["why"]), need, "纯尘：要宝石实物")
	var before := C._state(m)
	for mode in StandardCraft.MODES:
		t.check(StandardCraft.craft(m, rec, mode, items) == null, "%s：做不出" % mode)
	t.eq(C._state(m), before, "以上零变化")
	pillar.set_locked(false)
	var hand := B._hand_line(rec, "mithril_ingot", items) + B._hand_line(rec, "slot:0", items)
	var p := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
	t.eq([String(p["why"]), p["dust"], int(p["dust_cost"])], ["", {"mithril_ingot": 2, "slot:0": 2}, hand], "解锁：混料只补秘银锭 2、木头格 2 = %d" % hand)
	var snap := B.Ledger.snapshot(m)
	var made := StandardCraft.craft(m, rec, StandardCraft.MODE_MIXED, items)
	t.not_null(made, "做出来")
	t.eq(B.Ledger.diff(snap, B.Ledger.snapshot(m)), {"funds": -rec.funds, "dust": -hand, "items": {String(B.GEM_HIGH): -1, "grand_magus_staff": 1}}, "扣紫晶柱、工钱、尘；棱晶没动")
	t.check(made != null and ItemAffixes.of(made).is_empty() and m.warehouse.has_item(prism.uid), "含尘无词条、棱晶还在")


## 同件争用（走 GameFlow）：大魔导杖按唯一一颗紫晶柱报价 → 那颗被魔导杖先用掉 → 旧报价提交原子拒绝、零变化；刷新报价给「要宝石实物」
static func run_contention(t: TestCase) -> void:
	t.begin("金档正式 · 同件争用：大魔导杖报价后唯一的紫晶柱被魔导杖用掉 → 旧报价提交不了、零变化；新报价要宝石实物")
	var c := B.P00._route_content()
	var items := c.items
	var f := B.S.flow(c, B.SLOT, 0.0)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta = B._ready(GRAND)
	f.meta.extracted_defs["magus_staff"] = true
	var pillar := C._add(f.meta, items, B.GEM_HIGH)
	var prism := C._add(f.meta, items, B.GEM_OK)
	var grand := C._recipe(GRAND)
	var q := StandardCraft.quote_key(StandardCraft.plan(f.meta, grand, StandardCraft.MODE_MIXED, items))
	var magus := C._recipe("smith_magus_staff")
	var mp := StandardCraft.plan(f.meta, magus, StandardCraft.MODE_MIXED, items)
	t.eq(f.standard_craft(&"smith_magus_staff", StandardCraft.MODE_MIXED, StandardCraft.quote_key(mp)), "", "魔导杖先做：两颗宝石（棱晶 + 紫晶柱）都用掉")
	t.check(not f.meta.warehouse.has_item(pillar.uid) and not f.meta.warehouse.has_item(prism.uid), "紫晶柱、棱晶都扣了")
	var before := C._state(f.meta)
	t.eq(f.standard_craft(StringName(GRAND), StandardCraft.MODE_MIXED, q), UiText.t("craft.quote_changed"), "大魔导杖旧报价：提交不了")
	t.eq(C._state(f.meta), before, "零变化")
	t.eq(String(StandardCraft.plan(f.meta, grand, StandardCraft.MODE_MIXED, items)["why"]), UiText.t("craft.need_real") % StandardCraft.line_name(grand, "slot:1", items), "刷新报价：要宝石实物")
	B.S.cleanup(B.SLOT)


## 实走（tools/p05/gold_route_seeds.gd 扫出种子 86：标准章节、标准套装，大魔导师在点 41）：走过去打赢 → 战利品里的大魔导杖按件记 →
## 放进背包 → 走到撤离点真实撤离 → 认证 → 存盘、重载 → 资格在 → 实际配置下 GameFlow 提交混料、全真料各一次（新编号入仓、扣料、工钱、尘、词条）→
## 带回的原件没变 → 清进仓库，带全真料那把再出发。控制项：玩家血量 10000（只为能打赢）、读档后补回铁匠铺 3 级和法杖工艺 3 级（测试替身不存设施等级）
static func run_route(t: TestCase) -> void:
	t.begin("金档正式 · 大魔导杖实走：种子 86 大魔导师战利品 → 拾取 → 随身撤离 → 认证 → 重载资格 → 实际配置提交混料、全真料 → 原件不变 → 带着再出发")
	var c := B.P00._route_content()
	var f := B.S.flow(c, B.SLOT)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	var s := f.begin(c.chapter, load(B.P.KIT) as LoadoutDef, 86)
	if s == null:
		t.check(false, "开局")
		return
	if s.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(s.map.entry_ids[0])
	B.S.settle(f)
	t.eq(String(s.map.get_node(41).content.get("enemy", "")), "grand_magus", "点 41 是大魔导师")
	t.check(B.S.walk_to(f, 41, GameFlow.Screen.PREBATTLE) and f.screen == GameFlow.Screen.PREBATTLE, "走到点 41，开打前")
	f.start_battle()
	var g := 0
	while f.screen != GameFlow.Screen.LOOT and GameFlow.is_overlay(f.screen) and g < 10 and not s.is_over():
		g += 1
		f.resume()
	var staff: ItemInstance = null
	if s.pending_loot != null:
		for inst in s.pending_loot.items():
			if (inst as ItemInstance).def.id == &"grand_magus_staff":
				staff = inst
	t.not_null(staff, "打赢，战利品里有大魔导杖")
	if staff == null:
		B.S.cleanup(B.SLOT)
		return
	t.eq([String(s.found_marks.get(str(staff.uid), "")), String((s.item_sources.get(str(staff.uid), {}) as Dictionary).get("source", ""))], ["grand_magus_staff", "loot"], "按件记（编号 %d）、来源战利品" % staff.uid)
	B.P._take(s, staff)
	t.check(B.P._put(s, staff), "放进背包")
	B.S.settle(f)
	var ex := B.P._reachable_extract(s)
	t.check(ex >= 0 and B.S.walk_to(f, ex, GameFlow.Screen.EVENT) and s.board.has_item(staff.uid), "背着它走到撤离点")
	t.check(f.extract(), "真实撤离")
	var r: RunResult = f.result
	t.check(r != null and r.extracted_found.has("grand_magus_staff"), "认证里有大魔导杖")
	t.check(f.save_meta(), "局外存盘")
	var h := B.S.flow(c, B.SLOT, 0.0, null, true)
	h.smith_recipes = SmithRecipeDef.load_all()
	t.check(h.meta.extracted_defs.has("grand_magus_staff"), "重载后资格还在")
	var rec := C._recipe(GRAND)
	h.meta.facility_levels[Smithy.ID] = 3     # 读档不带科技表时设施等级、科技不读（测试替身），照原样补回
	h.meta.tech_levels["staffcraft"] = 3
	h.meta.funds = 10000
	h.meta.dust = 10000
	t.eq(StandardCraft.why_closed(h.meta, rec, h.items), "", "实际配置：能做")
	var orig: Array = h.meta.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"grand_magus_staff") if h.meta.board != null else []
	t.eq(orig.size(), 1, "带回的原件在带回来的背包里")
	var orig_json := JSON.stringify((orig[0] as ItemInstance).to_dict()) if not orig.is_empty() else ""
	var made_ids: Array[int] = []
	for mode in [StandardCraft.MODE_MIXED, StandardCraft.MODE_REAL]:
		var keys: Array = B._real(GRAND) if mode == StandardCraft.MODE_MIXED else Smithy.line_keys(rec)
		var put := B._stock(h.meta, rec, h.items, keys)
		var had: Array = h.meta.warehouse.items().map(func(i: ItemInstance) -> int: return i.uid)
		var hand := 0
		for key in Smithy.line_keys(rec):
			if not keys.has(key):
				hand += B._hand_line(rec, String(key), h.items)
		var before := B.Ledger.snapshot(h.meta)
		var p := StandardCraft.plan(h.meta, rec, mode, h.items)
		t.eq(h.standard_craft(StringName(GRAND), mode, StandardCraft.quote_key(p)), "", "%s：提交" % mode)
		var want := B._take_of(rec, h.items, keys)
		want["grand_magus_staff"] = 1
		t.eq(B.Ledger.diff(before, B.Ledger.snapshot(h.meta)), {"funds": -rec.funds, "dust": -hand, "items": want}, "%s：账 = 手算（工钱 %d、尘 %d、%s）" % [mode, rec.funds, hand, JSON.stringify(want)])
		t.check(put.all(func(i: ItemInstance) -> bool: return not h.meta.warehouse.has_item(i.uid)), "%s：放进去的那几件（编号）都扣了" % mode)
		var made: ItemInstance = null
		for raw in h.meta.warehouse.items():
			if not had.has((raw as ItemInstance).uid):
				made = raw
		t.check(made != null and made.def.id == &"grand_magus_staff", "%s：新编号的大魔导杖入仓" % mode)
		if made != null:
			made_ids.append(made.uid)
			t.eq(ItemAffixes.of(made).is_empty(), mode == StandardCraft.MODE_MIXED, "%s：%s" % [mode, "含尘无词条" if mode == StandardCraft.MODE_MIXED else "全真料带初始词条"])
	t.check(not orig.is_empty() and JSON.stringify((orig[0] as ItemInstance).to_dict()) == orig_json and not made_ids.has((orig[0] as ItemInstance).uid), "带回的原件没变（编号、状态）")
	t.check(h.save_meta(), "存盘")
	h.meta.store_all()     # 清空带回来的背包才能开下一局
	h.skip_prologue()
	var picks: Array[int] = []
	if made_ids.size() == 2:
		picks.append(made_ids[1])
	var s2 := h.begin(c.chapter, null, 1407, picks)
	t.not_null(s2, "带着全真料那把再出发")
	if s2 != null:
		var ok := false
		for inst in s2._owned_now():
			var row2: Dictionary = s2.item_sources.get(str((inst as ItemInstance).uid), {})
			if row2.get("source") == "warehouse" and not picks.is_empty() and int(row2.get("source_uid", -1)) == picks[0]:
				ok = (inst as ItemInstance).def.id == &"grand_magus_staff"
		t.check(ok, "局里有这把，来源记着仓库编号")
		t.check(not s2.found_marks.values().has("grand_magus_staff"), "仓库带进来的不按件记发现")
		s2.dispose()
	B.S.cleanup(B.SLOT)


## B10（Codex 1f5e0d58e「金档准备 · 下一步」，P05-3-gold.md 合批验收）：实际配置下大魔导杖混料、全真料 × 基地真卖 / 炼金台真炼，金、尘、实物分账。
## 预期全部手算、先于实际（[method _hand_cycle]）：由手算账判定「无增加」或「一增一减」，再断言实际账 = 手算账；
## 一增一减走反向兑换（同 test_p05_purple_batch 的最好兑换率与补回实物）。另证反例：在实际账上加一个意外增项，和手算账对不上
static func run_b10(t: TestCase) -> void:
	t.begin("金档正式 · B10 实卖实炼（实际配置）：大魔导杖 × 混料 / 全真料 × 真卖 / 真炼，金、尘、实物分账，独立手算预期；没有闭环；意外增项能被抓到")
	var c := B.P00._route_content()
	for mode in [StandardCraft.MODE_MIXED, StandardCraft.MODE_REAL]:
		for branch in ["sell", "dissolve"]:
			_cycle(t, c, String(mode), branch)
	B.S.cleanup(B.SLOT)


## 手算一圈的账：{"funds", "dust", "items"}（不读报价、不读实际）。[param value] 是成品实例价值（卖 / 炼的输入，规则给的）
static func _hand_cycle(rec: SmithRecipeDef, items: ItemDatabase, keys: Array, branch: String, value: int, ratio: float) -> Dictionary:
	var dust := 0
	for key in Smithy.line_keys(rec):
		if not keys.has(key):
			dust -= B._hand_line(rec, String(key), items)
	var funds := -rec.funds
	if branch == "sell":
		funds += int(floor(float(value) * ratio))
	else:
		var r := Alchemy.load_rules()
		var raw := int(floor(float(value) * (1.0 - r.loss) + 0.0001))
		var cap := Alchemy.forged_cap(items.get_def(rec.output), items)
		dust += mini(raw, cap) if cap >= 0 else raw
	return {"funds": funds, "dust": dust, "items": B._take_of(rec, items, keys)}


## 账里增加 / 减少的资源键
static func _signs(d: Dictionary) -> Array:
	var up: Array = []
	var down: Array = []
	for key in ["funds", "dust"]:
		if int(d[key]) > 0:
			up.append(key)
		elif int(d[key]) < 0:
			down.append(key)
	for key in d["items"]:
		if int(d["items"][key]) > 0:
			up.append(key)
		elif int(d["items"][key]) < 0:
			down.append(key)
	return [up, down]


static func _cycle(t: TestCase, c: TestSupport.Content, mode: String, branch: String) -> void:
	var k := "大魔导杖 %s %s" % ["混料" if mode == StandardCraft.MODE_MIXED else "全真料", "真卖" if branch == "sell" else "真炼"]
	var rec := C._recipe(GRAND)
	var g := B.S.flow(c, B.SLOT, 0.0)
	g.smith_recipes = SmithRecipeDef.load_all()
	if g.meta_rules == null:
		g.meta_rules = GameFlow.load_meta_rules()
	var items := g.items
	g.meta = B._ready(GRAND)
	g.meta.funds = 10000
	g.meta.dust = 10000
	var keys: Array = B._real(GRAND) if mode == StandardCraft.MODE_MIXED else Smithy.line_keys(rec)
	B._stock(g.meta, rec, items, keys)
	var start := B.Ledger.snapshot(g.meta)
	var had: Array = g.meta.warehouse.items().map(func(i: ItemInstance) -> int: return i.uid)
	var p := StandardCraft.plan(g.meta, rec, mode, items)
	t.eq(g.standard_craft(StringName(GRAND), mode, StandardCraft.quote_key(p)), "", "%s：造一把" % k)
	var made: ItemInstance = null
	for raw in g.meta.warehouse.items():
		if not had.has((raw as ItemInstance).uid):
			made = raw
	t.check(made != null and made.def.id == &"grand_magus_staff", "%s：新成品进仓" % k)
	if made == null:
		return
	t.eq(ItemAffixes.of(made).is_empty(), mode == StandardCraft.MODE_MIXED, "%s：%s" % [k, "含尘无词条" if mode == StandardCraft.MODE_MIXED else "全真料带初始词条"])
	var expect := _hand_cycle(rec, items, keys, branch, ItemValue.of_instance(made), g.sell_ratio())
	var hs: Array = _signs(expect)
	var hand_up: Array = hs[0]
	var hand_down: Array = hs[1]
	if branch == "sell":
		g.sell_item(made.uid)
	else:
		Alchemy.dissolve(g.meta, [made.uid], null, items)
	var d := B.Ledger.diff(start, B.Ledger.snapshot(g.meta))
	t.eq(d, expect, "%s：实际账 = 手算账（金 %d、尘 %d、实物 %s、成品 0）" % [k, int(expect["funds"]), int(expect["dust"]), JSON.stringify(expect["items"])])
	t.check(not hand_down.is_empty(), "%s：手算至少一种资源减少（%s）" % [k, ", ".join(hand_down)])
	if hand_up.is_empty():
		t.eq(_signs(d)[0], hand_up, "%s：手算无增加，实际也无增加" % k)
	else:
		t.eq([hand_up.size(), String(hand_up[0]) in ["funds", "dust"]], [1, true], "%s：手算只有一种货币增加（%s），走反向兑换" % [k, ", ".join(hand_up)])
		var gain_key := String(hand_up[0])
		var lose_key := "dust" if gain_key == "funds" else "funds"
		var from := "F" if gain_key == "funds" else "D"
		var rate := B._best_rate(items, from, "D" if from == "F" else "F")
		var cost := float(maxi(0, -int(expect[lose_key]))) / rate if rate > 0.0 else INF
		for id2 in expect["items"]:
			cost += B._restore_cost(items, String(id2), from, rate) * float(-int(expect["items"][id2]))
		t.check(float(int(expect[gain_key])) < cost, "%s：反向兑换：增加 %s %d < 补回所需 %s（最好兑换率 %.4f）—— 不构成闭环" % [k, gain_key, int(expect[gain_key]), "∞" if cost == INF else "%.1f" % cost, rate])
	var bad := d.duplicate(true)
	(bad["items"] as Dictionary)["grand_magus_staff"] = 1
	t.check(bad != expect and not (_signs(bad)[0] as Array).is_empty(), "%s：反例 —— 实际账多一件成品（意外增项）就和手算账对不上" % k)
	# 重载后不能重复兑现：存盘 → 读档 → 账和卖 / 炼之后一样 → 再卖 / 再炼同一编号拿不到东西、账不动
	var after := B.Ledger.snapshot(g.meta)
	t.check(g.save_meta(), "%s：存盘" % k)
	var h := B.S.flow(c, B.SLOT, 0.0, null, true)
	if h.meta_rules == null:
		h.meta_rules = GameFlow.load_meta_rules()
	t.eq(B.Ledger.snapshot(h.meta), after, "%s：读档后账和卖 / 炼之后一样" % k)
	var uid := made.uid
	t.check(h.sell_item(uid) < 0, "%s：读档后再卖同一编号：卖不了" % k)
	t.eq(int(Alchemy.dissolve(h.meta, [uid], null, h.items)["count"]), 0, "%s：读档后再炼同一编号：炼不了" % k)
	t.eq(B.Ledger.snapshot(h.meta), after, "%s：重复兑现零变化" % k)
