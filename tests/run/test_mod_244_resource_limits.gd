extends RefCounted
## MOD-244：资源上限变化与分段回复。真实单位（小刀，血 100）上限先升后降、降到当前值之上、实际衰竭减益前后快照与信号；
## 满值溢出；零速后恢复不补零速段；同刻多次结算；分段结算的定点取整差；换场从头；开关只去明细，不动结算时钟。

const K := preload("res://core/run/mod_244/mod244_keys.gd")
const M := preload("res://core/run/mod_244/mod244_ledger.gd")
const ONE := 10000
const HP := BattleStats.RES_HP


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


static func _spec(db: ItemDatabase) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	g.place(ItemInstance.create(db.get_def(&"knife")), Vector2i(0, 0), 0)
	return BattleCompiler.compile(g, CompileInput.of(CombatantBaseline.with_hp(100.0)))


static func _setup(db: ItemDatabase) -> Array:
	var spec := _spec(db)
	var rt := CombatantRuntime.from_spec(spec, 0)
	var foe := CombatantRuntime.from_spec(spec, 1)
	var ctx := BattleContext.create(rt, foe, RandomNumberGenerator.new())
	rt.resources.reset_regen_clock(0)
	return [rt, ctx]


static func run_limits(t: TestCase) -> void:
	t.begin("MOD-244 · 上限先升后降、消耗、降到当前值之上、实际衰竭减益：快照与信号")
	var db := _db()
	var s := _setup(db)
	var rt := s[0] as CombatantRuntime
	var ctx := s[1] as BattleContext
	var v0 := M.pool_view(rt.resources)
	t.eq([v0["hp"]["current"], v0["hp"]["max"]], [100 * ONE, 100 * ONE], "开局满血 100")
	ctx.now = 1 * ONE
	rt.add_max(HP, 50 * ONE)
	ctx.now = 2 * ONE
	rt.add_max(HP, -30 * ONE)
	rt.resources.change(HP, -40 * ONE, BattleEvent.REASON_DAMAGE)
	var v1 := M.pool_view(rt.resources)
	t.eq([v1["hp"]["current"], v1["hp"]["max"]], [80 * ONE, 120 * ONE], "升 50 → 降 30 → 挨 40：80 / 120")
	var l := M.ledger(ctx.log, 0)
	var hp: Dictionary = l["keys"]["hp"]
	t.eq((hp["rows"] as Array).map(func(r: Dictionary) -> Array: return [r["at"], r["kind"], r["delta"]]), [[ONE, "limit", 50 * ONE], [2 * ONE, "limit", -30 * ONE], [2 * ONE, "spend", -40 * ONE]], "按原时点：上限带来的 +50 / −30 与消耗 −40 分开")
	t.eq([hp["totals"]["limit"], hp["totals"]["spend"], hp["totals"]["supply"]], [20 * ONE, -40 * ONE, 0], "合计：上限 +20、消耗 −40、补给 0")
	var n := ctx.log.size()
	ctx.now = 3 * ONE
	rt.add_max(HP, -10 * ONE)
	rt.apply_buff(OvertimeRules.or_default(null).decay_buff(), 1, ctx.now)
	rt.stat(BattleStats.MAX_HP)
	var v2 := M.pool_view(rt.resources)
	t.eq([v2["hp"]["current"], v2["hp"]["max"]], [80 * ONE, 105 * ONE], "再降 10、吃一层衰竭（−5）：上限 105，当前 80 不动")
	t.eq(ctx.log.slice(n).filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.RESOURCE_CHANGED).size(), 0, "上限降但没压到当前值：原版不发 resource_changed")
	t.eq(int(M.ledger(ctx.log, 0)["keys"]["hp"]["last_max"]), 120 * ONE, "所以按日志读到的上限还停在 120（与快照 105 不符，记为宿主发现）")
	ctx.now = 4 * ONE
	rt.add_max(HP, -30 * ONE)
	var last: Dictionary = (M.ledger(ctx.log, 0)["keys"]["hp"]["rows"] as Array).back()
	t.eq([last["kind"], last["delta"], last["current"], last["max"]], ["limit", -5 * ONE, 75 * ONE, 75 * ONE], "再降到压住当前值：这才发信号，上限一并更新")


