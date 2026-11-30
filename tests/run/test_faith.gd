## 信仰体系（第 8 阶段 8-4，报告 081；作者定）：信仰道具带 faith + faith:<id>；**现实里也能存在的东西（皮甲、短刀……）不归任何信仰**；
## 信仰重构 A（2026-11-19）：玩家显式选择奉哪位神，拾取、挪动、整理都不改信；选的神的信物不在棋盘上 = 联系中断（不自动换神）；
## 别的信仰的道具休眠（不参战、不给邻接、不计套装，占格照占）；无信仰之物随便用；存档带着选择与置入序号；
## 定义走管线、导入器校验标签；敌人只信一个神、至少一件武器。期望从数据推：哪些道具有信仰、各归哪个都读标签。
extends RefCounted

const SAVE := "user://test_faith_run.json"


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 找个空位放下（不写死坐标：形状随时会改）。放不下记一条失败、返回 null
static func _put(t: TestCase, b: GridInventory, db: ItemDatabase, id: StringName) -> ItemInstance:
	var inst := TestSupport.put(b, db.get_def(id))
	t.not_null(inst, "放得下 %s" % id)
	return inst


static func run_tags_and_defs(t: TestCase) -> void:
	t.begin("信仰 · 定义走管线（六个，含新教占位）；信仰道具带 faith + 恰好一个 faith:<id>，对象是登记过的；凡物不归信仰；导入器拦错的标签")
	var defs := FaithDef.load_all()
	for id in [&"brute", &"sun", &"skill", &"hunt", &"church"]:
		t.check(defs.has(id), "装回了 %s" % id)
	t.check(not defs.has(&"war"), "战争之神删了（104）")
	t.eq((defs[&"church"] as FaithDef).camp, FaithDef.Camp.CHURCH, "新教的阵营是 CHURCH")
	t.eq((defs[&"brute"] as FaithDef).tag(), &"faith:brute", "标签 = faith:<id>")
	t.eq(FaithTags.id_of_tag(&"faith:skill"), &"skill", "从标签反推 id")
	t.eq(FaithTags.id_of_tag(&"weapon"), &"", "不是信仰标签返回空")
	var db := _db()
	var faithful := 0
	for id in db.ids():
		var d := db.get_def(id)
		var objects := 0
		for tag in d.tags:
			if String(tag).begins_with(FaithTags.PREFIX):
				objects += 1
		if d.has_faith():
			faithful += 1
			t.check(objects == 1 and defs.has(FaithTags.id_of_tag(d.faith_tag())), "%s：恰好一个登记过的 faith:<神>（%s）" % [id, d.faith_tag()])
		else:
			t.eq(objects, 0, "%s 没有 faith 就没有对象标签" % id)
	t.check(faithful >= 3, "第一批里有 %d 件信仰道具（赐福之物、符号）" % faithful)
	t.check((defs[&"skill"] as FaithDef).matches(db.get_def(&"blessed_shield")), "技巧之神赐福的盾归技巧之神")
	t.check((defs[&"hunt"] as FaithDef).matches(db.get_def(&"blessed_longbow")), "狩猎之神赐福的长弓归狩猎之神")
	t.check((defs[&"brute"] as FaithDef).matches(db.get_def(&"tibia_violence")), "胫骨大棒归暴力之神")
	# 作者定：现实里也能存在的东西不归任何信仰
	for id in [&"shortsword", &"longsword", &"scimitar", &"longbow", &"shortbow", &"arrows", &"round_shield", &"leather_armor", &"knife", &"cleaver", &"salve", &"ration"]:
		t.check(not db.get_def(id).has_faith(), "%s 是凡物，不归信仰" % id)
	# 导入器
	var ctx := ContentImporter.Context.new()
	for id in defs:
		ctx.register_faith(defs[id])
	var base := {"id": "x", "display_name": "x", "shape": ["1"]}
	var cases := {
		"两个对象": {"tags": ["faith:skill", "faith:brute"]},     # 250：faith 标签删了，faith:<神> 自己就是归属
		"没登记的信仰": {"tags": ["faith:moon"]},
	}
	for name in cases:
		var data := base.duplicate()
		data.merge(cases[name])
		var rep := ImportReport.new()
		ContentImporter.import_item(data, ctx, rep)
		t.check(not rep.ok(), "导入器拦「%s」：%s" % [name, rep.to_text().strip_edges().left(60)])
	var good := base.duplicate()
	good["tags"] = ["faith:skill"]
	var rep_ok := ImportReport.new()
	ContentImporter.import_item(good, ctx, rep_ok)
	t.check(rep_ok.ok(), "合法的过：%s" % rep_ok.to_text())
	var bad_id := ImportReport.new()
	ContentImporter.import_faith({"id": "faith:x", "display_name": "x"}, ctx, bad_id)
	t.check(not bad_id.ok(), "信仰 id 里带前缀：拦")


