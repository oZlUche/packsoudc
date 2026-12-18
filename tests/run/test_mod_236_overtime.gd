extends RefCounted
## MOD-236：长战加时与衰竭的只读阶段结果。同种子快攻对高防：阈值前后、第 60 秒同刻叠层与衰竭、衰竭收尾；
## 快攻对弱手提前结束；手搭的同刻场景里净化不动系统层；回看（读回）一样；关提示不改时序和胜负。

const K := preload("res://core/run/mod_236/mod236_keys.gd")
const M := preload("res://core/run/mod_236/mod236_phases.gd")


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


static func _spec(db: ItemDatabase, ids: Array, hp: float) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	for id in ids:
		var inst := ItemInstance.create(db.get_def(id))
		var done := false
		for y in g.size.y:
			for x in g.size.x:
				if not done and g.can_place_item(inst, Vector2i(x, y), 0):
					done = g.place(inst, Vector2i(x, y), 0)
	return BattleCompiler.compile(g, CompileInput.of(CombatantBaseline.with_hp(hp)))


const FAST := [&"knife", &"knife", &"knife"]
const TANK := [&"knight_plate", &"tower_shield", &"knife"]


static func _fight(db: ItemDatabase, a: Array, ah: float, b: Array, bh: float, p_seed: int = 2361) -> BattleResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	return BattleSim.run(_spec(db, a, ah), _spec(db, b, bh), rng)


const SEC := 10000
const DT := StatAxes.DAMAGE_TAKEN


static func _count(r: BattleResult, n: StringName, side: int = -2, buff: String = "") -> int:
	var c := 0
	for e in r.log:
		if e.name == n and (side == -2 or e.side == side) and (buff == "" or String(e.payload.get("buff", "")) == buff):
			c += 1
	return c


static func run_fast_vs_tank(t: TestCase) -> void:
	t.begin("MOD-236 · 同种子快攻对高防：阈值前后、第 60 秒同刻叠层与衰竭、双方层数与生命上限、核原始日志")
	var db := _db()
	var r := _fight(db, FAST, 800.0, TANK, 800.0)
	var v := M.read(r)
	t.check(r.duration > 70 * SEC, "打过 70 秒（%d）" % r.duration)
	var plan: Array = v["planned"]
	var ot := plan.filter(func(p: Dictionary) -> bool: return p["kind"] == "overtime")
	var dc := plan.filter(func(p: Dictionary) -> bool: return p["kind"] == "decay")
	t.eq(ot.map(func(p: Dictionary) -> int: return floori(float(p["at"]) / SEC)), [30, 35, 40, 45, 50, 55, 60, 65, 70], "预定加时：30 起每 5 秒")
	t.eq(int(dc[0]["at"]), 60 * SEC, "预定衰竭：60 起")
	t.eq(dc.size(), floori(float(r.duration - 60 * SEC) / SEC) + 1, "预定衰竭：每秒一次到结束")
	t.check(plan.all(func(p: Dictionary) -> bool: return bool(p["fired"])), "到结束前的预定时点全都实际触发")
	t.eq((v["fired"] as Array).size(), plan.size(), "实际触发与预定一样多")
	t.eq(_count(r, BattleEvent.OVERTIME_STACKED), ot.size(), "原始日志：加时事件条数")
	t.eq([_count(r, BattleEvent.STATUS_STACKED, 0, "decay"), _count(r, BattleEvent.STATUS_STACKED, 1, "decay")], [dc.size(), dc.size()], "原始日志：双方衰竭各条数")
	var first := -1
	var pre_hits := 0
	for i in r.log.size():
		var e := r.log[i]
		if e.name == BattleEvent.AXIS_SHIFTED and bool(e.payload.get("system", false)) and first < 0:
			first = e.time
		if e.name == BattleEvent.DAMAGE and e.time < 30 * SEC:
			pre_hits += 1
	t.eq(first, 30 * SEC, "阈值：第一次系统层增伤正好在 30 秒，之前没有")
	t.check(pre_hits > 0, "阈值前已有交手（%d 次伤害）" % pre_hits)
	var at60: Array = (v["fired"] as Array).filter(func(f: Dictionary) -> bool: return int(f["at"]) == 60 * SEC)
	t.eq(at60.map(func(f: Dictionary) -> String: return f["kind"]), ["overtime", "decay"], "第 60 秒同刻：先叠加时再衰竭")
	t.check(int(at60[0]["event"]) < int(at60[1]["event"]), "同刻：日志里加时行在衰竭行前")
	for sd in v["sides"]:
		t.eq([sd["overtime"], sd["percent"]], [ot.size(), ot.size() * 20], "第 %d 方：加时 %d 层，受到伤害 +%d%%" % [sd["side"], ot.size(), ot.size() * 20])
		t.eq(int(sd["axis_end"]) - int(sd["axis_start"]), int(sd["axis_stacks"]), "第 %d 方：终局快照系统层与日志合计一致" % sd["side"])
		t.eq(sd["decay"], dc.size(), "第 %d 方：衰竭 %d 层" % [sd["side"], dc.size()])
		t.eq(int(sd["max_hp_start"]) - int(sd["max_hp_end"]), int(sd["max_hp_lost"]), "第 %d 方：生命上限 %d → %d，少的正是衰竭" % [sd["side"], sd["max_hp_start"], sd["max_hp_end"]])
	t.eq([v["end"]["winner"], v["end"]["reason"]], [r.winner, "damage"], "结束：胜方照原版，伤害收尾")
	t.eq(int(v["unreached"][0]["at"]), 75 * SEC, "下一个加时点（75 秒）没到")


