## HOUR-ITEM-01：沙漏的四件零件（擒纵叉 / 飞轮 / 棘轮扣 / 泄压阀）+「章节特产」。
## 只在沙漏这一章进随机来源（搜索、宝箱、掉落、局内商店、敌人装备），回营地收回，读档照样生效；
## 每件「贴对位置」比「贴错位置」在 100 场里明显更强；棘轮扣挨着两面盾只给一面；同一种子重放一致
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "hour_items"
const PARTS: Array[StringName] = [&"escapement", &"flywheel", &"ratchet_clasp", &"relief_valve"]
const HOURGLASS := &"clockwork_hourglass"
const FIGHTS := 100


static func run_def(t: TestCase) -> void:
	t.begin("沙漏零件 · 数据：形状、稀有度、机关标签、不进全局随机来源、说明留空")
	var c := TestSupport.content()
	var want := {
		&"escapement": [1, 2], &"flywheel": [4, 1], &"ratchet_clasp": [1, 1], &"relief_valve": [1, 2],
	}
	for id in PARTS:
		var d: ItemDef = c.items.get_def(id)
		t.not_null(d, "有 %s" % id)
		if d == null:
			continue
		t.eq(d.cell_count(), int(want[id][0]), "%s 格数" % id)
		t.eq(d.rarity, int(want[id][1]), "%s 稀有度" % id)
		t.check(d.tags.has(&"clockwork"), "%s 带机关" % id)
		t.check(d.is_no_random_source(), "%s 不进全局随机来源" % id)
		t.eq(d.description, "", "%s 中文说明留空" % id)
		t.eq(String(d.descriptions.get("en", "")), "", "%s 英文说明留空" % id)
		t.check(not c.items.ids().has(id), "%s 平时不在随机池" % id)
		t.check(c.items.ids(true).has(id), "%s 图鉴照列" % id)
		t.check(ItemValue.of(d) > 0, "%s 有价值 %d" % [id, ItemValue.of(d)])
	t.eq(ItemWeight.of(c.items.get_def(&"flywheel")), 10, "飞轮重 10")
	t.eq(c.items.get_def(&"ratchet_clasp").adjacency.grant_limit, 1, "棘轮扣只给一件")


static func run_local(t: TestCase) -> void:
	t.begin("章节特产 · 沙漏开局进随机池，别的章没有，回营地收回，读档照样有")
	var c := TestSupport.content()
	var hour := _chapter(c, HOURGLASS)
	t.not_null(hour, "有沙漏")
	if hour == null:
		return
	t.eq(hour.local_items, PARTS, "沙漏的特产就是这四件")
	var items: ItemDatabase = c.items
	var run := RunState.start(hour, 7, items, c.enemies, c.sets)
	t.not_null(run, "沙漏开局")
	for id in PARTS:
		t.check(items.ids().has(id), "沙漏局里 %s 进随机池" % id)
	t.check(not items.ids().has(&"slit_shield"), "别的不进随机来源的照旧不进")
	var text := RunSave.to_text(run)
	var other := _chapter(c, &"free_mode")
	var run2 := RunState.start(other, 7, items, c.enemies, c.sets)
	for id in PARTS:
		t.check(not items.ids().has(id), "换别的章开局 %s 不在" % id)
	var back := RunSave.from_text(text, items, c.enemies, c.sets)
	t.not_null(back, "读回沙漏档")
	for id in PARTS:
		t.check(items.ids().has(id), "读回沙漏档 %s 又进随机池" % id)
	items.set_local([])
	for id in PARTS:
		t.check(not items.ids().has(id), "清掉后 %s 不在" % id)
	for r in [run, run2, back]:
		if r != null:
			r.dispose()


