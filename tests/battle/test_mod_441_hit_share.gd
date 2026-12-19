## MOD-441：按实伤比例返还与扣减资源（[Mod441HitShare] + 探针 [Mod441ProbeChange]）。
## 每次施加按事件与目标列请求和实得：护甲全吸收 / 部分吸收、零基值、负基值、属性缺失、比例越界、双侧目标、资源封顶、非伤害时机、多层不放大比例项。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const M := preload("res://core/battle/mod_441/mod441_hit_share.gd")
const P := preload("res://core/battle/mod_441/mod441_probe_change.gd")
const ST := BattleStats.RES_STAMINA
const ONE := StatMath.ONE


static func _spec(uid: int, rules: Array, item_stats: Dictionary = {}, base: Dictionary = {}) -> CombatantSpec:
	var s := CombatantSpec.new()
	s.max_hp = StatMath.from_float(100.0)
	s.baseline = StatSet.new()
	var b := {"max_stamina": 100.0, "max_mana": 50.0}
	b.merge(base, true)
	for k in b:
		s.baseline.set_base(StringName(k), StatMath.from_float(float(b[k])))
	s.add(H._compiled(uid, "m441_%d" % uid, item_stats, rules))
	return s


static func _ctx(side0: Array, side1: Array = [], stats0: Dictionary = {}, base1: Dictionary = {}) -> BattleContext:
	return H._battle(_spec(1, side0, stats0), _spec(2, side1, {}, base1))


static func _run(ctx: BattleContext) -> void:
	ctx.emit(BattleEvent.BATTLE_START, -1, {})
	ctx.drain()


static func _opener(effects: Array) -> AbilityRule:
	return H._rule(OnBattleStart.new(), Always.new(), effects)


static func _dealt(effects: Array) -> AbilityRule:
	var tr_ := OnDamage.new()
	tr_.direction = DamageTrigger.Direction.DEALT
	return H._rule(tr_, Always.new(), effects)


static func _flat(amount: float) -> DealDamage:
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = amount
	e.target = CombatEffect.Target.OPPONENT
	return e


static func _spend(key: StringName, amount: float, target: int = CombatEffect.Target.SELF) -> ChangeResource:
	var e := ChangeResource.new()
	e.resource_key = key
	e.amount = -amount
	e.target = target as CombatEffect.Target
	return e


static func _probe(key: StringName, amount: float, pct: int, target: int = CombatEffect.Target.SELF) -> Mod441ProbeChange:
	var p := P.new()
	p.resource_key = key
	p.amount = amount
	p.percent_of_damage = pct
	p.target = target as CombatEffect.Target
	return p


static func _one(p: Mod441ProbeChange) -> Dictionary:
	var c := M.check_all(p)
	return c["rows"][0] if not (c["rows"] as Array).is_empty() else {}


static func run_plain(t: TestCase) -> void:
	t.begin("MOD-441 · 无护甲：打出 20，比例 50% → 回 10 点耐力；请求 = 实得，拆分对得上")
	var p := _probe(ST, 0.0, 50)
	var ctx := _ctx([_opener([_spend(ST, 60.0), _flat(20.0)]), _dealt([p])])
	_run(ctx)
	var r := _one(p)
	t.eq([r["event"], r["event_amount"]], ["damage", 20 * ONE], "伤害事件实扣 20")
	t.eq([r["split"]["part"], r["split"]["request"]], [10 * ONE, 10 * ONE], "比例项 10")
	t.eq([r["targets"][0]["before"], r["targets"][0]["after"]], [40 * ONE, 50 * ONE], "40 → 50")
	t.eq(M.check_all(p)["bad"], 0, "逐目标对上")


static func run_armor(t: TestCase) -> void:
	t.begin("MOD-441 · 护甲：全吸收时实扣 0、比例项 0；部分吸收只按扣血的那部分算")
	var full := _probe(ST, 0.0, 50)
	var c1 := _ctx([_opener([_spend(ST, 60.0), _flat(20.0)]), _dealt([full])], [], {}, {"max_armor": 30.0})
	_run(c1)
	var r1 := M.check_all(full)
	t.check(r1["calls"] == 0 or int(r1["rows"][0]["split"]["request"]) == 0, "全吸收：没触发（%d 次）或请求 0" % int(r1["calls"]))
	var part := _probe(ST, 0.0, 50)
	var c2 := _ctx([_opener([_spend(ST, 60.0), _flat(25.0)]), _dealt([part])], [], {}, {"max_armor": 10.0})
	_run(c2)
	var r2 := _one(part)
	t.eq([r2["event_amount"], r2["event_absorbed"]], [15 * ONE, 10 * ONE], "部分吸收：扣血 15、护甲吃 10")
	t.eq(r2["split"]["part"], int(7.5 * ONE), "比例只按 15：7.5")
	t.eq(M.check_all(part)["bad"], 0, "对上")


