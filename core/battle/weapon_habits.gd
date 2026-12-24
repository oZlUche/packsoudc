## 出手习惯（WEAPON-01，设计稿 docs/plans/2026-12-23-weapons-with-habits.md）。
##
## 数值都写在道具的规则和邻接里；这里放它们共用的部分：命中后推动点亮的邻居、找对手最快就绪的武器、
## 对手出手时缩短自己这次冷却、飞回来的那一下排在什么时刻，以及战报和提示上的句子。
class_name WeaponHabits
extends RefCounted

const EFFECT := "weapon_habit"
const PUSH := "push"
const DELAY := "delay"
const SMASH := "smash"
const WORN := "worn"
const RETURN := "return"
const HURRY := "hurry"
const ANSWER := "answer"     # RIDGE-BOSS-03：会答话的号
const LATER := "later"     # SCAV-MAKE-01：余下的那一份晚一点才到
## 规则状态里：这次冷却已经被对手的出手缩短了多少（定点）
const HURRIED := &"habit_hurried"


## 一条规则是不是按冷却自己出手的
static func on_cooldown(rt: RuleRuntime) -> bool:
	return rt.buff == null and rt.rule != null and rt.rule.trigger is OnSchedule and rt.rule.cadence is CooldownCadence


## 赶车鞭：打中之后，点亮的那几把下一次出手提前。推动不算出手，不会引出别的跟随；被停住的那件最早推到放开那一刻
static func after_hit(ctx: RuleContext) -> void:
	Gloves.on_hit(ctx)     # GLOVE-01 架鹰手套
	if ctx.owner.hurries_self:
		_hurry_self(ctx)
	push(ctx, int((ctx.owner.item_push.get(ctx.source_uid(), {}) as Dictionary).get("delta", 0)))


## 沙漏刃：打中之后，自己带着「命中就提前」的那几条提前
static func _hurry_self(ctx: RuleContext) -> void:
	for rt: RuleRuntime in ctx.owner.rules:
		if rt.source_uid == ctx.source_uid() and on_cooldown(rt) and not ctx.owner.stopped_uids.has(rt.source_uid):
			var step := StatMath.from_float((rt.rule.cadence as CooldownCadence).hurry_on_hit)
			if step > 0:
				_advance(ctx.battle, rt, step, int(ctx.owner.held.get(rt.source_uid, 0)))


## 本件点亮的那几把下一次出手提前 [param delta]（弹簧圆盾也走这里）
static func push(ctx: RuleContext, delta: int) -> void:
	var owner := ctx.owner
	var lit: Dictionary = owner.item_push.get(ctx.source_uid(), {})
	if lit.is_empty() or delta <= 0:
		return
	for uid: int in lit["uids"]:
		var moved := hasten(ctx, uid, delta)
		if moved > 0:
			_note(ctx.battle, owner.side, PUSH, ctx.source_uid(), {"target": uid, "fp": moved})


## 自己的 [param uid] 下一次出手提前 [param delta]，返回实际提前了多少（角琴也走这里）
static func hasten(ctx: RuleContext, uid: int, delta: int) -> int:
	var owner := ctx.owner
	var moved := 0
	for rt: RuleRuntime in owner.rules:
		if rt.source_uid == uid and on_cooldown(rt) and not owner.stopped_uids.has(uid):
			moved = maxi(moved, _advance(ctx.battle, rt, delta, int(owner.held.get(uid, 0))))
	return moved


## 把这条规则排定的下一次提前 [param delta]，最早 [param floor_at] 或此刻。返回实际提前了多少（定点）
static func _advance(ctx: BattleContext, rt: RuleRuntime, delta: int, floor_at: int = 0) -> int:
	if not rt.state.has(CooldownCadence.READY_AT):
		return 0
	var before := int(rt.state[CooldownCadence.READY_AT])
	var ready := ctx.schedule.advance_time(rt, delta, maxi(ctx.now, mini(before, floor_at)))
	if ready < 0:
		return 0
	rt.state[CooldownCadence.READY_AT] = ready
	return maxi(0, before - ready)


