extends RefCounted
## MOD-258：额外行动与原定出手的区分。同一把匕首（通用武器）打 1000 血木桩，按原版循环逐刻结算，
## 在指定时刻用既有入口 RuleEngine.fire_free 插一次额外行动：冷却中、与正常排期同刻、耐力不足、已倒下、错误持有方；
## 核额外行动不收费、不重排，伤害与资源变化按父事件另列并与原版伤害合计对账；开关与旧记录回读都不重放。

const K := preload("res://core/run/mod_258/mod258_keys.gd")
const M := preload("res://core/run/mod_258/mod258_actions.gd")
const ONE := 10000


static func _spec(defs: Array, hp: float) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	for d in defs:
		var inst := ItemInstance.create(d)
		var done := false
		for y in g.size.y:
			for x in g.size.x:
				if not done and g.can_place_item(inst, Vector2i(x, y), 0):
					done = g.place(inst, Vector2i(x, y), 0)
	return BattleCompiler.compile(g, CompileInput.of(CombatantBaseline.with_hp(hp)))


static func _ctx() -> BattleContext:
	var db := TestSupport.load_content("free_mode", ["buffs"]).items
	var a := CombatantRuntime.from_spec(_spec([db.get_def(&"knife")], 300.0), 0)
	var b := CombatantRuntime.from_spec(_spec([], 1000.0), 1)
	var ctx := BattleContext.create(a, b, RandomNumberGenerator.new())
	ctx.rng.seed = 2581
	for rt in ctx.sides:
		(rt as CombatantRuntime).resources.reset_regen_clock(ctx.now)
	ctx.emit(BattleEvent.BATTLE_START, -1, {})
	ctx.drain()
	return ctx


static func _knife(ctx: BattleContext) -> RuleRuntime:
	for r in (ctx.sides[0] as CombatantRuntime).rules:
		var rt := r as RuleRuntime
		if rt.source_uid != 0 and rt.rule.trigger is OnSchedule:
			return rt
	return null


## 原版循环走到 [param until] 秒；[param extras] = [[秒, 时机], …]，时机 "free" 在那一刻插额外行动，
## "zero" 先把耐力清零再插（同一刻的自主出手照原版结算）
static func _run(extras: Array, until: float = 4.0) -> BattleContext:
	var ctx := _ctx()
	var rt := _knife(ctx)
	var a := ctx.sides[0] as CombatantRuntime
	var limit := StatMath.from_float(until)
	var todo := extras.duplicate()
	while ctx.now < limit:
		var next := BattleSim._next_instant(ctx)
		if not todo.is_empty() and (next < 0 or StatMath.from_float(float(todo[0][0])) <= next):
			var x: Array = todo.pop_front()
			ctx.now = maxi(ctx.now, StatMath.from_float(float(x[0])))
			a.settle_regen(ctx.now)
			if x[1] == "zero":
				a.resources.change(BattleStats.RES_STAMINA, -a.resources.current(BattleStats.RES_STAMINA), &"test")
			RuleEngine.fire_free(ctx, a, rt)
			ctx.drain()
			continue
		if next < 0 or next > limit:
			break
		ctx.now = next
		BattleSim._resolve_instant(ctx)
	return ctx


static func _res(ctx: BattleContext) -> BattleResult:
	var r := BattleResult.new()
	r.log = ctx.log
	return r


static func _times(rows: Array, kind: String) -> Array:
	return rows.filter(func(x: Dictionary) -> bool: return x["kind"] == kind).map(func(x: Dictionary) -> int: return int(x["time"]))


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-258 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: []}) == {"on": false, "why": "bad_value"}, "数组：只停这一项")


static func run_cooldown(t: TestCase) -> void:
	t.begin("MOD-258 · 冷却中插一次额外行动：不收费、不重排")
	var base := _run([])
	var bm := M.read(_res(base), base.event_meta)
	var autos: Array = _times(bm["rows"], "auto")
	t.check(autos.size() >= 4, "原版排期：4 秒内自主出手 %d 次" % autos.size())
	var at := StatMath.to_float(int(autos[1])) + 0.2
	var c := _run([[at, "free"]])
	var m := M.read(_res(c), c.event_meta)
	var rows: Array = m["rows"]
	var extra: Array = rows.filter(func(x: Dictionary) -> bool: return x["extra"])
	t.check(extra.size() == 1 and extra[0]["free"] and extra[0]["time"] == StatMath.from_float(at), "额外行动一次，带 free，时刻对")
	t.check((extra[0]["cost"] as Dictionary).is_empty() and not (extra[0]["own_res"] as Dictionary).has("stamina"), "额外行动不收费（%s）" % [extra[0]["cost"]])
	t.check(rows.filter(func(x: Dictionary) -> bool: return x["kind"] == "auto").all(func(x: Dictionary) -> bool: return int((x["cost"] as Dictionary).get("stamina", 0)) > 0), "每次自主出手都付了耐力")
	t.check(_times(rows, "auto") == autos, "自主出手时刻与原版排期逐个一样")
	var sk: Array = m["schedule_kept"]
	t.check(sk.size() == 1 and sk[0]["prev_ready"] == sk[0]["next_auto"] and sk[0]["next_auto"] == autos[2], "前一次自主报的就绪时刻 = 下一次自主出手（%s）" % [sk])
	t.check(int(extra[0]["damage"]) > 0 and int(extra[0]["foe_res"].get("hp", 0)) == -int(extra[0]["damage"]), "额外行动的伤害挂在它自己名下，木桩掉血对得上")
	var sum := 0
	for r in rows:
		sum += int(r["damage"])
	t.check(sum == BattleSim.damage_dealt(c.log)[0], "逐次伤害合计 = 原版 damage_dealt（%d）" % sum)
	var tot: Dictionary = m["totals"]["0:%d" % int(extra[0]["uid"])]
	t.check(tot["extra"]["n"] == 1 and tot["extra"]["stamina"] == 0 and tot["auto"]["n"] == autos.size() and tot["auto"]["stamina"] > 0, "按件合计：额外 1 次 0 耐力，自主照原版次数付费")


