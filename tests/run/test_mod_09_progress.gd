## MOD-09：七项分开、事件号增量；同一次胜利、同一次撤离各重放两次；关经验 / 图鉴 / 成就 / 归档 / 预览 / 试算的对照。
extends RefCounted

const SEED := 7
const DIR := "user://mod09_replays"


static func _content() -> Dictionary:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	return {"items": items, "enemies": enemies, "sets": sets,
		"chapter": load(ContentPaths.asset_file("chapters", "free_mode")) as ChapterDef}


static func _run(c: Dictionary) -> RunState:
	var who := load(ContentPaths.asset_file("characters", "marcus")) as CharacterDef
	var run := RunState.start(c.chapter, SEED, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], who)
	if run != null:
		run.pick_spawn(run.map.entry_ids[0])
	return run


static func run_config(t: TestCase) -> void:
	t.begin("MOD-09 键表与冻结配置：七项默认开、错误配置沿用基线、未知键保留、快照读回")
	t.eq(Mod09Keys.ORDER.size(), 7, "七项")
	t.eq(Mod09Config.from({}).disabled().size(), 0, "默认全开")
	var cfg := Mod09Config.from({"progress.codex": false, "assist.trial": "no", "level": false})
	t.check(not cfg.on(Mod09Keys.CODEX), "关图鉴")
	t.check(cfg.on(Mod09Keys.TRIAL) and bool(cfg.query(Mod09Keys.TRIAL).invalid), "非布尔 = 错误配置，沿用开")
	t.eq(cfg.unknown, {"level": false}, "宿主的 level 开关不迁移成经验键，原样保留")
	t.eq(Mod09Config.from_dict(cfg.to_dict()).to_dict(), cfg.to_dict(), "快照读回一致")
	var l := Mod09Ledger.new()
	t.check(l.claim("battle:r:1") and not l.claim("battle:r:1"), "同一事件号只认一次")
	t.check(Mod09Ledger.from_dict(l.to_dict()).has("battle:r:1"), "事件账跟着存档")


## 打一场真的：找一个战斗点，按节点事件开打，返回 {node, result, won}
static func _fight(run: RunState) -> Dictionary:
	var got := {}
	var cb := func(n: MapNode, r: BattleResult, won: bool) -> void:
		got["node"] = n
		got["result"] = r
		got["won"] = won
	run.events.battle_finished.connect(cb)
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and EnemyKit.has_enemy(n.content):
			run.events.fight_content(n, &"battle", n.content)
			break
	run.events.battle_finished.disconnect(cb)
	return got


static func _write_replay(run: RunState, f: Dictionary, items: ItemDatabase) -> Callable:
	return func() -> void:
		var ev := run.events
		RunReplays.append(RunReplays.dir_of(DIR, run.run_id), f.result, {"won": f.won, "type": String(ev.last_battle.get("type", ""))},
			ev.last_battle.get("player", null), ev.last_battle.get("enemy", null), items)


static func run_battle_twice(t: TestCase) -> void:
	t.begin("MOD-09 同一次胜利重放两次：只写一份回放 / 统计；关归档不写新回放、旧回放照看、胜负一致；关统计不写行")
	var c := _content()
	DirAccess.make_dir_recursive_absolute(DIR)
	var run := _run(c)
	t.not_null(run, "开局")
	if run == null:
		return
	RunReplays.keep_only(DIR, "")
	var f := _fight(run)
	t.check(f.has("result"), "打了一场")
	if not f.has("result"):
		return
	var dir := RunReplays.dir_of(DIR, run.run_id)
	var stats: Array = []
	var writers := {"replay": _write_replay(run, f, c.items), "stats": func() -> void: stats.append(run.run_id)}
	var ledger := Mod09Ledger.new()
	var on := Mod09Config.from({})
	var r1 := Mod09Progress.commit_battle(ledger, on, run.run_id, 1, writers)
	var r2 := Mod09Progress.commit_battle(ledger, on, run.run_id, 1, writers)
	t.eq(r1.wrote, ["replay", "stats"] as Array[String], "第一次写回放和统计")
	t.check(r2.duplicate and (r2.wrote as Array).is_empty(), "同一事件号第二次什么都不写")
	t.eq(RunReplays.count(dir), 1, "回放簿里一份")
	t.eq(stats.size(), 1, "统计一行")
	var off := Mod09Config.from({"progress.replay": false, "progress.stats": false})
	var r3 := Mod09Progress.commit_battle(ledger, off, run.run_id, 2, writers)
	var r4 := Mod09Progress.commit_battle(ledger, off, run.run_id, 2, writers)
	t.check((r3.wrote as Array).is_empty() and not r3.duplicate and r4.duplicate, "关归档 / 统计：第二场记了事件号但不写")
	t.eq(RunReplays.count(dir), 1, "没有新回放")
	t.eq(stats.size(), 1, "没有新统计行")
	var listed := RunReplays.list(dir)
	t.eq(listed.size(), 1, "旧回放还能列出来")
	if not listed.is_empty():
		var path := String(listed[0].get("path", RunReplays.path_of(dir, 1)))
		var doc := RunReplays.read(path)
		var back := RunReplays.result_of(path, doc)
		t.not_null(back, "旧回放读得出结果（跳过）")
		if back != null:
			t.eq(back.winner, (f.result as BattleResult).winner, "跳过看结果与当场胜负相同")
	RunReplays.keep_only(DIR, "")