static func run_sources(t: TestCase) -> void:
	t.begin("章节特产 · 沙漏局里敌人装备和局内商店能出（钟摆卫士、守钟人都认机关）")
	var c := TestSupport.content()
	var items: ItemDatabase = c.items
	for eid in [&"pendulum_warden", &"clock_keeper"]:
		var e: EnemyDef = c.enemies.get_def(eid) if c.enemies.has_method("get_def") else null
		if e == null:
			e = load(ContentPaths.asset_file("enemies", String(eid)))
		t.check(e != null and e.allows_item(items.get_def(&"flywheel")), "%s 能背机关零件" % eid)
	items.set_local(PARTS)
	var seen := {}
	for id in items.ids():
		if PARTS.has(id):
			seen[id] = true
	t.eq(seen.size(), 4, "随机池里四件都在")
	var pool := EnemyPlacer._item_pool(items, 3, load(ContentPaths.asset_file("enemies", "pendulum_warden")), func(_d) -> bool: return true)
	t.check(PARTS.all(func(id) -> bool: return pool.has(id)), "钟摆卫士的配装池里有四件")
	items.set_local([])
	pool = EnemyPlacer._item_pool(items, 3, load(ContentPaths.asset_file("enemies", "pendulum_warden")), func(_d) -> bool: return true)
	t.check(not PARTS.any(func(id) -> bool: return pool.has(id)), "沙漏外钟摆卫士配不到")


## ---- 战斗：贴对 vs 贴错，各 100 场 ----

static func run_escapement(t: TestCase) -> void:
	t.begin("擒纵叉 · 两把匕首耐力吃紧：贴在一把的上下，40 秒里出手更多；贴错位置没有")
	var c := TestSupport.content()
	var right := 0
	var wrong := 0
	var two := [[&"quenched_dagger", Vector2i(1, 1)], [&"quenched_dagger", Vector2i(2, 1)]]
	for s in FIGHTS:
		right += _own_fires(_fight(c, two + [[&"escapement", Vector2i(1, 0)]], [], s, 40.0, Vector2i(4, 4)))
		wrong += _own_fires(_fight(c, two + [[&"escapement", Vector2i(0, 0)]], [], s, 40.0, Vector2i(4, 4)))
	t.check(right > wrong * 1.05, "贴对出手 %d 次 > 贴错 %d 次（100 场）" % [right, wrong])


static func run_escapement_counts(t: TestCase) -> void:
	t.begin("擒纵叉 · 只数武器自己的出手；上下各贴一枚各数各的")
	var c := TestSupport.content()
	var tr1 := BattleTrace.new()
	var one := _fight(c, [[&"quenched_dagger", Vector2i(1, 1)], [&"escapement", Vector2i(1, 0)]], [], 3, 40.0, Vector2i(4, 4), tr1)
	var fires := _own_fires(one)
	var gains := _attached_fires(tr1)
	t.check(fires >= 3, "出手了 %d 次" % fires)
	t.eq(gains, floori(fires / 3.0), "每 3 次回一次耐力（出手 %d，回了 %d 次）" % [fires, gains])
	var tr2 := BattleTrace.new()
	var two := _fight(c, [[&"quenched_dagger", Vector2i(1, 1)], [&"escapement", Vector2i(1, 0)], [&"escapement", Vector2i(1, 3)]], [], 3, 40.0, Vector2i(4, 4), tr2)
	var f2 := _own_fires(two)
	t.eq(_attached_fires(tr2), floori(f2 / 3.0) * 2, "两枚各回一次（出手 %d）" % f2)
	var cad := EveryNthFire.new()
	cad.n = 3
	var rc := RuleContext.new()
	rc.runtime = RuleRuntime.new()
	for kind in [RuleEngine.KIND_CHAIN, RuleEngine.KIND_ENCHANT, RuleEngine.KIND_EXTRA, RuleEngine.KIND_CALL, RuleEngine.KIND_COPY]:
		rc.event = BattleEvent.make(BattleEvent.ITEM_FIRED, 0, 0, {"uid": 1, "kind": String(kind)})
		for i in 5:
			cad.on_chance(rc, 0)
		t.check(not cad.can_fire(rc, 0) and int(rc.state().get(EveryNthFire.KEY, 0)) == 0, "%s 带出的出手不计数" % kind)
	rc.event = BattleEvent.make(BattleEvent.ITEM_FIRED, 0, 0, {"uid": 1, "kind": String(RuleEngine.KIND_AUTO)})
	var passed: Array[bool] = []
	for i in 3:
		cad.on_chance(rc, 0)
		passed.append(cad.can_fire(rc, 0))
	t.eq(passed, [false, false, true] as Array[bool], "自己主动出手：第三次才放行")
	var rule := AbilityRule.new()
	rule.cadence = cad
	t.eq(Glossary.cadence_text(rule), UiText.t("gloss.every_nth_fire") % 3, "悬浮窗写「每出手 3 次」")


