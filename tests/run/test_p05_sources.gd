## P05-1 · 来源和分池：
## - 先测旧物跨容器往返：P05-0 的仓库样本带进局、再回营，品质、词条、旧赐福、附魔、锁定逐字段跟着实物走，编号重排
## - 随机序列不变：P04 的普通搜索在 2400 个派生种子上和动手前存下的金标准逐字节相同（tools/p05/affix_golden.gd）
## - 来源白名单：8 种来源各自的范围（点名清单 / 按品类）和出生条数；白名单外的来源一条不给
## - 品类适用表：任务书白绿名单 8 件按品类推得出主属性，掉落仍只认 P04 清单
## - 候选的来源限制和来源独占、互斥、上限；空池给理由；导入校验拒绝坏的来源表
extends RefCounted

const P00 := preload("res://tests/run/test_p00_baseline.gd")
const S := preload("res://tests/run/flow_support.gd")
const GOLDEN := "res://tests/fixtures/p05/affix_rolls_baseline.jsonl"
const SAMPLE := "res://tests/fixtures/saves/2026-12-14-p05-warehouse/meta.json"
const SLOT := "p05_sources"
## 任务书 §2 的白绿名单：配方产物 → 品类推出的主属性
const CRAFT := {&"shortsword": &"damage", &"cleaver": &"damage", &"leather_armor": &"max_armor", &"longsword": &"damage",
	&"magic_staff": &"damage", &"round_shield": &"block", &"shortbow": &"damage", &"warhammer": &"damage"}
const DROP_SOURCES: Array[String] = ["search", "loot", "high_risk", "core", "event"]


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["faiths"]).items


## 拷一份正式规则表（测试改它不碰缓存）
static func _rules() -> Dictionary:
	return (ItemAffixes.load_rules(ItemAffixes.PATH) as Dictionary).duplicate(true)


static func run_legacy_roundtrip(t: TestCase) -> void:
	t.begin("P05-1 · 旧物跨容器往返：样本仓库 → 局内 → 仓库，品质 / 词条 / 旧赐福 / 附魔 / 锁定跟着实物走，编号重排")
	var c := P00._route_content()
	var f := S.flow(c, SLOT, 0.0)
	f.chapters = GameFlow.load_chapters()
	t.eq(AtomicFile.write(f.meta_path, FileAccess.get_file_as_string(SAMPLE)), OK, "样本副本")
	f.meta = MetaSave.read(c.items, f.meta_path, c.meta_rules)
	t.not_null(f.meta, "读回样本")
	if f.meta == null:
		return
	f.skip_prologue()
	var picks: Array[int] = []
	var before := {}
	for raw in f.meta.warehouse.items():
		var inst := raw as ItemInstance
		if inst.quality() > 0 or not ItemAffixes.of(inst).is_empty() or inst.def.is_blessed() or not Forge.enchant_of(inst).is_empty() or inst.is_locked_by_player():
			picks.append(inst.uid)
			before[inst.uid] = {"def": String(inst.def.id), "state": JSON.stringify(inst.state)}
	t.check(picks.size() >= 9, "样本里带旧权益的 %d 件都带上" % picks.size())
	var s := f.begin(c.chapter, null, 1405, picks)
	t.not_null(s, "出征")
	if s == null:
		S.cleanup(SLOT)
		return
	var copies: Array[ItemInstance] = []
	for inst in s._owned_now():
		var row: Dictionary = s.item_sources.get(str(inst.uid), {})
		if row.get("source") == "warehouse" and before.has(int(row.get("source_uid", -1))):
			var was: Dictionary = before[int(row["source_uid"])]
			t.eq(String(inst.def.id), String(was["def"]), "进局：%s 定义不变" % was["def"])
			t.eq(_carried(inst.state), String(was["state"]), "进局：%s 实例字段逐字相同（本金是一局里的账，另算）" % was["def"])
			t.check(inst.has_basis(), "进局：%s 记了本金" % was["def"])
			copies.append(inst)
	t.eq(copies.size(), picks.size(), "每件都按来源编号承接")
	var meta := f.meta
	for inst in copies:
		var run_uid := inst.uid
		var was_state := _carried(inst.state)
		t.check(meta._adopt(inst), "回营入库 %s" % inst.def.id)
		t.check(inst.uid != run_uid, "%s 回营重新编号" % inst.def.id)
		t.eq(JSON.stringify(inst.state), was_state, "%s 回营后字段相同，只少了本金" % inst.def.id)
		t.check(not inst.has_basis(), "%s 回营去掉本金" % inst.def.id)
	s.dispose()
	S.cleanup(SLOT)