static func run_decay_end(t: TestCase) -> void:
	t.begin("MOD-236 · 没有武器只剩衰竭：衰竭收尾、同血双倒")
	var db := _db()
	var r := _fight(db, [&"knight_plate"], 100.0, [&"knight_plate"], 120.0)
	var v := M.read(r)
	t.eq([v["end"]["reason"], r.winner], ["decay", 1], "血少的一方被衰竭收走")
	t.eq(_count(r, BattleEvent.DAMAGE), 0, "全场没有伤害")
	t.check((v["planned"] as Array).all(func(p: Dictionary) -> bool: return bool(p["fired"])), "预定时点全触发")
	t.eq(int(v["sides"][0]["max_hp_end"]), 0, "倒下的一方生命上限掉到 0")
	var both := _fight(db, [&"knight_plate"], 100.0, [&"knight_plate"], 100.0)
	t.eq([M.end_of(both)["reason"], both.winner], ["both_down", 0], "同血同刻双倒：原版判玩家胜")


static func run_early_end(t: TestCase) -> void:
	t.begin("MOD-236 · 提前结束：一个时点都没到")
	var db := _db()
	var r := _fight(db, FAST, 400.0, [&"knife"], 40.0)
	var v := M.read(r)
	t.check(r.duration < 30 * SEC, "30 秒前结束（%d）" % r.duration)
	t.eq([(v["planned"] as Array).size(), (v["fired"] as Array).size()], [0, 0], "没有预定也没有触发")
	t.eq((v["unreached"] as Array).map(func(u: Dictionary) -> int: return int(u["at"])), [30 * SEC, 60 * SEC], "没到的：加时 30 秒、衰竭 60 秒")
	t.eq([v["sides"][0]["percent"], v["sides"][1]["max_hp_lost"]], [0, 0], "双方没加成、没掉上限")
	t.eq(v["end"]["reason"], "damage", "伤害收尾")
	t.eq(M.hints(v), [], "没有提示")