static func run_flywheel(t: TestCase) -> void:
	t.begin("飞轮 · 贴在攻城锤左右：伤害更高；贴错位置没有")
	var c := TestSupport.content()
	var right := 0
	var wrong := 0
	for s in FIGHTS:
		right += _damage_dealt(_fight(c, [[&"siege_hammer", Vector2i(0, 0)], [&"flywheel", Vector2i(3, 0)]], [], s, 30.0, Vector2i(5, 6)))
		wrong += _damage_dealt(_fight(c, [[&"siege_hammer", Vector2i(0, 0)], [&"flywheel", Vector2i(3, 3)]], [], s, 30.0, Vector2i(5, 6)))
	t.check(right > wrong * 1.05, "贴对打出 %d > 贴错 %d（100 场）" % [right, wrong])


static func run_ratchet(t: TestCase) -> void:
	t.begin("棘轮扣 · 挨着两面盾只给一面（按上、右、下、左先后）；转个向换给另一面；贴错位置谁也不给")
	var c := TestSupport.content()
	var size := Vector2i(5, 4)
	var base := [[&"round_shield", Vector2i(0, 1)], [&"kite_shield", Vector2i(3, 1)]]
	var plain := _block_by_id(c, base, size)
	var right := _block_by_id(c, base + [[&"ratchet_clasp", Vector2i(2, 2)]], size)
	t.eq(right.get(&"kite_shield", 0), plain.get(&"kite_shield", 0) + 2, "右边的鸢盾 +2")
	t.eq(right.get(&"round_shield", 0), plain.get(&"round_shield", 0), "左边的圆盾不给")
	var turned := _block_by_id(c, base + [[&"ratchet_clasp", Vector2i(2, 2), 2]], size)
	t.eq(turned.get(&"round_shield", 0), plain.get(&"round_shield", 0) + 2, "转 180° 先算到左边：圆盾 +2")
	t.eq(turned.get(&"kite_shield", 0), plain.get(&"kite_shield", 0), "鸢盾不给")
	var off := _block_by_id(c, base + [[&"ratchet_clasp", Vector2i(2, 0)]], size)
	t.eq(off, plain, "没挨着盾：都不变")
	var d: ItemDef = c.items.get_def(&"ratchet_clasp")
	t.check(AdjacencyText.grant(d.adjacency).contains(UiText.t("tip.adj_grant_limit") % 1), "悬浮窗写「只给 1 件」")
	# 100 场：贴对（贴最好的那面）挨打更少
	var foe := [[&"warhammer", Vector2i(0, 0)]]
	var lost_right := 0
	var lost_wrong := 0
	for s in FIGHTS:
		lost_right += _hp_lost(_fight(c, [[&"kite_shield", Vector2i(3, 1)], [&"ratchet_clasp", Vector2i(2, 2)]], foe, s, 20.0, size))
		lost_wrong += _hp_lost(_fight(c, [[&"kite_shield", Vector2i(3, 1)], [&"ratchet_clasp", Vector2i(0, 0)]], foe, s, 20.0, size))
	t.check(lost_right < lost_wrong, "贴对掉血 %d < 贴错 %d（100 场）" % [lost_right, lost_wrong])


static func run_relief_valve(t: TestCase) -> void:
	t.begin("泄压阀 · 贴在匕首上下：对上带灼伤的对手掉血更少；贴错位置没有")
	var c := TestSupport.content()
	var foe := [[&"flame_fang", Vector2i(0, 0)]]
	var right := 0
	var wrong := 0
	for s in FIGHTS:
		right += _hp_lost(_fight(c, [[&"quenched_dagger", Vector2i(1, 1)], [&"relief_valve", Vector2i(1, 0)]], foe, s, 20.0, Vector2i(4, 4)))
		wrong += _hp_lost(_fight(c, [[&"quenched_dagger", Vector2i(1, 1)], [&"relief_valve", Vector2i(0, 1)]], foe, s, 20.0, Vector2i(4, 4)))
	t.check(right < wrong, "贴对掉血 %d < 贴错 %d（100 场）" % [right, wrong])


