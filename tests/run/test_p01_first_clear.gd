## P01 · 普通与进阶从同一个新档入口出发，旧档只读 P00 样本。
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "p01_first_clear"
const RUINS := &"free_mode"
const CLOCK := &"clockwork_hourglass"
## MAP03-A：沙漏首胜开放雷鸣山径（主线第三张），山径是末图
const RIDGE := &"thunder_ridge"
const MINE := &"sunken_mine"
const FORD := &"frozen_ford"
const WOOD := &"tangled_wood"     # MAP06-A：渡口首胜开放
const HULK := &"stranded_hulk"     # MAP07-A：林海首胜开放
const ROAD := &"post_road"     # 船骸首胜开放，现在的末图
const MOVING := &"moving_day"     # AREA-02：沉根矿井首胜多出来的
const WELL := &"old_well"     # AREA-03：缠根林海首胜多出来的
const BEES := &"bee_slope"     # AREA-04：雷鸣山径首胜多出来的
const MARKET := &"empty_market"     # AREA-01：冰封渡口首胜多出来的小型区域，不接在主图后面


static func _fresh(c: TestSupport.Content) -> GameFlow:
	var f := S.flow(c, SLOT)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	return f


static func _ids(f: GameFlow) -> Array:
	return f.available_chapters().map(func(ch: ChapterDef): return ch.id)


static func run_gate(t: TestCase) -> void:
	t.begin("P01 · 跳过序章只开废墟，旧双图档保留入口")
	var c := Base._content()
	var f := _fresh(c)
	t.eq(_ids(f), [RUINS], "新档首图")
	f.settings.unlock_all = true
	t.eq(_ids(f), [RUINS, CLOCK, RIDGE, MINE, FORD, WOOD, HULK, ROAD, MARKET, MOVING, WELL, BEES], "老手开关临时直达")
	f.settings.unlock_all = false
	t.eq(_ids(f), [RUINS], "没有写进正常档")
	t.check(f.start_refusal(f.chapter_of(CLOCK), [], null) != "", "直接出发也不能绕过首杀")
	f.meta = MetaSave.from_text(FileAccess.get_file_as_string(Base.ROOT + "unlocked/meta.json"), c.items, c.meta_rules)
	t.eq(_ids(f), [RUINS, CLOCK], "旧档仍可选双图")
	S.cleanup(SLOT)


static func _start(f: GameFlow, id: StringName, d: DifficultyDef, scale: StringName = &"small") -> MapNode:
	f.meta.grant_unlock(d.requires_unlock)
	var r := f.begin(f.chapter_of(id), null, 1202, [], null, [], d, scale)
	if r != null:
		f.pick_spawn(r.map.entry_ids[0])
		for key in r.map.node_ids():
			var n := r.map.get_node(key)
			if n.type == &"core":
				r.travel.start_at(key)
				return n
	return null


static func _win(f: GameFlow, n: MapNode) -> void:
	f.run.events._settle_won(n, &"core", n.content)
	f.resume()


