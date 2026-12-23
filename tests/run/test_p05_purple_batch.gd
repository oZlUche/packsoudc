## P05-3 紫档同批（Codex docs/collaboration/推进/P05-3-purple.md + 验证方式.md）：溃烂之刃、魔导杖、秘银附魔长剑按机制同批验收。
## 每张配方一行参数（[const CASES]），同一组用例逐张跑：授权（科技不够 / 铺 2 级 / 没带出 / 带出）、拒绝、报价、扣料、成品、回退（关档、规则写错）、旧报价。
## 期望值全部手算（[method _hand_line]：点名按基础价、材料格按能顶这一格的最便宜那件，配方点名的材料不顶格），不读回报价当期望。
## 魔导杖另测两颗宝石、同一颗争用、低品质、锁住；秘银长剑另测单宝石 + 金属格尘补、秘银锭不顶金属格。
## 每种规则组合一条代表路线：溃烂之刃（不要科技、没有必须实物）见 test_p05_purple run_route；魔导杖代表「科技 + 宝石必须实物」在 [method run_routes]。
extends RefCounted

const C := preload("res://tests/run/test_p05_craft.gd")
const P := preload("res://tests/run/test_p05_purple.gd")
const F := preload("res://tests/run/test_p04_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const Ledger := preload("res://tests/run/p05_ledger.gd")
const SLOT := "p05_purple_batch"
## 配方 id → {def 产物, tech 科技（空 = 不要）, tech_level, real 必须实物的行}
const CASES := {
	"smith_festering_blade": {"def": "festering_blade", "tech": "", "tech_level": 0, "real": [], "bad": [{"slot": "gem"}]},
	"smith_magus_staff": {"def": "magus_staff", "tech": "staffcraft", "tech_level": 3, "real": ["slot:0"], "bad": [{"slot": "metal"}]},
	"smith_mithril_sword": {"def": "mithril_sword", "tech": "mithril_smelting", "tech_level": 1, "real": ["slot:0"], "bad": [{"input": "steel_ingot"}]},
}
## 金档准备（Codex 62df4619e 验收：准备金档普通配方、专属排除、科技与宝石差异及共用用例，金档保持关闭）：同一组用例的金档行，
## 只在 test_p05_gold_prep 的提案规则（金档开、宝石格必须实物）下跑；正式配置里金档关着
const GOLD_CASES := {
	"smith_grand_magus_staff": {"def": "grand_magus_staff", "tech": "staffcraft", "tech_level": 3, "real": ["slot:1"], "bad": [{"slot": "metal"}]},
}
const GEM_OK := &"prism_crystal"        # 稀有度 2：宝石格最低 2，合格
const GEM_HIGH := &"amethyst_pillar"    # 稀有度 3：合格
const GEM_LOW := &"smoky_crystal"       # 稀有度 1：品质不够
## 实走种子（tools/p05/purple_route_seeds.gd 扫出：GameFlow 开局、构筑小样、标准套装，首个普通搜索点翻出，随身走到撤离点带出）。
## 魔导杖、秘银长剑是同一种规则组合（extracted + 科技 + 宝石必须实物），按验证方式.md 走一条代表路线；秘银长剑金属格的尘补差别在 [method run_sword_mix]
const ROUTES := {"smith_magus_staff": 125}


static func _case(id: String) -> Dictionary:
	return CASES[id] if CASES.has(id) else GOLD_CASES[id]


static func _real(id: String) -> Array[String]:
	var out: Array[String] = []
	for k in _case(id)["real"]:
		out.append(String(k))
	return out


## 科技、铺 3 级、带出过都齐了的局外档
static func _ready(id: String) -> MetaState:
	var m := C._ready_for(C._recipe(id))
	m.extracted_defs[String(_case(id)["def"])] = true
	return m


## 这一格能顶的、最便宜的定义（配方点名的材料不顶格，同 [method Smithy.line_fits]）
static func _cheapest(rec: SmithRecipeDef, key: String, items: ItemDatabase) -> ItemDef:
	var slot: Dictionary = rec.slots()[int(key.substr(5))]
	var best: ItemDef = null
	for did in items.ids(true):
		var d := items.get_def(did)
		if rec.inputs.has(d.id) or rec.inputs.has(String(d.id)) or not SmithRecipeDef.slot_fits(slot, d):
			continue
		if best == null or C._hand_value(d) < C._hand_value(best) or (C._hand_value(d) == C._hand_value(best) and String(d.id) < String(best.id)):
			best = d
	return best


## 手算一行全用尘几点
static func _hand_line(rec: SmithRecipeDef, key: String, items: ItemDatabase) -> int:
	if key.begins_with("slot:"):
		return C._hand_value(_cheapest(rec, key, items)) * Smithy.line_need(rec, key)
	return C._hand_value(items.get_def(StringName(key))) * Smithy.line_need(rec, key)


## 这一行放进仓库用的定义：点名的就是它；材料格放能顶格的最便宜那件（最低品质照配方）
static func _line_def(rec: SmithRecipeDef, key: String, items: ItemDatabase) -> ItemDef:
	if not key.begins_with("slot:"):
		return items.get_def(StringName(key))
	return _cheapest(rec, key, items)


## 只把 [param keys] 这几行的真料放进仓库；返回放进去的件
static func _stock(m: MetaState, rec: SmithRecipeDef, items: ItemDatabase, keys: Array) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for key in keys:
		var d := _line_def(rec, String(key), items)
		for i in Smithy.line_need(rec, String(key)):
			out.append(C._add(m, items, d.id))
	return out


## 一行扣料的手算账：{def_id: -件数}
static func _take_of(rec: SmithRecipeDef, items: ItemDatabase, keys: Array) -> Dictionary:
	var out := {}
	for key in keys:
		var k := String(_line_def(rec, String(key), items).id)
		out[k] = int(out.get(k, 0)) - Smithy.line_need(rec, String(key))
	return out


static func run_library(t: TestCase) -> void:
	t.begin("紫档同批 · 名单：三张正好是紫档名单（双向差集为空）；产物都是稀有度 3；必须实物的行和参数表一致；宝石件数、最低品质照原配方")
	var items := C._items()
	var row := StandardCraft.tier_row(3)
	var listed: Array = row.get("recipes", [])
	var want: Array = CASES.keys()
	t.eq(listed.filter(func(x) -> bool: return not want.has(x)), [], "名单有、参数表没有：无")
	t.eq(want.filter(func(x) -> bool: return not listed.has(x)), [], "参数表有、名单没有：无")
	for id in CASES:
		var rec := C._recipe(id)
		t.eq(items.get_def(rec.output).rarity, 3, "%s 产物稀有度 3" % id)
		t.eq(String(rec.output), String(CASES[id]["def"]), "%s 产物 %s" % [id, CASES[id]["def"]])
		t.eq(StandardCraft.real_keys(rec), _real(id), "%s 必须实物的行 %s" % [id, _real(id)])
		t.eq([rec.level, String(rec.tech), rec.tech_level if rec.tech != &"" else 0], [3, String(CASES[id]["tech"]), int(CASES[id]["tech_level"])], "%s 铺 3 级、科技 %s %d" % [id, CASES[id]["tech"], CASES[id]["tech_level"]])
	var magus := C._recipe("smith_magus_staff")
	t.eq([int(magus.slots()[0]["count"]), int(magus.slots()[0]["min"])], [2, 2], "魔导杖宝石格 2 颗、最低稀有度 2")
	var sword := C._recipe("smith_mithril_sword")
	t.eq([int(sword.slots()[0]["count"]), int(sword.slots()[0]["min"]), String(sword.slots()[1]["material"]), int(sword.slots()[1]["min"])], [1, 2, "metal", 1], "秘银长剑宝石格 1 颗、最低 2；金属格最低 1")
	t.eq([items.get_def(GEM_OK).rarity, items.get_def(GEM_HIGH).rarity, items.get_def(GEM_LOW).rarity], [2, 3, 1], "用例宝石稀有度 2 / 3 / 1")


static func run_authorize(t: TestCase) -> void:
	check_authorize(t, CASES, "紫档同批")


## 共用：[param cases] 逐张跑（紫档 [const CASES]；金档 [const GOLD_CASES] 在 test_p05_gold_prep 的提案规则下）
static func check_authorize(t: TestCase, cases: Dictionary, tag: String) -> void:
	t.begin(tag + " · 授权（逐张）：科技不够 → 要科技；科技够、铺 2 级 → 要 3 级；铺 3 级、没带出 → 还没带出过；发现、图鉴、首制都不顶替；带出 → 能做")
	var items := C._items()
	for id in cases:
		var rec := C._recipe(id)
		var m := C._ready_for(rec)
		if String(cases[id]["tech"]) != "":
			m.tech_levels[String(cases[id]["tech"])] = int(cases[id]["tech_level"]) - 1
			t.eq(StandardCraft.why_closed(m, rec, items), Smithy.need_tech_text(rec), "%s 科技差一级：要科技" % id)
			m.tech_levels[String(cases[id]["tech"])] = int(cases[id]["tech_level"])
		else:
			t.check(Smithy.knows(MetaState.new(), rec), "%s 不要科技" % id)
		m.facility_levels[Smithy.ID] = rec.level - 1
		t.eq(StandardCraft.why_closed(m, rec, items), UiText.t("smithy.need_level") % rec.level, "%s 铺 %d 级：要 %d 级" % [id, rec.level - 1, rec.level])
		m.facility_levels[Smithy.ID] = rec.level
		t.eq(StandardCraft.why_closed(m, rec, items), UiText.t("craft.not_extracted"), "%s 没带出：还没带出过" % id)
		var def := String(cases[id]["def"])
		m.found_defs[def] = true
		m.codex[def] = 1
		m.forged_recipes.append(rec.id)
		t.eq(StandardCraft.why_closed(m, rec, items), UiText.t("craft.not_extracted"), "%s 发现、图鉴、首制都不顶替" % id)
		var before := C._state(m)
		for mode in StandardCraft.MODES:
			t.check(StandardCraft.craft(m, rec, mode, items) == null, "%s 没带出 · %s：提交不了" % [id, mode])
		t.eq(C._state(m), before, "%s 没带出：零变化" % id)
		m.extracted_defs[def] = true
		t.eq(StandardCraft.why_closed(m, rec, items), "", "%s 带出过：能做" % id)


static func run_dust(t: TestCase) -> void:
	check_dust(t, CASES, "紫档同批")


## 共用：[param cases] 逐张跑（紫档 [const CASES]；金档 [const GOLD_CASES] 在 test_p05_gold_prep 的提案规则下）
static func check_dust(t: TestCase, cases: Dictionary, tag: String) -> void:
	t.begin(tag + " · 纯尘（逐张）：没有必须实物的行 → 尘 = 手算、扣工钱、成品无词条、不记首制；有 → 报价给「要宝石实物」，提交、直接调铁匠铺（standard）都不行，零变化")
	var items := C._items()
	for id in cases:
		var rec := C._recipe(id)
		var m := _ready(id)
		var p := StandardCraft.plan(m, rec, StandardCraft.MODE_DUST, items)
		if _real(id).is_empty():
			var hand := 0
			for key in Smithy.line_keys(rec):
				hand += _hand_line(rec, key, items)
			t.eq([String(p["why"]), int(p["dust_cost"])], ["", hand], "%s 纯尘：能做，尘 = 手算 %d" % [id, hand])
			var snap := Ledger.snapshot(m)
			var made := StandardCraft.craft(m, rec, StandardCraft.MODE_DUST, items)
			t.not_null(made, "%s 纯尘做出来" % id)
			t.eq(Ledger.diff(snap, Ledger.snapshot(m)), {"funds": -rec.funds, "dust": -hand, "items": {String(rec.output): 1}}, "%s 扣工钱 %d、尘 %d，多一件成品" % [id, rec.funds, hand])
			t.check(made != null and ItemAffixes.of(made).is_empty() and not m.has_forged(rec.id), "%s 纯尘：无词条、不记首制" % id)
			continue
		var names: Array[String] = []
		for key in _real(id):
			names.append(StandardCraft.line_name(rec, key, items))
		var need := UiText.t("craft.need_real") % "、".join(names)
		t.eq(String(p["why"]), need, "%s 纯尘：%s" % [id, need])
		var before := C._state(m)
		t.check(StandardCraft.craft(m, rec, StandardCraft.MODE_DUST, items) == null, "%s 纯尘：提交不了" % id)
		var all := {}
		var empty := {}
		for key in Smithy.line_keys(rec):
			all[key] = Smithy.line_need(rec, key)
			empty[key] = []
		t.eq(Smithy.can_forge(m, rec, items, all, true), need, "%s 直接调铁匠铺（standard）全尘：拒" % id)
		t.check(Smithy.forge(m, rec, items, all, empty, true) == null, "%s 直接调铁匠铺：做不出" % id)
		t.eq(C._state(m), before, "%s 纯尘被拒：零变化" % id)


static func run_mixed(t: TestCase) -> void:
	check_mixed(t, CASES, "紫档同批")


## 共用：[param cases] 逐张跑（紫档 [const CASES]；金档 [const GOLD_CASES] 在 test_p05_gold_prep 的提案规则下）
static func check_mixed(t: TestCase, cases: Dictionary, tag: String) -> void:
	t.begin(tag + " · 混料（逐张）：只放必须实物的行（溃烂之刃放钢锭）→ 其余手算补尘；扣那几件、扣工钱；不算全真料、不送词条、不记首制")
	var items := C._items()
	for id in cases:
		var rec := C._recipe(id)
		var m := _ready(id)
		var held: Array = _real(id) if not _real(id).is_empty() else ["steel_ingot"]
		_stock(m, rec, items, held)
		var hand := 0
		var dust := {}
		for key in Smithy.line_keys(rec):
			if not held.has(key):
				hand += _hand_line(rec, key, items)
				dust[key] = Smithy.line_need(rec, key)
		var p := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
		t.eq([String(p["why"]), p["dust"], int(p["dust_cost"])], ["", dust, hand], "%s 混料：补 %s，尘 = 手算 %d" % [id, JSON.stringify(dust), hand])
		t.check(not bool(p["full_real"]) and not bool(p["roll"]), "%s 不算全真料、不送词条" % id)
		var before := Ledger.snapshot(m)
		var made := StandardCraft.craft(m, rec, StandardCraft.MODE_MIXED, items)
		t.not_null(made, "%s 混料做出来" % id)
		var want := _take_of(rec, items, held)
		want[String(rec.output)] = 1
		t.eq(Ledger.diff(before, Ledger.snapshot(m)), {"funds": -rec.funds, "dust": -hand, "items": want}, "%s 账：%s" % [id, JSON.stringify(want)])
		t.check(made != null and ItemAffixes.of(made).is_empty() and not m.has_forged(rec.id), "%s 混料：无词条、不记首制" % id)


static func run_real(t: TestCase) -> void:
	check_real(t, CASES, "紫档同批")


## 共用：[param cases] 逐张跑（紫档 [const CASES]；金档 [const GOLD_CASES] 在 test_p05_gold_prep 的提案规则下）
static func check_real(t: TestCase, cases: Dictionary, tag: String) -> void:
	t.begin(tag + " · 全真料（逐张）：不扣尘、扣全部真料和工钱；送一次初始词条（1 条、来源 real、合法）；记首制、新品质")
	var items := C._items()
	for id in cases:
		var rec := C._recipe(id)
		var m := _ready(id)
		var keys := Smithy.line_keys(rec)
		_stock(m, rec, items, keys)
		var p := StandardCraft.plan(m, rec, StandardCraft.MODE_REAL, items)
		t.eq([String(p["why"]), int(p["dust_cost"]), bool(p["full_real"]), bool(p["roll"])], ["", 0, true, true], "%s 全真料：能做、不扣尘、送词条" % id)
		var before := Ledger.snapshot(m)
		var made := StandardCraft.craft(m, rec, StandardCraft.MODE_REAL, items)
		t.not_null(made, "%s 全真料做出来" % id)
		if made == null:
			continue
		var want := _take_of(rec, items, keys)
		want[String(rec.output)] = 1
		t.eq(Ledger.diff(before, Ledger.snapshot(m)), {"funds": -rec.funds, "dust": 0, "items": want}, "%s 账：%s" % [id, JSON.stringify(want)])
		var aff := ItemAffixes.of(made)
		t.eq([String(aff.get("src", "")), (aff.get("rolls", []) as Array).size()], [ItemAffixes.SRC_REAL, 1], "%s 词条 1 条、来源 real" % id)
		t.eq(ItemAffixes.problems(made.def, aff, items), [], "%s 词条合法" % id)
		t.check(m.has_forged(rec.id) and not made.legacy_quality(), "%s 记首制、新品质" % id)


static func run_magus_gems(t: TestCase) -> void:
	t.begin("紫档同批 · 魔导杖两颗宝石：0 颗、1 颗、1 合格 + 1 低品质、第二颗锁住、同一颗占两格 —— 都拒且零变化；稀有度 2 + 3 两颗合格能做，两颗都扣")
	var items := C._items()
	var id := "smith_magus_staff"
	var rec := C._recipe(id)
	var need := UiText.t("craft.need_real") % StandardCraft.line_name(rec, "slot:0", items)
	var m := _ready(id)
	var before := C._state(m)
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)["why"]), need, "0 颗：要宝石实物")
	var g1 := C._add(m, items, GEM_OK)
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)["why"]), need, "1 颗：第二颗不能用尘补")
	t.eq(Smithy.can_forge(m, rec, items, {"slot:0": 1, "ironwood_branch": 1, "mithril_ingot": 1}, true), need, "直接调铁匠铺补 1 颗：拒")
	var low := C._add(m, items, GEM_LOW)
	t.check(not Smithy.line_fits(rec, "slot:0", low), "稀有度 1 的宝石不顶格")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)["why"]), need, "1 合格 + 1 低品质：要宝石实物")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items, {"slot:0": [g1.uid, low.uid]})["why"]), UiText.t("smithy.missing"), "手挑低品质：拒")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items, {"slot:0": [g1.uid, g1.uid]})["why"]), UiText.t("smithy.missing"), "同一颗占两格：拒")
	var g2 := C._add(m, items, GEM_HIGH)
	g2.set_locked(true)
	var lp := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
	t.eq([String(lp["why"]), int((lp["held"] as Dictionary).get(StandardCraft.HOLD_LOCKED, 0))], [need, 1], "第二颗锁住：不用、也不拿尘顶，提示有 1 件锁着")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items, {"slot:0": [g1.uid, g2.uid]})["why"]), UiText.t("smithy.missing"), "手挑锁住的：拒")
	before = C._state(m)
	for picks in [{}, {"slot:0": [g1.uid, g1.uid]}, {"slot:0": [g1.uid, low.uid]}, {"slot:0": [g1.uid, g2.uid]}]:
		t.check(StandardCraft.craft(m, rec, StandardCraft.MODE_MIXED, items, picks) == null, "提交 %s：做不出" % JSON.stringify(picks))
	t.eq(C._state(m), before, "以上都零变化")
	g2.set_locked(false)
	var hand := _hand_line(rec, "ironwood_branch", items) + _hand_line(rec, "mithril_ingot", items)
	var p := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items, {"slot:0": [g1.uid, g2.uid]})
	t.eq([String(p["why"]), int(p["dust_cost"])], ["", hand], "解锁后稀有度 2 + 3：能做，尘只补铁木、秘银锭 = %d" % hand)
	var snap := Ledger.snapshot(m)
	t.not_null(StandardCraft.craft(m, rec, StandardCraft.MODE_MIXED, items, {"slot:0": [g1.uid, g2.uid]}), "做出来")
	t.eq(Ledger.diff(snap, Ledger.snapshot(m)), {"funds": -rec.funds, "dust": -hand, "items": {String(GEM_OK): -1, String(GEM_HIGH): -1, "magus_staff": 1}}, "两颗都扣、低品质那颗没动")