static func run_golden_unchanged(t: TestCase) -> void:
	t.begin("P05-1 · 随机序列不变：P04 普通搜索 20 件 × 120 个派生种子，和动手前的金标准逐字节相同")
	ItemAffixes.set_rules_for_test(TestSupport.p04_affix_rules())     # 金标准是四条词缀时存的：抽法没变就逐行相同
	var db := _db()
	var lines := FileAccess.get_file_as_string(GOLDEN).split("\n", false)
	t.check(lines.size() == 2401, "金标准 1 行说明 + 2400 行（%d）" % lines.size())
	var same := 0
	var first_diff := ""
	for i in range(1, lines.size()):
		var row: Dictionary = JSON.parse_string(lines[i])
		var key: Array = row["seed"]
		var def := db.get_def(StringName(String(row["item"])))
		var s := ItemAffixes.seed_of(int(key[0]), "search", int(key[1]), int(key[2]), int(key[3]))
		var now := {"affixes": ItemAffixes.roll(def, s, "search", db), "item": String(row["item"]), "seed": [int(key[0]), int(key[1]), int(key[2]), int(key[3])]}
		if JSON.stringify(now) == lines[i]:
			same += 1
		elif first_diff.is_empty():
			first_diff = "%s\n      现在 %s" % [lines[i], JSON.stringify(now)]
	t.eq(same, lines.size() - 1, "逐行相同%s" % ("" if first_diff.is_empty() else "；第一处不同：" + first_diff))
	ItemAffixes.set_rules_for_test({})


static func run_source_whitelist(t: TestCase) -> void:
	t.begin("P05-1 · 来源白名单：8 种来源的范围和出生条数；白名单外的来源一条不给")
	var db := _db()
	var r := ItemAffixes.rules()
	t.check(ItemAffixes.has_sources(r), "正式规则表有来源白名单")
	for src in DROP_SOURCES + ["dust", "real", "legacy"]:
		t.check(not ItemAffixes.source_row(src, r).is_empty(), "白名单里有 %s" % src)
	var shield := db.get_def(&"steel_round_shield")     # 蓝（2）：掉落 1～2 条
	for src in DROP_SOURCES:
		t.eq(ItemAffixes.initial_span(shield, src, r), ItemAffixes.slot_range(shield.rarity, r), "%s 按稀有度槽数" % src)
		t.eq(ItemAffixes.exclusion_for(shield, src, r), "", "%s 认 P04 清单里的钢圆盾" % src)
	t.eq(ItemAffixes.initial_span(shield, "dust", r), Vector2i.ZERO, "尘制标准版不给")
	t.eq(ItemAffixes.initial_span(shield, "legacy", r), Vector2i.ZERO, "旧物不补抽")
	t.eq(ItemAffixes.initial_span(shield, "real", r), Vector2i.ONE, "全真料有槽给一条")
	var white := db.get_def(&"shortsword")
	t.eq(white.rarity, 0, "短剑是白")
	t.eq(ItemAffixes.initial_span(white, "real", r), Vector2i.ZERO, "白装无槽：全真料也不给")
	t.eq(ItemAffixes.process_cap(white, r), 0, "白装加工上限 0")
	t.eq(ItemAffixes.process_cap(shield, r), 2, "蓝装加工上限 2（同档上限）")
	var gold := db.get_def(&"grand_magus_staff")
	t.eq(ItemAffixes.process_cap(gold, r), 4, "金装加工上限 4")
	for src in ["dust", "legacy"]:
		var got := ItemAffixes.roll(shield, 77, src, db, r)
		t.check(got.is_empty(), "%s 出生不写词条" % src)
	var real := ItemAffixes.roll(db.get_def(&"longsword"), 77, "real", db, r)
	t.eq((real.get("rolls", []) as Array).size(), 1, "绿长剑全真料一条")
	t.eq(String(real.get("src", "")), "real", "记来源 real")
	t.eq(int(real.get("v", -1)), ItemAffixes.RULES_VERSION, "记规则版本")
	t.check(ItemAffixes.exclusion_for(shield, "mystery", r).contains("白名单"), "白名单外的来源给理由")
	t.check(ItemAffixes.roll(shield, 77, "mystery", db, r).is_empty(), "白名单外的来源一条不给")
	# 规则表没有白名单时照 P04：任何来源按清单 + 稀有度槽数
	var p04 := _rules()
	p04.erase("sources")
	p04.erase("categories")
	t.check(not ItemAffixes.roll(shield, 77, "mystery", db, p04).is_empty(), "没有白名单时照 P04 生成")
	t.eq(ItemAffixes.roll(shield, 77, "search", db, p04), ItemAffixes.roll(shield, 77, "search", db, r), "有无白名单，普通搜索结果相同")