static func run_same_instant(t: TestCase) -> void:
	t.begin("MOD-258 · 与正常排期同刻：两次都出，各算各的")
	var base := _run([])
	var autos: Array = _times(M.read(_res(base), base.event_meta)["rows"], "auto")
	var at := StatMath.to_float(int(autos[2]))
	var c := _run([[at, "free"]])
	var rows: Array = M.read(_res(c), c.event_meta)["rows"]
	var same: Array = rows.filter(func(x: Dictionary) -> bool: return x["time"] == int(autos[2]))
	t.check(same.size() == 2 and same.map(func(x: Dictionary) -> String: return x["kind"]) == ["extra", "auto"], "同一刻：先额外、后自主（%s）" % [same.map(func(x: Dictionary) -> String: return x["kind"])])
	t.check((same[0]["cost"] as Dictionary).is_empty() and int((same[1]["cost"] as Dictionary).get("stamina", 0)) > 0, "额外不收费、自主照付")
	t.check(same[0]["uid"] == same[1]["uid"], "同一件装备")
	t.check(_times(rows, "auto") == autos, "排期不变")


static func run_stamina(t: TestCase) -> void:
	t.begin("MOD-258 · 耐力不足：额外照出、不扣；同刻的自主出手照原版跳过")
	var base := _run([])
	var autos: Array = _times(M.read(_res(base), base.event_meta)["rows"], "auto")
	var c := _run([[StatMath.to_float(int(autos[1])), "zero"]], StatMath.to_float(int(autos[1])) + 0.01)
	var a := c.sides[0] as CombatantRuntime
	var rows: Array = M.read(_res(c), c.event_meta)["rows"]
	var at_t: Array = rows.filter(func(x: Dictionary) -> bool: return x["time"] == int(autos[1]))
	t.check(at_t.size() == 1 and at_t[0]["extra"] and (at_t[0]["cost"] as Dictionary).is_empty(), "这一刻只有额外行动出了手")
	t.check(c.log.any(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_SKIPPED and e.time == int(autos[1])), "同刻自主出手：耐力不够，原版记跳过")
	t.check(a.resources.current(BattleStats.RES_STAMINA) == 0, "额外行动没动耐力（仍 0）")


static func run_refused(t: TestCase) -> void:
	t.begin("MOD-258 · 已倒下、错误持有方：入口原样拒绝，不留出手")
	var c := _ctx()
	var rt := _knife(c)
	var a := c.sides[0] as CombatantRuntime
	var b := c.sides[1] as CombatantRuntime
	var n0 := c.log.size()
	t.check(RuleEngine.fire_free(c, b, rt) == false and c.log.size() == n0, "对面拿着我的规则：拒绝，没有事件")
	a.dead = true
	t.check(RuleEngine.fire_free(c, a, rt) == false and c.log.size() == n0, "已倒下：拒绝，没有事件")
	var rows: Array = M.read(_res(c), c.event_meta)["rows"]
	t.check(rows.is_empty(), "明细里没有出手")


static func run_old(t: TestCase) -> void:
	t.begin("MOD-258 · 关掉与旧记录回读：只读不重放")
	var base := _run([])
	var autos: Array = _times(M.read(_res(base), base.event_meta)["rows"], "auto")
	var c := _run([[StatMath.to_float(int(autos[1])) + 0.2, "free"]])
	var r := _res(c)
	var dump := JSON.stringify(r.to_dict())
	var started := BattleSim.started
	var off := M.read(r, c.event_meta, {K.KEY: false})
	t.check(off == {"on": false, "why": "set"}, "关：只给开关结果")
	t.check(M.read(r, c.event_meta, {K.KEY: 2}) == {"on": false, "why": "bad_value"}, "坏值：只停这一项")
	var on := M.read(r, c.event_meta)
	var old := BattleResult.from_dict(JSON.parse_string(JSON.stringify(BattleResult.from_dict(JSON.parse_string(dump)).to_dict())))
	var om := M.read(old)
	var orows: Array = om["rows"]
	t.check(orows.size() == (on["rows"] as Array).size(), "两轮存读：出手次数一样")
	t.check(orows.map(func(x: Dictionary) -> Array: return [x["time"], x["uid"], x["kind"], x["free"], x["cost"]]) == (on["rows"] as Array).map(func(x: Dictionary) -> Array: return [x["time"], x["uid"], x["kind"], x["free"], x["cost"]]), "两轮存读：时刻、件、发动类型、free、消耗一样")
	t.check(orows.all(func(x: Dictionary) -> bool: return x["linked"] == false and x["damage"] == null), "旧记录没有派发序号：伤害归属标未知，不猜")
	t.check(om["schedule_kept"] == on["schedule_kept"], "旧记录：排期核对照样成立")
	t.check(JSON.stringify(r.to_dict()) == dump and BattleSim.started == started, "读前读后战报不变，没跑模拟")
