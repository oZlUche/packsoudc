## P07-L1-18 A1：洞察让敌方首动推迟。挂在敌方自己身上的一条规则，只听开战（[constant BattleEvent.BATTLE_START]）一次：
## 敌方每条自主定时攻击（物品带来、自己按冷却出手、会造成伤害、没被停用）第一次出手的就绪时间晚 0.4 秒 × 层数。
## 只动这一次：时间轮里它那一条挪到新时刻，其余条目原时刻、原次序放回；出手后的冷却、之后每一次、开场触发、持续和强制事件都不变。
## 从不掷骰、不付费、不自己出手。
class_name P07AndreusTenInsight
extends CombatEffect

const C := preload("res://core/run/faith/p07_andreus_combos.gd")

## 洞察层数（1～5）
@export var layers: int = 0
## 每层晚几个十分之一秒（ANDREUS-02 洞若观火每份 +1）
@export var step: int = C.INSIGHT_STEP

## 记在规则状态里：推迟过哪些 {uid: [原时刻, 新时刻]}
const LED := "ten_insight"


static func rule_for(n: int, per: int = C.INSIGHT_STEP) -> AbilityRule:
	if n <= 0:
		return null
	var fx := P07AndreusTenInsight.new()
	fx.layers = clampi(n, 1, C.INSIGHT_MAX)
	fx.step = per
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


## 一次推迟多少（战斗时间单位）
static func delay_of(n: int, per: int = C.INSIGHT_STEP) -> int:
	return StatMath.from_float(float(per * clampi(n, 0, C.INSIGHT_MAX)) / 10.0)


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	if e == null or ctx.owner == null or e.name != BattleEvent.BATTLE_START:
		return
	var st := ctx.state()
	if st.has(LED):
		return
	var moved := {}
	st[LED] = moved
	var add := delay_of(layers, step)
	for r in ctx.owner.rules:
		var rt := r as RuleRuntime
		if not _timed_weapon(ctx.owner, rt):
			continue
		var from_t := int(rt.state[CooldownCadence.READY_AT])
		var to_t := from_t + add
		rt.state[CooldownCadence.READY_AT] = to_t
		move_entry(ctx.battle, rt, to_t)
		moved[rt.source_uid] = [from_t, to_t]
	if not moved.is_empty():
		ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side,
			{"effect": P07AndreusTenText.KEY, "act": P07AndreusTenText.A_INSIGHT, "layers": layers, "n": moved.size(), "delay": add})


## 自主定时的攻击：物品带来、自己驱动、按冷却就绪、会造成伤害、不是增益带来的、没被停用
static func _timed_weapon(who: CombatantRuntime, rt: RuleRuntime) -> bool:
	if rt == null or rt.buff != null or rt.rule == null or rt.rule.trigger == null or not rt.rule.trigger.is_self_driven():
		return false
	if rt.source_uid == 0 or who.stopped_uids.has(rt.source_uid) or not (rt.rule.cadence is CooldownCadence):
		return false
	if not rt.state.has(CooldownCadence.READY_AT):
		return false
	for fx in rt.rule.effects:
		if fx is DealDamage:
			return true
	return false


## 把 [param rt] 在时间轮里的那一条放到 [param t]；别的条目原时刻、原次序放回
static func move_entry(battle: BattleContext, rt: RuleRuntime, t: int) -> void:
	var keep: Array = []
	while not battle.schedule.is_empty():
		var entry: Array = battle.schedule.pop()
		if entry[ScheduleHeap.RULE] != rt:
			keep.append(entry)
	for entry in keep:
		battle.schedule.push(int(entry[ScheduleHeap.T]), entry[ScheduleHeap.RULE] as RuleRuntime)
	battle.schedule.push(maxi(t, battle.now), rt)