static func run_category_table(t: TestCase) -> void:
	t.begin("P05-1 · 品类适用表：白绿名单 8 件按品类推得出主属性、真被消费；掉落仍只认 P04 清单")
	var db := _db()
	var r := ItemAffixes.rules()
	for id in CRAFT:
		var def := db.get_def(id)
		t.not_null(def, "定义 %s" % id)
		if def == null:
			continue
		t.eq(ItemAffixes.main_stat(def, r), CRAFT[id], "%s 主属性" % id)
		t.eq(ItemAffixes.exclusion_for(def, "real", r), "", "%s 全真料可以有词条" % id)
		var p := ItemAffixes.pool(def, "real", db, r)
		t.check(not (p["ok"] as Array).is_empty(), "%s 全真料池不空（%s）" % [id, p["ok"]])
		t.eq(String(p["empty"]), "", "%s 没有空池理由" % id)
		var listed := ItemAffixes.stat_of(def, r) != &""
		t.eq(ItemAffixes.exclusion_for(def, "search", r).is_empty(), listed, "%s 掉落是否认它 = 是否在 P04 清单（%s）" % [id, listed])
	# 新增的 4 件不在 P04 清单：大地守护等 P04 规则照旧只看清单
	for id in [&"longsword", &"magic_staff", &"shortbow", &"warhammer"]:
		t.eq(ItemAffixes.stat_of(db.get_def(id), r), &"", "%s 不在 P04 清单（stat_of 不变）" % id)
	var shield_tagged := db.get_def(&"legion_tower_shield")
	if shield_tagged != null:
		t.eq(ItemAffixes.stat_of(shield_tagged, r), &"", "军团塔盾仍不在 P04 清单（大地守护资格不变）")


