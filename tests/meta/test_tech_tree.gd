## 118（作者定）：局外科技树 —— 前置（至少 1 级）、列手写深度按前置算、多级一个节点；
## 两种新构件（每级换一条局外 buff、保险箱扩格），开局一局读到科技加成；读档由进度表推算 tech_buffs 与 safe_bonus（120 起不入档）；
## 导入器拦前置不存在 / 成环、撞位只警告；首批三列十个节点；科技页左树右板、上交只给选中的节点
extends RefCounted

const META := "user://test_118_meta.json"
const SETTINGS := "user://test_118_settings.json"
const TECH_PANEL := "res://ui/game/tech_panel.gd"


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _meta() -> MetaState:
	return MetaState.new(GameFlow.load_meta_rules())


static func _tech(id: String, requires: Array = [], column: int = 0) -> TechDef:
	var def := TechDef.new()
	def.id = StringName(id)
	def.display_name = id
	def.column = column
	for r in requires:
		def.requires.append(StringName(String(r)))
	var tier := TechTier.new()
	tier.funds = 10
	def.tiers = [tier] as Array[TechTier]
	return def


static func _add(meta: MetaState, db: ItemDatabase, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), meta.allocate_uid())
	return inst if meta.warehouse.try_add(inst, true) else null


static func run_depth_and_prereqs(t: TestCase) -> void:
	t.begin("118 · 树：深度按前置算（根 0、最深前置 + 1）；前置每项至少 1 级才 ready；还缺哪几个前置；成环认得出")
	var a := _tech("a")
	var b := _tech("b", ["a"])
	var c := _tech("c", ["a"], 1)
	var d := _tech("d", ["b", "c"])
	var defs := [a, b, c, d]
	t.eq(TechService.depth_of(a, defs), 0, "根：0")
	t.eq(TechService.depth_of(b, defs), 1, "b：1")
	t.eq(TechService.depth_of(d, defs), 2, "d：最深前置 + 1 = 2")
	t.eq(TechService.layout(defs)[&"c"], Vector2i(1, 1), "c 在第 1 列、深度 1")
	var m := _meta()
	m.funds = 1000
	t.check(TechService.ready(m, a), "根节点：钱够就能点")
	t.check(not TechService.ready(m, b), "前置没点：不能点")
	t.eq(TechService.missing_prereqs(m, d, defs).size(), 2, "d 缺两个前置")
	t.check(TechService.upgrade(m, a), "点亮 a")
	t.check(TechService.ready(m, b), "a 到 1 级：b 能点了")
	t.eq(TechService.missing_prereqs(m, d, defs).size(), 2, "d 还缺 b、c")
	TechService.upgrade(m, b)
	TechService.upgrade(m, c)
	t.check(TechService.prereqs_met(m, d), "b、c 都点了：d 的前置满足")
	var x := _tech("x", ["y"])
	var y := _tech("y", ["x"])
	t.eq(TechService.depth_of(x, [x, y]), -1, "成环：深度 −1")
	t.eq(TechService.cycle_members([a, x, y]).size(), 2, "认出环上的两个")


static func run_run_buff_effect(t: TestCase) -> void:
	t.begin("118 · tech_run_buff：第 k 级给第 k 条局外 buff、替换上一级那条；读档只留当前级那条；面板那句是 buff 的 summary")
	var defs := GameFlow.load_techs()
	var buffs := RunBuffs.load_all()
	var pack := TechService.find(defs, &"pack")
	t.not_null(pack, "行囊在")
	if pack == null:
		return
	var eff := pack.effect as TechRunBuff
	t.not_null(eff, "行囊是 tech_run_buff")
	var m := _meta()
	t.check(not TechService.upgrade(m, pack), "319：行囊在机制树，没见识升不了")
	m.insight = 3
	t.check(TechService.upgrade(m, pack), "升 1 级")
	t.eq(m.insight, 2, "319：花了一点见识")
	t.eq(m.insight_spent, 1, "319：记着花了多少")
	m.insight = 100
	t.eq(m.tech_buffs, [eff.buffs[0]] as Array[StringName], "tech_buffs = 第一条")
	TechService.upgrade(m, pack)
	t.eq(m.tech_buffs, [eff.buffs[1]] as Array[StringName], "升 2 级：换成第二条（不叠）")
	t.check(not m.active_buffs.has(eff.buffs[1]), "开发开关那一栏不动")
	m.tech_buffs.append(eff.buffs[0])
	m.tech_buffs.append(&"tech_gone_1")
	TechService.derive(m, defs)
	t.eq(m.tech_buffs, [eff.buffs[1]] as Array[StringName], "推算：只留当前级那条、不属于科技的清掉")
	var text := eff.describe_level(2, buffs)
	t.eq(text, (buffs[eff.buffs[1]] as RunBuffDef).summary(), "面板那句：%s" % text)
	# 存档来回
	var back := MetaState.from_dict(m.to_dict(), _db(), GameFlow.load_meta_rules(), defs)
	t.eq(back.tech_buffs, m.tech_buffs, "120：tech_buffs 不入档，读档由进度表推算回来")
	t.eq(int(m.to_dict()["version"]), MetaState.SAVE_VERSION, "不升存档版本")