static func run_replay(t: TestCase) -> void:
	t.begin("同一种子重放：四件各打一场两次，结果一字不差")
	var c := TestSupport.content()
	var cases := [
		[[[&"quenched_dagger", Vector2i(1, 1)], [&"escapement", Vector2i(1, 0)], [&"relief_valve", Vector2i(1, 3)]], [[&"flame_fang", Vector2i(0, 0)]]],
		[[[&"siege_hammer", Vector2i(0, 0)], [&"flywheel", Vector2i(3, 0)]], [[&"warhammer", Vector2i(0, 0)]]],
		[[[&"round_shield", Vector2i(0, 1)], [&"kite_shield", Vector2i(3, 1)], [&"ratchet_clasp", Vector2i(2, 2)]], [[&"warhammer", Vector2i(0, 0)]]],
	]
	for i in cases.size():
		var a := _fight(c, cases[i][0], cases[i][1], 11, 20.0, Vector2i(5, 6))
		var b := _fight(c, cases[i][0], cases[i][1], 11, 20.0, Vector2i(5, 6))
		t.eq(_no_uid(JSON.stringify(a.final)), _no_uid(JSON.stringify(b.final)), "第 %d 组终局一样（实例编号不算）" % i)
		t.eq(a.log.size(), b.log.size(), "第 %d 组日志一样长" % i)


## 定价时库里的同档零件（设计稿：估值按现行同稀有度零件的均价走）。写死名单：以后再加零件，不该倒过来改这四件的价
const PRICE_PEERS := {1: [&"gear_arm", &"nail_keg", &"winding_arm"],
	2: [&"arc_coil_core", &"brass_gear", &"condenser_tube", &"lightning_rod", &"mainspring", &"rivet_box", &"steam_vent"]}


static func run_economy(t: TestCase) -> void:
	t.begin("经济检查：四件的估值 = 同稀有度零件的均价")
	var c := TestSupport.content()
	for id in PARTS:
		var d: ItemDef = c.items.get_def(id)
		var peers: Array[int] = []
		for pid in PRICE_PEERS[d.rarity]:
			peers.append(ItemValue.of(c.items.get_def(pid)))
		var avg := 0
		for v in peers:
			avg += v
		avg = roundi(float(avg) / maxi(1, peers.size()))
		t.eq(ItemValue.of(d), avg, "%s 估值 = 同档零件 %s 的均价" % [id, str(peers)])


## ---- 正式流程：沙漏局里拿到、摆上、存档读回、撤离带回 ----

static func frame_carry_back(t: TestCase, root: Window) -> void:
	t.begin("沙漏零件 · 正式流程：沙漏开局随机池有它 → 拿到摆上棋盘 → 存档读回原位 → 撤离带回仓库 → 回营地随机池收回")
	Support.cleanup(PREFIX)
	var p := Support.paths(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	for ch in flow.chapters:
		if ch.grants_unlock != &"":
			flow.meta.grant_unlock(ch.grants_unlock)
	flow.meta.grant_unlock(StringName("main:" + String(HOURGLASS)))
	flow.new_run()
	var setup = game.base()
	setup.choose_character(0)
	var picked := false
	for i in setup._chapters.size():
		if setup._chapters[i].id == HOURGLASS:
			setup.choose_chapter(i)
			picked = true
			break
	t.check(picked, "能选沙漏")
	if not picked:
		_close(game)
		return
	flow.next_run_seed = 5
	setup.show_page(2)
	if setup.needs_spawn():
		setup.pick_spawn(setup._preview.entry_ids()[0])
	t.check(Support.depart(setup), "出发")
	var run: RunState = flow.run
	if run == null:
		_close(game)
		return
	Support.skip_opening_pick(game.base(), run)
	t.eq(run.chapter.id, HOURGLASS, "在沙漏")
	for id in PARTS:
		t.check(flow.items.ids().has(id), "局里 %s 在随机来源里" % id)
	var got := ItemInstance.create(flow.items.get_def(&"escapement"))
	t.check(run.board.try_add(got), "擒纵叉摆上棋盘")
	var at: Vector2i = got.origin
	var again := RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)
	var back := again.board.get_item(got.uid) if again != null else null
	t.check(back != null and back.def.id == &"escapement" and back.origin == at, "存档读回原位不变")
	if again != null:
		again.dispose()
	run.force_extract()
	flow.resume()
	t.eq(flow.screen, GameFlow.Screen.RESULT, "→ 结算")
	if flow.result != null:
		t.eq(flow.result.carried.filter(func(i: ItemInstance) -> bool: return i.def.id == &"escapement").size(), 1, "撤离带出")
	flow.finish_result()
	flow.store_all()
	t.eq(flow.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"escapement").size(), 1, "进了仓库")
	for id in PARTS:
		t.check(not flow.items.ids().has(id), "回营地 %s 不在随机来源" % id)
	_close(game)


