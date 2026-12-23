## P04-4（A7 调用与资源、A8 触发链与回环）：测试配置里的一对「驱动 + 被调用物」，走正式入口 ——
## 棋盘 → [method BattleCompiler.compile] → [method BattleSim.run_context]。
## 驱动在右、被调用物紧挨在它左边；驱动每次自主出手后调用左边一次。
## 证据都按事件核对：[member BattleContext.calls] 每次调用（成功 / 拒绝）的前后余额与原因、log 里的出手事件、父链。
extends RefCounted

const CALLEE := &"p04_callee"
const DRIVER := &"p04_driver"


#region 构造
static func _rule(trigger: Trigger, cd: float, effects: Array, costs: Array = []) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trigger
	if cd > 0.0:
		var c := CooldownCadence.new()
		c.seconds = cd
		r.cadence = c
	else:
		r.cadence = Always.new()
	var te: Array[CombatEffect] = []
	for e in effects:
		te.append(e)
	r.effects = te
	var tc: Array[Cost] = []
	for c in costs:
		tc.append(c)
	r.costs = tc
	return r


static func _hit(amount: float = 1.0) -> DealDamage:
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = amount
	return e


static func _stamina(amount: float, key: StringName = BattleStats.RES_STAMINA) -> ResourceCost:
	var c := ResourceCost.new()
	c.resource_key = key
	c.amount = amount
	return c


static func _def(id: StringName, rules: Array) -> ItemDef:
	var def := ItemDef.new()
	def.id = id
	def.shape = ItemShape.new()
	def.tags = [&"weapon"] as Array[StringName]
	var prof := CombatProfile.new()
	var typed: Array[AbilityRule] = []
	for r in rules:
		typed.append(r)
	prof.rules = typed
	def.combat = prof
	return def


## 驱动：每 1 秒自主一下（可带自己的消耗），效果是调用左边
static func _driver(costs: Array = [], cd: float = 1.0) -> ItemDef:
	return _def(DRIVER, [_rule(OnSchedule.new(), cd, [CallItem.new()], costs)])


## 被调用物：自己的冷却（默认 0.5 秒，比驱动快，停没停自主一眼看得出），打 1 点
static func _callee(costs: Array = [], cd: float = 0.5) -> ItemDef:
	return _def(CALLEE, [_rule(OnSchedule.new(), cd, [_hit()], costs)])


## 一行棋盘：defs 从左到右摆在 (0,0)、(1,0)…；返回 {board, uids}
static func _row(defs: Array) -> Dictionary:
	var board := GridInventory.new(Vector2i(maxi(1, defs.size()), 1), 0, false)
	var uids: Array[int] = []
	for i in defs.size():
		var inst := ItemInstance.create(defs[i] as ItemDef)
		board.place(inst, Vector2i(i, 0), 0)
		uids.append(inst.uid)
	return {"board": board, "uids": uids}


## 不回复的基线：耐力 / 法力上限 20、回复 0，生命 1000（打不死，只看出手）
static func _baseline() -> CombatantBaseline:
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": 1000.0, "max_stamina": 20.0, "regen_stamina": 0.0, "max_mana": 20.0}
	return b


static func _ctx(board: GridInventory, seed_value: int = 7, trace: BattleTrace = null) -> BattleContext:
	var inp := CompileInput.new()
	inp.baseline = _baseline()
	var me := BattleCompiler.compile(board, inp)
	var foe_in := CompileInput.new()
	foe_in.baseline = _baseline()
	var foe := BattleCompiler.compile(GridInventory.new(Vector2i(1, 1), 0, false), foe_in)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1), rng)
	ctx.trace = trace
	ctx.overtime = OvertimeRules.or_default(null)
	return ctx


static func _put(ctx: BattleContext, key: StringName, value: float) -> void:
	var me := ctx.sides[0] as CombatantRuntime
	me.resources.change(key, StatMath.from_float(value) - me.resources.current(key), &"test")


static func _cur(ctx: BattleContext, key: StringName = BattleStats.RES_STAMINA) -> int:
	return StatMath.to_int((ctx.sides[0] as CombatantRuntime).resources.current(key))


## 我方出手事件：[{uid, kind, seq}]
static func _fires(ctx: BattleContext) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in ctx.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
			out.append({"uid": e.get_int(&"uid"), "kind": String(e.payload.get("kind", "")), "seq": e.seq,
				"root": int(e.payload.get("root", -1)), "free": bool(e.payload.get("free", false))})
	return out


static func _count(fires: Array[Dictionary], uid: int, kind: String = "") -> int:
	var n := 0
	for f in fires:
		if int(f["uid"]) == uid and (kind == "" or String(f["kind"]) == kind):
			n += 1
	return n


static func _run(ctx: BattleContext, sec: float) -> void:
	BattleSim.run_context(ctx, sec)


static func _rt_of(ctx: BattleContext, uid: int) -> RuleRuntime:
	return RuleEngine._own_rule(ctx.sides[0] as CombatantRuntime, uid)


static func _overflowed(ctx: BattleContext) -> bool:
	for e in ctx.log:
		if e.name == BattleEvent.DISPATCH_OVERFLOW:
			return true
	return false
#endregion