static func run_safe_size_effect(t: TestCase) -> void:
	t.begin("118 · tech_safe_size：每级加列 / 行进 safe_bonus；开局保险箱尺寸加上；读档按级数重算；旧档没有这项 = 零")
	var defs := GameFlow.load_techs()
	var safe := TechService.find(defs, &"safe_box")
	t.not_null(safe, "保险箱扩格在")
	if safe == null:
		return
	var eff := safe.effect as TechSafeSize
	t.not_null(eff, "是 tech_safe_size")
	var m := _meta()
	m.funds = 100000
	m.tech_levels["warehouse"] = 1
	TechService.upgrade(m, safe)
	t.eq(m.safe_bonus, Vector2i(eff.cols, eff.rows), "1 级：加一份")
	var f := GameFlow.new(_db(), EnemyDatabase.new(), SetDatabase.new(), m)
	var base := m.rules.safe_size if m.rules != null else Vector2i(3, 3)
	t.eq(f.safe_size(), base + Vector2i(eff.cols, eff.rows), "开局保险箱尺寸 = 规则 + 科技")
	m.safe_bonus = Vector2i.ZERO
	TechService.derive(m, defs)
	t.eq(m.safe_bonus, Vector2i(eff.cols, eff.rows), "推算按级数重算")
	var back := MetaState.from_dict(m.to_dict(), _db(), GameFlow.load_meta_rules(), defs)
	t.eq(back.safe_bonus, m.safe_bonus, "120：safe_bonus 不入档，读档由进度表推算回来")
	var old_save := m.to_dict()
	(old_save["tech_levels"] as Dictionary)["endurance"] = 3     # 11-07 之前耐久有三级
	var clamped := MetaState.from_dict(old_save, _db(), GameFlow.load_meta_rules(), defs)
	t.eq(TechService.level(clamped, &"endurance"), 2, "老档耐久 3 级：压到新的满级 2")
	t.check(clamped.tech_buffs.has(&"tech_endurance_2"), "给的是 2 级的 buff")
	var bare := MetaState.from_dict(m.to_dict(), _db(), GameFlow.load_meta_rules())
	t.check(bare != null and bare.safe_bonus == Vector2i.ZERO and bare.tech_buffs.is_empty(), "没给科技定义：派生值留给调用方推算（默认值）")


static func run_run_reads_tech(t: TestCase) -> void:
	t.begin("118 · 开局：科技给的 buff 和开发开关的一起传进一局，RunContext 读得到（开局钱、体力上限）")
	var m := _meta()
	m.tech_buffs = [&"tech_pack_2", &"tech_endurance_1"] as Array[StringName]
	m.active_buffs = [&"tech_endurance_1"] as Array[StringName]
	var f := GameFlow.new(_db(), EnemyDatabase.new(), SetDatabase.new(), m)
	t.eq(f.meta_buffs(), [&"tech_endurance_1", &"tech_pack_2"] as Array[StringName], "合并去重，开关的在前")
	var buffs := RunBuffs.load_all()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var s: RunState = null
	for seed_ in range(1, 40):
		s = RunState.start(chapter, seed_, f.items, enemies, sets, [] as Array[StringName], buffs, f.meta_buffs())
		if s != null:
			break
	t.not_null(s, "开得了局")
	if s == null:
		return
	var ctx := s.buff_context()
	var pack: RunBuffDef = buffs[&"tech_pack_2"]
	var refund_eff := pack.effects[0] as Effect
	# 2026-10-22（作者定）：行囊从「开局白送钱」改成「战败保住身上几成钱」，2 级 = 三成
	t.eq(ctx.death_refund_percent, int(refund_eff.get("percent")), "战败保钱的百分比读到了（行囊 2 级）")
	t.eq(ctx.vitality_max_bonus, 1, "体力上限 +1 读到了（耐久 1 级；作者 11-07：直接加，最高两级）")
	t.eq((load(ContentPaths.asset_file("techs", "endurance")) as TechDef).tiers.size(), 2, "耐久两级")


