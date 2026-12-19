## MOD-451：并列出手的父事件与根事件还原。己方两件开战即出手（A、B，同刻、都由开战这一条带起）、两件按冷却同刻自主出手（C、D），
## 对手受伤前同步出手一次（F，嵌在 A / B / C / D 的伤害结算里）、按冷却打回来，己方有生命回复（不在任何出手里的回复事件）。
## 不看元数据，只按事件自身的载荷认「这条是谁的」：伤害看 uid、状态看是哪个记号、回复看原因；再和
## [member BattleContext.event_meta] / [method BattleContext.parent_chain] / [method BattleContext.root_of] 还原出来的父链与根对照。
## 另测缺元数据、负序号、追踪明细开关不改事件。不复做调用选件
class_name Mod451AncestryCheck
extends RefCounted

const SEED := 451
const A := 11
const B := 12
const C := 13
const D := 14
const F := 21
## 状态记号 → 施加它的那件
const MARKS := {"mark_a": A, "mark_b": B, "mark_c": C, "mark_d": D, "mark_f": F}
const SECONDS := 2.5


static func _mark(id: String) -> BuffDef:
	var b := BuffDef.new()
	b.id = StringName(id)
	b.display_name = id
	b.stackable = true
	return b


static func _hit(amount: float) -> DealDamage:
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = amount
	e.damage_type = DamageTypes.PHYSICAL
	return e


static func _give(id: String, target: int) -> ApplyStatus:
	var e := ApplyStatus.new()
	e.buff = _mark(id)
	e.target = target as CombatEffect.Target
	e.stacks = 1
	return e


static func _rule(trigger: Trigger, cadence: Cadence, effects: Array) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trigger
	r.cadence = cadence
	for e in effects:
		r.effects.append(e)
	return r


static func _every(sec: float) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var cd := CooldownCadence.new()
	cd.seconds = sec
	r.cadence = cd
	return r


static func _item(uid: int, rules: Array) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("mod451_%d" % uid)
	it.stats = StatSet.new()
	for r in rules:
		it.rules.append(r)
	return it


## 己方：A 开战打 3、给对手记号 a、再打 4；B 开战打 5、给记号 b；C、D 每 1 秒各打 2、给记号 c / d。每秒回 2 点生命
static func mine() -> CombatantSpec:
	var s := CombatantSpec.new()
	s.max_hp = StatMath.from_float(200.0)
	s.baseline = StatSet.new()
	s.baseline.set_base(BattleStats.REGEN_HP, StatMath.from_float(2.0))
	var O := CombatEffect.Target.OPPONENT
	s.add(_item(A, [_rule(OnBattleStart.new(), Always.new(), [_hit(3.0), _give("mark_a", O), _hit(4.0)])]))
	s.add(_item(B, [_rule(OnBattleStart.new(), Always.new(), [_hit(5.0), _give("mark_b", O)])]))
	for pair in [[C, "mark_c"], [D, "mark_d"]]:
		var r := _every(1.0)
		r.effects.append(_hit(2.0))
		r.effects.append(_give(pair[1], O))
		s.add(_item(pair[0], [r]))
	return s


## 对手：受伤前给自己记号 f（同步，嵌在打它的那一下里）；每 1.5 秒打回来 6
static func foe() -> CombatantSpec:
	var s := CombatantSpec.new()
	s.max_hp = StatMath.from_float(1000.0)
	var before := OnBeforeDamage.new()
	before.direction = DamageTrigger.Direction.TAKEN
	var back := _every(1.5)
	back.effects.append(_hit(6.0))
	s.add(_item(F, [_rule(before, Always.new(), [_give("mark_f", CombatEffect.Target.SELF)]), back]))
	return s


## 打一场（[param trace] 开追踪明细），返回上下文
static func fight(trace: bool = false) -> BattleContext:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var ctx := BattleContext.create(CombatantRuntime.from_spec(mine(), 0), CombatantRuntime.from_spec(foe(), 1), rng)
	if trace:
		ctx.trace = BattleTrace.new()
	BattleSim.run_context(ctx, SECONDS)
	return ctx


## 只看载荷认主：伤害 → uid；记号状态 → 施加它的那件；回复 → -2（不属于任何出手）；其余 -1（不判）
static func owner_of(e: BattleEvent) -> int:
	if e.name == BattleEvent.DAMAGE:
		return e.get_int(&"uid")
	if e.name == BattleEvent.STATUS_STACKED:
		return int(MARKS.get(String(e.payload.get("buff", "")), -1))
	if e.name == BattleEvent.RESOURCE_CHANGED and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_REGEN):
		return -2
	return -1