static func run_resolve_and_stop(t: TestCase) -> void:
	t.begin("P04-4 A7 · 编译器配对：驱动调用左边紧挨的那件，被调用物停掉自主；右边自主一次最多调用左边一次")
	var solo := _ctx(_row([_callee()])["board"])
	_run(solo, 3.05)
	var solo_n := _fires(solo).size()
	t.eq(solo_n, 6, "对照：单独放的被调用物 0.5 秒一下，3 秒自主 6 下")
	var r := _row([_callee(), _driver()])
	var ctx := _ctx(r["board"])
	var left: int = r["uids"][0]
	var right: int = r["uids"][1]
	var spec_me := (ctx.sides[0] as CombatantRuntime)
	t.eq(int(spec_me.item_calls.get(right, 0)), left, "驱动的被调用物 = 左边那件")
	t.check(spec_me.stopped_uids.has(left), "左边那件停掉自主")
	_run(ctx, 3.05)
	var f := _fires(ctx)
	t.eq(_count(f, right, "auto"), 3, "驱动 3 秒自主 3 下")
	t.eq(_count(f, left), 3, "被调用物只在被调用时出手：3 下（不是 6 下）")
	t.eq(_count(f, left, "call"), 3, "这 3 下都是「调用」类")
	t.eq(_count(f, left, "auto"), 0, "没有一下是它自己到点出手")
	t.eq(ctx.calls.size(), 3, "调用记录 3 条")
	for c in ctx.calls:
		t.check(bool(c["ok"]), "每次调用都成功（%s）" % [c])
	# 单独放驱动（左边没东西）：出手照常，调用记「没有被调用物」
	var lone := _ctx(_row([_driver()])["board"])
	_run(lone, 1.05)
	t.eq(lone.calls.size(), 1, "左边没东西：记一条调用")
	t.eq(String(lone.calls[0].get("reason", "")), "no_callee", "原因：没有被调用物")
	print("[p04-call] 停自主：单独 %d 下 / 配对 %d 下（全是调用）" % [solo_n, _count(f, left)])


static func run_ignore_cooldown(t: TestCase) -> void:
	t.begin("P04-4 A7 · 左只忽略自身冷却：冷却 100 秒、还没到，照样每次被调用都出手，冷却状态不动")
	var r := _row([_callee([], 100.0), _driver()])
	var ctx := _ctx(r["board"])
	var left: int = r["uids"][0]
	var before := (_rt_of(ctx, left).state as Dictionary).duplicate(true)
	_run(ctx, 3.05)
	t.eq(_count(_fires(ctx), left, "call"), 3, "冷却 100 秒的左边，3 秒里被调用出手 3 下")
	t.eq(_rt_of(ctx, left).state, before, "左边规则状态（冷却进度）没被调用改动：%s" % [before])


## 每类资源：刚够 / 差一 / 全空。返回调用记录
static func _one_call(costs: Array, setup: Callable) -> Dictionary:
	var r := _row([_callee(costs), _driver()])
	var ctx := _ctx(r["board"])
	setup.call(ctx, r["uids"][0])
	_run(ctx, 1.05)
	var left: int = r["uids"][0]
	return {"ctx": ctx, "call": ctx.calls[0] if not ctx.calls.is_empty() else {}, "fired": _count(_fires(ctx), left, "call")}


