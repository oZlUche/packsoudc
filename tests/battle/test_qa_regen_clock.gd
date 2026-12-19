## 回复结算起点（二线报告）：速率为 0 时 settle_regen 也要把起点推到当刻。
## 旧代码速率为 0 整段跳过，中途才开始回复（【回春】【再生】【耐力回复】、怒气【不灭】、加时回血）时，
## 下一次结算会从开战那一刻起补，把没有回复的那段也算进去。
extends RefCounted

const HP := BattleStats.RES_HP
const ST := BattleStats.RES_STAMINA


static func _sec(v: float) -> int:
	return StatMath.from_float(v)


static func _item(uid: int, stats: Dictionary, rules: Array = []) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("qa_regen_%d" % uid)
	it.stats = StatSet.new()
	for k in stats:
		it.stats.set_base(StringName(k), StatMath.from_float(float(stats[k])))
	var typed: Array[AbilityRule] = []
	for r in rules:
		typed.append(r)
	it.rules = typed
	return it


static func _spec(max_hp: float, items: Array) -> CombatantSpec:
	var s := CombatantSpec.new()
	s.max_hp = StatMath.from_float(max_hp)
	for it in items:
		s.add(it)
	return s


static func _battle(a: CombatantSpec) -> BattleContext:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return BattleContext.create(
		CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(_spec(100.0, []), 1), rng
	)


## 只跑开场把时钟对齐到 0，再把 [param key] 扣掉 [param cut]
static func _ready(spec: CombatantSpec, key: StringName, cut: float) -> CombatantRuntime:
	var ctx := _battle(spec)
	BattleSim.run_context(ctx, 0.0)
	var who: CombatantRuntime = ctx.sides[0]
	who.resources.change(key, StatMath.from_float(-cut), BattleEvent.REASON_COST)
	return who


static func _at(who: CombatantRuntime, key: StringName) -> int:
	return who.resources.current(key)


## 生命：一开始没有回血，1 秒起【回春】+5，3 秒撤掉，5 秒再加回来
static func run_hp_axis(t: TestCase) -> void:
	t.begin("回复起点 · 生命回复中途开、关、再开")
	var who := _ready(_spec(100.0, []), HP, 60.0)
	t.eq(_at(who, HP), _sec(40.0), "开场扣到 40")
	who.settle_regen(_sec(1.0))
	t.eq(_at(who, HP), _sec(40.0), "没有回血，1 秒时还是 40")
	who.shift_axis(StatAxes.REGEN_HP, 5)
	who.settle_regen(_sec(1.5))
	t.eq(_at(who, HP), _sec(42.5), "1 秒起每秒 5，到 1.5 秒只回 2.5（不从开战补）")
	who.settle_regen(_sec(3.0))
	t.eq(_at(who, HP), _sec(50.0), "1 到 3 秒共回 10")
	who.shift_axis(StatAxes.REGEN_HP, -5)
	who.settle_regen(_sec(5.0))
	t.eq(_at(who, HP), _sec(50.0), "3 到 5 秒没有回血")
	who.shift_axis(StatAxes.REGEN_HP, 5)
	who.settle_regen(_sec(6.0))
	t.eq(_at(who, HP), _sec(55.0), "5 秒再开，到 6 秒只回 5（不补 3 到 5 秒）")


## 【再生】按生命上限百分比：折进生命回复速率，同一条起点
static func run_hp_pct_axis(t: TestCase) -> void:
	t.begin("回复起点 · 百分比回血中途开")
	var who := _ready(_spec(100.0, []), HP, 60.0)
	who.settle_regen(_sec(2.0))
	who.shift_axis(StatAxes.REGEN_HP_PCT, 1)
	who.settle_regen(_sec(4.0))
	t.eq(_at(who, HP), _sec(42.0), "2 秒起每秒 1%（上限 100 = 1/秒），到 4 秒回 2")


## 耐力：同一条规则，不只生命
static func run_stamina_axis(t: TestCase) -> void:
	t.begin("回复起点 · 耐力回复中途开、关、再开")
	var who := _ready(_spec(100.0, [_item(1, {"max_stamina": 100.0})]), ST, 80.0)
	t.eq(_at(who, ST), _sec(20.0), "开场扣到 20")
	who.settle_regen(_sec(2.0))
	who.shift_axis(StatAxes.REGEN_STAMINA, 4)
	who.settle_regen(_sec(3.0))
	t.eq(_at(who, ST), _sec(24.0), "2 秒起每秒 4，到 3 秒回 4（不从开战补）")
	who.shift_axis(StatAxes.REGEN_STAMINA, -4)
	who.settle_regen(_sec(6.0))
	who.shift_axis(StatAxes.REGEN_STAMINA, 4)
	who.settle_regen(_sec(6.5))
	t.eq(_at(who, ST), _sec(26.0), "6 秒再开，到 6.5 秒只回 2（不补 3 到 6 秒）")


## 原有行为不变：一开始就有的回复照旧按整段算
static func run_steady(t: TestCase) -> void:
	t.begin("回复起点 · 开场就有的回复不变")
	var who := _ready(_spec(100.0, [_item(1, {"max_stamina": 100.0, "regen_stamina": 5.0})]), ST, 60.0)
	who.settle_regen(_sec(2.0))
	t.eq(_at(who, ST), _sec(50.0), "开场每秒 5，到 2 秒回 10")
	who.settle_regen(_sec(4.0))
	t.eq(_at(who, ST), _sec(60.0), "再 2 秒回 10")


static func _shift_rule(cooldown: float, cost: float, delta: int) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var c := CooldownCadence.new()
	c.seconds = cooldown
	r.cadence = c
	var e := ShiftAxis.new()
	e.target = ShiftAxis.Target.SELF
	e.axis = StatAxes.REGEN_HP
	e.delta = delta
	r.effects = [e] as Array[CombatEffect]
	var pay := ResourceCost.new()
	pay.resource_key = ST
	pay.amount = cost
	r.costs = [pay] as Array[Cost]
	return r


## 真实战斗推进：1 秒的规则加 5 层【回春】，3 秒的规则撤 5 层；耐力只够各出一次手
static func run_sim(t: TestCase) -> void:
	t.begin("回复起点 · 战斗推进里中途开回血")
	var spec := _spec(100.0, [_item(1, {"max_stamina": 100.0}, [
		_shift_rule(1.0, 60.0, 5), _shift_rule(3.0, 40.0, -5),
	])])
	var ctx := _battle(spec)
	ctx.sides[0].resources.change(HP, StatMath.from_float(-60.0), BattleEvent.REASON_COST)
	BattleSim.run_context(ctx, 6.0)
	var shifts: Array = []
	var regen := 0
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.side != 0:
			continue
		if ev.name == BattleEvent.AXIS_SHIFTED and String(ev.payload.get("axis", "")) == String(StatAxes.REGEN_HP):
			shifts.append([snappedf(StatMath.to_float(ev.time), 0.01), int(ev.payload.get("delta", 0))])
		if ev.name == BattleEvent.RESOURCE_CHANGED and String(ev.payload.get("key", "")) == String(HP) \
				and String(ev.payload.get("reason", "")) == String(BattleEvent.REASON_REGEN):
			regen += int(ev.payload.get("delta", 0))
	t.eq(shifts, [[1.0, 5], [3.0, -5]], "布置：1 秒 +5 层、3 秒 −5 层，各一次")
	t.eq(regen, _sec(10.0), "1 到 3 秒每秒 5，共回 10（旧代码从开战补，回 15）")
	t.eq(ctx.sides[0].resources.current(HP), _sec(50.0), "收尾生命 40 + 10")
