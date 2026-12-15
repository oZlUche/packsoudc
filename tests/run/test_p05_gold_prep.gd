## P05-3 金档准备（Codex acceptance.md「P05-3 紫档合批 · 62df4619e」：准备金档普通配方名单、专属排除、科技与宝石差异及共用用例，金档保持关闭）。
## 正式配置不动：金档关、名单空。稀有度 4 的铁匠配方 16 张：普通配方只有大魔导杖，其余 15 张 forge_ 专属自动排除（tools/p05/gold_prep.gd 列表）。
## 提案规则（[method _proposal]：金档开、extracted、只列大魔导杖，宝石格必须实物，木头格、秘银锭照原补缺）下，复用紫档同批的共用用例
## （test_p05_purple_batch 的 check_*：授权、纯尘、混料、全真料、回退、旧报价）。Codex 金档准备裁决（main e414e86fa）认可这套规则；
## 紫档通过开发交接前正式配置保持关闭
extends RefCounted

const C := preload("res://tests/run/test_p05_craft.gd")
const B := preload("res://tests/run/test_p05_purple_batch.gd")
const GRAND := "smith_grand_magus_staff"
const TAG := "金档准备（提案规则）"


static func _proposal() -> Dictionary:
	var r := StandardCraft.load_rules(StandardCraft.PATH).duplicate(true)
	r["tiers"]["4"] = {"on": true, "gate": StandardCraft.GATE_EXTRACTED, "recipes": [GRAND]}
	(r["real_only"] as Dictionary)[GRAND] = [{"slot": "gem"}]
	return r


static func run_config(t: TestCase) -> void:
	t.begin("金档准备 · 正式配置：金档关、名单空，大魔导杖给「不在名单」；稀有度 4 共 16 张 —— 大魔导杖因档关排除，15 张 forge_ 专属排除；全库校验无错")
	var items := C._items()
	var row := StandardCraft.tier_row(4)
	t.eq([bool(row.get("on", true)), row.get("recipes", null)], [false, []], "金档关、名单空")
	var grand := C._recipe(GRAND)
	var m := B._ready(GRAND)
	t.eq(StandardCraft.why_closed(m, grand, items), UiText.t("craft.not_listed"), "科技、铺级、带出都齐：正式配置下照样不开")
	var audit := CraftCatalog.audit(SmithRecipeDef.load_all(), items, StandardCraft.rules())
	t.eq(audit["errors"], [] as Array[String], "全库校验无错")
	var gold := {}
	for rec in SmithRecipeDef.load_all():
		var out := items.get_def(rec.output)
		if out != null and out.rarity == 4:
			gold[String(rec.id)] = CraftCatalog.exclusion_of(rec, out, StandardCraft.rules())
	t.eq(gold.size(), 16, "稀有度 4 的铁匠配方 16 张")
	t.eq(gold.get(GRAND, ""), CraftCatalog.WHY_TIER_OFF, "大魔导杖：档关着")
	var forge: Array = gold.keys().filter(func(k: String) -> bool: return k.begins_with("forge_"))
	t.eq(forge.size(), 15, "forge_ 专属 15 张")
	t.check(forge.all(func(k: String) -> bool: return gold[k] == CraftCatalog.WHY_FORGE), "forge_ 都给「专属 forge」")


static func run_differences(t: TestCase) -> void:
	t.begin("金档准备 · 和紫档的差异：大魔导杖铺 3 级 + 法杖工艺 3 级（同魔导杖）；宝石格在第 1 格、1 颗、最低稀有度 3（紫档最低 2）；木头格 2 件最低 2、秘银锭 2 块能用尘补")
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
	t.eq(StandardCraft.real_keys(grand), [] as Array[String], "正式配置没声明必须实物")
	var r := _proposal()
	t.eq(StandardCraft.real_keys(grand, r), ["slot:1"] as Array[String], "提案：宝石格（第 1 格）必须实物")
	t.eq(CraftCatalog.audit(SmithRecipeDef.load_all(), items, r)["errors"], [] as Array[String], "提案规则过全库校验")