static func run_sword_mix(t: TestCase) -> void:
	t.begin("紫档同批 · 秘银长剑：宝石格必须实物、金属格照原规则能用尘补；秘银锭是点名材料，不顶金属格；只有宝石 → 混料补金属格 + 点名材料；低品质、锁住的宝石不算")
	var items := C._items()
	var id := "smith_mithril_sword"
	var rec := C._recipe(id)
	var need := UiText.t("craft.need_real") % StandardCraft.line_name(rec, "slot:0", items)
	var m := _ready(id)
	var ingot := C._add(m, items, &"mithril_ingot")
	t.check(not Smithy.line_fits(rec, "slot:1", ingot), "秘银锭（点名材料）不顶金属格")
	t.check(not StandardCraft.real_keys(rec).has("slot:1"), "金属格不在必须实物里")
	t.check(Alchemy.line_cost(rec, "slot:1", items) >= 0, "金属格能用尘补")
	var low := C._add(m, items, GEM_LOW)
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)["why"]), need, "只有低品质宝石：要宝石实物")
	var g := C._add(m, items, GEM_OK)
	g.set_locked(true)
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)["why"]), need, "合格那颗锁住：要宝石实物")
	var before := C._state(m)
	t.check(StandardCraft.craft(m, rec, StandardCraft.MODE_MIXED, items) == null, "锁住：做不出")
	t.eq(Smithy.can_forge(m, rec, items, {"slot:0": 1, "slot:1": 1, "fire_gland": 1, "mithril_ingot": 1}, true), need, "直接调铁匠铺尘补宝石：拒")
	t.eq(C._state(m), before, "零变化")
	g.set_locked(false)
	var hand := _hand_line(rec, "fire_gland", items) + _hand_line(rec, "slot:1", items) + C._hand_value(items.get_def(&"mithril_ingot"))
	var p := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
	t.eq([String(p["why"]), p["dust"], int(p["dust_cost"])], ["", {"fire_gland": 1, "mithril_ingot": 1, "slot:1": 1}, hand], "1 颗宝石 + 1 块秘银锭：补火腺、第二块秘银锭、金属格 = %d" % hand)
	var snap := Ledger.snapshot(m)
	t.not_null(StandardCraft.craft(m, rec, StandardCraft.MODE_MIXED, items), "做出来")
	t.eq(Ledger.diff(snap, Ledger.snapshot(m)), {"funds": -rec.funds, "dust": -hand, "items": {String(GEM_OK): -1, "mithril_ingot": -1, "mithril_sword": 1}}, "扣合格宝石、1 块秘银锭；低品质那颗没动")
	t.check(m.warehouse.has_item(low.uid), "低品质宝石还在")