static func run_resources(t: TestCase) -> void:
	t.begin("P04-4 A7 · 每类资源刚够 / 差一 / 全空：全够才原子扣一次，拒绝零扣，无负数")
	# --- 耐力 ---
	for row in [[10.0, true, 0], [9.0, false, 9], [0.0, false, 0]]:
		var have: float = row[0]
		var out := _one_call([_stamina(10.0)], func(c, _u): _put(c, BattleStats.RES_STAMINA, have))
		var rec: Dictionary = out["call"]
		t.eq(bool(rec["ok"]), row[1], "耐力 %d 付 10：%s" % [int(have), "成功" if row[1] else "拒绝"])
		t.eq(_cur(out["ctx"]), row[2], "耐力 %d → 剩 %d（不出负数）" % [int(have), row[2]])
		t.eq(StatMath.to_int(int(rec["stamina_before"])), int(have), "调用记录的扣前余额 = %d" % int(have))
		t.eq(StatMath.to_int(int(rec["stamina_after"])), row[2], "调用记录的扣后余额 = %d" % row[2])
		t.eq(out["fired"], 1 if row[1] else 0, "实际出手 %d 次" % (1 if row[1] else 0))
		if not row[1]:
			t.eq(String(rec["reason"]), "cost", "拒绝原因：消耗")
		else:
			t.eq(StatMath.to_int(int((rec["spent"] as Dictionary).get("stamina", 0))), 10, "实际扣 10，只扣一次")
		print("[p04-call] 耐力 %d：%s" % [int(have), rec])
	# --- 法力 ---
	for row in [[6.0, true, 0], [5.0, false, 5], [0.0, false, 0]]:
		var have: float = row[0]
		var out := _one_call([_stamina(6.0, BattleStats.RES_MANA)], func(c, _u): _put(c, BattleStats.RES_MANA, have))
		t.eq(bool(out["call"]["ok"]), row[1], "法力 %d 付 6：%s" % [int(have), "成功" if row[1] else "拒绝"])
		t.eq(_cur(out["ctx"], BattleStats.RES_MANA), row[2], "法力 %d → 剩 %d" % [int(have), row[2]])
	# --- 充能（攒 3 次放一发；被调用算一次轮到）---
	for row in [[2, true, 0], [1, false, 2], [0, false, 1]]:
		var pre: int = row[0]
		var out := _one_call([_charge(3)], func(c, u): _rt_of(c, u).state[ChargeCost.KEY] = pre)
		var rt := _rt_of(out["ctx"], (out["call"] as Dictionary)["callee"])
		t.eq(bool(out["call"]["ok"]), row[1], "已攒 %d 次、要 3 次：%s" % [pre, "这一下够了" if row[1] else "差 %d 次" % (3 - pre - 1)])
		t.eq(int(rt.state.get(ChargeCost.KEY, 0)), row[2], "攒数之后 = %d（成功清零、拒绝照攒不扣）" % row[2])
	# --- 次数（全场 2 次）---
	for row in [[1, true, 2], [2, false, 2]]:
		var used: int = row[0]
		var out := _one_call([_uses(2)], func(c, u): _rt_of(c, u).state[UsesCost.KEY] = used)
		var rt := _rt_of(out["ctx"], (out["call"] as Dictionary)["callee"])
		t.eq(bool(out["call"]["ok"]), row[1], "已用 %d / 2 次：%s" % [used, "最后一次" if row[1] else "用完了"])
		t.eq(int(rt.state.get(UsesCost.KEY, 0)), row[2], "次数之后 = %d（不超、不退）" % row[2])
	var r := _row([_callee([_uses(2)]), _driver()])
	var ctx := _ctx(r["board"])
	_run(ctx, 3.05)
	t.eq(_count(_fires(ctx), r["uids"][0], "call"), 2, "全场 2 次：被调用 3 回只出手 2 下")
	t.eq(String(ctx.calls[2].get("reason", "")), "cost", "第 3 回拒绝：次数用完")
	# --- 弹药：现行战斗里没有逐发扣的弹药池（箭和晶石按场供给，148），见 development.md 的说明 ---


static func _charge(n: int) -> ChargeCost:
	var c := ChargeCost.new()
	c.n = n
	return c


static func _uses(n: int) -> UsesCost:
	var c := UsesCost.new()
	c.max_uses = n
	return c


static func run_conditions_atomic(t: TestCase) -> void:
	t.begin("P04-4 A7 · 必要条件失败：耐力够也一分不扣（原子）；层数不够同理")
	var cond := ResourceCondition.new()
	cond.resource_key = BattleStats.RES_HP
	cond.min_percent = 50
	var out := _one_call([_stamina(10.0), cond], func(c, _u):
		_put(c, BattleStats.RES_STAMINA, 20.0)
		_put(c, BattleStats.RES_HP, 400.0))
	t.check(not bool(out["call"]["ok"]), "生命 40% 不满足「不低于 50%」：拒绝")
	t.eq(_cur(out["ctx"]), 20, "耐力 20 一分没扣（条件排在后面也不半付款）")
	t.eq(out["fired"], 0, "没出手")
	var stack := StatusStackCost.new()
	stack.buff_id = &"p04_charge_mark"
	stack.stacks = 2
	var mark := BuffDef.new()
	mark.id = &"p04_charge_mark"
	var out2 := _one_call([_stamina(10.0), stack], func(c, _u):
		_put(c, BattleStats.RES_STAMINA, 20.0)
		(c.sides[0] as CombatantRuntime).apply_buff(mark, 1))
	t.check(not bool(out2["call"]["ok"]), "层数 1 不够 2：拒绝")
	t.eq(_cur(out2["ctx"]), 20, "耐力不扣")
	t.eq((out2["ctx"].sides[0] as CombatantRuntime).stacks_of(&"p04_charge_mark"), 1, "层数也不扣")


static func run_driver_fail_and_race(t: TestCase) -> void:
	t.begin("P04-4 A7 · 右侧失败不调用；左右抢最后一份耐力：右先扣，左不足零扣，不重复收费")
	# 右付不起：没有出手、没有调用记录，左也不出手
	var r := _row([_callee([_stamina(10.0)]), _driver([_stamina(10.0)])])
	var ctx := _ctx(r["board"])
	_put(ctx, BattleStats.RES_STAMINA, 5.0)
	_run(ctx, 1.05)
	t.eq(_fires(ctx).size(), 0, "右边耐力 5 付不起 10：谁都没出手")
	t.eq(ctx.calls.size(), 0, "没有调用记录（右没出手就谈不上调用）")
	t.eq(_cur(ctx), 5, "耐力 5 原封不动")
	# 抢最后一份：耐力 10，右要 10，左要 10
	var r2 := _row([_callee([_stamina(10.0)]), _driver([_stamina(10.0)])])
	var ctx2 := _ctx(r2["board"])
	_put(ctx2, BattleStats.RES_STAMINA, 10.0)
	_run(ctx2, 1.05)
	var f2 := _fires(ctx2)
	t.eq(_count(f2, r2["uids"][1], "auto"), 1, "右先扣 10，出手")
	t.eq(_count(f2, r2["uids"][0]), 0, "左没出手")
	t.eq(String(ctx2.calls[0]["reason"]), "cost", "左拒绝：耐力不够")
	t.eq(StatMath.to_int(int(ctx2.calls[0]["stamina_before"])), 0, "调用时余额已是 0（右先扣了）")
	t.eq(_cur(ctx2), 0, "剩 0：不是 −10，也没退给右边")
	# 够两份：两边各扣一次
	var r3 := _row([_callee([_stamina(10.0)]), _driver([_stamina(10.0)])])
	var ctx3 := _ctx(r3["board"])
	_put(ctx3, BattleStats.RES_STAMINA, 20.0)
	_run(ctx3, 1.05)
	t.eq(_count(_fires(ctx3), r3["uids"][0], "call"), 1, "耐力 20：左被调用出手")
	t.eq(_cur(ctx3), 0, "两边各扣 10，共 20，一次不多")
	print("[p04-call] 抢最后一份：%s" % [ctx2.calls[0]])