static func run_xp_gate(t: TestCase) -> void:
	t.begin("MOD-09 关经验：胜利与走深不加普通经验、不出新普通选牌；已欠的选牌不丢；信仰的战后结算照走")
	var c := _content()
	var base := _run(c)
	var gated := _run(c)
	if base == null or gated == null:
		t.check(false, "开局")
		return
	var lv_b := LevelModule.of(base)
	var lv_g := LevelModule.of(gated)
	t.not_null(lv_g, "有局内成长模块")
	if lv_b == null or lv_g == null:
		return
	lv_g.gain(float(lv_g.rules().cost_at(1)) / lv_g.mult() + 0.5, &"test")
	var owed := lv_g.pending()
	t.check(owed > 0, "先欠一次选牌（%d）" % owed)
	var res := Mod09XpGate.install(gated, Mod09Config.from({"progress.xp": false}))
	t.not_null(res.gate, "装上经验闸")
	t.check((res.lost as Array).size() == Mod09Keys.LEVEL_DEPENDENTS.size(), "依赖等级事件的能力单列原因")
	t.is_null(Mod09XpGate.install(base, Mod09Config.from({})).gate, "开着不装")
	var xp_g := lv_g.xp
	var xp_b := lv_b.xp
	var fg := _fight(gated)
	_win(base)
	_win(gated)
	t.check(lv_b.xp > xp_b, "原版打一场加经验（%.1f → %.1f）" % [xp_b, lv_b.xp])
	t.eq(lv_g.xp, xp_g, "关经验不加")
	t.eq(lv_g.pending(), owed, "已欠的选牌还在")
	t.check(not gated.events.last_battle.has(Mod09XpGate.MARK), "包装撤掉了临时记号")
	var moves := gated.travel.available_moves()
	if not moves.is_empty():
		gated.travel.step_to(moves[0])
	t.eq(lv_g.xp, xp_g, "走动不加经验")
	t.check(fg.has("result"), "战斗照常打完")


## 用节点事件自己的信号报一场胜利（敌种 battle），走 LevelModule 的真处理
static func _win(run: RunState) -> void:
	var node := run.map.get_node(run.travel.current_id)
	run.events.last_battle = {"type": "battle", "node": node.id, "content": {}}
	run.events.battle_finished.emit(node, BattleResult.new(), true)


