## MOD-628：战前编译到开场的生命上限是否重复计入。
## 真实入口 = 自由模式种子 9 的 RunState，信仰自然，走 NodeEvents.fight_content（游戏打仗那条路）；
## 「亲近自然」牌与 NEAR 累计值是【直接置位】（god_state 写 70 / 140），单列。其余加法、倍率、组合是【构造】（直接给 CompileInput.baseline_mods）。
extends RefCounted

const M := preload("res://core/run/mod_628/mod628_max_hp_once.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_628"
const SEED := 9
const NEAR := &"god_nature_near"
const NEAR_KEY := "nature_near"


static func make_run(c: Dictionary, near: float) -> RunState:
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var run := RunState.start(chapter, SEED, c["items"], c["enemies"], c["sets"])
	if run == null:
		return null
	run.faith_defs = FaithDef.load_all()
	run.choose_starting_faith(&"nature")
	var lv := LevelModule.of(run)
	if lv != null and near >= 0.0:
		lv.taken[String(NEAR)] = 1     # 【直接置位】拿了「亲近自然」
		if near > 0.0:
			lv.god_state[NEAR_KEY] = near     # 【直接置位】首访攒下的临时生命上限
	return run


## 真实游戏：game.tscn、自由模式种子 9、开局屏奉自然、出发、起点 1；关猎手、体力抬满（布置）。[param near] < 0 = 不拿牌
static func open_game(root: Window, near: float) -> Array:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	Support.pass_tutorials(flow)
	flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	Pantheon.unlock(flow.meta, &"nature")
	flow.choose_god(&"nature")
	GameDirector.fades_allowed = false
	if flow.settings != null:
		flow.settings.ui_fades = false
		flow.settings.leave_ground_warn = false
	flow.next_run_seed = SEED
	flow.new_run()
	var setup = game.base()
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	setup.select_faith(&"nature")
	if not Support.depart(setup) or flow.run == null:
		return [game, flow, null]
	var run := flow.run
	var map = game.base()
	if run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(1 if run.map.entry_ids.has(1) else run.map.entry_ids[0])
	Support.skip_opening_pick(map, run)
	run.set_module_enabled(&"hunters", false)
	if run.vitality != null:
		run.vitality.maximum = maxi(run.vitality.maximum, 9999)
		run.vitality.current = run.vitality.maximum
	var lv := LevelModule.of(run)
	if lv != null and near >= 0.0:
		lv.taken[String(NEAR)] = 1     # 【直接置位】拿了「亲近自然」
		if near > 0.0:
			lv.god_state[NEAR_KEY] = near     # 【直接置位】首访攒下的临时生命上限
	return [game, flow, run]


static func close_game(game) -> void:
	if game != null and is_instance_valid(game):
		game.get_parent().remove_child(game)
		game.free()
	Support.cleanup(PREFIX)


## 地图上第一个战斗点（按 id 升序）
static func battle_node(run: RunState) -> MapNode:
	var ids: Array = run.map.nodes.keys() if run.map.nodes is Dictionary else []
	ids.sort()
	for id in ids:
		var n: MapNode = run.map.get_node(int(id))
		if n != null and NodeEvents.effective_type(n) == &"battle" and not n.content.is_empty():
			return n
	return null


## 真实入口打一场：返回 {spec, enemy, result, seed}
static func real_fight(run: RunState, node: MapNode) -> Dictionary:
	var got := {}
	var on := func(_n: MapNode, res: BattleResult, _w: bool) -> void:
		got["result"] = res
	run.events.battle_finished.connect(on)
	run.events.fight_content(node, NodeEvents.effective_type(node), node.content)
	run.events.battle_finished.disconnect(on)
	got["spec"] = run.events.last_battle.get("player")
	got["enemy"] = run.events.last_battle.get("enemy")
	got["seed"] = hash("%d:%s" % [node.content_seed, "battle"])
	return got


static func frame_real_entry(t: TestCase, root: Window) -> void:
	t.begin("MOD-628 真实入口：种子 9 自由模式自然局，无牌 / 授牌 +70 / +140，fight_content 开场生命上限")
	var base_hp := -1
	for near in [-1.0, 70.0, 140.0]:
		var opened := open_game(root, near)
		var run: RunState = opened[2]
		t.check(run != null, "开局")
		if not (run != null):
			close_game(opened[0])
			return
		var node := battle_node(run)
		t.check(node != null, "地图上有战斗点")
		if not (node != null):
			close_game(opened[0])
			return
		var pre := run.compile_player()
		var got := real_fight(run, node)
		var res: BattleResult = got.get("result")
		t.check(res != null, "near %s：真实入口发了 battle_finished" % near)
		if not (res != null):
			close_game(opened[0])
			continue
		var spec: CombatantSpec = got["spec"]
		var init_hp: Array = (res.initial["sides"][0]["resources"] as Dictionary).get(BattleStats.RES_HP, [0, 0])
		var compiled := StatMath.to_int(spec.max_hp)
		t.check(spec.max_hp == pre.max_hp, "near %s：fight_content 用的编译生命 = 战前 compile_player（%d）" % [near, StatMath.to_int(pre.max_hp)])
		if near <= 0.0:
			base_hp = compiled
			t.check(compiled == 160, "无牌：编译生命 160（%d）" % compiled)
			t.check(int(init_hp[1]) == compiled, "无牌：开场上限 = 编译（%d）" % int(init_hp[1]))
			close_game(opened[0])
			continue
		t.check(compiled == base_hp + int(near), "near %d：编译 = 无牌 + %d（%d）" % [near, near, compiled])
		t.check(int(init_hp[1]) == compiled + int(near), "near %d：实战开场上限多一份 NEAR = %d（实得 %d）" % [near, compiled + int(near), int(init_hp[1])])
		# 本卡的链用同一份 spec、同一随机流复现真实那一场
		var want := M.independent(float(base_hp), [StatModifier.make(BattleStats.MAX_HP, StatModifier.Mode.ADD, near)], 0.0)
		var p := M.pair(spec, got["enemy"], int(got["seed"]), want, run.events.rules.battle_time_limit if run.events.rules != null else BattleSim.DEFAULT_TIME_LIMIT, run.events.rules.overtime if run.events.rules != null else null)
		var host: Dictionary = p["host"]
		t.check(host["initial"] == [int(init_hp[0]), int(init_hp[1])], "near %d：本卡原路径链的 initial = 真实入口（%s）" % [near, str(host["initial"])])
		t.check(int(host["winner"]) == res.winner and int(host["duration"]) == res.duration, "near %d：胜负与时长同真实入口" % near)
		t.check(p["host_split"] == "rt_base", "near %d：首次偏差在 from_spec 改写基值（%s）" % [near, p["host_split"]])
		t.check(int(p["extra"]) == int(near), "near %d：多计 %d（实 %d）" % [near, near, int(p["extra"])])
		t.check(p["once_split"] == "", "near %d：单次副本整条链 = 独立单次（%s）" % [near, p["once_split"]])
		t.check(bool(host["spec_kept"]) and bool((p["once"] as Dictionary)["spec_kept"]), "near %d：两条路都没改写编译结果（原基线未动）" % near)
		close_game(opened[0])


## 【构造】同一棋盘、同一敌人、同一随机流：各种修饰组合
static func cases() -> Array:
	var add := func(v: float) -> StatModifier: return StatModifier.make(BattleStats.MAX_HP, StatModifier.Mode.ADD, v)
	var mul := func(v: float) -> StatModifier: return StatModifier.make(BattleStats.MAX_HP, StatModifier.Mode.MULT, v)
	return [
		{"id": "none", "mods": [], "extra": 0},
		{"id": "add70", "mods": [add.call(70.0)], "extra": 70},
		{"id": "add140", "mods": [add.call(140.0)], "extra": 140},
		{"id": "add_neg", "mods": [add.call(-30.0)], "extra": -30},
		{"id": "mul50", "mods": [mul.call(50.0)], "extra": -1},
		{"id": "combo", "mods": [add.call(70.0), mul.call(50.0)], "extra": -1},
		{"id": "two_adds", "mods": [add.call(35.0), add.call(35.0)], "extra": 70},
	]


static func build(run: RunState, mods: Array) -> CombatantSpec:
	var inp := CompileInput.of(CombatantBaseline.with_hp(160.0))
	for m in mods:
		inp.baseline_mods.append(m)
	return BattleCompiler.compile(run.board, inp)


static func run_constructed(t: TestCase) -> void:
	t.begin("MOD-628【构造】加法、倍率、组合、无修饰：原路径 vs 单次副本，同一敌人同一随机流")
	var c := TestSupport.content()
	var run := make_run(c, -1.0)
	var node := battle_node(run)
	t.check(run != null and node != null, "开局与战斗点")
	if not (run != null and node != null):
		return
	var foe := EnemyKit.spec_of(node.content, run.events.enemies, run.events.pool, run.events.items)
	var rs := hash("%d:battle" % node.content_seed)
	for cs in cases():
		var spec := build(run, cs["mods"])
		var items := StatMath.to_float(M.baseline_part(spec)["items"])
		var want := M.independent(160.0, cs["mods"], items)
		t.check(spec.max_hp == want, "%s：编译 = 独立单次（%s）" % [cs["id"], M._n(want)])
		var p := M.pair(spec, foe, rs, want)
		var one: Dictionary = p["once"]
		t.check(p["once_split"] == "", "%s：单次副本整条链对上（%s）" % [cs["id"], p["once_split"]])
		if (cs["mods"] as Array).is_empty():
			t.check(p["host_split"] == "" and int(p["extra"]) == 0, "none：无修饰原路径不偏（%s）" % p["host_split"])
			t.check(p["host"]["winner"] == one["winner"] and p["host"]["duration"] == one["duration"], "none：两条路战斗逐项一样")
			continue
		t.check(p["host_split"] == "rt_base", "%s：原路径首次偏差 rt_base（%s）" % [cs["id"], p["host_split"]])
		if int(cs["extra"]) != -1:
			t.check(int(p["extra"]) == int(cs["extra"]), "%s：多计 = 加算之和 %d（实 %d）" % [cs["id"], int(cs["extra"]), int(p["extra"])])
		else:
			t.check(int(p["extra"]) > 0, "%s：带乘算的多计 %d（乘算又乘一遍）" % [cs["id"], int(p["extra"])])


static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-628 重复编译与连续两战：编译结果不漂，第二场开场同第一场")
	var c := TestSupport.content()
	var run := make_run(c, 70.0)
	var node := battle_node(run)
	t.check(run != null and node != null, "开局与战斗点")
	if not (run != null and node != null):
		return
	var a := run.compile_player()
	var b := run.compile_player()
	t.check(a.max_hp == b.max_hp and M._spec_sig(a) == M._spec_sig(b), "重复编译两次：生命上限与基线三项一样（%s）" % M._spec_sig(a))
	var foe := EnemyKit.spec_of(node.content, run.events.enemies, run.events.pool, run.events.items)
	var rs := hash("%d:battle" % node.content_seed)
	var first := M.chain(a, foe, rs, false)
	var second := M.chain(a, foe, rs, false)
	t.check(first["initial"] == second["initial"] and first["rt_first"] == second["rt_first"], "同一 spec 连打两场：开场上限不累加（%s / %s）" % [str(first["initial"]), str(second["initial"])])
	t.check(M._spec_sig(a) == M._spec_sig(b), "连打两场后 spec 未被改写")
	var g1 := real_fight(run, node)
	var near_after := float(LevelModule.of(run).god_state.get(NEAR_KEY, 0.0))
	var g2 := real_fight(run, node)
	var r1: BattleResult = g1.get("result")
	var r2: BattleResult = g2.get("result")
	t.check(r1 != null and r2 != null, "真实入口连续两战都发了 battle_finished")
	if (r1 != null and r2 != null):
		var i1: Array = (r1.initial["sides"][0]["resources"] as Dictionary).get(BattleStats.RES_HP, [0, 0])
		var i2: Array = (r2.initial["sides"][0]["resources"] as Dictionary).get(BattleStats.RES_HP, [0, 0])
		t.check(near_after == 0.0, "第一战后 NEAR 结算清零（%s）" % near_after)
		t.check(int(i2[1]) == StatMath.to_int((g2["spec"] as CombatantSpec).max_hp), "第二战无 NEAR：开场 = 编译（%d）" % int(i2[1]))
		t.check(int(i1[1]) - int(i2[1]) == 140, "第一战开场比第二战多 140 = 70 编译 + 70 重复（%d → %d）" % [int(i1[1]), int(i2[1])])


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-628 开关：默认开，写 false 才关；关掉不碰随机流")
	t.check(M.on({}), "默认开")
	t.check(not M.on({"battle.max_hp_once": false}), "写 false 关")
	t.check(M.on({"battle.max_hp_once": true}), "写 true 开")


static func run_isolation(t: TestCase) -> void:
	t.begin("MOD-628 两轮隔离重放与缺服务：同输入两轮逐段一样；基线缺失走原 from_spec 不报错")
	var c := TestSupport.content()
	var run := make_run(c, -1.0)
	var node := battle_node(run)
	t.check(run != null and node != null, "开局与战斗点")
	if not (run != null and node != null):
		return
	var foe := EnemyKit.spec_of(node.content, run.events.enemies, run.events.pool, run.events.items)
	var rs := hash("%d:battle" % node.content_seed)
	var mods := [StatModifier.make(BattleStats.MAX_HP, StatModifier.Mode.ADD, 70.0), StatModifier.make(BattleStats.MAX_HP, StatModifier.Mode.MULT, 50.0)]
	var spec := build(run, mods)
	var want := M.independent(160.0, mods, StatMath.to_float(M.baseline_part(spec)["items"]))
	var r1 := M.pair(spec, foe, rs, want)
	var r2 := M.pair(build(run, mods), foe, rs, want)
	t.check(JSON.stringify(r1) == JSON.stringify(r2), "两轮逐段一样（原路径 + 单次副本）")
	var bare := build(run, [])
	bare.baseline = null
	var rt := M.runtime_of(bare, 0, true)
	t.check(rt != null and rt.stat(BattleStats.MAX_HP) == bare.max_hp, "基线缺失：单次副本退回原 from_spec，上限 = 编译（%s）" % M._n(bare.max_hp))
