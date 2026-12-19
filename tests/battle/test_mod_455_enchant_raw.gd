## MOD-455：武器附加火伤的固定下限与伤害途径（[Mod455EnchantCheck] + 探针 [Mod455ProbeEnchant]）。
## 通用武器（冷却出手、普攻按自身伤害属性）+ 只听自己出手的附魔规则。每次施加独立复算原量（固定与比例取大）和途径，
## 再按受击方逐级复算火伤轴、格挡（恒 0）、庇护、护甲、扣血，和内部日志及生命前后对照。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const C := preload("res://core/run/mod_455/mod455_enchant_check.gd")
const P := preload("res://core/run/mod_455/mod455_probe_enchant.gd")
const ONE := StatMath.ONE
const ATTACK := DamagePacket.Route.ATTACK
const EFFECT := DamagePacket.Route.EFFECT


static func _probe(fixed: float, pct: int, override: int = -1) -> Mod455ProbeEnchant:
	var p := P.new()
	p.fixed = fixed
	p.percent = pct
	p.direct_override = override
	return p


static func _self_fired() -> OnItemFired:
	var tr_ := OnItemFired.new()
	tr_.self_only = true
	return tr_


## 一件武器：冷却 [param cd] 秒按自身伤害属性普攻一下，自己出手时附魔
static func _weapon(uid: int, dmg: float, probe: Mod455ProbeEnchant, cd: float = 1.0) -> CompiledItem:
	var stats := {"max_stamina": 50.0}
	if dmg >= 0.0:
		stats["damage"] = dmg
	return H._compiled(uid, "m455_w%d" % uid, stats, [H._rule(OnSchedule.new(), H._cooldown(cd), [H._damage()]),
		H._rule(_self_fired(), Always.new(), [probe])])


## 受击方：一面格挡 5 的盾（只减物理），可选庇护与护甲；生命 1000
static func _foe(aegis: float = 0.0, armor: float = 0.0) -> CombatantSpec:
	var s := CombatantSpec.new()
	s.max_hp = StatMath.from_float(1000.0)
	s.baseline = StatSet.new()
	if armor > 0.0:
		s.baseline.set_base(&"max_armor", StatMath.from_float(armor))
	var st := {"block": 5.0}
	if aegis > 0.0:
		st["aegis"] = aegis
	s.add(H._compiled(11, "m455_shield", st, []))
	return s


static func _ctx(weapons: Array, foe: CombatantSpec = null, base: Dictionary = {}, fire_layers: int = 0) -> BattleContext:
	var s := CombatantSpec.new()
	s.max_hp = StatMath.from_float(100.0)
	s.baseline = StatSet.new()
	for k in base:
		s.baseline.set_base(StringName(k), StatMath.from_float(float(base[k])))
	for w in weapons:
		s.add(w)
	var ctx := H._battle(s, foe if foe != null else _foe())
	if fire_layers != 0:
		ctx.sides[0].shift_axis(StatAxes.FIRE_DAMAGE, fire_layers)
	ctx.trace = BattleTrace.new()
	ctx.emit(BattleEvent.BATTLE_START, -1, {})
	ctx.drain()
	return ctx


static func _one(p: Mod455ProbeEnchant, ctx: BattleContext) -> Dictionary:
	var c := C.check_all(p, ctx)
	return c["applies"][0] if not (c["applies"] as Array).is_empty() else {}


static func run_raw(t: TestCase) -> void:
	t.begin("MOD-455 · 固定 3 / 比例 30%：伤害 5 固定胜出、10 正好相等、20 比例胜出")
	var got := []
	for d in [5.0, 10.0, 20.0]:
		var p := _probe(3.0, 30)
		var ctx := _ctx([_weapon(1, d, p)])
		H._advance_to(ctx, 1.0)
		var a := _one(p, ctx)
		got.append([a["item_dmg"], a["split"]["by_pct"], a["split"]["raw"], a["split"]["winner"], a["rows"][0]["hp_lost"], a["ok"]])
	t.eq(got, [[5 * ONE, int(1.5 * ONE), 3 * ONE, "fixed", 3 * ONE, true],
		[10 * ONE, 3 * ONE, 3 * ONE, "tie", 3 * ONE, true],
		[20 * ONE, 6 * ONE, 6 * ONE, "percent", 6 * ONE, true]], "三种取大，火伤原量直接落血（格挡 5 不减火）")


static func run_missing(t: TestCase) -> void:
	t.begin("MOD-455 · 缺伤害属性：比例项 0，固定值兜底；单位身上的伤害属性不借用")
	var p := _probe(3.0, 30)
	var ctx := _ctx([_weapon(1, -1.0, p)], null, {"damage": 50.0})
	H._advance_to(ctx, 1.0)
	var a := _one(p, ctx)
	t.eq([a["has_item"], a["item_dmg"], a["split"]["winner"], a["split"]["raw"]], [true, 0, "fixed", 3 * ONE], "件上没有 damage → 0，固定 3")
	t.check(bool(a["ok"]), "对上")
	t.eq(a["unit_dmg"], 50 * ONE, "单位有 50 但没用上")