static func run_import_checks(t: TestCase) -> void:
	t.begin("118 · 导入：前置不存在、成环报错；撞位只警告；tech_run_buff 的条数要等于级数、buff 得存在且是局外的")
	var ctx := ContentImporter.Context.new()
	var buffs := RunBuffs.load_all()
	for id in buffs:
		ctx.register_run_buff(buffs[id])
	var r := ImportReport.new()
	ContentImporter.import_tech({"id": "a", "display_name": "甲", "effect": {"type": "warehouse_pages"}, "tiers": [{"funds": 1}]}, ctx, r)
	ContentImporter.import_tech({"id": "b", "display_name": "乙", "requires": ["a"], "effect": {"type": "warehouse_pages"}, "tiers": [{"funds": 1}]}, ctx, r)
	ContentImporter.import_tech({"id": "b2", "display_name": "乙二", "requires": ["a"], "effect": {"type": "warehouse_pages"}, "tiers": [{"funds": 1}]}, ctx, r)
	var r1 := ImportReport.new()
	ContentImporter.validate_techs(ctx, r1)
	t.check(r1.ok(), "好的树不报错：%s" % r1.to_text())
	t.check(r1.to_text().contains("撞位"), "b、b2 同列同深度：警告撞位")
	ContentImporter.import_tech({"id": "c", "display_name": "丙", "requires": ["nope"], "effect": {"type": "warehouse_pages"}, "tiers": [{"funds": 1}]}, ctx, ImportReport.new())
	var r2 := ImportReport.new()
	ContentImporter.validate_techs(ctx, r2)
	t.check(not r2.ok() and r2.to_text().contains("nope"), "前置不存在：报错并点名")
	var ctx2 := ContentImporter.Context.new()
	ContentImporter.import_tech({"id": "x", "display_name": "x", "requires": ["y"], "effect": {"type": "warehouse_pages"}, "tiers": [{"funds": 1}]}, ctx2, ImportReport.new())
	ContentImporter.import_tech({"id": "y", "display_name": "y", "requires": ["x"], "effect": {"type": "warehouse_pages"}, "tiers": [{"funds": 1}]}, ctx2, ImportReport.new())
	var r3 := ImportReport.new()
	ContentImporter.validate_techs(ctx2, r3)
	t.check(not r3.ok() and r3.to_text().contains("成环"), "成环：报错")
	var r4 := ImportReport.new()
	ContentImporter.import_tech({"id": "p", "display_name": "p", "effect": {"type": "tech_run_buff", "buffs": ["tech_pack_1", "weakened"]},
		"tiers": [{"funds": 1}]}, ctx, r4)
	var txt := r4.to_text()
	t.check(txt.contains("每一级给一条"), "条数不等于级数：报错")
	t.check(txt.contains("不是局外的"), "地图 buff 不能给：报错")


