## P07-L1-18 A2：01S1 抢先一步的「首次自主出手提前 1.5 秒」。挂在安德烈乌斯自己身上，只听开战一次：
## 己方自主定时攻击里最先就绪的那一条（物品带来、按冷却出手、会造成伤害、没被停用；同刻取先排的）就绪时间提前 1.5 秒，
## 最早到开战那一刻。只动这一次：时间轮里那一条挪到新时刻，其余原时刻、原次序；之后的间隔不变。不掷骰、不付费。
class_name P07AndreusTenRush
extends CombatEffect

const C := preload("res://core/run/faith/p07_andreus_combos.gd")

const LED := "ten_rush"


static func rule_for() -> AbilityRule:
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(P07AndreusTenRush.new())
	return rule


## 提前多少（战斗时间单位）
static func early() -> int:
	return StatMath.from_float(float(C.RUSH_EARLY) / 10.0)


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	if e == null or ctx.owner == null or e.name != BattleEvent.BATTLE_START:
		return
	var st := ctx.state()
	if st.has(LED):
		return
	var best: RuleRuntime = null
	for r in ctx.owner.rules:
		var rt := r as RuleRuntime
		if not P07AndreusTenInsight._timed_weapon(ctx.owner, rt):
			continue
		if best == null or int(rt.state[CooldownCadence.READY_AT]) < int(best.state[CooldownCadence.READY_AT]):
			best = rt
	if best == null:
		st[LED] = {}
		ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": P07AndreusTenText.KEY, "act": P07AndreusTenText.A_RUSH, "uid": 0})
		return
	var from_t := int(best.state[CooldownCadence.READY_AT])
	var to_t := maxi(ctx.battle.now, from_t - early())
	best.state[CooldownCadence.READY_AT] = to_t
	P07AndreusTenInsight.move_entry(ctx.battle, best, to_t)
	st[LED] = {"uid": best.source_uid, "from": from_t, "to": to_t}
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side,
		{"effect": P07AndreusTenText.KEY, "act": P07AndreusTenText.A_RUSH, "uid": best.source_uid, "from": from_t, "to": to_t})