static func run_base(t: TestCase) -> void:
	t.begin("MOD-441 · 零基值的符号算正（对手也是加）；负基值把比例项一起变成扣；取整半进")
	var zero := _probe(ST, 0.0, 50, CombatEffect.Target.OPPONENT)
	var c1 := _ctx([_opener([_spend(ST, 60.0, CombatEffect.Target.OPPONENT), _flat(20.0)]), _dealt([zero])])
	_run(c1)
	var r1 := _one(zero)
	t.check(int(r1["split"]["request"]) > 0 and int(r1["targets"][0]["got"]) == 10 * ONE, "amount 0：对手反而回 10")
	var neg := _probe(ST, -1.0, 50, CombatEffect.Target.OPPONENT)
	var c2 := _ctx([_opener([_flat(20.0)]), _dealt([neg])])
	_run(c2)
	var r2 := _one(neg)
	t.eq(r2["split"]["request"], -11 * ONE, "amount -1：扣 1 + 10")
	var odd := _probe(ST, 0.0, 33)
	var c3 := _ctx([_opener([_spend(ST, 60.0), _flat(10.0003)]), _dealt([odd])])
	_run(c3)
	var r3 := _one(odd)
	t.eq([r3["event_amount"], r3["split"]["part"]], [100003, 33001], "10.0003 × 33% = 3.300099 → 定点 33001（半进）")
	t.eq(M.check_all(odd)["bad"], 0, "取整对上")


static func run_stat(t: TestCase) -> void:
	t.begin("MOD-441 · 属性值：有就用（符号跟 amount）；缺的退回固定值；属性为负也退回固定值")
	var cases := [[{"m441_amt": 4.0}, -1.0, -4 * ONE, "有：-4"], [{}, -3.0, -3 * ONE, "缺：退回 -3"], [{"m441_amt": -2.0}, 5.0, 5 * ONE, "属性 -2：退回 5"]]
	for cs in cases:
		var p := _probe(ST, cs[1], 0, CombatEffect.Target.OPPONENT)
		p.amount_stat = &"m441_amt"
		var ctx := _ctx([_opener([_spend(ST, 50.0, CombatEffect.Target.OPPONENT), p])], [], cs[0])
		_run(ctx)
		var r := _one(p)
		t.eq(r["split"]["request"], cs[2], cs[3])
		t.eq(M.check_all(p)["bad"], 0, "%s：对上" % cs[3])


static func run_pct_range(t: TestCase) -> void:
	t.begin("MOD-441 · 比例越界：150 按 100 算；负数当没写")
	var hi := _probe(ST, 0.0, 150)
	var c1 := _ctx([_opener([_spend(ST, 60.0), _flat(20.0)]), _dealt([hi])])
	_run(c1)
	t.eq(_one(hi)["split"]["part"], 20 * ONE, "150% → 100%：20")
	var lo := _probe(ST, 1.0, -20)
	var c2 := _ctx([_opener([_spend(ST, 60.0), _flat(20.0)]), _dealt([lo])])
	_run(c2)
	t.eq([_one(lo)["split"]["part"], _one(lo)["split"]["request"]], [0, ONE], "-20%：没有比例项，只剩 1")


static func run_both_cap(t: TestCase) -> void:
	t.begin("MOD-441 · 双侧目标：两边请求一样，各自封顶；资源满了实得 0，扣到底停在 0")
	var both := _probe(ST, 30.0, 0, CombatEffect.Target.BOTH)
	var c1 := _ctx([_opener([_spend(ST, 10.0), both])])
	_run(c1)
	var r := _one(both)
	t.eq((r["targets"] as Array).map(func(x): return x["got"]), [10 * ONE, 0], "自己缺 10 只回 10；对手满了回 0")
	t.check((r["targets"] as Array).all(func(x): return bool(x["capped"])), "两边都封顶")
	var drain := _probe(ST, -150.0, 0, CombatEffect.Target.OPPONENT)
	var c2 := _ctx([_opener([drain])])
	_run(c2)
	t.eq(_one(drain)["targets"][0]["after"], 0, "扣 150：停在 0")
	t.eq(M.check_all(both)["bad"] + M.check_all(drain)["bad"], 0, "对上")


static func run_timing(t: TestCase) -> void:
	t.begin("MOD-441 · 非伤害时机：开战时用比例回复，没有那一包，只剩固定值")
	var p := _probe(ST, 2.0, 50)
	var ctx := _ctx([_opener([_spend(ST, 60.0), p])])
	_run(ctx)
	var r := _one(p)
	t.eq([r["event"], r["split"]["part"], r["split"]["request"]], ["battle_start", 0, 2 * ONE], "比例项 0，请求 2")


static func run_stacks(t: TestCase) -> void:
	t.begin("MOD-441 · 多层：状态身上的规则按 3 层乘固定值，比例项不跟着乘")
	var p := _probe(ST, 1.0, 50)
	p.per_stack = true
	var buff := BuffDef.new()
	buff.id = &"m441_leech"
	buff.display_name = "m441"
	buff.rules.append(_dealt([p]))
	var give := ApplyStatus.new()
	give.buff = buff
	give.stacks = 3
	give.target = CombatEffect.Target.SELF
	var ctx := _ctx([_opener([_spend(ST, 60.0), give, _flat(20.0)])])
	_run(ctx)
	var r := _one(p)
	t.check(not r.is_empty(), "状态上的规则触发了")
	if not r.is_empty():
		t.eq([r["split"]["stacked"], r["split"]["part"], r["split"]["request"]], [3 * ONE, 10 * ONE, 13 * ONE], "固定 1 × 3 层 + 比例 10（没乘 3）")
		t.eq(M.check_all(p)["bad"], 0, "对上")