static func run_rollback(t: TestCase) -> void:
	check_rollback(t, CASES, "紫档同批")


## 共用：[param cases] 逐张跑（紫档 [const CASES]；金档 [const GOLD_CASES] 在 test_p05_gold_prep 的提案规则下）
static func check_rollback(t: TestCase, cases: Dictionary, tag: String) -> void:
	t.begin(tag + " · 回退（逐张）：关掉这一档 → 还没开、零变化、不抹带出记录；必须实物规则写错 → 这张关着不退回尘补；重新载入配置 → 照常能做")
	var items := C._items()
	var base := StandardCraft.rules().duplicate(true)     # 金档准备在提案规则下跑：回退到进来时的规则，不读文件
	for id in cases:
		var rec := C._recipe(id)
		var m := _ready(id)
		_stock(m, rec, items, Smithy.line_keys(rec))
		var off := base.duplicate(true)
		(off["tiers"][str(items.get_def(rec.output).rarity)] as Dictionary)["on"] = false
		StandardCraft.set_rules_for_test(off)
		var before := C._state(m)
		t.eq(StandardCraft.why_closed(m, rec, items), UiText.t("craft.tier_off"), "%s 关档：还没开" % id)
		for mode in StandardCraft.MODES:
			t.check(StandardCraft.craft(m, rec, mode, items) == null, "%s 关档 · %s：做不出" % [id, mode])
		t.eq(C._state(m), before, "%s 关档：零变化" % id)
		t.check(m.extracted_defs.has(String(cases[id]["def"])), "%s 关档不抹带出记录" % id)
		var wrong := base.duplicate(true)
		(wrong["real_only"] as Dictionary)[id] = cases[id]["bad"]
		StandardCraft.set_rules_for_test(wrong)
		t.eq(StandardCraft.why_closed(m, rec, items), UiText.t("craft.rule_bad"), "%s 规则写错（%s）：关着" % [id, JSON.stringify(cases[id]["bad"])])
		for mode in StandardCraft.MODES:
			t.check(StandardCraft.craft(m, rec, mode, items) == null, "%s 规则写错 · %s：做不出（不退回尘补）" % [id, mode])
		t.eq(C._state(m), before, "%s 规则写错：零变化" % id)
		StandardCraft.set_rules_for_test(base)
		t.eq(StandardCraft.why_closed(m, rec, items), "", "%s 重新载入：能做" % id)


