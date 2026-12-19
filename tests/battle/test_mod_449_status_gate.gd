## MOD-449：状态条件的取反与实际出手资格（[Mod449StatusGate] + 探针 [Mod449ProbeCondition]）。
## 按出手时双方层数独立复算门槛，和原实现、内部日志（出手 / 卡在哪条消耗 / 冷却）、说明文字对照：
## 缺失状态、空 ID、同名不同侧、零门槛、恰好达标、取反、出手前刚清空、条件过了别的消耗没过、条件本身不扣层。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const G := preload("res://core/run/mod_449/mod449_status_gate.gd")
const P := preload("res://core/run/mod_449/mod449_probe_condition.gd")
const ONE := StatMath.ONE


static func _buff(id: String) -> BuffDef:
	var b := BuffDef.new()
	b.id = StringName(id)
	b.display_name = id
	b.stackable = true
	return b


static func _probe(id: String, stacks: int = 1, on_self: bool = false, negate: bool = false) -> Mod449ProbeCondition:
	var p := P.new()
	p.buff_id = StringName(id)
	p.stacks = stacks
	p.on_self = on_self
	p.negate = negate
	return p


static func _apply(def: BuffDef, n: int, target: int = CombatEffect.Target.OPPONENT) -> ApplyStatus:
	var e := ApplyStatus.new()
	e.buff = def
	e.stacks = n
	e.target = target as CombatEffect.Target
	return e


static func _clear(id: String, target: int = CombatEffect.Target.OPPONENT) -> RemoveStatus:
	var e := RemoveStatus.new()
	e.buff_id = StringName(id)
	e.stacks = 0
	e.target = target as CombatEffect.Target
	return e


static func _stamina(amount: float) -> ResourceCost:
	var c := ResourceCost.new()
	c.resource_key = BattleStats.RES_STAMINA
	c.amount = amount
	return c


static func _take(id: String, n: int, on_self: bool = false) -> StatusStackCost:
	var c := StatusStackCost.new()
	c.buff_id = StringName(id)
	c.stacks = n
	c.on_self = on_self
	return c


## 「每秒一下」的武器：冷却 1 秒，命中打 1 点
static func _weapon(costs: Array, cd: float = 1.0) -> AbilityRule:
	return H._rule(OnSchedule.new(), H._cooldown(cd), [H._damage(1.0)], costs)


static func _opener(effects: Array) -> AbilityRule:
	return H._rule(OnBattleStart.new(), Always.new(), effects)


## 双方各一件；side0 的件按 [param rules0] 顺序编号 uid 1、2……，side1 从 11 起
static func _ctx(rules0: Array, rules1: Array = []) -> BattleContext:
	var a: Array = []
	for i in rules0.size():
		a.append(H._compiled(1 + i, "m449_a%d" % i, {"max_stamina": 50.0}, [rules0[i]]))
	var b: Array = []
	for i in rules1.size():
		b.append(H._compiled(11 + i, "m449_b%d" % i, {"max_stamina": 50.0}, [rules1[i]]))
	var ctx := H._battle(H._spec(100.0, a), H._spec(100.0, b))
	ctx.trace = BattleTrace.new()
	ctx.emit(BattleEvent.BATTLE_START, -1, {})
	ctx.drain()
	return ctx


static func _first(p: Mod449ProbeCondition, ctx: BattleContext) -> Dictionary:
	var c := G.check_all(p, ctx.trace)
	return c["rows"][0] if not (c["rows"] as Array).is_empty() else {}


static func run_missing(t: TestCase) -> void:
	t.begin("MOD-449 · 缺失状态：对手没流血 → 条件没过，跳过且卡在条件上；取反「对手没有」→ 出手")
	var p := _probe("bleed")
	var ctx := _ctx([_weapon([p])])
	H._advance_to(ctx, 1.0)
	var r := _first(p, ctx)
	t.eq([r["opp_stacks"], r["judge"]["pass"], r["actual"], r["class"]], [0, false, false, "cond_fail"], "缺失：条件失败")
	t.eq(r["problems"], [], "原实现、日志、说明都对上")
	var n := _probe("bleed", 1, false, true)
	ctx = _ctx([_weapon([n])])
	H._advance_to(ctx, 1.0)
	r = _first(n, ctx)
	t.eq([r["judge"]["pass"], r["class"], r["text_kind"]], [true, "fired", "none"], "取反：出手，说明是「若对手没有」")
	t.check(bool(r["ok"]) and bool(r["text_ok"]), "对上")