static func run_overflow(t: TestCase) -> void:
	t.begin("MOD-244 · 满值溢出：不发信号，只进溢出账")
	var s := _setup(_db())
	var rt := s[0] as CombatantRuntime
	var ctx := s[1] as BattleContext
	t.eq(rt.resources.change(HP, 10 * ONE, BattleEvent.REASON_HEAL), 0, "满血补 10：实际 0")
	t.eq(M.pool_view(rt.resources)["hp"]["overflow"], 10 * ONE, "溢出账 +10")
	t.eq(M.ledger(ctx.log, 0)["keys"], {}, "没有明细行")
	rt.resources.change(HP, -5 * ONE, BattleEvent.REASON_COST)
	rt.resources.change(HP, 8 * ONE, BattleEvent.REASON_HEAL)
	var hp: Dictionary = M.ledger(ctx.log, 0)["keys"]["hp"]
	t.eq([hp["totals"]["spend"], hp["totals"]["supply"]], [-5 * ONE, 5 * ONE], "缺 5 补 8：补给记 5")
	t.eq(M.pool_view(rt.resources)["hp"]["overflow"], 13 * ONE, "溢出账再 +3")


static func run_regen(t: TestCase) -> void:
	t.begin("MOD-244 · 分段回复：零速段不补、恢复后只补之后那段、同刻再结 0")
	var s := _setup(_db())
	var rt := s[0] as CombatantRuntime
	var ctx := s[1] as BattleContext
	var pool := rt.resources
	pool.change(HP, -50 * ONE, BattleEvent.REASON_DAMAGE)
	var got: Array = []
	for step in [[5 * ONE, 2 * ONE], [8 * ONE, 0], [10 * ONE, 2 * ONE], [10 * ONE, 2 * ONE]]:
		ctx.now = step[0]
		got.append(pool.settle_regen(HP, step[1], step[0]))
	t.eq(got, [10 * ONE, 0, 4 * ONE, 0], "0–5 秒 +10；5–8 零速 0；8–10 只补 +4；同刻再结 0")
	t.eq(M.split_gain(0, [[5 * ONE, 2 * ONE], [8 * ONE, 0], [10 * ONE, 2 * ONE], [10 * ONE, 2 * ONE]])["parts"], got, "按原版公式逐段算：一样")
	var hp: Dictionary = M.ledger(ctx.log, 0)["keys"]["hp"]
	t.eq((hp["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["kind"] == "regen").map(func(r: Dictionary) -> Array: return [r["at"], r["delta"]]), [[5 * ONE, 10 * ONE], [10 * ONE, 4 * ONE]], "明细：自然回复两行，按原时点")
	t.eq(hp["totals"]["regen"], 14 * ONE, "自然回复合计 14，零速段没补发")


static func run_rounding(t: TestCase) -> void:
	t.begin("MOD-244 · 定点取整差：每 0.5 秒结一次 vs 一次结 3 秒")
	var a := ResourcePool.new()
	var b := ResourcePool.new()
	for p in [a, b]:
		p.define(HP, 100 * ONE)
		p.change(HP, -50 * ONE, BattleEvent.REASON_DAMAGE)
		p.reset_regen_clock(0)
	var rate := 3333
	var segs: Array = []
	for i in range(1, 7):
		a.settle_regen(HP, rate, i * 5000)
		segs.append([i * 5000, rate])
	b.settle_regen(HP, rate, 3 * ONE)
	var split := M.split_gain(0, segs)
	var whole := M.split_gain(0, [[3 * ONE, rate]])
	t.eq([a.current(HP) - 50 * ONE, b.current(HP) - 50 * ONE], [split["split"], whole["split"]], "实际补的与公式一致（分段 %d / 一次 %d）" % [split["split"], whole["split"]])
	t.eq(int(split["split"]) - int(whole["split"]), 3, "分段多补 3 个定点单位（每段四舍五入）")


static func run_reset_and_switch(t: TestCase) -> void:
	t.begin("MOD-244 · 换场从头；开关只去明细，不动结算时钟")
	var db := _db()
	var s := _setup(db)
	var rt := s[0] as CombatantRuntime
	rt.add_max(HP, 50 * ONE)
	rt.resources.change(HP, -60 * ONE, BattleEvent.REASON_DAMAGE)
	var fresh := _setup(db)
	t.eq(M.pool_view((fresh[0] as CombatantRuntime).resources)["hp"], {"current": 100 * ONE, "max": 100 * ONE, "overflow": 0}, "换场：新单位满血 100，不带上一场的上限与溢出")
	t.eq(M.ledger((fresh[1] as BattleContext).log, 0)["keys"], {}, "换场：新日志没有旧明细")
	var pool := rt.resources
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: 0}]:
		var l := M.ledger((s[1] as BattleContext).log, 0, cfg)
		res.append([l["on"], l["why"], l.has("keys")])
	t.eq(res, [[true, "default", true], [false, "set", false], [false, "bad_value", false]], "开有明细，关 / 坏值没有")
	t.eq(pool.settle_regen(HP, 2 * ONE, 3 * ONE), 6 * ONE, "读过三次明细后结 3 秒回复：照补 6（时钟没被动过）")