## 抛网：对手最快就绪的那把武器推迟 [param delta]，已走的冷却不清。
## [param every] > 0（钩绳箭）：同一件隔这么久才会再被这样推迟；最快的那件还没到时候就什么也不做
static func delay_fastest(ctx: RuleContext, delta: int, every: int = 0) -> void:
	var foe := ctx.opponent()
	if foe == null or foe.dead or delta <= 0:
		return
	var best := soonest(foe)
	if best == null:
		return
	if every > 0:
		if foe.hooked_at.has(best.source_uid) and ctx.battle.now - int(foe.hooked_at[best.source_uid]) < every:
			return
		foe.hooked_at[best.source_uid] = ctx.battle.now
	ctx.battle.schedule.delay_item(foe.side, best.source_uid, delta)
	_note(ctx.battle, ctx.owner.side, DELAY, ctx.source_uid(), {"target": best.source_uid, "fp": delta})


## [param foe] 最快就绪的那把武器的规则；没有 = null
static func soonest(foe: CombatantRuntime) -> RuleRuntime:
	var best: RuleRuntime = null
	var at := 0
	for rt: RuleRuntime in foe.rules:
		if not on_cooldown(rt) or foe.stopped_uids.has(rt.source_uid) or not strikes(foe, rt) or not rt.state.has(CooldownCadence.READY_AT):
			continue
		var t := int(rt.state[CooldownCadence.READY_AT])
		if best == null or t < at or (t == at and rt.order < best.order):
			best = rt
			at = t
	return best


## 这条规则出手算不算「武器出手」：带武器标签的道具，或者魔兽身上的器官，而且这一下会打人
static func strikes(who: CombatantRuntime, rt: RuleRuntime) -> bool:
	if rt.source_uid == 0 or rt.buff != null or rt.rule == null:
		return false
	var tags := who.tags_of(rt.source_uid)
	if not tags.has(&"weapon") and not tags.has(&"beast_part"):
		return false
	return rt.rule.effects.any(func(e: Variant) -> bool: return e is DealDamage and (e as DealDamage).target != CombatEffect.Target.SELF)


## 拦路长枪：[param shooter] 的武器出了一次手，另一方带这个习惯的武器这次冷却缩短
static func on_strike(ctx: BattleContext, shooter: CombatantRuntime, fired: RuleRuntime) -> void:
	var other := ctx.opponent_of(shooter)
	if other == null or other.dead or not other.hurries or not strikes(shooter, fired):
		return
	for rt: RuleRuntime in other.rules:
		if not on_cooldown(rt) or other.stopped_uids.has(rt.source_uid):
			continue
		var step := StatMath.from_float((rt.rule.cadence as CooldownCadence).hurry_on_foe)
		if step > 0:
			var moved := _advance(ctx, rt, step, int(other.held.get(rt.source_uid, 0)))
			if moved > 0:
				rt.state[HURRIED] = int(rt.state.get(HURRIED, 0)) + moved


## 这条规则出手了：这次冷却被缩短过，就在战报里写一共早了多少
static func on_fired(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime) -> void:
	if not owner.hurries or not rt.state.has(HURRIED):
		return
	var fp := int(rt.state[HURRIED])
	rt.state.erase(HURRIED)
	_note(ctx, owner.side, HURRY, rt.source_uid, {"fp": fp})


#region 飞回来的那一下
static func send_back(ctx: RuleContext, delay: int, percent: int, phase: String = RETURN, amps: Array[DamageAmp] = []) -> void:
	var back := RuleContext.create(ctx.battle, ctx.owner, ctx.runtime)
	back.amps = amps
	back.kind = RuleEngine.KIND_EXTRA
	back.parent = ctx.parent
	back.root = ctx.root
	back.fire_seq = ctx.fire_seq
	ctx.battle.flying_back.append({"due": ctx.battle.now + delay, "ctx": back, "mult": StatMath.from_percent(percent), "phase": phase})


## 会答话的号：过 [param delay] 再打一下，量是现成的（[param amount]），照常过对手的格挡、护甲
static func answer(ctx: RuleContext, delay: int, amount: int, type: StringName) -> void:
	if amount <= 0:
		return
	var later := RuleContext.create(ctx.battle, ctx.owner, ctx.runtime)
	later.fire_seq = ctx.fire_seq
	later.root = ctx.root
	ctx.battle.flying_back.append({"due": ctx.battle.now + delay, "ctx": later, "amount": amount, "type": type, "phase": ANSWER})