static func run_not_auto(t: TestCase) -> void:
	t.begin("P04-4 A7 · 只有自主能驱动：连带、额外、调用来的出手不再调用（调用不递归）")
	# 连带：起手件每秒自主，驱动听它出手（连带）→ 调用被拒 not_auto
	var heard := OnItemFired.new()
	heard.same_side = true
	var chained_driver := _def(DRIVER, [_rule(heard, 0.0, [CallItem.new()])])
	var starter := _def(&"p04_starter", [_rule(OnSchedule.new(), 1.0, [_hit()])])
	var r := _row([_callee(), chained_driver, starter])
	var ctx := _ctx(r["board"])
	_run(ctx, 1.05)
	t.check(not ctx.calls.is_empty(), "连带出手的驱动也尝试了调用")
	for c in ctx.calls:
		t.eq(String(c.get("reason", "")), "not_auto", "连带来的（%s）不驱动调用" % c.get("kind", ""))
	t.eq(_count(_fires(ctx), r["uids"][0]), 0, "被调用物没出手")
	# 调用不递归：C ← B ← A。A 调 B（调用类），B 的「调用左边」被拒，C 不出手
	var r2 := _row([_callee(), _driver(), _driver()])
	var ctx2 := _ctx(r2["board"])
	_run(ctx2, 1.05)
	var f2 := _fires(ctx2)
	t.eq(_count(f2, r2["uids"][1], "call"), 1, "中间那件被调用出手 1 下")
	t.eq(_count(f2, r2["uids"][0]), 0, "最左那件没被递归调用")
	var reasons: Array[String] = []
	for c in ctx2.calls:
		reasons.append(String(c.get("reason", "ok")))
	t.eq(reasons, ["ok", "not_auto"] as Array[String], "两条调用记录：A→B 成功、B→C 因为 B 是被调用的而拒绝")
	# 额外：蛮神【以血还血】那条路径（fire_free）放驱动 → not_auto；照旧不付消耗、不动冷却
	var r3 := _row([_callee(), _driver([_stamina(10.0)])])
	var ctx3 := _ctx(r3["board"])
	_put(ctx3, BattleStats.RES_STAMINA, 20.0)
	var me := ctx3.sides[0] as CombatantRuntime
	var drt := _rt_of(ctx3, r3["uids"][1])
	var st_before := drt.state.duplicate(true)
	t.check(RuleEngine.fire_free(ctx3, me, drt), "额外行动照常放出")
	t.eq(_cur(ctx3), 20, "额外行动不付消耗（与改动前一致）")
	t.eq(drt.state, st_before, "额外行动不动冷却（与改动前一致）")
	var f3 := _fires(ctx3)
	t.eq(f3.size(), 1, "照常发出手事件一条")
	t.check(bool(f3[0]["free"]) and String(f3[0]["kind"]) == "extra", "出手事件带 free 与类型 extra")
	t.eq(String(ctx3.calls[0].get("reason", "")), "not_auto", "额外行动不驱动调用")


static func run_provenance(t: TestCase) -> void:
	t.begin("P04-4 A8 · 每次自主一个独立根；调用、连带逐事件重建父链；同帧两次合法出手不被合并")
	var r := _row([_callee(), _driver()])
	var ctx := _ctx(r["board"])
	_run(ctx, 2.05)
	var f := _fires(ctx)
	var autos: Array[int] = []
	for x in f:
		if String(x["kind"]) == "auto":
			autos.append(int(x["seq"]))
			t.eq(int(x["root"]), int(x["seq"]), "自主那一下自己就是根")
	t.eq(autos.size(), 2, "两次自主")
	t.check(autos[0] != autos[1], "两次自主是两个不同的根")
	for x in f:
		if String(x["kind"]) != "call":
			continue
		var chain := ctx.parent_chain(int(x["seq"]))
		t.eq(chain.size(), 2, "父链 2 层：被调用 ← 驱动（%s）" % [chain])
		t.eq(String(chain[0].get("kind", "")), "call", "第一层是调用")
		t.eq(String(chain[1].get("kind", "")), "auto", "上一层是自主")
		t.eq(int(chain[1]["uid"]), int(r["uids"][1]), "父事件是驱动出手")
		t.check(autos.has(int(x["root"])), "根是某一次自主")
	# 被调用物打出的伤害事件，父链能一路追到驱动的自主
	var dmg_seq := -1
	for e in ctx.log:
		if e.name == BattleEvent.DAMAGE and ctx.event_meta.has(e.seq):
			dmg_seq = e.seq
			break
	if dmg_seq < 0:
		for seq in ctx.event_meta:
			if String((ctx.event_meta[seq] as Dictionary).get("name", "")) != String(BattleEvent.ITEM_FIRED):
				dmg_seq = int(seq)
				break
	t.check(dmg_seq >= 0, "找到一条效果里发出的事件")
	var up := ctx.parent_chain(dmg_seq)
	t.eq(String(up.back().get("kind", "")), "auto", "效果事件的父链最上面是自主（%s）" % [up])
	# 同帧两件一样的自主：两个根、两下都算
	var twin := _def(&"p04_twin", [_rule(OnSchedule.new(), 1.0, [_hit()])])
	var r2 := _row([twin, twin])
	var ctx2 := _ctx(r2["board"])
	_run(ctx2, 1.05)
	var f2 := _fires(ctx2)
	t.eq(f2.size(), 2, "同一刻两件各出手一次，不被去重")
	t.check(int(f2[0]["root"]) != int(f2[1]["root"]), "两个不同的根")
	t.eq(StatMath.to_int((ctx2.sides[1] as CombatantRuntime).resources.current(BattleStats.RES_HP)), 998, "两下伤害都算")