static func run_settle_twice(t: TestCase) -> void:
	t.begin("MOD-09 同一次撤离重放两次：只结一次；关图鉴不点亮且成就里要图鉴的暂停；关成就不阻断章节解锁")
	var c := _content()
	var defs: Array[AchievementDef] = []
	for f in DirAccess.get_files_at("res://data/achievements"):
		if f.ends_with(".tres"):
			var d := load("res://data/achievements/" + f) as AchievementDef
			if d != null:
				defs.append(d)
	t.check(defs.any(func(d: AchievementDef) -> bool: return Mod09Keys.CODEX_KINDS.has(d.kind)), "有要图鉴事实的成就")
	var cases := [["all_on", {}], ["codex_off", {"progress.codex": false}], ["ach_off", {"progress.achievements": false}]]
	var outs := {}
	for cs in cases:
		var run := _run(c)
		var result := RunResult.estimate(run, true)
		var meta := MetaState.new()
		var ach := Achievements.new()
		ach.defs = defs
		ach.items = c.items
		var ledger := Mod09Ledger.new()
		var cfg := Mod09Config.from(cs[1])
		var chapter := (c.chapter as ChapterDef).duplicate(false) as ChapterDef
		chapter.grants_unlock = &"mod09_test_unlock"
		var a := Mod09Progress.settle(ledger, cfg, meta, result, ach, chapter)
		var b := Mod09Progress.settle(ledger, cfg, meta, result, ach, chapter)
		t.check(not a.duplicate and b.duplicate, "%s：第二次是重复结算" % cs[0])
		t.eq(meta.extractions, 1, "%s：撤离只算一次" % cs[0])
		t.check(meta.has_unlock(&"mod09_test_unlock"), "%s：章节许诺的解锁照给（主线通关不归成就）" % cs[0])
		outs[cs[0]] = {"out": a, "meta": meta}
	var on: Dictionary = outs["all_on"]
	var cx: Dictionary = outs["codex_off"]
	var ao: Dictionary = outs["ach_off"]
	t.check(int(on.out.codex_lit) > 0 and not (on.meta as MetaState).codex.is_empty(), "全开：图鉴点亮 %d" % on.out.codex_lit)
	t.check((cx.meta as MetaState).codex.is_empty() and int(cx.out.codex_lit) == 0, "关图鉴：不点亮")
	t.check((cx.out.paused as Array).all(func(id: String) -> bool: return Mod09Keys.CODEX_KINDS.has((defs.filter(func(d: AchievementDef) -> bool: return String(d.id) == id)[0] as AchievementDef).kind)), "关图鉴：暂停的都是要图鉴事实的成就")
	t.check(not (cx.out.paused as Array).is_empty(), "关图鉴：暂停的成就明确列出")
	var non_codex: Array = (on.out.achievements as Array).filter(func(id: String) -> bool: return not (cx.out.paused as Array).has(id))
	t.eq(cx.out.achievements, non_codex, "关图鉴：其余成就照记")
	t.check((ao.out.achievements as Array).is_empty() and (ao.meta as MetaState).achievements.is_empty(), "关成就：一个不记")
	t.eq((ao.meta as MetaState).codex, (on.meta as MetaState).codex, "关成就：图鉴照常")
	t.check(not (on.out.stats_row as Dictionary).is_empty(), "统计开着出一行")


static func run_assist(t: TestCase) -> void:
	t.begin("MOD-09 预览与试算：关了不给；开着纯计算不改局；关预览实际代价不变；试算移动后撤销真背包不动")
	var c := _content()
	var a := _run(c)
	var b := _run(c)
	if a == null or b == null:
		t.check(false, "开局")
		return
	var moves := a.travel.available_moves()
	t.check(not moves.is_empty(), "有路可走")
	if moves.is_empty():
		return
	var path: Array[int] = [moves[0]]
	var before := a.to_dict()
	var p := Mod09Assist.preview(a, path, Mod09Config.from({}))
	t.check(not p.has("disabled") and not p.is_empty(), "开着有预览")
	t.eq(a.to_dict(), before, "预览不改这一局")
	var off := Mod09Assist.preview(b, path, Mod09Config.from({"assist.preview": false}))
	t.eq(off.get("disabled"), "disabled", "关了不给，原因写明")
	a.travel.step_to(moves[0])
	b.travel.step_to(moves[0])
	t.eq(b.travel.clock.total, a.travel.clock.total, "有没有预览，实际行动点一样")
	t.eq(b.vitality.current, a.vitality.current, "体力一样")
	t.is_null(Mod09Assist.trial(a, Mod09Config.from({"assist.trial": false})), "关试算不给试算台")
	var bench = Mod09Assist.trial(a, Mod09Config.from({}))
	t.not_null(bench, "开着有试算台")
	var board_before := a.board.to_dict()
	var items := a.board.items()
	if bench != null and not items.is_empty():
		var it: ItemInstance = items[0]
		bench.move(it.uid, it.origin, (it.rotation + 1) % 4)
		bench.undo()
	t.eq(a.board.to_dict(), board_before, "试算里移动再撤销，真背包不动")
