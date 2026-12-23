## 自备行装（own_gear）：导入器只放行写明自备的角色；园丁不带包也能正式出征、走到撤离结算，不会卡住。
## 导入用例是【构造】的角色数据；出征走真实 GameFlow
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Path := preload("res://tests/run/test_gardener_foraging_path.gd")
const PREFIX := "own_gear"


static func run(t: TestCase) -> void:
	run_import(t)
	run_numbers(t)
	run_depart_bare(t)


static func _import(data: Dictionary) -> ImportReport:
	var report := ImportReport.new()
	ContentImporter.import_character(data, ContentImporter.Context.new(), report)
	return report


static func _has(report: ImportReport, path: String) -> bool:
	return report.errors.any(func(e: Dictionary) -> bool: return String(e.get("path", "")) == path)


static func own_warned(report: ImportReport) -> bool:
	return report.warnings.any(func(w: Dictionary) -> bool: return String(w.get("path", "")) == "starting_bags")


static func run_import(t: TestCase) -> void:
	t.begin("自备行装 · 导入校验")
	var bare := _import({"id": "bare_hand", "display_name": "空手"})
	t.check(bare.ok() and bare.warnings.any(func(w: Dictionary) -> bool: return String(w.get("path", "")) == "starting_bags"), "【构造】没包没配发也没写自备：放行但提醒（main #3019）")
	t.check(not own_warned(_import({"id": "own_hand", "display_name": "自备", "own_gear": true})), "【构造】写明自备：不提醒")
	var own := _import({"id": "own_hand", "display_name": "自备", "own_gear": true})
	t.check(own.ok(), "【构造】写明自备：放行")
	var both := _import({"id": "both_hand", "display_name": "两头", "own_gear": true, "starting_bags": ["bag_leather"]})
	t.check(_has(both, "own_gear"), "【构造】自备又写初始包：报错")
	var gardener := load("res://data/characters/gardener.tres") as CharacterDef
	t.check(gardener.own_gear and gardener.starting_bags.is_empty() and gardener.loan_kit.is_empty(), "园丁写明自备，不送包")
	for path in ["res://data/characters/marcus.tres", "res://data/characters/brutus.tres", "res://data/characters/andreus.tres"]:
		t.check(not (load(path) as CharacterDef).own_gear, "%s 不是自备" % path.get_file())


static func run_numbers(t: TestCase) -> void:
	t.begin("负重说明 · 耐力回复降幅读规则")
	var rules := EncumbranceRules.standard()
	t.eq(rules.number_text("regen1"), "10", "吃力 10")
	t.eq(rules.number_text("regen2"), "25", "超重 25")
	t.eq(rules.number_text("regen3"), "25", "寸步难行 25")
	t.eq(rules.number_text("regen9"), null, "没有的档读不到")
	var help := load("res://data/help_pages/encumbrance.tres") as HelpPageDef
	t.check(help != null and help.text.contains("{load:regen1}"), "帮助页用占位符")
	t.check(not EncumbranceRules.fill_numbers("−{load:regen2}%").contains("{"), "词条填数")


static func run_depart_bare(t: TestCase) -> void:
	t.begin("自备行装 · 园丁空手出征到撤离")
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts"])
	var flow := Support.flow(content, PREFIX)
	flow.meta.commissions.grants["nursery"] = true
	t.eq(flow.sow_crop(0, &"rope_hemp"), "", "播种解锁园丁")
	flow = Support.flow(content, PREFIX, 10000.0, null, true)
	var gardener := load("res://data/characters/gardener.tres") as CharacterDef
	t.eq(gardener.carry_problem([]), "", "空手不拦出发")
	var rs := flow.begin(content.chapter, null, 5, [] as Array[int], gardener, [])
	t.not_null(rs, "空手开局")
	if rs == null:
		Support.cleanup(PREFIX)
		return
	t.check(rs.board.items().all(func(i: ItemInstance) -> bool: return not i.def.is_bag), "棋盘上没有包")
	if rs.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(rs.map.entry_ids[0])
	var exit_id := Path._nearest(rs, &"extract")
	t.check(exit_id >= 0 and Support.walk_to(flow, exit_id, GameFlow.Screen.EVENT), "空手走到撤离点")
	if flow.screen == GameFlow.Screen.EVENT:
		flow.choose_event(0)
	if flow.result == null and not rs.is_over():
		flow.extract()
	t.check(flow.result != null and flow.result.is_extracted(), "空手撤离结算")
	if flow.result != null:
		flow.finish_result()
	rs.dispose()
	Support.cleanup(PREFIX)