static func run_activation(t: TestCase) -> void:
	t.begin("信仰 · 显式选择（作者 2026-11-30 删了信物）：选了就是奉着，棋盘上有没有这位神的东西都一样；拾取 / 挪位置不改信；凡物不受影响")
	var db := _db()
	var b := GridInventory.new(Vector2i(8, 6), 1, false)
	b.select_faith(&"")
	t.eq(FaithState.active_tag(b), &"", "空棋盘：不奉神")
	t.eq(FaithState.connection(b, &""), FaithState.NONE, "没选：NONE")
	b.select_faith(&"faith:brute")
	t.eq(FaithState.active_id(b), &"brute", "空棋盘也能奉蛮神（不再要信物）")
	t.eq(FaithState.connection(b, &"faith:brute"), FaithState.OK, "选了就是 OK")
	b.select_faith(&"")
	var shield := _put(t, b, db, &"blessed_shield")     # skill（手写的赐福盾）
	var club := _put(t, b, db, &"tibia_violence")     # brute（胫骨大棒）
	var seed_ := _put(t, b, db, &"thorn_seed")     # nature（种子：只靠信仰起作用）
	if shield == null or club == null or seed_ == null:
		return
	t.eq(FaithState.active_id(b), &"", "放了几位神的道具：不自动改信，仍不奉神")
	t.eq(FaithState.faith_tags_on(b), [&"faith:brute", &"faith:nature", &"faith:skill"] as Array[StringName], "棋盘上归神的道具属于三位神（字面序）")
	t.eq(FaithState.dormant_uids(b), [seed_.uid] as Array[int], "不奉神：带赐福效果的盾和大棒只停赐福层，种子整件休眠")
	b.select_faith(&"faith:brute")
	t.eq(FaithState.active_id(b), &"brute", "显式奉蛮神")
	var sword := _put(t, b, db, &"shortsword")
	if sword == null:
		return
	t.check(not FaithState.is_dormant(sword.def, FaithState.active_tag(b)), "凡物不休眠")
	t.check(FaithState.is_dormant(shield.def, FaithState.active_tag(b)) and not FaithState.is_inert(shield.def, FaithState.active_tag(b)), "别神的赐福盾：休眠但不整件休眠")
	var spot := TestSupport.other_spot(b, shield)
	t.check(not spot.is_empty() and InventoryService.move(b, shield.uid, b, spot["origin"], spot["rotation"]), "挪个位置")
	var stash := ItemStash.new(2, 0)
	t.check(InventoryService.transfer_auto(b, club.uid, stash), "蛮神的大棒挪到地上")
	t.eq(FaithState.active_id(b), &"brute", "大棒不在棋盘上也照样奉着蛮神")
	for inst in b.items().duplicate():
		b.remove((inst as ItemInstance).uid)
	t.eq(FaithState.active_id(b), &"brute", "棋盘空了：选择照旧有效")
	# 组装出来的棋盘（敌人 / 台架）：按棋盘上归神的道具
	var b3 := GridInventory.new(Vector2i(8, 6), 1, false)
	_put(t, b3, db, &"tibia_violence")
	t.eq(FaithState.assembled_tag(b3), &"faith:brute", "组装的棋盘：归神的都是蛮神 → 蛮神")
	t.eq(FaithState.board_tag(b3), &"faith:brute", "没记选择的棋盘按组装结果")
	b3.select_faith(&"")
	t.eq(FaithState.board_tag(b3), &"", "记了选择（空）的棋盘按选择：不奉神")