static func run_quote_changed(t: TestCase) -> void:
	check_quote_changed(t, CASES, "紫档同批")


## 共用：[param cases] 逐张跑（紫档 [const CASES]；金档 [const GOLD_CASES] 在 test_p05_gold_prep 的提案规则下）
static func check_quote_changed(t: TestCase, cases: Dictionary, tag: String) -> void:
	t.begin(tag + " · 旧报价（逐张，走 GameFlow）：报价后仓库多了一件这张要的料 → 旧报价提交原子拒绝、零变化；按新报价照常做")
	var c := P00._route_content()
	for id in cases:
		var rec := C._recipe(id)
		var f := S.flow(c, SLOT, 0.0)
		f.smith_recipes = SmithRecipeDef.load_all()
		f.meta = _ready(id)
		var held: Array = _real(id) if not _real(id).is_empty() else ["steel_ingot"]
		_stock(f.meta, rec, c.items, held)
		var q := StandardCraft.quote_key(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_MIXED, c.items))
		var more: String = Smithy.line_keys(rec).filter(func(k: String) -> bool: return not held.has(k))[0]
		_stock(f.meta, rec, c.items, [more])
		var before := C._state(f.meta)
		t.eq(f.standard_craft(StringName(id), StandardCraft.MODE_MIXED, q), UiText.t("craft.quote_changed"), "%s 报价后多了 %s：旧报价提交不了" % [id, more])
		t.eq(C._state(f.meta), before, "%s 零变化" % id)
		var fresh := StandardCraft.plan(f.meta, rec, StandardCraft.MODE_MIXED, c.items)
		t.eq(f.standard_craft(StringName(id), StandardCraft.MODE_MIXED, StandardCraft.quote_key(fresh)), "", "%s 按新报价做出来" % id)
		S.cleanup(SLOT)