static func run_loop(t: TestCase) -> void:
	t.begin("P04-4 A8 · A→B→A 无代价回环：按因果路径拦在环上，诊断带种子和父链；合法次数和独立预期一样，不靠全局上限")
	var ping_hear := OnItemFired.new()
	ping_hear.same_side = true
	var pong_hear := OnItemFired.new()
	pong_hear.same_side = true
	var ping := _def(&"p04_ping", [_rule(OnSchedule.new(), 1.0, [_hit()]), _rule(ping_hear, 0.0, [_hit()])])
	var pong := _def(&"p04_pong", [_rule(pong_hear, 0.0, [_hit()])])
	var r := _row([ping, pong])
	var a: int = r["uids"][0]
	var b: int = r["uids"][1]
	ping_hear.source_uids = [b] as Array[int]
	pong_hear.source_uids = [a] as Array[int]
	var ctx := _ctx(r["board"], 4242)
	_run(ctx, 1.05)
	var f := _fires(ctx)
	t.check(not _overflowed(ctx), "没有撞到派发上限")
	t.eq(_count(f, a, "auto"), 1, "A 自主 1 下")
	t.eq(_count(f, b, "chain"), 1, "B 被 A 带出手 1 下")
	t.eq(_count(f, a, "chain"), 0, "A 再被 B 带：效果照放、不再发出手（回环在这里断）")
	# 独立预期：A 的自主 1 + B 的连带 1 + A 听到 B 的效果 1 = 3 点
	t.eq(1000 - StatMath.to_int((ctx.sides[1] as CombatantRuntime).resources.current(BattleStats.RES_HP)), 3, "合法的 3 下伤害一下不少")
	t.eq(ctx.loops.size(), 1, "回环诊断 1 条")
	var loop: Dictionary = ctx.loops[0]
	t.eq(int(loop["seed"]), 4242, "诊断带种子 4242")
	t.eq(int(loop["uid"]), a, "拦下的是 A 的第二次")
	var chain: Array = loop["chain"]
	t.eq(chain.size(), 2, "父链：B 连带 ← A 自主（%s）" % [chain])
	t.eq(int(chain[0]["uid"]), b, "父链第一层 B")
	t.eq(int(chain[1]["uid"]), a, "根是 A")
	print("[p04-call] 回环诊断：%s" % [loop])
	# 再跑 3 秒：每次自主都是新的根，回环每轮都拦，合法次数按轮数线性
	var ctx3 := _ctx(r["board"], 4242)
	_run(ctx3, 3.05)
	t.eq(_count(_fires(ctx3), b, "chain"), 3, "3 秒 3 轮，B 每轮被带一次（不同根不被统一去重）")
	t.eq(ctx3.loops.size(), 3, "每轮一条回环诊断")


static func run_trace_parity(t: TestCase) -> void:
	t.begin("P04-4 A8 · 记不记内部日志（回放 / 跳过）结果逐条一样")
	var r := _row([_callee([_stamina(5.0)]), _driver([_stamina(5.0)])])
	var plain := _ctx(r["board"], 9)
	_put(plain, BattleStats.RES_STAMINA, 15.0)
	_run(plain, 3.05)
	var traced := _ctx(r["board"], 9, BattleTrace.new())
	_put(traced, BattleStats.RES_STAMINA, 15.0)
	_run(traced, 3.05)
	t.eq(_fires(plain), _fires(traced), "出手序列一样")
	t.eq(plain.calls, traced.calls, "调用记录一样（含拒绝）")
	t.eq(_cur(plain), _cur(traced), "余额一样")
	var reasons: Array[String] = []
	for c in plain.calls:
		reasons.append(String(c.get("reason", "ok")))
	t.eq(reasons, ["ok", "cost"] as Array[String], "耐力 15：第 1 秒两边 5+5，第 2 秒右 5、左差 → 拒绝；第 3 秒右也付不起")
	var call_rows := 0
	for row in traced.trace.entries:
		if (row["data"] as Dictionary).has("call"):
			call_rows += 1
	t.eq(call_rows, plain.calls.size(), "内部日志里每次调用一行")