static func run_matrix(t: TestCase) -> void:
	t.begin("P01 · 所有难度和核心候选走胜利结算，首胜开后继，末图无后继")
	var c := Base._content()
	var all := GameFlow.load_difficulties()
	var levels := all.map(func(d: DifficultyDef): return d.level)
	levels.sort()
	t.eq(levels, range(13), "普通与十二档进阶，每档恰好一次")
	for d in all:
		for id: StringName in [RUINS, CLOCK, RIDGE, MINE, FORD, WOOD, HULK, ROAD]:
			var f := _fresh(c)
			if id != RUINS:
				f.meta.grant_unlock(&"main:clockwork_hourglass")
			if id in [RIDGE, MINE, FORD, WOOD, HULK, ROAD]:
				f.meta.grant_unlock(&"main:thunder_ridge")
			if id in [MINE, FORD, WOOD, HULK, ROAD]:
				f.meta.grant_unlock(&"main:sunken_mine")
			if id in [FORD, WOOD, HULK, ROAD]:
				f.meta.grant_unlock(&"main:frozen_ford")
			if id in [WOOD, HULK, ROAD]:
				f.meta.grant_unlock(&"main:tangled_wood")
			if id in [HULK, ROAD]:
				f.meta.grant_unlock(&"main:stranded_hulk")
			if id == ROAD:
				f.meta.grant_unlock(&"main:post_road")
			var n := _start(f, id, d, [&"small", &"medium", &"large"][d.level % 3])
			var label := "%s %s" % [id, d.id]
			t.not_null(n, label + " 存在核心")
			if n == null:
				continue
			var pool := f.run.events.pool
			# 覆盖节点匹配的全部候选，不让当前强度的抽取容差漏掉其它档位。
			var candidates := pool.entries.filter(func(e: EnemyPoolEntry): return e.weight > 0 and e.fits(n))
			t.check(not candidates.is_empty(), label + " 候选非空")
			var start := RunSave.to_text(f.run)
			var before := MetaSave.to_text(f.meta)
			for entry in candidates:
				var copy := S.flow(c, SLOT)
				copy.chapters = f.chapters
				copy.meta = MetaSave.from_text(before, c.items, c.meta_rules)
				var state := RunSave.from_text(start, c.items, c.enemies, c.sets)
				copy._adopt(state)
				var node := state.map.get_node(n.id)
				var rng := RandomNumberGenerator.new()
				rng.seed = 1202
				node.content = EnemyPlacer.build_content(c.enemies.enemy(entry.enemy), pool, c.items, int(n.content.get("strength", 1)), rng)
				_win(copy, node)
				var msg := label + " " + String(entry.enemy)
				t.eq(copy.meta.core_clears, [id], msg)
				t.eq(copy.meta.pending_maps, {RUINS: [CLOCK], CLOCK: [RIDGE], RIDGE: [MINE, BEES], MINE: [FORD, MOVING], FORD: [WOOD, MARKET], WOOD: [HULK, WELL], HULK: [ROAD], ROAD: []}[id], msg + " 首胜提示")
				t.eq(_ids(copy), [RUINS, CLOCK, RIDGE, MINE, FORD, WOOD, HULK, ROAD].slice(0, {RUINS: 2, CLOCK: 3, RIDGE: 4, MINE: 5, FORD: 6, WOOD: 7, HULK: 8, ROAD: 8}[id]) + ([MARKET] if id == FORD else [MOVING] if id == MINE else [WELL] if id == WOOD else [BEES] if id == RIDGE else []), msg + " 可回旧图")
				t.eq(copy.meta.runs, 0, msg + " 尚未撤离")
				t.eq(int(state.tally.get("ticket:" + String(state.chapter.boss_ticket), 0)), 1, msg + " 一张券")
				state.dispose()
			f.run.dispose()
	S.cleanup(SLOT)


static func run_negative(t: TestCase) -> void:
	t.begin("P01 · 普通撤离、精英胜、核心败不开放沙漏")
	var c := Base._content()
	for d in GameFlow.load_difficulties():
		if d.id not in [&"normal", &"ascension_1", &"ascension_12"]:
			continue
		for reason in [&"elite", &"extract", &"boss_lost"]:
			var f := _fresh(c)
			var n := _start(f, RUINS, d)
			if reason == &"elite":
				f.run.events._settle_won(n, &"elite", n.content)
			elif reason == &"extract":
				f.run.force_extract()
			else:
				f.run.fail(reason)
			f.resume()
			var expected := [RUINS, &"scholar_lesson"] if reason == &"extract" else [RUINS]
			t.eq(_ids(f), expected, "%s %s 不开沙漏；仅成功撤离开放学者教学" % [d.id, reason])
			t.check(f.meta.core_clears.is_empty() and f.meta.pending_maps.is_empty(), "无首胜和提示")
			if d.level > 0:
				t.eq(f.meta.has_unlock(Pact.UNLOCK), reason == &"extract", "进阶独立：撤离开铜板（466）")
			f.run.dispose()
	S.cleanup(SLOT)


static func _reload(c: TestSupport.Content) -> GameFlow:
	var f := S.flow(c, SLOT, 10000.0, null, true)
	f.chapters = GameFlow.load_chapters()
	return f