## 实走一张：铺 3 级、科技到了也给「还没带出过」→ 受控搜索翻出 → 放进背包 → 走到撤离点真实撤离 → 结算认证、存盘 → 重载 → 全真料做一件
static func _route(t: TestCase, id: String, flow_seed: int) -> void:
	var c := P00._route_content()
	var def := StringName(String(CASES[id]["def"]))
	var rec := C._recipe(id)
	var f := S.flow(c, SLOT, 0.0)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.chapters = GameFlow.load_chapters()
	f.meta.facility_levels[Smithy.ID] = 3
	if rec.tech != &"":
		f.meta.tech_levels[String(rec.tech)] = rec.tech_level
	f.meta.funds = 10000
	f.meta.dust = 10000
	f.skip_prologue()
	t.eq(f.standard_craft(StringName(id), StandardCraft.MODE_REAL), UiText.t("craft.not_extracted"), "%s 没带出过：给「还没带出过」" % id)
	var ch := c.chapter.duplicate() as ChapterDef
	ch.build_sample = true
	var s := f.begin(ch, load(P.KIT) as LoadoutDef, flow_seed)
	if s == null:
		t.check(false, "开局")
		S.cleanup(SLOT)
		return
	if s.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(s.map.entry_ids[0])
	var got: ItemInstance = null
	for inst in F._dig(s):
		if (inst as ItemInstance).def.id == def:
			got = inst
	t.not_null(got, "种子 %d：首个普通搜索点翻出 %s" % [flow_seed, def])
	s.events.current_search.leave()
	S.settle(f)
	if got == null:
		S.cleanup(SLOT)
		return
	P._take(s, got)
	t.check(P._put(s, got), "%s 放进背包" % def)
	var target := P._reachable_extract(s)
	t.check(target >= 0 and S.walk_to(f, target, GameFlow.Screen.EVENT) and not s.is_over(), "走到付得起、开着的撤离点")
	t.check(s.board.has_item(got.uid) and f.extract(), "%s 还在背包里，真实撤离" % def)
	var r: RunResult = f.result
	t.eq(r.extracted_found if r != null else [], [String(def)] as Array[String], "认证：同一件随身带出")
	t.check(f.save_meta(), "局外存盘")
	var g := S.flow(c, SLOT, 0.0, null, true)
	g.smith_recipes = SmithRecipeDef.load_all()
	g.chapters = GameFlow.load_chapters()
	g.meta.facility_levels[Smithy.ID] = 3     # 读档不带科技表时设施等级、科技不读（测试替身），照原样补回
	if rec.tech != &"":
		g.meta.tech_levels[String(rec.tech)] = rec.tech_level
	g.meta.funds = 10000
	g.meta.dust = 10000
	t.check(g.meta.extracted_defs.has(String(def)), "重载后还记得带出过 %s" % def)
	_stock(g.meta, rec, g.items, Smithy.line_keys(rec))
	var p := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_REAL, g.items)
	t.eq(String(p["why"]), "", "全真料能做")
	var before := Ledger.snapshot(g.meta)
	t.eq(g.standard_craft(StringName(id), StandardCraft.MODE_REAL, StandardCraft.quote_key(p)), "", "全真料做 %s" % def)
	var want := _take_of(rec, g.items, Smithy.line_keys(rec))
	want[String(def)] = 1
	t.eq(Ledger.diff(before, Ledger.snapshot(g.meta)), {"funds": -rec.funds, "dust": 0, "items": want}, "%s 入仓、扣料 = 手算" % def)
	S.cleanup(SLOT)


