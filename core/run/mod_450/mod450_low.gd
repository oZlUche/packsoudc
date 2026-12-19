## MOD-450：低生命增伤读取的时点与归属。
## 原 LowHpEmpower.apply 只在受伤前阶段改正在结算的包：读规则主人（施加方）此刻的当前生命 cur 与上限 max(1, 上限)，
## cur × 100 < 上限 × hp_percent（严格低于）时包上百分比 + percent%；percent 为 0 或没有正在结算的包时什么也不做。
## 这里用通用双方（无甲、无格挡；直接造攻击途径的包交原 resolve，不经暴击），双方各一件同样的「本方施加的受伤前」低生命增伤规则，
## 逐包读包上百分比、实扣与生命，和按施加方当时生命独立算出的增量对照。只读，不改宿主。
class_name Mod450Low
extends RefCounted

const RAW := 20
const MAX := 100
const GATE := 30      # hp_percent
const BONUS := 10     # percent
const ONE := StatMath.ONE


# ---------------------------------------------------------------- 构造

static func effect(gate: int = GATE, bonus: int = BONUS) -> LowHpEmpower:
	var e := LowHpEmpower.new()
	e.hp_percent = gate
	e.percent = bonus
	return e


static func rule(gate: int = GATE, bonus: int = BONUS) -> AbilityRule:
	var t := OnBeforeDamage.new()
	t.direction = DamageTrigger.Direction.DEALT
	var r := AbilityRule.new()
	r.trigger = t
	r.cadence = Always.new()
	r.effects = [effect(gate, bonus)] as Array[CombatEffect]
	return r


static func _spec(id: String, gate: int, bonus: int) -> Dictionary:
	var def := ItemDef.new()
	def.id = StringName(id)
	def.shape = ItemShape.new()
	var prof := CombatProfile.new()
	prof.base_stats = {"crit_chance": 0.0}
	prof.rules = [rule(gate, bonus)] as Array[AbilityRule]
	def.combat = prof
	var board := GridInventory.new(Vector2i(1, 1), 0, false)
	var inst := ItemInstance.create(def)
	board.place(inst, Vector2i.ZERO, 0)
	var inp := CompileInput.new()
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": float(MAX), "max_stamina": 20.0, "regen_stamina": 0.0}
	inp.baseline = b
	return {"spec": BattleCompiler.compile(board, inp), "uid": inst.uid}


