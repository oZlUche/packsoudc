## RIDGE-BOSS-02：雷羽母鹫（设计稿 docs/plans/2026-12-23-elites-and-matriarch.md「山径第二首领」）——
## 抓走的是最轻的一件，停用时不出手、不给邻接，4 秒后回来恢复；全包只有一件、空包都不出错；
## 带不带一件垫背的轻东西胜率差得远、两边都有赢；和雷殿之主每局二选一，读档不换；迹象和战前敌情；首杀算核心胜利
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Ridge := preload("res://tests/map/test_map03_thunder_ridge.gd")
const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Preview := preload("res://ui/game/core_intel_preview.gd")
const Signs := preload("res://ui/game/core_signs.gd")
const Prebattle := preload("res://ui/game/prebattle_screen.gd")
const BOSS := FeatherSnatch.BOSS
const FIGHTS := 60
const HP := 400.0
const TIER := 3
const DAGGERS := [["steel_stiletto", Vector2i(0, 0)], ["steel_twin_blades", Vector2i(3, 0)], ["quenched_dagger", Vector2i(7, 0)]]
const PIN := ["link_pin", Vector2i(7, 6)]


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["carry"])


static func _me(board: GridInventory, hp := 9000.0) -> CombatantSpec:
	var compile := func(away: int) -> CombatantSpec:
		var base := CombatantBaseline.new()
		base.base_stats = {"max_hp": hp, "max_stamina": 160.0, "regen_stamina": 12.0}
		var input := CompileInput.of(base)
		input.adjacency_without = away
		return BattleCompiler.compile(board, input)
	var spec := compile.call(0) as CombatantSpec
	spec.snatch_plan = FeatherSnatch.plan(board, compile)
	return spec


## 只会俯冲、不还手的木桩
static func _diver(c: TestSupport.Content) -> CombatantSpec:
	var foe := Trio._player(c, [], 90000.0)
	foe.snatcher = true
	return foe


static func _rows(r: BattleResult, phase: StringName) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = []
	for e in r.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == FeatherSnatch.EFFECT and e.get_name(&"phase") == phase:
			out.append(e)
	return out


static func _times(rows: Array[BattleEvent]) -> Array:
	return rows.map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time))