static func run_routes(t: TestCase) -> void:
	t.begin("紫档同批 · 代表路线（科技 + 宝石必须实物）：魔导杖（代表秘银长剑同一组合）走一次真实搜索 → 随身撤离 → 认证 → 重载 → 全真料制作")
	for id in ROUTES:
		_route(t, id, int(ROUTES[id]))


## B10（Codex 合批交接 862cf1543）：魔导杖（两颗宝石必须实物）、秘银长剑（一颗宝石 + 金属格尘补）各一圈「在仓真料 → 造一把 → 基地真卖 / 炼金台真炼」，
## 混料、全真料各一圈；逐资源（金、尘、每种实物）记差额并和手算对照（做法同 test_p05_blue_gem 的 _mage_cycle）。
## 没有任何一种资源增加 = 没有闭环，不必走反向兑换；出现一增一减直接判失败并写明须补反向兑换
static func run_b10(t: TestCase) -> void:
	t.begin("紫档同批 · B10 实卖实炼：魔导杖、秘银长剑 × 混料 / 全真料 × 真卖 / 真炼，金、尘、实物分列，和手算对照；任何一圈都没有资源增加")
	var c := P00._route_content()
	for id in ["smith_magus_staff", "smith_mithril_sword"]:
		for mode in [StandardCraft.MODE_MIXED, StandardCraft.MODE_REAL]:
			for branch in ["sell", "dissolve"]:
				_b10_cycle(t, c, id, String(mode), branch)
	S.cleanup(SLOT)