static func run_cleanse(t: TestCase) -> void:
	t.begin("MOD-236 · 手搭第 60 秒同刻：七层加时与首次衰竭一起到；净化全部减益不动它们")
	var db := _db()
	var ctx := BattleContext.create(CombatantRuntime.from_spec(_spec(db, [&"knife"], 200.0), 0), CombatantRuntime.from_spec(_spec(db, [&"knife"], 200.0), 1), RandomNumberGenerator.new())
	ctx.overtime = OvertimeRules.or_default(null)
	ctx.now = 60 * SEC
	BattleSim._resolve_system(ctx)
	var r := BattleResult.new()
	r.log = ctx.log.duplicate()
	r.duration = ctx.now
	var v := M.read(r)
	t.eq((v["fired"] as Array).map(func(f: Dictionary) -> Array: return [f["kind"], f["index"]]), [["overtime", 0], ["overtime", 1], ["overtime", 2], ["overtime", 3], ["overtime", 4], ["overtime", 5], ["overtime", 6], ["decay", 0]], "同一刻补齐七次加时，再一次衰竭")
	t.check((v["fired"] as Array).all(func(f: Dictionary) -> bool: return int(f["at"]) == 60 * SEC), "都记在 60 秒")
	var before := [ctx.sides[0].axis_system(DT), ctx.sides[0].stacks_of(OvertimeRules.DECAY_ID), ctx.sides[1].axis_system(DT), ctx.sides[1].stacks_of(OvertimeRules.DECAY_ID)]
	t.eq(before, [28, 1, 28, 1], "双方：系统层 28（7 × 4），衰竭 1")
	var rm := RemoveStatus.new()
	rm.target = CombatEffect.Target.BOTH
	rm.all_debuffs = true
	rm.apply(RuleContext.create(ctx, ctx.sides[0], RuleRuntime.create(null, 0, null, 0)))
	ctx.drain()
	t.eq([ctx.sides[0].axis_system(DT), ctx.sides[0].stacks_of(OvertimeRules.DECAY_ID), ctx.sides[1].axis_system(DT), ctx.sides[1].stacks_of(OvertimeRules.DECAY_ID)], before, "净化后：加时层与衰竭都不动")
	var r2 := BattleResult.new()
	r2.log = ctx.log.duplicate()
	r2.duration = ctx.now
	t.eq(M.read(r2)["sides"], v["sides"], "净化后读阶段：双方结果一样")


static func run_replay_and_switch(t: TestCase) -> void:
	t.begin("MOD-236 · 回看（读回）一样；关提示 / 坏值只去阶段表，原战报、时序与胜负不变")
	var db := _db()
	var r := _fight(db, FAST, 800.0, TANK, 800.0)
	var raw := JSON.stringify(r.to_dict())
	var v := M.read(r)
	var back := BattleResult.from_dict(JSON.parse_string(raw))
	var vb := M.read(back)
	t.eq([vb["planned"], vb["fired"], vb["end"]], [v["planned"], v["fired"], v["end"]], "回看：预定、触发、结束一样")
	t.eq(vb["sides"], v["sides"], "回看：双方层数与上限一样")
	t.eq(M.hints(vb), M.hints(v), "回看：提示一样")
	t.eq((M.hints(v) as Array).size(), (v["fired"] as Array).size(), "一个触发一条提示")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: "no"}]:
		var x := M.read(r, null, cfg)
		res.append([x["on"], x["why"], x.has("fired"), (M.hints(x) as Array).size() > 0, x["end"]])
	t.eq(res.map(func(a: Array) -> Array: return a.slice(0, 4)), [[true, "default", true, true], [false, "set", false, false], [false, "bad_value", false, false]], "开有阶段与提示，关 / 坏值没有")
	t.eq([res[1][4], res[2][4]], [res[0][4], res[0][4]], "结束结果一样")
	t.eq(JSON.stringify(r.to_dict()), raw, "读阶段不改原战报")
	var again := _fight(db, FAST, 800.0, TANK, 800.0)
	var seq := func(x: BattleResult) -> Array: return x.log.map(func(e: BattleEvent) -> Array: return [e.name, e.side, e.time])
	t.eq([again.winner, again.duration, seq.call(again)], [r.winner, r.duration, seq.call(r)], "同种子重打（道具新编号）：胜负、时长、事件时序一样")
	t.eq(M.read(again)["fired"], v["fired"], "重打：触发时点一样")