static func run_non_positive(t: TestCase) -> void:
	t.begin("MOD-455 · 两项都不为正：不出伤害包，扣血 0")
	var p := _probe(0.0, 0)
	var ctx := _ctx([_weapon(1, 20.0, p)])
	H._advance_to(ctx, 1.0)
	var a := _one(p, ctx)
	t.eq([a["split"]["winner"], a["rows"].size(), a["ok"]], ["none", 0, true], "0 / 0%：不出包")
	var q := _probe(-2.0, -10)
	ctx = _ctx([_weapon(1, 20.0, q)])
	H._advance_to(ctx, 1.0)
	a = _one(q, ctx)
	t.eq([a["split"]["fixed"], a["split"]["by_pct"], a["split"]["winner"], a["ok"]], [-2 * ONE, -2 * ONE, "none", true], "-2 / -10%：都是 -2，不出包（不会变成治疗）")
	t.eq(C.packets(ctx.trace, q.applies[0]).size(), 0, "日志里也没有火伤")


static func run_alternate(t: TestCase) -> void:
	t.begin("MOD-455 · 两件交替：伤害 5（每 1 秒）与伤害 20（每 1.5 秒）各按自己的属性复算")
	var a := _probe(3.0, 30)
	var b := _probe(3.0, 30)
	var ctx := _ctx([_weapon(1, 5.0, a, 1.0), _weapon(2, 20.0, b, 1.5)])
	H._advance_to(ctx, 3.0)
	var ca := C.check_all(a, ctx)
	var cb := C.check_all(b, ctx)
	var seen := []
	for c in [ca, cb]:
		for x in c["applies"]:
			seen.append([x["t"], x["uid"], x["split"]["raw"]])
	t.eq(seen, [[ONE, 1, 3 * ONE], [2 * ONE, 1, 3 * ONE], [3 * ONE, 1, 3 * ONE], [int(1.5 * ONE), 2, 6 * ONE], [3 * ONE, 2, 6 * ONE]], "小件每次 3，大件每次 6，同一刻不串")
	t.eq(ca["bad"] + cb["bad"], 0, "全对上")


static func run_route(t: TestCase) -> void:
	t.begin("MOD-455 · 途径：默认 = 攻击（吃庇护 4）、强制 0 = 效果（不吃）、强制 1 = 攻击；格挡 5 始终不减火")
	var got := []
	for o in [-1, 0, 1]:
		var p := _probe(3.0, 30, o)
		var ctx := _ctx([_weapon(1, 20.0, p)], _foe(4.0))
		H._advance_to(ctx, 1.0)
		var a := _one(p, ctx)
		var r: Dictionary = a["rows"][0]
		got.append([o, r["route"], r["direct"], r["block"], r["aegis"], r["hp_lost"], a["ok"]])
	t.eq(got, [[-1, ATTACK, true, 0, 4 * ONE, 2 * ONE, true], [0, EFFECT, false, 0, 0, 6 * ONE, true], [1, ATTACK, true, 0, 4 * ONE, 2 * ONE, true]],
		"6 点火：直接时庇护减 4 落 2，间接落 6")


static func run_axis_armor(t: TestCase) -> void:
	t.begin("MOD-455 · 火伤轴 2 层（+6%）放大原量；护甲 20 先被普攻吃 15，剩 5 再吸火")
	var p := _probe(3.0, 30)
	var ctx := _ctx([_weapon(1, 20.0, p)], _foe(0.0, 20.0), {}, 2)
	H._advance_to(ctx, 1.0)
	var a := _one(p, ctx)
	var r: Dictionary = a["rows"][0]
	t.eq([r["raw_in"], r["axis_raw"], r["absorbed"], r["hp_lost"]], [6 * ONE, int(6.36 * ONE), 5 * ONE, int(1.36 * ONE)], "6 → 6.36，剩余护甲吃 5，落 1.36")
	t.check(bool(a["ok"]), "对上")


static func run_rounding(t: TestCase) -> void:
	t.begin("MOD-455 · 比例项取整：伤害 10.0003 × 33% 四舍五入到定点")
	var p := _probe(0.0, 33)
	var ctx := _ctx([_weapon(1, 10.0003, p)])
	H._advance_to(ctx, 1.0)
	var a := _one(p, ctx)
	t.eq([a["split"]["by_pct"], a["ok"]], [33001, true], "100003 × 33 / 100 = 33000.99 → 33001")


static func run_replay(t: TestCase) -> void:
	t.begin("MOD-455 · 两轮独立重放逐项一样")
	var out := []
	for k in 2:
		var p := _probe(3.0, 30, 0)
		var ctx := _ctx([_weapon(1, 12.0, p, 0.7)], _foe(1.0, 1.0))
		H._advance_to(ctx, 3.0)
		var c := C.check_all(p, ctx)
		var rows := []
		for x in c["applies"]:
			rows.append([x["t"], x["split"]["raw"], x["rows"][0]["hp_lost"]])
		out.append(rows)
		t.eq(c["bad"], 0, "第 %d 轮对上" % (k + 1))
	t.eq(out[0], out[1], "两轮一样")
