## P07-L2-01 the practice's dismantle with a split: [HuntDismantle] as it is, except the second stage asks
## [method P07HuntSplit.decide] and applies that one decision (the original deepening, or the secondary's first stage).
## This is also the sample of where a runtime replaces it: the mark chosen at the fight start gets a secondary
## ([method P07HuntSplit.plan]), and [method HuntDismantle._reach] at stage 2 is the one place the decision lands.
## Every stage writes a practice-only booking line ([constant KEY]) with the foe's facts before and after, so a log can be booked.
## QA-Hunt-Split (acceptance hunt-events): the booking key is the practice's own, never the live "hunt_split" or "hunt_stage2",
## so a practice log can never be read as a live split, a reached second stage, loot, a discovery or progress; a switched
## second stage does not report the secondary at stage 2.
## Used only by the practice on copies; the shared rule and its data are not changed.
class_name P07HuntSplitEffect
extends HuntDismantle

const KEY := "hunt_split_practice"

## The second target ("" = the original single target)
@export var secondary: StringName = &""


## A copy of the real dismantle [param base] (its numbers) with [param primary] ("" = the original recommendation)
## and [param second]
static func from(base: HuntDismantle, primary: StringName, second: StringName) -> P07HuntSplitEffect:
	var e := P07HuntSplitEffect.new()
	if base != null:
		e.point_gap_sec = base.point_gap_sec
		e.stage1 = base.stage1
		e.stage2 = base.stage2
		e.weaken1 = base.weaken1
		e.weaken2 = base.weaken2
		e.exposed1 = base.exposed1
		e.exposed2 = base.exposed2
	e.mark = primary
	e.secondary = second
	return e


## The rule [param rule] (the hunt perk's compiled rule) with its dismantle swapped for a split one; the rule itself is
## duplicated, the original stays as it was. null when the rule holds no dismantle
static func swap_into(rule: AbilityRule, primary: StringName, second: StringName) -> AbilityRule:
	if rule == null:
		return null
	var out := rule.duplicate() as AbilityRule
	var effects: Array[CombatEffect] = []
	var found := false
	for fx in rule.effects:
		if fx is HuntDismantle and not found:
			effects.append(from(fx as HuntDismantle, primary, second))
			found = true
		else:
			effects.append(fx)
	if not found:
		return null
	out.effects = effects
	return out


func numbers() -> Dictionary:
	return {"gap": point_gap_sec, "stage1": stage1, "stage2": stage2, "weaken1": weaken1, "weaken2": weaken2, "exposed1": exposed1, "exposed2": exposed2}


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	if e != null and ctx.owner != null and e.name == BattleEvent.BATTLE_START:
		super.apply(ctx)
		var st := ctx.state()
		var p := P07HuntSplit.plan(mark, secondary, P07HuntSplit.facts_of(ctx.opponent()))
		st["split"] = {"primary": String(p["primary"]), "secondary": String(p["secondary"]), "split": p["split"], "reason": p["reason"]}
		ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": SkillMomentum.MECHANIC, "key": KEY + "_plan",
			"primary": String(p["primary"]), "secondary": String(p["secondary"]), "split": p["split"], "reason": p["reason"]})
		return
	super.apply(ctx)


func _reach(ctx: RuleContext, foe: CombatantRuntime, stage: int) -> void:
	var st := ctx.state()
	var raw: Dictionary = st.get("split", {})
	var p := {"primary": StringName(String(raw.get("primary", String(st.get("mark", String(EXPOSED)))))),
		"secondary": StringName(String(raw.get("secondary", ""))), "split": bool(raw.get("split", false))}
	var before := P07HuntSplit.facts_of(foe)
	var d := P07HuntSplit.decide(numbers(), p, stage, before)
	if String(d["kind"]) == P07HuntSplit.D_REPLACE:
		_reach_secondary(ctx, foe, d)
	else:
		super._reach(ctx, foe, stage)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": SkillMomentum.MECHANIC, "key": KEY, "stage": stage,
		"kind": d["kind"], "target": String(d["target"]), "percent": d["percent"], "why": d["why"], "before": before, "after": P07HuntSplit.facts_of(foe)})


## The secondary's first stage, the same way [method HuntDismantle._reach] lands a target (its own axis stacks kept
## apart from the primary's); the stage counts as reached
func _reach_secondary(ctx: RuleContext, foe: CombatantRuntime, d: Dictionary) -> void:
	var st := ctx.state()
	st["stage"] = 2
	var m := StringName(d["target"])
	var total := int(d["percent"])
	var side: Dictionary = st.get("second", {})
	var delta := total - int(side.get("applied", 0))
	side["applied"] = total
	st["second"] = side
	if delta <= 0:
		return
	match m:
		ARMOR:
			var cut := StatMath.mul(foe.resources.maximum(BattleStats.RES_ARMOR), StatMath.from_percent(delta))
			if cut > 0:
				foe.resources.change(BattleStats.RES_ARMOR, -cut, BattleEvent.REASON_DAMAGE)
		REGEN:
			var regen := foe.stat(BattleStats.REGEN_HP, 0)
			var flat := ceili(StatMath.to_float(StatMath.mul(regen, StatMath.from_percent(delta))))
			ShiftAxis.shift(ctx.battle, foe, StatAxes.REGEN_HP, -maxi(1, flat), false)
		TEMPO:
			ShiftAxis.shift(ctx.battle, foe, StatAxes.ATTACK_SPEED, -_more_stacks(side, StatAxes.ATTACK_SPEED, total), false)
	# QA-Hunt-Split: no "hunt_stage2" here, the secondary only reached its first stage (the booking line says it)
