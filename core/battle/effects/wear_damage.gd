## WEAPON-01（釉刃）：每命中一次，这一场自己的伤害 −[member wear]，最低到 [member wear_floor]；打完恢复
class_name WearDamage
extends DealDamage

const HITS := &"wear_hits"

@export var wear: float = 1.0
@export var wear_floor: float = 6.0


func apply(ctx: RuleContext) -> void:
	var st := ctx.state()
	var full := ctx.item_stat(damage_stat, 0)
	var least := mini(full, StatMath.from_float(wear_floor))
	var lost := mini(int(st.get(HITS, 0)) * StatMath.from_float(wear), full - least)
	ctx.landed = deal(ctx, damage_type, primed(ctx) - lost)
	if not ctx.landed:
		return
	st[HITS] = int(st.get(HITS, 0)) + 1
	if lost < full - least and int(st[HITS]) * StatMath.from_float(wear) >= full - least:
		WeaponHabits.note(ctx, WeaponHabits.WORN, {"fp": least})
	WeaponHabits.after_hit(ctx)


## 151：估值 —— 一场打下来大约在满伤害和磨光之间的一半
func estimated_value(ctx: PowerContext) -> float:
	var full := super(ctx)
	return (full + minf(full, wear_floor)) / 2.0


func habit_line() -> String:
	return UiText.t("tip.habit_wear") % [TextTemplate.num(wear), TextTemplate.num(wear_floor)]


func describe() -> String:
	return super() + UiText.t("tip.sep") + habit_line()