static func run_candidate_limits(t: TestCase) -> void:
	t.begin("P05-1 · 候选的来源限制与独占、互斥、复杂条上限、空池理由")
	var db := _db()
	var r := _rules()
	var cands: Dictionary = r["candidates"]
	(cands["flat"] as Dictionary)["sources"] = ["event"]
	(cands["edge"] as Dictionary)["exclusive"] = true
	var shield := db.get_def(&"steel_round_shield")
	var search := ItemAffixes.pool(shield, "search", db, r)
	t.check(not (search["ok"] as Array).has(&"flat"), "只在事件出现的 flat 不进普通搜索")
	t.check(String((search["excluded"] as Dictionary).get(&"flat", "")).contains("event"), "理由写明来源")
	t.check((ItemAffixes.pool(shield, "event", db, r)["ok"] as Array).has(&"flat"), "事件池有 flat")
	var proc := ItemAffixes.pool(shield, ItemAffixes.POOL_PROCESS, db, r)
	t.check(not (proc["ok"] as Array).has(&"edge"), "独占的 edge 不进普通加工池")
	t.check(not (proc["ok"] as Array).has(&"flat"), "限定来源的 flat 也不进普通加工池")
	t.check((search["ok"] as Array).has(&"edge"), "独占只拦加工，掉落照出")
	# 互斥：抽到 edge 的不会再有 room；复杂条上限 1
	var real := ItemAffixes.rules()
	var both := 0
	for s in 400:
		var got := ItemAffixes.roll(db.get_def(&"grand_magus_staff"), s, "search", db, real)
		var ids: Array = (got.get("rolls", []) as Array).map(func(x: Dictionary) -> String: return String(x["id"]))
		if ids.has("edge") and ids.has("room"):
			both += 1
		if s < 3:
			t.check(ItemAffixes.problems(db.get_def(&"grand_magus_staff"), got, db, real).is_empty() or got.is_empty(), "种子 %d 合法" % s)
	t.eq(both, 0, "400 次里贴边和留白从不同时出现")
	# 空池：清单外、红装、包都给理由；候选全排除也给
	var red := db.get_def(&"sniper")
	for id in [&"knight_plate", &"studded_satchel"]:
		var def := db.get_def(id)
		if def != null and def.is_bag:
			t.check(String(ItemAffixes.pool(def, "real", db, real)["empty"]).contains("包"), "%s 空池理由：是包" % id)
	if red != null and red.rarity >= ItemAffixes.RED:
		t.check(String(ItemAffixes.pool(red, "real", db, real)["empty"]).contains("红装"), "红装空池理由")
	var only_pct := _rules()
	only_pct["candidates"] = {"pct": (only_pct["candidates"] as Dictionary)["pct"]}
	var p := ItemAffixes.pool(db.get_def(&"round_shield"), "search", db, only_pct)
	t.check(String(p["empty"]).contains("排除"), "格挡只剩比例条 → 候选都被排除（%s）" % p["empty"])
	t.check(String((p["excluded"] as Dictionary).get(&"pct", "")).contains("305"), "比例条拦格挡的理由")


static func run_import_sources(t: TestCase) -> void:
	t.begin("P05-1 · 导入校验：正式表通过；坏的 sources / categories / 候选来源被拒")
	var db := _db()
	var ctx := ContentImporter.Context.new()
	for id in db.all_ids():
		ctx.items[id] = db.get_def(id)
	var report := ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, report, _rules())
	t.check(report.ok(), "正式规则表通过（%s）" % report.to_text())
	var bad := _rules()
	(bad["sources"] as Dictionary)["search"] = {"scope": "everywhere", "initial": "many"}
	(bad["sources"] as Dictionary)["event"] = "nope"
	bad["categories"] = [["shield"], ["armor", "luck"]]
	((bad["candidates"] as Dictionary)["flat"] as Dictionary)["sources"] = ["nowhere"]
	((bad["candidates"] as Dictionary)["pct"] as Dictionary)["exclusive"] = "yes"
	report = ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, report, bad)
	var text := report.to_text()
	t.check(not report.ok(), "坏表被拒")
	for word in ["sources.search.scope", "sources.search.initial", "sources.event", "categories[0]", "categories[1]", "flat.sources", "pct.exclusive"]:
		t.check(text.contains(word), "报出 %s" % word)
	var no_cat := _rules()
	no_cat.erase("categories")
	report = ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, report, no_cat)
	t.check(report.to_text().contains("category 要先写 categories"), "按品类的来源要先有品类表")
	var p04 := _rules()
	p04.erase("sources")
	p04.erase("categories")
	report = ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, report, p04)
	t.check(report.ok(), "P04 形状的表（不写来源）照旧通过")


## 跨容器要跟着走的字段：去掉只属于一局的本金（319）
static func _carried(state: Dictionary) -> String:
	var st := state.duplicate(true)
	st.erase(ItemInstance.BASIS_KEY)
	return JSON.stringify(st)