static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for row in ctx.flying_back:
		if best < 0 or int(row["due"]) < best:
			best = int(row["due"])
	return best


## 到点的按扔出去的先后结算：算同一把武器命中，不付耐力，不再飞第二次
static func resolve_due(ctx: BattleContext) -> void:
	var due := ctx.flying_back.filter(func(r: Dictionary) -> bool: return int(r["due"]) <= ctx.now)
	if due.is_empty():
		return
	ctx.flying_back.assign(ctx.flying_back.filter(func(r: Dictionary) -> bool: return int(r["due"]) > ctx.now))
	for row: Dictionary in due:
		var rc := row["ctx"] as RuleContext
		var foe := rc.opponent()
		if not rc.owner.is_alive() or foe == null or not foe.is_alive():
			return
		if row.has("amount"):
			_note(ctx, rc.owner.side, ANSWER, rc.source_uid(), {})
			DamageResolver.deal(ctx, foe, int(row["amount"]), row["type"], rc.owner.side, rc.source_uid(), DamagePacket.Route.ATTACK)
			ctx.drain()
			continue
		var hit: DealDamage = null
		for e in rc.runtime.rule.effects:
			if e is DealDamage:
				hit = e as DealDamage
				break
		if hit == null:
			continue
		if rc.fire_seq >= 0:
			ctx.push_cause(rc.fire_seq, rc.root if rc.root >= 0 else rc.fire_seq)
		_note(ctx, rc.owner.side, String(row["phase"]), rc.source_uid(), {})
		if hit.deal(rc, hit.damage_type, 0, int(row["mult"])):
			after_hit(rc)
		if rc.fire_seq >= 0:
			ctx.pop_cause()
		ctx.drain()
#endregion


static func note(ctx: RuleContext, phase: String, more: Dictionary = {}) -> void:
	_note(ctx.battle, ctx.owner.side, phase, ctx.source_uid(), more)


static func _note(ctx: BattleContext, side: int, phase: String, uid: int, more: Dictionary) -> void:
	var row := {"effect": EFFECT, "phase": phase, "uid": uid}
	row.merge(more)
	ctx.emit(BattleEvent.EFFECT_RESOLVED, side, row)


## 战报里的一句；[param item] 是这把武器，[param target] 是被推动 / 被推迟的那把
static func message(e: BattleEvent, item: String, target: String) -> String:
	var secs := TextTemplate.num(snappedf(StatMath.to_float(e.get_int(&"fp")), 0.01))
	match String(e.payload.get("phase", "")):
		PUSH:
			return UiText.t("log.habit_push") % [item, target, secs]
		DELAY:
			return UiText.t("log.habit_delay") % [item, target, secs]
		SMASH:
			return UiText.t("log.habit_smash") % item
		WORN:
			return UiText.t("log.habit_worn") % [item, TextTemplate.num(StatMath.to_float(e.get_int(&"fp")))]
		RETURN:
			return UiText.t("log.habit_return") % item
		ANSWER:
			return UiText.t("log.habit_answer") % item
		LATER:
			return UiText.t("log.habit_later") % item
		HURRY:
			return UiText.t("log.habit_hurry") % [item, secs]
	return ""


## 悬浮窗里写在伤害下面的习惯（推动邻居的那句在增益行，见 [AdjacencyText]）
static func lines(rule: AbilityRule, stats: StatSet) -> Array[String]:
	var out: Array[String] = []
	if rule == null:
		return out
	for e in rule.effects:
		if e is CycleDamage:
			out.append((e as CycleDamage).habit_line(stats))
		elif e is WearDamage:
			out.append((e as WearDamage).habit_line())
		elif e is DelayFoeWeapon or e is ReturnHit or e is ThrowOut:
			out.append((e as CombatEffect).describe())
	var cd := rule.cadence as CooldownCadence
	if cd != null and cd.hurry_on_foe > 0.0:
		out.append(UiText.t("tip.habit_hurry") % TextTemplate.num(cd.hurry_on_foe))
	return out