static func run_compile_and_sets(t: TestCase) -> void:
	t.begin("信仰 · 编译战斗单位：有效信仰显式进 CompileInput；休眠的只留通用效果（087）；套装不计休眠的；换神之后另一边活过来")
	var db := _db()
	var b := GridInventory.new(Vector2i(8, 6), 1, false)
	var bow := _put(t, b, db, &"blessed_longbow")      # hunt，会打
	if bow == null:
		return
	var sigil := TestSupport.put_apart(b, db.get_def(&"tibia_violence"), [bow])     # brute 的胫骨大棒（作者 2026-11-30 删了蛮神的护符）
	t.not_null(sigil, "大棒放在碰不到弓的地方")
	if sigil == null:
		return
	var inp := CompileInput.of()
	inp.faith = &"faith:brute"
	var spec := BattleCompiler.compile(b, inp)
	t.eq(spec.faith, &"faith:brute", "编译结果记着这一场的信仰快照")
	var uids: Array = []
	for item in spec.items:
		uids.append((item as CompiledItem).source_uid)
	t.check(uids.has(sigil.uid) and uids.has(bow.uid), "有效信仰（蛮神）的大棒与休眠的长弓都在（长弓留着通用效果：%s）" % str(uids))
	var bow_item := spec.item_of(bow.uid)
	t.check(bow_item != null and spec.rough_dps() > 0.0, "长弓休眠仍出手：武器本身的攻击力是通用效果")
	if bow_item != null:
		t.check(is_equal_approx(StatMath.to_float(bow_item.stats.total_of(BattleStats.DAMAGE)), float(bow.def.combat.base_stats["damage"])), "但赐福效果（+4、+15%）没给")
	# 换神：编译器只认输入的信仰（狩猎之神；长弓是赐福版，可这里只测编译器怎么读输入）
	var inp2 := CompileInput.of()
	inp2.faith = &"faith:hunt"
	var spec2 := BattleCompiler.compile(b, inp2)
	t.eq(spec2.items.size(), 2, "输入是狩猎之神：长弓与大棒都在（作者 2026-11-30：大棒有赐福效果，休眠时基础层还在）")
	t.check(spec2.item_of(bow.uid) != null, "长弓在")
	var bow2 := spec2.item_of(bow.uid)
	t.check(bow_item != null and bow2 != null and StatMath.to_float(bow2.stats.total_of(BattleStats.DAMAGE)) > StatMath.to_float(bow_item.stats.total_of(BattleStats.DAMAGE)), "长弓活了：吃到赐福效果，伤害比休眠时高")
	var none := BattleCompiler.compile(b, CompileInput.new())
	t.eq(none.items.size(), 2, "不奉神：长弓与大棒都只留基础层")
	# 凡物照常参战
	_put(t, b, db, &"shortsword")
	var spec3 := BattleCompiler.compile_board(b)
	t.eq(spec3.items.size(), 3, "凡物短剑也参战（台架入口按组装结果：标签最小的蛮神 —— 大棒、休眠但留通用效果的长弓、短剑）")
	# 套装：休眠的不计数（按棋盘上记着的选择）
	b.select_faith(&"faith:brute")
	var sets := SetDatabase.new()
	sets.load_dir()
	var tracker := SetTracker.create(sets)
	tracker.bind(b)
	var counted := 0
	for sid in tracker.tracked_ids():
		counted += tracker.count_of(sid)
	var expected := 0
	var active := FaithState.active_tag(b)
	for inst in b.items():
		var d := (inst as ItemInstance).def
		if d.set_id != &"" and not FaithState.is_inert(d, active):
			expected += 1
	t.eq(counted, expected, "套装只数没整件休眠的（%d）" % expected)


