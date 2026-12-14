## P05-3 金档准备（Codex acceptance.md「P05-3 紫档合批 · 62df4619e」：准备金档普通配方名单、专属排除、科技与宝石差异及共用用例，金档保持关闭）。
## 正式配置不动：金档关、名单空。稀有度 4 的铁匠配方 16 张：普通配方只有大魔导杖，其余 15 张 forge_ 专属自动排除（tools/p05/gold_prep.gd 列表）。
## 提案规则（[method _proposal]：金档开、extracted、只列大魔导杖，宝石格必须实物，木头格、秘银锭照原补缺）下，复用紫档同批的共用用例
## （test_p05_purple_batch 的 check_*：授权、纯尘、混料、全真料、回退、旧报价）。等 Codex 定下金档规则再改正式配置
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