## 双方各一件同样的规则；生命按定点单位设
static func context(hp0: int, hp1: int, gate: int = GATE, bonus: int = BONUS) -> Dictionary:
	var a := _spec("mod450_a", gate, bonus)
	var b := _spec("mod450_b", gate, bonus)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a["spec"], 0), CombatantRuntime.from_spec(b["spec"], 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	set_hp(ctx.sides[0], hp0)
	set_hp(ctx.sides[1], hp1)
	ctx.trace = BattleTrace.new()
	return {"ctx": ctx, "uids": [int(a["uid"]), int(b["uid"])]}


static func set_hp(who: CombatantRuntime, fp: int) -> void:
	var now := who.resources.current(BattleStats.RES_HP)
	who.resources.change(BattleStats.RES_HP, fp - now, BattleEvent.REASON_DAMAGE if fp < now else BattleEvent.REASON_HEAL)


static func hp(ctx: BattleContext, side: int) -> int:
	return (ctx.sides[side] as CombatantRuntime).resources.current(BattleStats.RES_HP)


static func mx(ctx: BattleContext, side: int) -> int:
	return (ctx.sides[side] as CombatantRuntime).resources.maximum(BattleStats.RES_HP)


# ---------------------------------------------------------------- 一包

## [param from] 打 [param to]（可同一方）一包 RAW 点物理攻击；读包上百分比、实扣、谁的规则出手
static func hit(made: Dictionary, from: int, to: int, raw: int = RAW) -> Dictionary:
	var ctx: BattleContext = made["ctx"]
	var victim := ctx.sides[to] as CombatantRuntime
	var before := [hp(ctx, 0), hp(ctx, 1)]
	var maxes := [mx(ctx, 0), mx(ctx, 1)]
	var mark := ctx.trace.entries.size()
	var p := DamagePacket.create(DamageTypes.PHYSICAL, raw * ONE, victim, from, int(made["uids"][from]), DamagePacket.Route.ATTACK)
	DamageResolver.resolve(ctx, p)
	var fired: Array = []
	for k in range(mark, ctx.trace.entries.size()):
		var en: Dictionary = ctx.trace.entries[k]
		if String(en["kind"]) == BattleTrace.RULE_FIRE:
			fired.append(int(en["side"]))
	return {"from": from, "to": to, "before": before, "max": maxes, "raw": p.raw, "percent": p.percent, "final": p.final,
		"taken": before[to] - hp(ctx, to), "fired": fired, "packet": p}


# ---------------------------------------------------------------- 独立推算

static func _mul(a: int, b: int) -> int:
	var p := a * b
	@warning_ignore("integer_division")
	return (p + ONE / 2) / ONE if p >= 0 else -((-p + ONE / 2) / ONE)


## 卡面口径：只看施加方（from）此刻生命；严格低于门槛加 bonus%；实扣 = min(原量 ×(1 + 增量), 受击方此刻生命)
static func expect(from_hp: int, from_max: int, to_hp: int, raw: int = RAW, gate: int = GATE, bonus: int = BONUS) -> Dictionary:
	var low := bonus != 0 and from_hp * 100 < maxi(1, from_max) * gate
	@warning_ignore("integer_division")
	var pct := bonus * ONE / 100 if low else 0
	var amount := _mul(raw * ONE, ONE + pct) if pct != 0 else raw * ONE
	return {"low": low, "percent": pct, "final": amount, "taken": mini(amount, to_hp)}


static func _ok(got: Dictionary, want: Dictionary) -> bool:
	return got["percent"] == want["percent"] and got["final"] == want["final"] and got["taken"] == want["taken"] and int(got["raw"]) == RAW * ONE


static func _clean(got: Dictionary) -> Dictionary:
	var g := got.duplicate()
	g.erase("packet")
	return g


## 单包：施加方 / 承受方各自生命（定点）
## [param fires] 假 = 原「本方施加」不认打自己的包（受击方是自己就不算施加），规则不出手，按增量 0 推算
static func one(name: String, hp0: int, hp1: int, from: int = 0, to: int = 1, gate: int = GATE, bonus: int = BONUS, fires: bool = true) -> Dictionary:
	var made := context(hp0, hp1, gate, bonus)
	var got := hit(made, from, to)
	var want := expect(int(got["before"][from]), int(got["max"][from]), int(got["before"][to]), RAW, gate, bonus if fires else 0)
	return {"name": name, "got": _clean(got), "want": want, "ok": _ok(got, want) and (got["fired"] as Array) == ([from] if fires else [])}


static func cases() -> Array:
	var out: Array = []
	out.append(one("施加方低（20）承受方高（80）", 20 * ONE, 80 * ONE))
	out.append(one("施加方高（80）承受方低（10）", 80 * ONE, 10 * ONE))
	out.append(one("反向：低的一方（1 号 20）打高的（0 号 80）", 80 * ONE, 20 * ONE, 1, 0))
	out.append(one("恰在门槛 30", 30 * ONE, 80 * ONE))
	out.append(one("门槛下一个最小单位 30 − 1", 30 * ONE - 1, 80 * ONE))
	out.append(one("门槛上一个最小单位 30 + 1", 30 * ONE + 1, 80 * ONE))
	out.append(one("打自己（25）：本方施加不认打自己的包，规则不出手", 25 * ONE, 80 * ONE, 0, 0, GATE, BONUS, false))
	out.append(one("增量 0：跳过", 10 * ONE, 80 * ONE, 0, 1, GATE, 0))
	out.append(one("门槛 100：满血不算（100 不严格低于 100）", 100 * ONE, 80 * ONE, 0, 1, 100, BONUS))
	out.append(one("门槛 100：差一个最小单位", 100 * ONE - 1, 80 * ONE, 0, 1, 100, BONUS))
	out.append(one("承受方生命不够：实扣截到 5", 10 * ONE, 5 * ONE))
	return out


# ---------------------------------------------------------------- 时点：上限改变、治疗跨门槛、连续两包

## 上限改变：原 set_max 上调时当前值同量加，下调时按新上限截。独立按此规则改生命再推算
static func _set_max_model(cur: int, old_max: int, new_max: int) -> int:
	if new_max > old_max:
		return mini(cur + new_max - old_max, new_max)
	return mini(cur, new_max)


static func max_change(name: String, cur: int, new_max: int) -> Dictionary:
	var made := context(cur, 80 * ONE)
	var ctx: BattleContext = made["ctx"]
	var first := hit(made, 0, 1)
	var want1 := expect(cur, MAX * ONE, 80 * ONE)
	(ctx.sides[0] as CombatantRuntime).resources.set_max(BattleStats.RES_HP, new_max)
	var cur2 := _set_max_model(cur, MAX * ONE, new_max)
	var second := hit(made, 0, 1)
	var want2 := expect(cur2, new_max, 80 * ONE - int(want1["taken"]))
	return {"name": name, "first": _clean(first), "second": _clean(second), "want": [want1, want2], "model_after": cur2,
		"ok": _ok(first, want1) and _ok(second, want2) and int(second["before"][0]) == cur2 and int(second["max"][0]) == new_max}


## 治疗跨回门槛：25 → 打一包（加）→ 治疗 10 → 35 → 再打一包（不加）
static func heal_cross() -> Dictionary:
	var made := context(25 * ONE, 80 * ONE)
	var ctx: BattleContext = made["ctx"]
	var a := hit(made, 0, 1)
	(ctx.sides[0] as CombatantRuntime).resources.change(BattleStats.RES_HP, 10 * ONE, BattleEvent.REASON_HEAL)
	var b := hit(made, 0, 1)
	var wa := expect(25 * ONE, MAX * ONE, 80 * ONE)
	var wb := expect(35 * ONE, MAX * ONE, 80 * ONE - int(wa["taken"]))
	return {"a": _clean(a), "b": _clean(b), "want": [wa, wb], "ok": _ok(a, wa) and _ok(b, wb)}


## 连续两包：施加方 35（不加）先打一包；对手回打 10 把施加方打到 25（对手高，不加）；施加方再打一包（加）。
## 第二包不带第一包的百分比；回打那一包只有对手的规则出手
static func two_packets() -> Dictionary:
	var made := context(35 * ONE, 80 * ONE)
	var a := hit(made, 0, 1)
	var back := hit(made, 1, 0, 10)
	var b := hit(made, 0, 1)
	var wa := expect(35 * ONE, MAX * ONE, 80 * ONE)
	var wback := expect(80 * ONE - int(wa["taken"]), MAX * ONE, 35 * ONE, 10)
	var wb := expect(25 * ONE, MAX * ONE, 80 * ONE - int(wa["taken"]))
	var pa: DamagePacket = a["packet"]
	var ok: bool = _ok(a, wa) and back["percent"] == wback["percent"] and back["taken"] == 10 * ONE and (back["fired"] as Array) == [1] \
		and _ok(b, wb) and pa.percent == 0
	return {"a": _clean(a), "back": _clean(back), "b": _clean(b), "want": [wa, wback, wb], "a_percent_after": pa.percent, "ok": ok}


## 包外调用：没有正在结算的包时原效果什么也不改；结算完再调，旧包的百分比不变
static func outside() -> Dictionary:
	var made := context(10 * ONE, 80 * ONE)
	var ctx: BattleContext = made["ctx"]
	var owner := ctx.sides[0] as CombatantRuntime
	var rc := RuleContext.create(ctx, owner, RuleRuntime.create(rule(), int(made["uids"][0]), null, 0))
	var no_packet := ctx.current_damage() == null
	effect().apply(rc)
	var first := hit(made, 0, 1)
	var p: DamagePacket = first["packet"]
	var pct := p.percent
	effect().apply(rc)
	var want := expect(10 * ONE, MAX * ONE, 80 * ONE)
	return {"no_packet_before": no_packet, "first": _clean(first), "percent_after_late_call": p.percent,
		"ok": no_packet and _ok(first, want) and p.percent == pct and ctx.current_damage() == null}


static func run_all() -> Dictionary:
	return {
		"cases": cases(),
		"max": [max_change("上限下调：25/100 → 上限 80（25/80 不再低于 30%）", 25 * ONE, 80 * ONE),
			max_change("上限上调：20/100 → 上限 200（当前同量加到 120）", 20 * ONE, 200 * ONE),
			max_change("上限上调仍低：10/100 → 上限 110（20/110）", 10 * ONE, 110 * ONE)],
		"heal": heal_cross(),
		"two": two_packets(),
		"outside": outside(),
	}


## 开关关 / 非布尔：只停明细
static func look(cfg: Mod450Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return run_all()
