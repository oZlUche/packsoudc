## WEAPON-01（石连枷）：一轮几下，每下按 [member step_percents] 里的百分数打。轮到第几下跨目标保留，一场打完清零
class_name CycleDamage
extends DealDamage

const STEP := &"cycle_step"

## 一轮里每一下是自己伤害的百分之几
@export var step_percents: Array[int] = [100]


func apply(ctx: RuleContext) -> void:
	var st := ctx.state()
	# 空心环的第二次结算复制的是刚才那一下，不往下轮
	var step := int(st.get(STEP, -1)) if ctx.battle.echoing > 0 else int(st.get(STEP, -1)) + 1
	step = maxi(0, step) % step_percents.size()
	st[STEP] = step
	var pct := step_percents[step]
	if pct > 100:
		WeaponHabits.note(ctx, WeaponHabits.SMASH)
	ctx.landed = deal(ctx, damage_type, primed(ctx), StatMath.from_percent(pct))
	if ctx.landed:
		WeaponHabits.after_hit(ctx)


func estimated_damage(stats: StatSet) -> float:
	var sum := 0
	for p in step_percents:
		sum += p
	return super(stats) * sum / (100.0 * step_percents.size())


func habit_line(stats: StatSet) -> String:
	var one := StatMath.to_float(stats.total_of(damage_stat, 0)) if stats != null else amount
	var each: Array[String] = []
	for p in step_percents:
		each.append(TextTemplate.num(floorf(one * p / 100.0)))
	return UiText.t("tip.habit_cycle") % [step_percents.size(), UiText.t("tip.list_sep").join(each)]


func describe() -> String:
	return super() + UiText.t("tip.sep") + UiText.t("fx.cycle_damage") % [step_percents.size(), "%、".join(step_percents.map(func(p): return str(p)))]