static func run_first_tree(t: TestCase) -> void:
	t.begin("118 / 319 · 两棵树：数值树八个节点、机制树十个节点三列（幸运删了；C 批加换货、精英 / 首领奖励）；两树之间没有前置；每个 tech_run_buff 的 buff 都在且是局外的；两棵树都装得进羊皮内框")
	var defs := GameFlow.load_techs()
	var buffs := RunBuffs.load_all()
	t.eq(defs.size(), 30, "全部节点（TECH-NEW-01 加四项；STACK-01 加叠放、STRAP-01、STAGGER-01 各加一个；319：幸运删了，C 批加三个；372 加换牌、禁用；413 删精英 / 首领奖励；432 加加高 / 加宽背架；434 删重选）")
	t.is_null(TechService.find(defs, &"luck"), "319：没有幸运")
	for def in defs:
		if def.effect is TechRunBuff:
			var rb := def.effect as TechRunBuff
			t.eq(rb.buffs.size(), def.max_level(), "%s：每级一条 buff" % def.id)
			for id in rb.buffs:
				t.check(buffs.has(id) and (buffs[id] as RunBuffDef).is_meta(), "%s 在且是局外的" % id)
		for req in def.requires:
			t.eq(TechService.find(defs, req).tree, def.tree, "%s ← %s：同一棵树" % [def.id, req])
	var stat := TechService.of_tree(defs, TechDef.TREE_STAT)
	var mech := TechService.of_tree(defs, TechDef.TREE_MECHANISM)
	t.eq(stat.size(), 8, "数值树：仓库、背囊、耐久、筋骨、扛重、不屈、加高背架、加宽背架（432）")
	t.eq(mech.size(), 22, "机制树：TECH-NEW-01 加夹层、预演、活结、换柄；改包（STACK-01 加叠放、STRAP-01 加穿带、STAGGER-01 加错峰）、行囊、细搜、侦察、讨价、换货、高级货物、高级配方、秘银、法杖、禁用（413 删精英 / 首领奖励；434 删重选）")
	var lay := TechService.layout(defs)
	t.eq(lay[&"warehouse"], Vector2i(0, 0), "仓库扩建：数值树第 0 列根")
	t.eq(lay[&"undaunted"], Vector2i(1, 2), "不屈 ← 筋骨：第 1 列第 2 层")
	t.eq(lay[&"board_rows"], Vector2i(0, 2), "432：加高背架 ← 接应队的背囊：第 0 列第 2 层")
	t.eq(lay[&"board_cols"], Vector2i(1, 2), "432：加宽背架 ← 扛重：第 1 列第 2 层（和不屈并排）")
	t.eq(TechService.find(defs, &"scouting").requires, [&"thorough_search"] as Array[StringName], "319：侦察 ← 细搜")
	t.eq(TechService.find(defs, &"bargain").requires, [] as Array[StringName], "319：讨价是根")
	t.eq(TechService.find(defs, &"smithy").requires, [] as Array[StringName], "319：高级配方是根")
	t.eq(TechService.find(defs, &"pack").requires, [] as Array[StringName], "319：行囊是根")
	t.eq(lay[&"thorough_search"], Vector2i(0, 0), "细搜：机制树第 0 列根")
	t.eq(lay[&"scouting"], Vector2i(0, 1), "侦察：第 0 列第 1 层")
	t.eq(lay[&"pack"], Vector2i(0, 2), "行囊：根，上移两层摆在侦察上面")
	t.eq(lay[&"market"], Vector2i(1, 1), "高级货物 ← 讨价")
	t.eq(lay[&"mithril_smelting"], Vector2i(2, 1), "秘银冶炼 ← 高级配方")
	t.eq(lay[&"staffcraft"], Vector2i(2, 2), "法杖工艺 ← 高级配方，上移一层（同列不并排）")
	t.check(TechService.cycle_members(defs).is_empty(), "没有环")
	# 229 补充一 守门：每棵树都要装进羊皮的双线框（792 宽）
	var heads := {TechDef.TREE_STAT: ["营造", "体魄"], TechDef.TREE_MECHANISM: ["出征", "交易", "锻造"]}
	for tree in TechDef.TREES:
		var view := TechTreeView.new()
		view.setup(MetaState.new(), TechService.of_tree(defs, tree), UiPalette.cjk_font())
		t.check(view.custom_minimum_size.x <= 792.0, "%s 树宽 %.0f ≤ 792（羊皮内框）" % [tree, view.custom_minimum_size.x])
		t.check(view.custom_minimum_size.y <= 556.0, "%s 树高 %.0f ≤ 556" % [tree, view.custom_minimum_size.y])
		var tags := view.find_children("*", "HeaderTag", true, false)
		t.eq(tags.map(func(n): return (n as HeaderTag).text), heads[tree], "%s 列头签" % tree)
		view.free()


## 319：同一列中间隔着节点的连线绕到右边的列缝；不挡的照旧一条直线
static func run_line_route(t: TestCase) -> void:
	t.begin("319 · 连线：同列隔着节点就从右边列缝绕过去（四个折点），不挡的照旧直线")
	var low := Rect2(0, 200, 160, 60)
	var mid := Rect2(0, 100, 160, 60)
	var high := Rect2(0, 0, 160, 60)
	var straight := TechTreeView.line_points(low, mid, [low, mid])
	t.eq(straight.size(), 2, "相邻两层：直线")
	var around := TechTreeView.line_points(low, high, [low, mid, high])
	t.eq(around.size(), 4, "隔着一个：四个折点")
	t.check(around[1].x > low.end.x and around[1].x == around[2].x, "折到右边的列缝里")