static func run_empty_id(t: TestCase) -> void:
	t.begin("MOD-449 · 空 ID：永不放行（取反也不放）；说明文字却写「若对手没有?」")
	var p := _probe("", 1, false, true)
	var ctx := _ctx([_weapon([p])])
	H._advance_to(ctx, 1.0)
	var r := _first(p, ctx)
	t.eq([r["judge"]["why"], r["actual"], r["class"]], ["empty_id", false, "cond_fail"], "空 ID 取反也跳过")
	t.check(bool(r["ok"]), "复算与原实现一致")
	t.eq([r["text_kind"], r["text_says"], r["text_ok"]], ["none", true, false], "说明字面该放行 → 文字与实际不符（记为发现）")


static func run_sides(t: TestCase) -> void:
	t.begin("MOD-449 · 同名不同侧：自己身上 3 层流血，看对手的条件不过、看自己的过；敌方持有时看的是我方")
	var bleed := _buff("bleed")
	var opp_look := _probe("bleed")
	var self_look := _probe("bleed", 3, true)
	var ctx := _ctx([_opener([_apply(bleed, 3, CombatEffect.Target.SELF)]), _weapon([opp_look]), _weapon([self_look])])
	H._advance_to(ctx, 1.0)
	var a := _first(opp_look, ctx)
	var b := _first(self_look, ctx)
	t.eq([a["self_stacks"], a["opp_stacks"], a["class"]], [3, 0, "cond_fail"], "看对手：0 层，不过")
	t.eq([b["judge"]["have"], b["class"]], [3, "fired"], "看自己：3 层，过")
	t.eq(G.check_all(opp_look, ctx.trace)["bad"] + G.check_all(self_look, ctx.trace)["bad"], 0, "我方两件对上")
	var enemy := _probe("bleed", 3)
	ctx = _ctx([_opener([_apply(bleed, 3, CombatEffect.Target.SELF)])], [_weapon([enemy])])
	H._advance_to(ctx, 1.0)
	var e := _first(enemy, ctx)
	t.eq([e["side"], e["opp_stacks"], e["class"]], [1, 3, "fired"], "敌方的「对手」是我方：3 层，过")
	t.eq(G.check_all(enemy, ctx.trace)["bad"], 0, "敌方对上")


static func run_zero_and_exact(t: TestCase) -> void:
	t.begin("MOD-449 · 零门槛当 1 层；恰好达标放行、差一层不放；取反「不到 3 层」反过来")
	var bleed := _buff("bleed")
	var zero := _probe("bleed", 0)
	var ctx := _ctx([_opener([_apply(bleed, 1)]), _weapon([zero])])
	H._advance_to(ctx, 1.0)
	var r := _first(zero, ctx)
	t.eq([r["judge"]["need"], r["judge"]["zero_need"], r["class"], r["text_kind"]], [1, true, "fired", "has"], "零门槛 = 1 层，说明「若对手有」")
	zero = _probe("bleed", 0)
	ctx = _ctx([_weapon([zero])])
	H._advance_to(ctx, 1.0)
	t.eq(_first(zero, ctx)["class"], "cond_fail", "零门槛、0 层：不过（不是「总放行」）")
	var rows := []
	for have in [2, 3]:
		var at := _probe("bleed", 3)
		var below := _probe("bleed", 3, false, true)
		ctx = _ctx([_opener([_apply(bleed, have)]), _weapon([at]), _weapon([below])])
		H._advance_to(ctx, 1.0)
		var x := _first(at, ctx)
		var y := _first(below, ctx)
		rows.append([have, x["class"], y["class"], x["ok"] and y["ok"] and x["text_ok"] and y["text_ok"]])
	t.eq(rows, [[2, "cond_fail", "fired", true], [3, "fired", "cond_fail", true]], "2 层：至少 3 不过、不到 3 过；3 层反过来")


static func run_cleared(t: TestCase) -> void:
	t.begin("MOD-449 · 出手前 0.1 秒刚清空：按出手那一刻的 0 层判")
	var bleed := _buff("bleed")
	var has := _probe("bleed", 2)
	var none := _probe("bleed", 1, false, true)
	var ctx := _ctx([_opener([_apply(bleed, 2)]), H._rule(OnSchedule.new(), H._cooldown(0.9), [_clear("bleed")]), _weapon([has]), _weapon([none])])
	H._advance_to(ctx, 0.95)
	t.eq(ctx.sides[1].stacks_of(&"bleed"), 0, "0.9 秒已清空")
	H._advance_to(ctx, 1.0)
	var a := _first(has, ctx)
	var b := _first(none, ctx)
	t.eq([a["opp_stacks"], a["class"], b["class"]], [0, "cond_fail", "fired"], "「至少 2 层」不过、「没有」过")
	t.check(bool(a["ok"]) and bool(b["ok"]), "对上")