## 共用用例：提案规则下逐张跑金档行（跑完恢复正式配置）
static func run_shared(t: TestCase) -> void:
	StandardCraft.set_rules_for_test(_proposal())
	B.check_authorize(t, B.GOLD_CASES, TAG)
	B.check_dust(t, B.GOLD_CASES, TAG)
	B.check_mixed(t, B.GOLD_CASES, TAG)
	B.check_real(t, B.GOLD_CASES, TAG)
	B.check_rollback(t, B.GOLD_CASES, TAG)
	B.check_quote_changed(t, B.GOLD_CASES, TAG)
	StandardCraft.set_rules_for_test(StandardCraft.load_rules(StandardCraft.PATH))
	t.begin("金档准备 · 收尾")
	t.check(not bool(StandardCraft.tier_row(4).get("on", true)), "恢复正式配置：金档关")


static func run_catalog(t: TestCase) -> void:
	t.begin("金档准备 · 全库校验（提案规则 = 模拟开金档）：15 张 forge_ 专属逐 ID 排除（不靠关档）；误列专属、误列材料锭报错；新增没归类的金配方报错")
	var items := C._items()
	var all := SmithRecipeDef.load_all()
	var r := _proposal()
	var got := CraftCatalog.audit(all, items, r)
	t.eq(got["errors"], [] as Array[String], "提案规则无错")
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
	t.begin("金档准备 · 大魔导杖宝石（提案规则）：只有稀有度 2 的棱晶 → 要宝石实物；稀有度 3 的锁着 → 不用也不拿尘顶；纯尘拒绝；解锁后混料只补木头格、秘银锭，扣那颗紫晶柱，棱晶不动、无词条")
	StandardCraft.set_rules_for_test(_proposal())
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
	StandardCraft.set_rules_for_test(StandardCraft.load_rules(StandardCraft.PATH))


## 实走（tools/p05/gold_route_seeds.gd 扫出种子 86：标准章节、标准套装，大魔导师在点 41）：走过去打赢 → 战利品里的大魔导杖按件记 →
## 放进背包 → 走到撤离点真实撤离 → 认证 → 存盘、重载 → 资格在；提案规则下能做，正式配置下照样不在名单。玩家血量 10000 是控制项（只为能打赢）
static func run_route(t: TestCase) -> void:
	t.begin("金档准备 · 大魔导杖来源实走：种子 86 大魔导师战利品 → 拾取 → 随身撤离 → 认证 → 重载资格；提案规则能做、正式配置不开")
	var c := B.P00._content()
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
	t.eq(StandardCraft.why_closed(h.meta, rec, h.items), UiText.t("craft.not_listed"), "正式配置：不在名单")
	StandardCraft.set_rules_for_test(_proposal())
	t.eq(StandardCraft.why_closed(h.meta, rec, h.items), "", "提案规则：能做")
	StandardCraft.set_rules_for_test(StandardCraft.load_rules(StandardCraft.PATH))
	B.S.cleanup(B.SLOT)


## B10（Codex 1f5e0d58e「金档准备 · 下一步」）：提案规则下大魔导杖混料、全真料 × 基地真卖 / 炼金台真炼，金、尘、实物分账。
## 预期全部手算、先于实际（[method _hand_cycle]）：由手算账判定「无增加」或「一增一减」，再断言实际账 = 手算账；
## 一增一减走反向兑换（同 test_p05_purple_batch 的最好兑换率与补回实物）。另证反例：在实际账上加一个意外增项，和手算账对不上
static func run_b10(t: TestCase) -> void:
	t.begin("金档准备 · B10 实卖实炼（提案规则）：大魔导杖 × 混料 / 全真料 × 真卖 / 真炼，金、尘、实物分账，独立手算预期；没有闭环；意外增项能被抓到")
	StandardCraft.set_rules_for_test(_proposal())
	var c := B.P00._content()
	for mode in [StandardCraft.MODE_MIXED, StandardCraft.MODE_REAL]:
		for branch in ["sell", "dissolve"]:
			_cycle(t, c, String(mode), branch)
	StandardCraft.set_rules_for_test(StandardCraft.load_rules(StandardCraft.PATH))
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