## ---- 帮手 ----

static func _chapter(c: Dictionary, id: StringName) -> ChapterDef:
	for ch in c.chapters:
		if ch.id == id:
			return ch
	return null


## [param placed]：[[id, 原点, 朝向(可省)]…]
static func _board(c: Dictionary, placed: Array, size: Vector2i) -> GridInventory:
	var board := GridInventory.new(size, 1, false)
	for row in placed:
		var inst := ItemInstance.create(c.items.get_def(row[0]))
		var ok := board.place(inst, row[1], int(row[2]) if row.size() > 2 else 0)
		assert(ok, "摆不下 %s @ %s" % [row[0], row[1]])
	return board


static func _fight(c: Dictionary, mine: Array, theirs: Array, seed_: int, secs: float, size: Vector2i, trace: BattleTrace = null) -> BattleResult:
	var spec := BattleCompiler.compile(_board(c, mine, size), CompileInput.of(CombatantBaseline.with_hp(5000)))
	var foe := BattleCompiler.compile(_board(c, theirs, Vector2i(5, 5)) if not theirs.is_empty() else null, CompileInput.of(CombatantBaseline.with_hp(5000)))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	return BattleSim.run(spec, foe, rng, secs, null, trace)


static func _own_fires(r: BattleResult) -> int:
	var n := 0
	for e in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and String(e.payload.get("kind", "")) == String(RuleEngine.KIND_AUTO):
			n += 1
	return n


## 自己这边附加规则（听宿主出手的）放了几回 —— 这几组里只有擒纵叉挂的那条
static func _attached_fires(trace: BattleTrace) -> int:
	var n := 0
	for e in trace.of_kind(BattleTrace.RULE_FIRE):
		if int(e["side"]) == 0 and String((e["data"] as Dictionary).get("kind", "")) == String(RuleEngine.KIND_ENCHANT):
			n += 1
	return n


static func _hp(r: BattleResult, side: int) -> int:
	return int(r.final["sides"][side]["resources"]["hp"][0])


static func _damage_dealt(r: BattleResult) -> int:
	return int(r.initial["sides"][1]["resources"]["hp"][0]) - _hp(r, 1)


static func _hp_lost(r: BattleResult) -> int:
	return int(r.initial["sides"][0]["resources"]["hp"][0]) - _hp(r, 0)


## 开战格挡层：道具 id → 格挡值
static func _block_by_id(c: Dictionary, placed: Array, size: Vector2i) -> Dictionary:
	var board := _board(c, placed, size)
	var spec := BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(100)))
	var foe := BattleCompiler.compile(null, CompileInput.of(CombatantBaseline.with_hp(100)))
	var out := {}
	for l in BattleSim.run(spec, foe, RandomNumberGenerator.new(), 1.0).initial.sides[0].get("block_layers", []):
		var inst := board.get_item(int(l["uid"]))
		if inst != null:
			out[inst.def.id] = int(StatMath.to_float(int(l["value"])))
	return out


static func _no_uid(text: String) -> String:
	var re := RegEx.create_from_string("\"uid\":\\d+")
	return re.sub(text, "\"uid\":0", true)


static func _close(game) -> void:
	game.flow.to_main_menu()
	game.queue_free()
	Support.cleanup(PREFIX)