## 独立走父链（不调 parent_chain）：[seq…]，第一项是它自己；没有元数据就停；防环
static func walk(meta: Dictionary, seq: int) -> Array:
	var out: Array = []
	var at := seq
	var seen := {}
	while at >= 0 and not seen.has(at):
		seen[at] = true
		out.append(at)
		at = int((meta.get(at, {}) as Dictionary).get("parent", -1))
	return out


## 链上第一个出手事件的 uid（没有 = -1）
static func first_fire(meta: Dictionary, chain: Array) -> int:
	for s in chain:
		var m: Dictionary = meta.get(s, {})
		if String(m.get("name", "")) == String(BattleEvent.ITEM_FIRED):
			return int(m.get("uid", -1))
	return -1


## 逐条对照。每行 {seq, at, name, owner, fire, fires, root, chain_same, cross, own_ok}：
## fire = 链上第一个出手的件；fires = 链上全部出手的件；root = root_of；chain_same = parent_chain 与独立走的一致
static func rows(ctx: BattleContext) -> Array:
	var out: Array = []
	var start := -1
	for e in ctx.log:
		if e.name == BattleEvent.BATTLE_START:
			start = e.seq
	for e in ctx.log:
		var who := owner_of(e)
		if who == -1:
			continue
		var chain := walk(ctx.event_meta, e.seq)
		var pc: Array = ctx.parent_chain(e.seq).map(func(r: Dictionary) -> int: return int(r.seq))
		var fires: Array = []
		for s in chain:
			var m: Dictionary = ctx.event_meta.get(s, {})
			if String(m.get("name", "")) == String(BattleEvent.ITEM_FIRED):
				fires.append(int(m.get("uid", -1)))
		var fire := first_fire(ctx.event_meta, chain)
		var root := ctx.root_of(e.seq)
		var row := {"seq": e.seq, "at": StatMath.to_float(e.time), "name": String(e.name), "owner": who, "fire": fire, "fires": fires,
			"root": root, "root_name": String((ctx.event_meta.get(root, {}) as Dictionary).get("name", "")), "last": chain.back() if not chain.is_empty() else -1,
			"chain_same": pc == chain, "start": start}
		# 期望：回复不在任何出手里（没有元数据、根是自己）；其余链上第一个出手就是它的主人，链上不出现同刻别的己方件
		if who == -2:
			row.own_ok = not ctx.event_meta.has(e.seq) and root == e.seq and fires.is_empty()
		else:
			row.own_ok = fire == who
		row.cross = fires.any(func(u: int) -> bool: return u != who and u != F and who != F) or (who == F and fires.size() > 1)
		out.append(row)
	return out


## 外层出手的连续性：同一次出手（同一个出手事件）下按序号排的伤害与状态，A 的两下伤害夹着嵌套的 F，两下都挂在同一个 A 出手下
static func outer_after_nested(ctx: BattleContext) -> Dictionary:
	var a_fire := -1
	var a_hits: Array = []
	var f_between := 0
	for r in rows(ctx):
		if r.owner == A and r.name == String(BattleEvent.DAMAGE):
			a_hits.append(r)
	if a_hits.size() < 2:
		return {"ok": false, "why": "A 不到两下"}
	a_fire = int((ctx.event_meta.get(a_hits[0].seq, {}) as Dictionary).get("parent", -1))
	for r in rows(ctx):
		if r.owner == F and r.seq > a_hits[0].seq and r.seq < a_hits[1].seq:
			f_between += 1
	var parent2 := int((ctx.event_meta.get(a_hits[1].seq, {}) as Dictionary).get("parent", -1))
	return {"ok": parent2 == a_fire and f_between > 0, "a_fire": a_fire, "parents": [a_fire, parent2], "f_between": f_between,
		"seqs": [a_hits[0].seq, a_hits[1].seq]}


## 缺元数据：把 [param drop] 这些序号的元数据去掉后（副本上，完了还原），[param seq] 的父链与根
static func without(ctx: BattleContext, drop: Array, seq: int) -> Dictionary:
	var keep := ctx.event_meta
	var cut := keep.duplicate(true)
	for s in drop:
		cut.erase(s)
	ctx.event_meta = cut
	var res := {"chain": ctx.parent_chain(seq), "root": ctx.root_of(seq), "walk": walk(cut, seq)}
	ctx.event_meta = keep
	return res


## 追踪明细开 / 关两场：事件序号总数、回放日志的名字与序号、元数据都一样
static func trace_same() -> Dictionary:
	var off := fight(false)
	var on := fight(true)
	var names := func(ctx: BattleContext) -> Array: return ctx.log.map(func(e: BattleEvent) -> Array: return [e.seq, String(e.name), e.side])
	return {"seq": [off.event_seq, on.event_seq], "log": [off.log.size(), on.log.size()], "same_log": names.call(off) == names.call(on),
		"same_meta": off.event_meta == on.event_meta, "traced": on.trace.entries.size()}