static func run_double_call_and_totals(t: TestCase) -> void:
	t.begin("P04-4 A7 边界（Codex 8642eefc3）：同一下两个调用效果只调一次；同种资源两笔合计不足要拒绝、零扣、不放效果；充能机会与扣费分列")
	# 两个调用效果：驱动这一下调用左边最多一次
	var twice := _def(DRIVER, [_rule(OnSchedule.new(), 1.0, [CallItem.new(), CallItem.new()])])
	var r := _row([_callee(), twice])
	var ctx := _ctx(r["board"])
	_run(ctx, 3.05)
	t.eq(_count(_fires(ctx), r["uids"][0], "call"), 3, "3 秒 3 下自主，左边只出手 3 下（不是 6 下）")
	var reasons: Array[String] = []
	for c in ctx.calls:
		reasons.append(String(c.get("reason", "ok")))
	t.eq(reasons, ["ok", "already_called", "ok", "already_called", "ok", "already_called"] as Array[String], "每下第二个调用效果记「已经调用过」")
	# 左边两笔耐力各 6、余额 10（不回、没有【竭力】）：一笔一笔看都够，合起来 12 不够 → 拒绝
	var out := _one_call([_stamina(6.0), _stamina(6.0)], func(c, _u): _put(c, BattleStats.RES_STAMINA, 10.0))
	var rec: Dictionary = out["call"]
	t.check(not bool(rec["ok"]), "两笔各 6、余额 10：拒绝（%s）" % [rec])
	t.eq(String(rec.get("reason", "")), "cost", "原因：消耗")
	t.eq(_cur(out["ctx"]), 10, "耐力 10 一分不扣（不是扣到 0 就停）")
	t.eq(out["fired"], 0, "效果没放")
	t.eq(rec.get("spent", {}), {}, "实际扣费为空")
	var why: Dictionary = rec.get("cost", {})
	t.eq(int(why.get("need", -1)), 12 * StatMath.ONE, "调用记录的拒绝原因按合计：要 12（%s）" % [why])
	t.eq(int(why.get("have", -1)), 10 * StatMath.ONE, "可用 10")
	t.eq(int(why.get("parts", 0)), 2, "合计了 2 笔")
	var ok12 := _one_call([_stamina(6.0), _stamina(6.0)], func(c, _u): _put(c, BattleStats.RES_STAMINA, 12.0))
	t.check(bool(ok12["call"]["ok"]), "余额 12：刚好够两笔")
	t.eq(_cur(ok12["ctx"]), 0, "扣 12，剩 0")
	t.eq(StatMath.to_int(int((ok12["call"]["spent"] as Dictionary).get("stamina", 0))), 12, "实际扣 12")
	# 自主出手同样（同一个判定）：两笔各 6、余额 10 的件不出手、不扣
	var solo := _def(&"p04_double_cost", [_rule(OnSchedule.new(), 1.0, [_hit()], [_stamina(6.0), _stamina(6.0)])])
	var sctx := _ctx(_row([solo])["board"], 7, BattleTrace.new())
	_put(sctx, BattleStats.RES_STAMINA, 10.0)
	_run(sctx, 1.05)
	t.eq(_fires(sctx).size(), 0, "自主：两笔各 6、余额 10 不出手")
	t.eq(_cur(sctx), 10, "自主：一分不扣")
	var skips: Array[Dictionary] = []
	for row in sctx.trace.entries:
		var data: Dictionary = row["data"]
		if String(row.get("kind", "")) == BattleTrace.RULE_SKIP and String(data.get("reason", "")) == "cost":
			skips.append(data.get("cost", {}))
	t.check(not skips.is_empty(), "自主：内部日志记了拒绝")
	if not skips.is_empty():
		t.eq(int(skips[0].get("need", -1)), 12 * StatMath.ONE, "自主日志的拒绝原因按合计：要 12（%s）" % [skips[0]])
		t.eq(int(skips[0].get("have", -1)), 10 * StatMath.ONE, "自主日志：可用 10")
		t.eq(int(skips[0].get("parts", 0)), 2, "自主日志：合计 2 笔")
	# 单笔付不起：照旧按那一笔写，不带「几笔」
	var single := _one_call([_stamina(6.0)], func(c, _u): _put(c, BattleStats.RES_STAMINA, 4.0))
	var one: Dictionary = single["call"].get("cost", {})
	t.eq(int(one.get("need", -1)), 6 * StatMath.ONE, "单笔：要 6")
	t.check(not one.has("parts"), "单笔：不写几笔")
	# 充能：机会增长和实际扣费分开记
	var ch := _one_call([_charge(3)], func(c, u): _rt_of(c, u).state[ChargeCost.KEY] = 1)
	t.eq(ch["call"].get("opportunity", {}), {"charges": 1}, "拒绝那次：机会 +1")
	t.eq(ch["call"].get("paid_state", {}), {}, "拒绝那次：没扣充能")
	var ch2 := _one_call([_charge(3)], func(c, u): _rt_of(c, u).state[ChargeCost.KEY] = 2)
	t.eq(ch2["call"].get("opportunity", {}), {"charges": 1}, "成功那次：机会 +1（攒到 3）")
	t.eq(ch2["call"].get("paid_state", {}), {"charges": -3}, "成功那次：扣掉 3 次充能")
	var us := _one_call([_uses(2)], func(_c, _u): pass)
	t.eq(us["call"].get("opportunity", {}), {}, "次数类没有机会增长")
	t.eq(us["call"].get("paid_state", {}), {"uses": 1}, "次数类扣费：用掉 1 次")