static func frame_tree_panel(t: TestCase, root: Window) -> void:
	t.begin("118 / 229 · 科技页：左树（深度 0 在下、锁住 / 可点亮 / 已点亮）右板（名牌 / 效果 / 账目行）；上交只记给选中的节点；锁住的按钮灰、写要先点亮谁")
	ItemInstance.reset_uid_counter()
	var db := _db()
	var m := _meta()
	var f := GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), m)
	f.meta_path = META
	f.settings_path = SETTINGS
	f.tech_defs = GameFlow.load_techs()
	f.buff_defs = RunBuffs.load_all()
	var panel = load(TECH_PANEL).new()
	root.add_child(panel)
	panel.setup(f, UiPalette.cjk_font())
	var tree: TechTreeView = panel.tree()
	t.not_null(tree.node_button(&"warehouse"), "树上有仓库扩建")
	t.check(tree.node_rect(&"safe_box").position.y < tree.node_rect(&"warehouse").position.y, "保险箱扩格（深度 1）画在仓库扩建（深度 0）上面")
	t.eq(tree.state_of(&"warehouse"), TechTreeView.State.AVAILABLE, "根节点：可点亮")
	t.eq(tree.state_of(&"safe_box"), TechTreeView.State.LOCKED, "前置没点：锁住")
	t.eq(TechTreeView.level_text(m, f.tech_of(&"undaunted")), "未点亮", "单级写未点亮")
	t.eq(TechTreeView.level_text(m, f.tech_of(&"warehouse")), "Lv 0 / 6", "多级写 Lv")
	var lang0 := UiText.lang
	UiText.lang = "en"
	tree.rebuild()
	var wb := tree.node_button(&"warehouse")
	t.check(wb.get_theme_font("font").get_multiline_string_size(wb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, wb.get_theme_font_size("font_size")).x <= tree.node_rect(&"warehouse").size.x - 18.0, "英文长名字收字号放得下，不被截：%s" % wb.text)
	UiText.lang = lang0
	tree.rebuild()

	# 选中锁住的节点：费用区写要先点亮谁、按钮灰
	t.check(panel.select(&"safe_box"), "选保险箱扩格")
	var texts: Dictionary = panel.panel_texts()
	t.check(String(texts["name"]).contains(Names.of(f.tech_of(&"safe_box"))), "名称区：%s" % texts["name"])
	t.check(String(texts["effect"]).contains("升级后"), "效果区有下一级：%s" % texts["effect"])
	t.check(String(texts["cost"]).contains("需要先点亮") and String(texts["cost"]).contains(Names.of(f.tech_of(&"warehouse"))), "费用区写要先点亮仓库扩建")
	m.funds = 100000
	m.changed.emit()
	t.check(panel.upgrade_button(&"safe_box").disabled, "钱够但锁着：灰")

	# 点亮仓库扩建：树上变色，保险箱扩格变可点亮
	t.check(panel.select(&"warehouse"), "选仓库扩建")
	t.eq(panel.upgrade_button(&"warehouse").text, "升级至 1 级", "多级的按钮写升到几级")
	panel.upgrade_button(&"warehouse").pressed.emit()
	t.eq(TechService.level(m, &"warehouse"), 1, "升到 1 级")
	t.eq(tree.state_of(&"warehouse"), TechTreeView.State.LIT, "已点亮")
	t.eq(tree.state_of(&"safe_box"), TechTreeView.State.AVAILABLE, "保险箱扩格可点亮了")
	t.check(String(panel.panel_texts()["effect"]).contains("当前"), "效果区有「当前」")

	# 上交只给选中的：选不屈（要建材、前置筋骨没点）→ 没有【交】；点了耐久、筋骨再交 → 记给不屈
	t.check(panel.select(&"undaunted"), "选不屈")
	t.eq(panel.upgrade_button(&"undaunted").text, "点亮", "单级的按钮叫「点亮」")
	_add(m, db, &"hardwood_plank")
	_add(m, db, &"rivet_box")
	m.changed.emit()
	t.is_null(panel.submit_button(&"hardwood_plank"), "不屈锁着：没有【交】")
	t.eq(panel.submit_many(&"hardwood_plank", 1), 0, "锁着：交不进")
	TechService.upgrade(m, f.tech_of(&"endurance"))
	TechService.upgrade(m, f.tech_of(&"sinew"))
	m.changed.emit()
	t.eq(panel.submit_many(&"hardwood_plank", 1), 1, "前置点了：硬木板交给不屈")
	t.eq(TechService.deposited(m, &"undaunted", &"hardwood_plank"), 1, "记在不屈名下")
	t.eq(TechService.deposited(m, &"sinew", &"hardwood_plank"), 0, "没记给别的科技")
	t.is_null(panel.submit_button(&"rivet_box"), "不屈不要铆钉盒：没有那一行")
	t.check(not ("_warehouse_box" in panel), "164：科技页不再有收起式仓库")
	t.check(panel.nameplate() != null and panel.nameplate().visible, "226：名称 + 等级进名牌")
	panel.queue_free()
	MetaSave.remove(META)
	GameSettings.remove(SETTINGS)