static func run_recovery(t: TestCase) -> void:
	t.begin("P01 · 战利品前中断、确认、重复胜利和残留档")
	var c := Base._content()
	var f := _fresh(c)
	var d := f.difficulty_of(&"normal")
	var n := _start(f, RUINS, d)
	var path := f.meta_path
	var run_path := f.save_path
	f.save_path = "user://p01_missing_dir/run.json"
	_win(f, n)
	t.check(_reload(c).meta.core_clears.is_empty(), "局内未写成不能单独开图")
	f.save_path = run_path
	f.meta_path = "user://p01_missing_dir/meta.json"
	f._checkpoint_core_clear()
	t.check(f.meta.core_clears.is_empty() and f.pending_map() == null, "局外未写成不提前提示")
	f.meta_path = path
	f.run.dispose()
	f = _reload(c)
	t.check(f.continue_run(), "局内已写成，重读补提交")
	t.eq(f.meta.pending_maps, [CLOCK], "未读提示可恢复")
	t.eq(f.screen, GameFlow.Screen.LOOT, "回到战利品")
	f.run.dispose()
	f = _reload(c)
	t.check(f.continue_run(), "再次重载")
	t.eq(f.meta.pending_maps, [CLOCK], "未确认不丢失、不叠加")
	t.check(f.acknowledge_map(CLOCK), "确认")
	f.run.dispose()
	f = _reload(c)
	t.check(f.continue_run() and f.pending_map() == null, "已读不再弹")
	var stale := RunSave.to_text(f.run)
	f.hide_overlay()
	f.leave_after_boss()     # BOSS-STAY-01：问的那一句选撤离
	t.eq(f.meta.boss_kills, 1, "击杀照计")
	t.eq(f.meta.ticket_count(&"ticket_standard"), 1, "券进券夹")
	AtomicFile.write(f.save_path, stale)
	f.run.dispose()
	f = _reload(c)
	t.check(not f.continue_run(), "残留档拒绝结算")
	t.eq(f.meta.ticket_count(&"ticket_standard"), 1, "不重复发券")
	n = _start(f, RUINS, d)
	_win(f, n)
	t.check(f.pending_map() == null, "再胜不重发")
	f.hide_overlay()
	S.settle(f)
	t.eq([f.meta.boss_kills, f.meta.ticket_count(&"ticket_standard")], [2, 2], "两局独立计数")
	f.run.dispose()
	S.cleanup(SLOT)


static func run_legacy_and_slice(t: TestCase) -> void:
	t.begin("P01 · 旧档不按累计数补记录，切片不参加")
	var c := Base._content()
	var f := S.flow(c, SLOT)
	f.chapters = GameFlow.load_chapters()
	var raw := FileAccess.get_file_as_string("res://tests/fixtures/meta_v9.json")
	AtomicFile.write(f.meta_path, raw)
	f.meta = MetaSave.read(c.items, f.meta_path, c.meta_rules)
	t.eq(FileAccess.get_file_as_string(f.meta_path + ".v9.bak"), raw, "升级前原档留存")
	t.eq(f.meta.ticket_count(&"ticket_standard"), 0, "迁移不补券")
	f.meta.boss_kills = 7
	f.meta.chapter_extractions[String(RUINS)] = 2
	t.check(f.save_meta(), "旧档落盘")
	f = _reload(c)
	t.check(f.meta.core_clears.is_empty() and f.pending_map() == null, "不推断、不提示")
	t.eq(_ids(f), [RUINS, CLOCK, &"scholar_lesson"], "主线入口没锁回，旧档已有废墟撤离记录可参加教学")
	var n := _start(f, RUINS, f.difficulty_of(&"normal"))
	_win(f, n)
	t.eq(f.meta.core_clears, [RUINS], "旧档实证胜利补记录")
	t.check(f.pending_map() == null, "已有入口不发提示")
	f.run.dispose()
	f = S.flow(c, SLOT)
	f.profile = SliceProfile.SLICE
	f.chapters = GameFlow.load_chapters(f.profile)
	f.skip_prologue()
	t.eq(_ids(f), [&"slice_ruins"], "切片沿用自身入口")
	t.eq(f.chapter_of(&"slice_ruins").main_role, &"", "切片不参与主线")
	S.cleanup(SLOT)