static func _b10_cycle(t: TestCase, c: TestSupport.Content, id: String, mode: String, branch: String) -> void:
	var k := "%s %s %s" % [id, "混料" if mode == StandardCraft.MODE_MIXED else "全真料", "真卖" if branch == "sell" else "真炼"]
	var rec := C._recipe(id)
	var g := S.flow(c, SLOT, 0.0)
	g.smith_recipes = SmithRecipeDef.load_all()
	if g.meta_rules == null:
		g.meta_rules = GameFlow.load_meta_rules()
	var items := g.items
	g.meta = _ready(id)
	g.meta.funds = 10000
	g.meta.dust = 10000
	# 混料：只放必须实物的宝石格；全真料：每一行都放
	var keys: Array = _real(id) if mode == StandardCraft.MODE_MIXED else Smithy.line_keys(rec)
	_stock(g.meta, rec, items, keys)
	var start := Ledger.snapshot(g.meta)
	var p := StandardCraft.plan(g.meta, rec, mode, items)
	var hand_dust := 0
	for key in Smithy.line_keys(rec):
		if not keys.has(key):
			hand_dust += _hand_line(rec, String(key), items)
	t.eq([String(p["why"]), int(p["dust_cost"]), bool(p["roll"])], ["", hand_dust, mode == StandardCraft.MODE_REAL], "%s：报价尘 %d（手算：没放实物的行按尘）、%s初始词条" % [k, hand_dust, "送" if mode == StandardCraft.MODE_REAL else "不送"])
	var had: Array = g.meta.warehouse.items().map(func(i: ItemInstance) -> int: return i.uid)
	t.eq(g.standard_craft(StringName(id), mode, StandardCraft.quote_key(p)), "", "%s：造一把" % k)
	var made: ItemInstance = null
	for raw in g.meta.warehouse.items():
		if not had.has((raw as ItemInstance).uid):
			made = raw
	t.check(made != null and String(made.def.id) == String(CASES[id]["def"]), "%s：新成品进仓" % k)
	if made == null:
		return
	var value := ItemValue.of_instance(made)
	var want := _take_of(rec, items, keys)
	var funds := -rec.funds
	var dust := -hand_dust
	if branch == "sell":
		var ratio := g.sell_ratio()
		var hand := int(floor(float(value) * ratio))
		t.eq(g.sell_item(made.uid), hand, "%s：到手 %d 金（= 实例价值 %d × %.2f 向下取整）" % [k, hand, value, ratio])
		funds += hand
	else:
		var r := Alchemy.load_rules()
		var raw := int(floor(float(value) * (1.0 - r.loss) + 0.0001))
		var cap := Alchemy.forged_cap(made.def, items)
		var hand := mini(raw, cap) if cap >= 0 else raw
		var got := Alchemy.dissolve(g.meta, [made.uid], null, items)
		t.eq(int(got["dust"]), hand, "%s：得尘 %d（= 实例价值 %d × (1 - %.2f) = %d，成品封顶 %d）" % [k, hand, value, r.loss, raw, cap])
		dust += hand
	var d := Ledger.diff(start, Ledger.snapshot(g.meta))
	var expect := {"funds": funds, "dust": dust, "items": want}
	t.eq(d, expect, "%s：一圈金 %d、尘 %d、实物 %s、成品 0（手算）" % [k, funds, dust, JSON.stringify(want)])
	# 先用手算账本（expect，独立于实际结果）推出这一圈哪些资源该增、该减，再拿实际账本的增减去比 —— 手算说不该增的，实际一旦增加就失败
	var hand_sides := _sides(expect)
	var real_sides := _sides(d)
	var up: Array = real_sides[0]
	var down: Array = real_sides[1]
	var exp_up: Array = hand_sides[0]
	t.eq(up, exp_up, "%s：实际增加的资源 = 手算推出的 %s" % [k, str(exp_up)])
	t.eq(down, hand_sides[1], "%s：实际减少的资源 = 手算推出的 %s" % [k, str(hand_sides[1])])
	if exp_up.size() == 1 and String(exp_up[0]) in ["funds", "dust"]:
		# 一增一减：补反向兑换 —— 拿增加的那种资源按游戏里最好的无风险兑换率（EconomyCheck 的全部路线）换回减少的那种货币，
		# 再按最便宜的无风险拿法补回扣掉的每件实物；换不回来 = 这一圈净亏。数量都取手算账本
		var gain_key := String(exp_up[0])
		var lose_key := "dust" if gain_key == "funds" else "funds"
		var gain := int(expect[gain_key])
		var lost := -int(expect[lose_key])
		var from := "F" if gain_key == "funds" else "D"
		var to := "D" if from == "F" else "F"
		var rate := _best_rate(items, from, to)     # 1 份增加的资源最多换回几份减少的货币
		var cost := float(lost) / rate if rate > 0.0 else INF
		var missing: Array = []
		for id2 in want:
			var one := _restore_cost(items, String(id2), from, rate)
			if one == INF:
				missing.append(id2)
			cost += one * float(-int(want[id2]))
		t.check(float(gain) < cost, "%s：反向兑换：增加 %s %d < 补回所需 %s（%s %d 按最好兑换率 %.4f 换回%s）—— 不构成闭环" % [k, gain_key, gain,
				"∞" if cost == INF else "%.1f" % cost, lose_key, lost, rate,
				"；实物 %s 没有无风险的拿法" % JSON.stringify(missing) if not missing.is_empty() else "，实物按最便宜的拿法"])
	elif not exp_up.is_empty():
		t.eq(exp_up, [], "%s：手算就有不止一种资源增加，须另补反向兑换" % k)
	t.check(not down.is_empty(), "%s：至少一种资源减少" % k)