static func run_other_cost(t: TestCase) -> void:
	t.begin("MOD-449 · 条件过了、耐力不够：卡在耐力（other_fail），冷却照走；耐力在前：条件根本没被问到")
	var bleed := _buff("bleed")
	var p := _probe("bleed")
	var ctx := _ctx([_opener([_apply(bleed, 1)]), _weapon([p, _stamina(999.0)])])
	H._advance_to(ctx, 1.0)
	var r := _first(p, ctx)
	t.eq([r["actual"], r["class"], r["outcome"]["by"]], [true, "other_fail", "ResourceCost"], "条件过了，卡在耐力")
	t.eq(r["outcome"]["ready_at"], 2 * ONE, "冷却照走：下次 2 秒")
	t.eq(ctx.sides[1].stacks_of(&"bleed"), 1, "层数没动")
	var q := _probe("bleed")
	ctx = _ctx([_opener([_apply(bleed, 1)]), _weapon([_stamina(999.0), q])])
	H._advance_to(ctx, 1.0)
	r = _first(q, ctx)
	t.eq([r["reached"], r["judge"]["pass"], r["class"]], [false, true, "not_reached"], "耐力先没过，条件没问到（复算本可放行）")
	var f := _probe("bleed", 5)
	ctx = _ctx([_opener([_apply(bleed, 1)]), _weapon([f, _stamina(999.0)])])
	H._advance_to(ctx, 1.0)
	r = _first(f, ctx)
	t.eq([r["class"], r["outcome"]["ready_at"]], ["cond_fail", 2 * ONE], "条件先没过：卡在条件，冷却同样照走")


static func run_no_pay(t: TestCase) -> void:
	t.begin("MOD-449 · 条件本身不扣层；同一条里另有扣层消耗时，条件看的是扣之前的层数")
	var bleed := _buff("bleed")
	var p := _probe("bleed", 2)
	var ctx := _ctx([_opener([_apply(bleed, 2)]), _weapon([p])])
	H._advance_to(ctx, 1.0)
	var r := _first(p, ctx)
	t.eq([r["class"], r["paid"], r["before"], r["after"]], ["fired", true, [0, 2], [0, 2]], "条件付款前后都是 2 层")
	t.eq(ctx.sides[1].stacks_of(&"bleed"), 2, "打完仍 2 层")
	var q := _probe("bleed", 2)
	ctx = _ctx([_opener([_apply(bleed, 2)]), _weapon([_take("bleed", 2), q])])
	H._advance_to(ctx, 1.0)
	r = _first(q, ctx)
	t.eq([r["opp_stacks"], r["class"], r["before"], r["after"]], [2, "fired", [0, 0], [0, 0]], "先扣 2 层再付条件：条件按扣前 2 层判过，付它时已是 0")
	t.eq(ctx.sides[1].stacks_of(&"bleed"), 0, "层被扣层消耗拿走")
	t.eq(G.check_all(q, ctx.trace)["bad"], 0, "仍对上（条件付款本身不动层）")


static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-449 · 连续 4 秒：每次尝试都按当时层数判；两轮独立重放逐行一样")
	var out := []
	for k in 2:
		var bleed := _buff("bleed")
		var p := _probe("bleed", 2)
		var ctx := _ctx([_opener([_apply(bleed, 1)]), H._rule(OnSchedule.new(), H._cooldown(1.5), [_apply(bleed, 1)]), _weapon([p])])
		H._advance_to(ctx, 4.0)
		var c := G.check_all(p, ctx.trace)
		var seen := []
		for row in c["rows"]:
			seen.append([row["t"], row["opp_stacks"], row["class"]])
		out.append(seen)
		t.eq(c["bad"], 0, "第 %d 轮对上" % (k + 1))
	t.eq(out[0], out[1], "两轮一样")
	t.eq(out[0], [[ONE, 1, "cond_fail"], [2 * ONE, 2, "fired"], [3 * ONE, 3, "fired"], [4 * ONE, 3, "fired"]], "1 秒 1 层不过，1.5 秒后 2 层起过")


static func run_judge(t: TestCase) -> void:
	t.begin("MOD-449 · 独立复算表：对手不在场、取反、零门槛")
	t.eq(G.judge(&"bleed", false, 1, false, 0, 0, false)["why"], "no_side", "对手不在场")
	t.eq(G.judge(&"bleed", false, 1, true, 0, 0, false)["pass"], true, "对手不在场 + 取反 → 放行")
	t.eq(G.judge(&"bleed", true, -3, false, 1, 0)["need"], 1, "负门槛也当 1")
	t.eq(G.judge(&"", true, 1, true, 0, 0)["pass"], false, "空 ID 取反不放")