static func run_target(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-02 · 抓哪件：最轻的；同样轻取最靠上、再取最靠左；包和不参战的不抓；空包没得抓")
	var c := _c()
	var board := Bosses._board(t, c, [["longsword", Vector2i(0, 0)], ["knife", Vector2i(2, 0)], ["link_pin", Vector2i(6, 3)], ["envenomed_gauntlet", Vector2i(3, 3)], ["link_pin", Vector2i(5, 5)]])
	t.eq(FeatherSnatch.target_of(board).def.id, &"envenomed_gauntlet", "三件都重 1：同一行里靠左的那件，下面一行的不算")
	FeatherSnatch.target_of(board).set_benched(true)
	t.eq(FeatherSnatch.target_of(board).origin, Vector2i(6, 3), "它不参战：轮到同一行右边的")
	t.is_null(FeatherSnatch.target_of(Bosses._board(t, c, [])), "空背包")
	t.is_null(FeatherSnatch.target_of(null), "没有棋盘不报错")
	var bagged := GridInventory.new(Vector2i(8, 7), 0, true)
	var bag := ItemInstance.create(c.items.get_def(&"war_pack"))
	t.check(bagged.place(bag, Vector2i(0, 0)), "放一个包")
	t.is_null(FeatherSnatch.target_of(bagged), "只有包：没得抓")
	var knife := ItemInstance.create(c.items.get_def(&"knife"))
	t.check(bagged.try_add(knife), "包里放匕首")
	t.eq(FeatherSnatch.target_of(bagged), knife, "抓匕首，不抓包")


static func run_away(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-02 · 第 3 秒起每 6 秒一次，4 秒后丢回；全包只有这一件也不出错，走开时一下没出，回来接着打")
	var c := _c()
	var board := Bosses._board(t, c, [["knife", Vector2i(0, 0)]])
	var knife := Bosses._uid(board, &"knife")
	var plain := Bosses._fires(BattleSim.run(_me(board), Trio._player(c, [], 90000.0), Trio._rng(1), 20.0), knife)
	var r := BattleSim.run(_me(board), _diver(c), Trio._rng(1), 20.0)
	t.eq(_times(_rows(r, &"grab")), [3.0, 9.0, 15.0], "俯冲")
	t.eq(_times(_rows(r, &"back")), [7.0, 13.0, 19.0], "丢回")
	t.check(_rows(r, &"grab").all(func(e: BattleEvent) -> bool: return e.side == 0 and e.get_int(&"target") == knife), "每次都是这一件")
	var fires := Bosses._fires(r, knife)
	t.eq(fires.filter(func(x: float) -> bool: return x < 3.0), plain.filter(func(x: float) -> bool: return x < 3.0), "被抓之前不变")
	t.check(not fires.any(func(x: float) -> bool: return (x >= 3.0 and x < 7.0) or (x >= 9.0 and x < 13.0) or (x >= 15.0 and x < 19.0)), "走开时一下没出 %s" % str(fires))
	var first := plain.filter(func(x: float) -> bool: return x < 3.0).size()
	t.eq(snappedf(fires[first] - plain[first], 0.001), 4.0, "下一次出手整整晚 4 秒")
	var empty := BattleSim.run(_me(Bosses._board(t, c, [])), _diver(c), Trio._rng(1), 12.0)
	t.eq(_rows(empty, &"grab").map(func(e: BattleEvent) -> int: return e.get_int(&"target")), [0, 0], "空包：扑了个空")
	t.eq(_rows(empty, &"back").size(), 0, "没抓到就没有丢回")


static func run_adjacency(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-02 · 抓走磨刀石：匕首照常出手、但伤害加成没了；抓走毒匠手套：长剑不再上毒；丢回来都恢复")
	var c := _c()
	var board := Bosses._board(t, c, [["knife", Vector2i(0, 0)], ["whetstone", Vector2i(1, 0)]])
	board.get_item(Bosses._uid(board, &"whetstone")).def.weight = 1     # 比匕首轻：抓的是它
	var knife := Bosses._uid(board, &"knife")
	var me := _me(board)
	var alone := _me(Bosses._board(t, c, [["knife", Vector2i(0, 0)]]))
	var rt := CombatantRuntime.from_spec(me, 0)
	var whole := rt.item_stat(knife, BattleStats.DAMAGE)
	var ctx := _ctx(rt, _diver(c))
	var snatch: FeatherSnatch = ctx.sides[1].snatcher
	ctx.now = FeatherSnatch.FIRST
	FeatherSnatch.resolve_due(ctx)
	t.eq(snatch.carried, Bosses._uid(board, &"whetstone"), "抓的是磨刀石")
	t.eq(rt.item_stat(knife, BattleStats.DAMAGE), CombatantRuntime.from_spec(alone, 0).item_stat(alone.items[0].source_uid, BattleStats.DAMAGE), "走开时 = 没有磨刀石的匕首")
	t.eq(rt.links_of(knife), [] as Array[int], "连结也断了")
	ctx.now += FeatherSnatch.AWAY
	FeatherSnatch.resolve_due(ctx)
	t.eq(rt.item_stat(knife, BattleStats.DAMAGE), whole, "丢回来：加成回来")
	t.check(whole > CombatantRuntime.from_spec(alone, 0).item_stat(alone.items[0].source_uid, BattleStats.DAMAGE), "本来是有加成的")
	board.get_item(Bosses._uid(board, &"whetstone")).def.weight = 0
	# 挂在邻居身上的规则
	var poison := Bosses._board(t, c, [["longsword", Vector2i(0, 0)], ["envenomed_gauntlet", Vector2i(1, 1)]])
	var r := BattleSim.run(_me(poison), _diver(c), Trio._rng(1), 20.0)
	var gauntlet := Bosses._uid(poison, &"envenomed_gauntlet")
	t.check(_rows(r, &"grab").all(func(e: BattleEvent) -> bool: return e.get_int(&"target") == gauntlet), "抓的是手套")
	var applied: Array[float] = []
	for e in r.log:
		if e.name == BattleEvent.STATUS_STACKED and e.side == 1 and String(e.payload.get("buff", "")) == "poison" and int(e.payload.get("delta", 0)) > 0:
			applied.append(StatMath.to_float(e.time))
	var sword := Bosses._fires(r, Bosses._uid(poison, &"longsword"))
	var away := func(x: float) -> bool: return (x >= 3.0 and x < 7.0) or (x >= 9.0 and x < 13.0) or (x >= 15.0 and x < 19.0)
	t.check(sword.any(away), "手套走开时长剑照打 %s" % str(sword))
	t.eq(applied.filter(away), [], "那几下没有上毒")
	t.check(applied.any(func(x: float) -> bool: return x >= 7.0), "丢回来以后又上毒 %s" % str(applied))


static func _ctx(rt: CombatantRuntime, foe: CombatantSpec) -> BattleContext:
	var ctx := BattleContext.new()
	ctx.sides = [rt, CombatantRuntime.from_spec(foe, 1)] as Array[CombatantRuntime]
	return ctx


static func run_shield(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-02 · 抓走盾：格挡那一层没了；抓走庇护符：庇护没了；丢回来原样；生命和护甲上限从头到尾不变")
	var c := _c()
	for row: Array in [["round_shield", BattleStats.BLOCK], ["warding_charm", BattleStats.AEGIS], ["leather_armor", BattleStats.MAX_ARMOR]]:
		var board := Bosses._board(t, c, [[row[0], Vector2i(0, 0)]])
		var rt := CombatantRuntime.from_spec(_me(board), 0)
		var before := [rt.block_layers.duplicate(true), rt.aegis_layers.duplicate(true), rt.stat(BattleStats.BLOCK), rt.stat(BattleStats.MAX_HP), rt.stat(BattleStats.MAX_ARMOR)]
		var ctx := _ctx(rt, _diver(c))
		ctx.now = FeatherSnatch.FIRST
		FeatherSnatch.resolve_due(ctx)
		t.eq([rt.block_layers.size(), rt.aegis_layers.size()], [0, 0], "%s 走开：两种减伤都没有" % row[0])
		t.eq([rt.stat(BattleStats.MAX_HP), rt.stat(BattleStats.MAX_ARMOR)], before.slice(3), "%s 走开：上限不变" % row[0])
		ctx.now += FeatherSnatch.AWAY
		FeatherSnatch.resolve_due(ctx)
		t.eq([rt.block_layers, rt.aegis_layers, rt.stat(BattleStats.BLOCK), rt.stat(BattleStats.MAX_HP), rt.stat(BattleStats.MAX_ARMOR)], before, "%s 丢回：原样" % row[0])


static func run_log_and_replay(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-02 · 战记写明抓走和落回；同一种子重打、战斗包存盘再重跑，逐项一致；没有母鹫的包不多写字段")
	var c := _c()
	var board := Bosses._board(t, c, [["longsword", Vector2i(0, 0)], ["envenomed_gauntlet", Vector2i(1, 1)], ["knife", Vector2i(3, 0)], ["whetstone", Vector2i(4, 0)]])
	var me := _me(board, 300.0)
	var foe := Bosses._foe(c, BOSS, TIER, 0)
	var pack := BattleDiagPack.capture(me, foe, Trio._rng("replay"), 60.0, null)
	var r := BattleSim.run(me, foe, Trio._rng("replay"), 60.0)
	pack.expected = BattleDiagPack.summary(r)
	t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")
	t.eq(BattleSim.run(me, foe, Trio._rng("replay"), 60.0).to_dict(), r.to_dict(), "同一种子重打：每条事件一样")
	var plain := BattleInputCodec.encode(Trio._player(c, ["knife"], 100.0), [] as Array[AbilityRule], {})
	t.check(not plain.has("snatcher") and not plain.has("snatch_plan"), "平常的战斗包不多字段")
	var names := {}
	for item in board.items():
		names[item.uid] = item.def.display_name
	var text: Array = BattleNarrator.lines(BattleResult.from_dict(r.to_dict()), ["我", "雷羽母鹫"], [names]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	t.check(text.any(func(x: String) -> bool: return x.contains("母鹫俯冲下来，抓走了毒匠手套")), "抓走哪件")
	t.check(text.any(func(x: String) -> bool: return x.contains("毒匠手套落回了原位")), "落回")


static func run_boss(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-02 · 首领数据：生命约 1968、格挡约 1、两只爪子各 17 点雷电 1.3 秒；必掉雷殿核，一半掉雷纹羽；别的敌人不会俯冲")
	var c := _c()
	var plume := 0
	for i in 40:
		var built := Trio._build(c, BOSS, TIER, i)
		var loot: Array = built["content"].get("spoils", [])
		if Trio._ids(built["content"]).count("matriarch_talon") != 2 or int(built["dropped"]) > 0 or not loot.has("storm_core"):
			t.check(false, "种子 %d：%s 掉 %s" % [i, str(Trio._ids(built["content"])), str(loot)])
		plume += 1 if loot.has("thunder_plume") else 0
	t.check(plume >= 10 and plume <= 30, "雷纹羽 %d / 40" % plume)
	var spec := Bosses._foe(c, BOSS, TIER, 0)
	t.check(absf(StatMath.to_float(spec.max_hp) - 1968.0) <= 6.0, "生命 %s" % StatMath.to_float(spec.max_hp))
	t.check(absf(StatMath.to_float(CombatantRuntime.from_spec(spec, 1).stat(BattleStats.BLOCK)) - 1.0) <= 0.1, "格挡")
	t.eq([StatMath.to_float(spec.items[0].stats.total_of(BattleStats.DAMAGE)), MimicWeapon.cooldown_of(c.items.get_def(&"matriarch_talon"))], [17.0, 1.3], "一只爪子")
	t.check(spec.snatcher and FeatherSnatch.intel(spec) != "", "会俯冲")
	t.eq(FeatherSnatch.intel(Bosses._foe(c, &"thunder_sovereign", TIER, 0)), "", "雷殿之主不会")


static func run_bait(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-02 · 同一套匕首，多带一件没用的连接销挡一爪，比不带多赢一大截；不带也赢得了")
	var c := _c()
	var wins := {}
	for bait: bool in [false, true]:
		var board := Bosses._board(t, c, DAGGERS + ([PIN] if bait else []))
		t.eq(FeatherSnatch.target_of(board).def.id == &"link_pin", bait, "抓的是%s" % FeatherSnatch.target_of(board).def.display_name)
		wins[bait] = Bosses._wins(c, _me(board, HP), BOSS, TIER)
	@warning_ignore("integer_division")
	var gap := FIGHTS / 3
	t.check(int(wins[false]) > 0, "不带也有赢：%d / %d" % [wins[false], FIGHTS])
	t.check(int(wins[true]) >= int(wins[false]) + gap, "带着赢 %d，不带赢 %d（各 %d 场）" % [wins[true], wins[false], FIGHTS])


static func _core(r: RunState) -> MapNode:
	for id in r.map.node_ids():
		if r.map.get_node(id).type == &"core":
			return r.map.get_node(id)
	return null


static func _start(c: TestSupport.Content, run_seed: int) -> GameFlow:
	var f := Ridge._fresh(c)
	f.meta.grant_unlock(&"main:thunder_ridge")
	return f if Ridge._begin(f, &"small", run_seed) != null else null


static func run_choice(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-02 · 正式开局：三名首领机会一样（RIDGE-BOSS-03 起）；迹象各说各的；读档不换")
	var c := Base._content()
	var seen := {}
	for s in 40:
		var f := _start(c, 100 + s)
		if f == null:
			t.check(false, "种子 %d 开不了局" % (100 + s))
			continue
		var boss := RidgeCore.boss_of(f.run)
		var clue := Signs.message(f.run, _core(f.run), 1)
		if not seen.has(boss):
			t.eq(f.run.sign_enemy, String(boss), "迹象记的是这一名")
			t.check(clue.contains({BOSS: "大羽毛", &"thunder_sovereign": "焦痕"}.get(boss, "喊" if clue.contains("喊") else "咳了一声")), "%s：%s" % [boss, clue])
			t.check(Signs.message(f.run, _core(f.run), 2).contains({BOSS: "雷羽母鹫", &"thunder_sovereign": "雷殿之主"}.get(boss, "喊山的人")), "第二条写名字")
			t.check(f.save() and f.continue_run() and RidgeCore.boss_of(f.run) == boss, "读档不换首领")
			t.eq(f.run.sign_enemy, String(boss), "读档后迹象还在")
		seen[boss] = int(seen.get(boss, 0)) + 1
		f.run.dispose()
		S.cleanup(Ridge.SLOT)
	t.eq(seen.size(), 3, "三名都出现 %s" % str(seen))
	for k in seen:
		t.check(int(seen[k]) >= 7, "%s：%d / 40" % [k, seen[k]])


static func run_in_run(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-02 · 正式战：敌情写出第一次抓哪件，丢下它立刻换一件；开战抓的就是写的那件；首杀算核心胜利")
	var c := Base._content()
	var f: GameFlow = null
	for s in 60:
		f = _start(c, 300 + s)
		if f != null and RidgeCore.boss_of(f.run) == BOSS:
			break
		if f != null:
			f.run.dispose()
	var r := f.run
	t.eq(RidgeCore.boss_of(r), BOSS, "这一局是母鹫")
	r.player_baseline = CombatantBaseline.with_hp(100000)
	for id: StringName in [&"war_pack", &"bone_greatsword", &"link_pin"]:
		S.activate(r, id)
	var core := _core(r)
	var preview := Preview.describe(r, core)
	t.check(preview.contains("现在会先抓" + Names.of_item(FeatherSnatch.target_of(r.board))), "地图浮窗也写：%s" % preview)
	r.travel.start_at(core.id)
	r.events.pending_battle = {"node": core.id, "type": "core", "content": core.content, "kind": "node"}
	var first := FeatherSnatch.target_of(r.board)
	var line := FeatherSnatch.intel(r.events.pending_battle_spec())
	t.check(line.contains("现在会先抓" + Names.of_item(first)), line)
	r.board.remove(first.uid)
	var next := FeatherSnatch.target_of(r.board)
	t.check(next != null and next.uid != first.uid, "丢下后换一件")
	t.check(FeatherSnatch.intel(r.events.pending_battle_spec()).contains("现在会先抓" + Names.of_item(next)), "敌情立刻变")
	var traced: Array = []
	r.events.battle_finished.connect(func(_n: MapNode, done: BattleResult, _w: bool) -> void: traced.append(done))
	r.events.start_pending_battle()
	t.eq(traced.size(), 1, "打了一场")
	if not traced.is_empty():
		var grabs := _rows(traced[0], &"grab")
		t.check(not grabs.is_empty() and grabs[0].get_int(&"target") == next.uid, "抓的就是敌情写的那件")
	t.check(r.boss_cleared, "打掉了首领")
	f.resume()
	t.check(f.meta.core_clears.has(&"thunder_ridge"), "首杀计入核心胜利")
	r.dispose()
	S.cleanup(Ridge.SLOT)