## 一份账（{funds, dust, items}）里增加的、减少的资源名：[增, 减]，各按 funds、dust、实物 id 排序
static func _sides(book: Dictionary) -> Array:
	var up: Array = []
	var down: Array = []
	var keys: Array = (book["items"] as Dictionary).keys()
	keys.sort()
	for key in ["funds", "dust"]:
		if int(book[key]) > 0:
			up.append(key)
		elif int(book[key]) < 0:
			down.append(key)
	for key in keys:
		if int(book["items"][key]) > 0:
			up.append(key)
		elif int(book["items"][key]) < 0:
			down.append(key)
	return [up, down]


static var _rates: Dictionary = {}


## 游戏里无风险把 [param from]（"F" 金 / "D" 尘）换成 [param to] 的最好比率：EconomyCheck 路线集合（买 / 尘补 / 造 → 卖 / 炼，多级展开、批量炼化）里
## 净投入 from、净拿回 to 的路线，to 净得 ÷ from 净投的最大值
static func _best_rate(items: ItemDatabase, from: String, to: String) -> float:
	var key := from + to
	if _rates.has(key):
		return float(_rates[key])
	var inp := EconomyCheck.from_disk(items)
	var best := 0.0
	for r in EconomyCheck._routes(inp, EconomyCheck._ways(inp, false)):
		var spend := -EconomyCheck._net(r, from)
		var got := EconomyCheck._net(r, to)
		if spend > EconomyCheck.EPS and got > 0.0:
			best = maxf(best, got / spend)
	_rates[key] = best
	return best


## 无风险地拿到一件 [param id] 最少要花多少 [param from]（EconomyCheck 的做法：买 / 尘补 / 造；另一种货币按 [param rate] 的反向换算）；没有做法 = INF
static func _restore_cost(items: ItemDatabase, id: String, from: String, rate: float) -> float:
	var inp := EconomyCheck.from_disk(items)
	var ways: Dictionary = EconomyCheck._ways(inp, false)
	var best := INF
	for w in ways.get(id, []):
		var f := float((w as Dictionary).get("f", 0))
		var dd := float((w as Dictionary).get("d", 0))
		# 用 from 付自己那份；另一种货币要先用 from 换：1 份 from 换 rate 份另一种
		var other := dd if from == "F" else f
		var mine := f if from == "F" else dd
		var c := mine + (other / rate if rate > 0.0 else (INF if other > 0.0 else 0.0))
		best = minf(best, c)
	return best