static func run_route_validation(t: TestCase) -> void:
	t.begin("P01 · 后继链不受文件顺序影响，拒绝无入口、环、悬空")
	var a := ChapterDef.new()
	a.id = RUINS
	a.main_role = &"entry"
	var b := ChapterDef.new()
	b.id = CLOCK
	b.main_role = &"stage"
	for target in [CLOCK, RUINS, &"missing", &""]:
		a.main_successor = target
		var report := ImportReport.new()
		ContentImporter.validate_main_route({CLOCK: b, RUINS: a}, report)
		t.eq(report.ok(), target == CLOCK, "后继 %s" % target)


static func frame_notice(t: TestCase, root: Window) -> void:
	t.begin("P01 · 双语战利品提示、确认不拾取、地图仍可切回")
	var previous := UiText.lang
	for lang in ["zh", "en"]:
		S.cleanup(SLOT)
		var game: GameDirector = load("res://ui/game/game.tscn").instantiate()
		var paths := S.paths(SLOT)
		game.meta_path = paths.meta
		game.save_path = paths.run
		game.settings_path = paths.settings
		root.add_child(game)
		var f := game.flow
		f.skip_prologue()
		UiText.lang = lang
		var n := _start(f, RUINS, f.difficulty_of(&"normal"))
		_win(f, n)
		var notice := game.overlay().map_notice
		t.not_null(notice, "战利品提示")
		if notice != null:
			t.eq(notice.frame.title(), "已开放 · 机关沙漏" if lang == "zh" else "Unlocked · Clockwork Hourglass", "标题")
			var count := f.run.pending_loot.item_count()
			var key := InputEventKey.new()
			key.keycode = KEY_ENTER
			key.pressed = true
			game._input(key)
			t.check(f.pending_map() == null, "确认已写盘")
			t.eq(f.run.pending_loot.item_count(), count, "确认不触发拾取")
		f.hide_overlay()
		t.check(game.base().map_notice == null, "结算不重弹")
		f.finish_result()
		f.new_run()
		var setup = game.base()
		setup.show_page(2)
		var ids: Array = setup.map_chapters().map(func(ch: ChapterDef): return ch.id)
		for id in [CLOCK, RUINS]:
			var index := ids.find(id)
			t.check(index >= 0, "地图列表包含 %s" % id)
			if index < 0:
				continue
			setup.choose_chapter(index)
			t.eq(setup.chapter().id, id, "按地图 ID 切换")
			var selected: Array = setup._map_list.get_children().filter(func(node): return node is MapPlaque and node.button_pressed)
			t.eq(selected.size(), 1, "只选中当前地图名牌")
			if selected.size() == 1:
				t.eq(selected[0].text, Names.of(f.chapter_of(id)), "名牌对应所选地图")
				t.eq(selected[0].cleared, id == RUINS, "只有废墟标记首通")
		root.remove_child(game)
		game.free()
	UiText.lang = previous
	S.cleanup(SLOT)


static func run_battle(t: TestCase) -> void:
	t.begin("P01 · 实战回放前已存，存退接回，确认写失败可重试")
	var c := Base._content()
	var f := _fresh(c)
	var kit := preload("res://tests/ui/test_node_screens.gd")._kit(c)
	var r := f.begin(f.chapter_of(RUINS), kit, 1202)
	f.pick_spawn(r.map.entry_ids[0])
	var fought := false
	for key in r.map.node_ids():
		var n := r.map.get_node(key)
		if n.type != &"core":
			continue
		r.travel.start_at(key)
		EnemyKit.stamp_hp(n.content, 0.02)
		fought = r.events.fight_content(n, n.type, n.content)
		break
	t.check(fought and r.boss_cleared, "战斗模拟触发 boss_defeated")
	f.resume()
	t.eq(f.screen, GameFlow.Screen.BATTLE, "战斗回放")
	t.eq(_reload(c).meta.pending_maps, [CLOCK], "回放前已存")
	t.check(f.save_and_quit(), "从回放存退")
	f = _reload(c)
	t.check(f.continue_run() and f.screen == GameFlow.Screen.LOOT, "恢复到战利品")
	var path := f.meta_path
	f.meta_path = "user://p01_missing_dir/meta.json"
	t.check(not f.acknowledge_map(CLOCK), "确认未提交")
	f.meta_path = path
	t.eq(f.meta.pending_maps, [CLOCK], "未读保留")
	t.check(f.acknowledge_map(CLOCK), "重试提交")
	f.run.dispose()
	S.cleanup(SLOT)