static func run_run_and_save(t: TestCase) -> void:
	t.begin("信仰 · 一局里：新局默认不奉神、显式奉神、HUD 一句、存档往返选择与序号都在；旧档按旧规则推一次；敌人的组装：只信一个神、至少一件武器")
	var db := _db()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var faiths := FaithDef.load_all()
	var s := RunState.start(chapter, 5, db, enemies, sets, [&"bag_leather", &"bag_leather", &"blessed_shield", &"tibia_violence", &"salve"] as Array[StringName])
	t.not_null(s, "开得起来")
	if s == null:
		return
	s.faith_defs = faiths
	s.pick_spawn(s.map.entry_ids[0])
	t.eq(s.active_faith_id(), &"", "新局默认不奉神（带着归神的道具也不偷选）")
	t.eq(s.faith_line(), "信仰：无信者", "HUD 的那一句：无信者（372）")
	t.eq(s.select_faith(&"moon"), UiText.t("act.faith_unknown"), "没有这位神：奉不了")
	t.eq(s.select_faith(&"brute"), "", "显式奉蛮神")
	t.eq(s.active_faith_id(), &"brute", "有效信仰：蛮神")
	t.eq(s.faith_line(), "信仰：蛮神", "HUD 的那一句")
	var ctx := s.faith_context()
	t.check(ctx.selected == &"brute" and ctx.effective == &"brute" and ctx.connection == FaithState.OK, "快照：选的 = 有效 = 蛮神")
	var seqs := {}
	for inst in s.board.items():
		seqs[(inst as ItemInstance).uid] = (inst as ItemInstance).placed_seq
	RunSave.remove(SAVE)
	t.eq(RunSave.write(s, SAVE), OK, "存")
	var back := RunSave.read(db, enemies, sets, SAVE)
	back.faith_defs = faiths
	t.eq(back.active_faith_id(), &"brute", "读回来有效的还是蛮神（存的是选择）")
	t.eq(back.selected_faith, &"brute", "选择原样")
	for inst in back.board.items():
		t.eq((inst as ItemInstance).placed_seq, int(seqs.get((inst as ItemInstance).uid, -1)), "uid %d 的置入序号原样" % (inst as ItemInstance).uid)
	t.eq(back.board.place_seq, s.board.place_seq, "计数原样")
	# 旧档（v4，没有 faith_selection）：棋盘恢复后按旧规则（最后置入的有效信物）推一次
	var old := s.to_dict()
	old["version"] = 4
	old.erase("faith_selection")
	var migrated := RunSave.from_text(JSON.stringify(old), db, enemies, sets)
	t.not_null(migrated, "v4 的档读得回来")
	if migrated != null:
		var legacy := FaithTags.id_of_tag(FaithState.legacy_last_placed_tag(s.board))
		t.check(legacy != &"" and migrated.selected_faith == legacy, "旧档：按旧规则推出棋盘上最后置入的那位神（%s）" % legacy)
		var again := RunSave.from_text(JSON.stringify(migrated.to_dict()), db, enemies, sets)
		t.eq(again.selected_faith if again != null else &"?", legacy, "重复读写结果一样")
	# 不奉神也往返
	t.eq(s.select_faith(&""), "", "不奉神")
	t.eq(s.active_faith_id(), &"", "有效信仰为空")
	var plain := RunSave.from_text(JSON.stringify(s.to_dict()), db, enemies, sets)
	t.eq(plain.selected_faith if plain != null else &"?", &"", "存的是「不奉神」，读回来不按旧规则猜")
	RunSave.remove(SAVE)
	var empty := RunState.start(chapter, 5, db, enemies, sets, [&"bag_leather", &"shortsword", &"salve"] as Array[StringName])
	if empty != null:
		t.eq(empty.faith_line(), "信仰：无信者", "只带凡物：无信者")

	# 敌人：组装出来的每个敌人至多一个信仰、至少一件武器（EnemyLoadout 的两条数据）
	var pool := enemies.pool(chapter.enemy_pool)
	var rule: EnemyLoadout = pool.loadout
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var checked := 0
	for eid in TestSupport.enemy_ids():
		var def := enemies.enemy(eid)
		for round_ in 6:
			var picks := EnemyPlacer.choose_items(def, rule, db, 6, rng, -1)
			var faith := &""
			var weapons := 0
			var ok := true
			for id in picks:
				var d := db.get_def(id)
				if d.tags.has(rule.weapon_tag):
					weapons += 1
				if d.has_faith():
					if faith == &"":
						faith = d.faith_tag()
					elif d.faith_tag() != faith:
						ok = false
			checked += 1
			t.check(ok, "%s 第 %d 次：只信一个神（%s）" % [eid, round_, str(picks)])
			var need := (def.loadout if def.loadout != null else rule).min_weapons     # 212：魔兽自己的组装规则不要武器
			t.check(weapons >= need, "%s 第 %d 次：至少 %d 件武器（%s）" % [eid, round_, need, str(picks)])
	t.check(checked > 0, "检查了 %d 次组装" % checked)
	var pool_items := EnemyPlacer.school_items([&"faith:brute"] as Array[StringName], db, -1)
	for id in pool_items:
		t.eq(db.get_def(id).faith_tag(), &"faith:brute", "%s 归暴力之神" % id)