static func frame_owned_count_quick_submit(t: TestCase, root: Window) -> void:
	t.begin("138 · 科技页材料行：已交 / 需要 + 拥有 n；拥有且还差时【交 k】（k = 还差与拥有取小），按下逐件上交；锁住 / 没有 / 交齐不给按钮")
	ItemInstance.reset_uid_counter()
	var db := _db()
	var m := _meta()
	var f := GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), m)
	f.meta_path = META
	f.settings_path = SETTINGS
	f.tech_defs = GameFlow.load_techs()
	f.buff_defs = RunBuffs.load_all()
	var panel = load(TECH_PANEL).new()
	root.add_child(panel)
	panel.setup(f, UiPalette.cjk_font())
	for i in 5:
		_add(m, db, &"steel_ingot")
	_add(m, db, &"hardwood_plank")
	m.changed.emit()

	# 不屈：前置筋骨没点 → 拥有照写，但不给按钮
	t.check(panel.select(&"undaunted"), "选不屈")
	t.check(String(panel.panel_texts()["cost"]).contains("钢锭　0 / 2　5"), "锁着也写库存：%s" % panel.panel_texts()["cost"])
	# 作者 10-26：说明板字大一号、标题加粗
	t.eq(panel._name.get_theme_font_size("font_size"), UiTheme.sz(panel.NAME_SIZE), "名牌标题 %d 号" % panel.NAME_SIZE)
	t.eq(panel._name.get_theme_font("font"), UiPalette.cjk_font_bold(), "名牌标题用粗体")
	# 作者 10-24：钱用金币图标，不写「钱」字
	t.check(not String(panel.panel_texts()["cost"]).contains("钱"), "账目里没有「钱」字：%s" % panel.panel_texts()["cost"])
	t.not_null(panel._cost.find_child("Coin", true, false), "钱那一行有金币")
	t.check(panel.NAME_SIZE > 20 and panel.BODY_SIZE > 15 and panel.SMALL_SIZE > 13, "比原来（20 / 15 / 13）都大")
	t.is_null(panel.submit_button(&"steel_ingot"), "前置没点：没有【交】")
	m.funds = 100000
	t.check(TechService.upgrade(m, f.tech_of(&"endurance")) and TechService.upgrade(m, f.tech_of(&"sinew")), "点亮耐久、筋骨")
	m.changed.emit()

	# 钢锭：要 2、已交 0、拥有 5 → 【交 2】
	var steel: Button = panel.submit_button(&"steel_ingot")
	t.not_null(steel, "钢锭有按钮")
	t.eq(steel.text if steel != null else "", "交 2", "k = min(还差 2, 拥有 5)")
	steel.pressed.emit()
	t.eq(TechService.deposited(m, &"undaunted", &"steel_ingot"), 2, "交齐两块")
	t.eq(m.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"steel_ingot").size(), 3, "仓库剩三块")
	t.is_null(panel.submit_button(&"steel_ingot"), "交齐：按钮没了")
	t.check(String(panel.panel_texts()["cost"]).contains("钢锭　2 / 2　3　✓"), "账目行：已交 / 需要 2 / 2，打 ✓：%s" % panel.panel_texts()["cost"])
	t.check(panel.line_text().contains("交了 2 件"), "提示：%s" % panel.line_text())
	t.eq(MetaSave.read(db, META, m.rules, f.tech_defs).tech_deposits.get("undaunted", {}).get("steel_ingot", 0), 2, "meta 存了")

	# 硬木板：要 2、拥有 1 → 【交 1】，交完拥有 0、还差一块、没按钮
	var plank: Button = panel.submit_button(&"hardwood_plank")
	t.eq(plank.text if plank != null else "", "交 1", "只有一块：交 1")
	plank.pressed.emit()
	t.eq(TechService.deposited(m, &"undaunted", &"hardwood_plank"), 1, "交了一块")
	t.check(String(panel.panel_texts()["cost"]).contains("硬木板　1 / 2　0　1"), "库存 0、还差 1")
	t.is_null(panel.submit_button(&"hardwood_plank"), "拥有 0：没按钮")
	panel.queue_free()
	MetaSave.remove(META)
	GameSettings.remove(SETTINGS)