## 法杖（竖三格，放在 (2,0)）+ 左边装载槽的火晶石；with_driver：驱动放在法杖右侧 (3,0)，左边紧挨的是法杖
static func _staff_row(with_driver: bool, crystal: bool = true) -> Dictionary:
	var db := ItemDatabase.new()
	db.load_dir()
	var g := GridInventory.new(Vector2i(5, 3), 1, false)
	var staff := ItemInstance.create(db.get_def(&"magic_staff"))
	g.place(staff, Vector2i(2, 0), 0)
	var out := {"board": g, "staff": staff.uid, "crystal": 0, "driver": 0}
	if crystal:
		var cr := ItemInstance.create(db.get_def(&"fire_crystal"))
		g.place(cr, Vector2i(0, 0), 0)
		out["crystal"] = cr.uid
		out["charges"] = cr.charges()
	if with_driver:
		var d := ItemInstance.create(_driver())
		g.place(d, Vector2i(3, 0), 0)
		out["driver"] = d.uid
	return out


static func run_loaded_supply(t: TestCase) -> void:
	t.begin("P04-4 A7 弹药（Codex 8642eefc3）：装载的晶石按场供给 —— 被调用几次都只记一次 fed（耐久一场扣一次），装载表不变；装着晶石免耐力、木棍照付，和自主一样")
	var solo := _staff_row(false)
	var duo := _staff_row(true)
	var inp := CompileInput.new()
	inp.baseline = _baseline()
	var spec_solo := BattleCompiler.compile(solo["board"], inp)
	var inp2 := CompileInput.new()
	inp2.baseline = _baseline()
	var spec_duo := BattleCompiler.compile(duo["board"], inp2)
	t.eq(spec_solo.fed_uids, [int(solo["crystal"])] as Array[int], "单放法杖：晶石记一次 fed")
	t.eq(spec_duo.fed_uids, [int(duo["crystal"])] as Array[int], "配了驱动：还是只记一次 fed")
	t.eq(spec_duo.item_of(duo["staff"]).loaded.size(), spec_solo.item_of(solo["staff"]).loaded.size(), "装载表一样（%d 颗）" % spec_solo.item_of(solo["staff"]).loaded.size())
	t.check(spec_duo.item_of(duo["staff"]).stopped, "法杖被调用、停掉自主")
	t.eq(spec_duo.item_of(duo["driver"]).calls, int(duo["staff"]), "驱动调用的是法杖")
	var ctx := _ctx(duo["board"])
	_put(ctx, BattleStats.RES_STAMINA, 20.0)
	_run(ctx, 3.05)
	var f := _fires(ctx)
	t.eq(_count(f, duo["driver"], "auto"), 3, "驱动 3 下")
	t.eq(_count(f, duo["staff"], "call"), 3, "法杖被调用出手 3 下")
	var fire_hits := 0
	for e in ctx.log:
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == int(duo["staff"]) and String(e.payload.get("type", "")) == "fire":
			fire_hits += 1
	t.eq(fire_hits, 3, "3 下都读到晶石（火焰）")
	t.eq(_cur(ctx), 20, "装着晶石：被调用也不耗耐力（247 免耐力照旧）")
	for c in ctx.calls:
		t.eq(c.get("spent", {}), {}, "调用记录：实际扣费为空")
	t.eq(spec_duo.fed_uids.size(), 1, "打完 fed 还是 1 个：耐久结算（WearModule 按 fed 每颗扣 1）一场只扣一次，和调了几次无关")
	var crystal := (duo["board"] as GridInventory).get_item(duo["crystal"])
	t.eq(crystal.charges(), int(duo["charges"]), "战斗本身不动晶石耐久（%d）" % int(duo["charges"]))
	# 木棍（没装晶石）被调用照付耐力，和它自主时一样多（自主那下的实际扣费从内部日志读）
	var stick_solo := _staff_row(false, false)
	var sctx := _ctx(stick_solo["board"], 7, BattleTrace.new())
	_put(sctx, BattleStats.RES_STAMINA, 20.0)
	_run(sctx, 10.0)
	var per_auto := -1
	for row in sctx.trace.entries:
		var d: Dictionary = row["data"]
		if String(row["kind"]) == BattleTrace.RULE_FIRE and int(d.get("uid", 0)) == int(stick_solo["staff"]) and d.has("spent"):
			per_auto = StatMath.to_int(int((d["spent"] as Dictionary).get("stamina", 0)))
			break
	var stick := _staff_row(true, false)
	var cctx := _ctx(stick["board"])
	_put(cctx, BattleStats.RES_STAMINA, 20.0)
	_run(cctx, 1.05)
	var call0: Dictionary = cctx.calls[0] if not cctx.calls.is_empty() else {}
	t.check(bool(call0.get("ok", false)), "木棍被调用成功（%s）" % [call0])
	var per_call := StatMath.to_int(int((call0.get("spent", {}) as Dictionary).get("stamina", 0)))
	t.check(per_call > 0, "木棍被调用付了耐力（%d）" % per_call)
	t.eq(per_call, per_auto, "和木棍自主出手付的一样多（%d）" % per_auto)
	t.eq(_cur(cctx), 20 - per_call, "余额 = 20 − 一次的耐力，没多扣")
	print("[p04-call] 装载：fed %s；木棍一次调用付 %d 耐力，自主一次 %d" % [spec_duo.fed_uids, per_call, per_auto])


static func run_enchant_and_copy_cannot_drive(t: TestCase) -> void:
	t.begin("P04-5 返修 A8（Codex c3d54b121）· 测试配置：附魔类（听宿主自己出手）和复制类发动都不能驱动调用 —— 拒绝原因 not_auto、父链指向宿主那一下自主、零扣费、被调用物不出手")
	# 附魔：驱动件自己每秒自主打 1 点（不带调用）；另挂一条「宿主出手时」（self_only，附魔类）带调用效果
	var own := OnItemFired.new()
	own.self_only = true
	var host := _def(DRIVER, [_rule(OnSchedule.new(), 1.0, [_hit()]), _rule(own, 0.0, [CallItem.new()])])
	var r := _row([_callee([_stamina(10.0)]), host])
	var ctx := _ctx(r["board"])
	_put(ctx, BattleStats.RES_STAMINA, 20.0)
	var callee_rt := _rt_of(ctx, r["uids"][0])
	var callee_state := callee_rt.state.duplicate(true)
	_run(ctx, 1.05)
	var f := _fires(ctx)
	t.eq(_count(f, r["uids"][1], "auto"), 1, "宿主自主出手 1 下")
	t.check(not ctx.calls.is_empty(), "附魔那条试着调用了")
	for c in ctx.calls:
		t.eq(String(c.get("kind", "")), "enchant", "调用记录的发动类型是附魔")
		t.eq(String(c.get("reason", "")), "not_auto", "拒绝原因 not_auto")
		t.check(not bool(c["ok"]), "没调成")
		t.eq(int(c["driver"]), int(r["uids"][1]), "驱动记的是宿主")
		var auto_seq := -1
		for x in f:
			if String(x["kind"]) == "auto" and int(x["uid"]) == int(r["uids"][1]):
				auto_seq = int(x["seq"])
		t.eq(int(c["root"]), auto_seq, "根是宿主那一下自主（%d）" % auto_seq)
		t.eq(int(c["parent"]), auto_seq, "父事件是宿主那一下自主（附魔不发自己的出手）")
		var chain: Array[Dictionary] = []
		if int(c["parent"]) >= 0:
			chain = ctx.parent_chain(int(c["parent"]))
		t.check(not chain.is_empty() and String(chain[0].get("kind", "")) == "auto" and int(chain[0]["uid"]) == int(r["uids"][1]), "父链第一层是宿主的自主出手：%s" % [chain])
		print("[p04-call] 附魔驱动被拒：%s；父链 %s" % [c, chain])
	t.eq(_cur(ctx), 20, "零扣费：耐力 20 不动")
	t.eq(_count(f, r["uids"][0]), 0, "被调用物没出手")
	t.eq(callee_rt.state, callee_state, "被调用物的规则状态不动（不攒机会、不扣次数）")
	# 复制：现有内容里没有复制机制（[constant RuleEngine.KIND_COPY] 只留了类型）。测试配置直接拿驱动那条规则、按复制类发动去调用
	var r2 := _row([_callee([_stamina(10.0)]), _driver()])
	var ctx2 := _ctx(r2["board"])
	_put(ctx2, BattleStats.RES_STAMINA, 20.0)
	var me := ctx2.sides[0] as CombatantRuntime
	var drt := _rt_of(ctx2, r2["uids"][1])
	var crt := _rt_of(ctx2, r2["uids"][0])
	var cstate := crt.state.duplicate(true)
	var rc := RuleContext.create(ctx2, me, drt)
	rc.kind = RuleEngine.KIND_COPY
	rc.parent = 41
	rc.root = 40
	rc.fire_seq = 42
	t.check(not RuleEngine.call_linked(rc), "复制类发动调用：拒绝")
	t.eq(ctx2.calls.size(), 1, "记了一条")
	if ctx2.calls.size() == 1:
		var c2: Dictionary = ctx2.calls[0]
		t.eq(String(c2.get("reason", "")), "not_auto", "拒绝原因 not_auto")
		t.eq(String(c2.get("kind", "")), "copy", "记录的发动类型是复制")
		t.eq(int(c2["parent"]), 42, "父事件是复制那一下")
		t.eq(int(c2["root"]), 40, "根照记")
		t.check(not c2.has("spent") or (c2["spent"] as Dictionary).is_empty(), "零扣费记录")
		print("[p04-call] 复制驱动被拒：%s" % [c2])
	t.eq(_cur(ctx2), 20, "零扣费：耐力 20 不动")
	t.eq(crt.state, cstate, "被调用物状态不动")
	t.eq(_count(_fires(ctx2), r2["uids"][0]), 0, "被调用物没出手")
