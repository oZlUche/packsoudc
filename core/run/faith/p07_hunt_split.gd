## P07-L2-01 hunt split (分标), pure rules for line 1 (L1-03) to read: the target dismantle of [HuntDismantle] keeps its
## eligibility, stages, point gap and effective hits; with a split chosen before the fight (two different targets the
## foe really has, among armour / regen / attack tempo, in an order), the first stage still goes to the primary and
## what the second stage would have added to the primary goes to the secondary's first stage instead. At the second
## stage the secondary is checked again by the original eligibility: gone means the original increment, never both.
## Eligibility and what can really be taken are kept apart: a stage that takes nothing is not a discovery.
##
## Nothing here touches a battle: [method judge] books a hit list against foe facts, [method decide] gives the one
## decision a runtime applies at a stage ([P07HuntSplitEffect] is the practice's sample of where it goes).
## Numbers come from the real hunt perk ([method params]); facts from a real runtime ([method facts_of]) or a sample.
class_name P07HuntSplit
extends RefCounted

const ARMOR := HuntDismantle.ARMOR
const REGEN := HuntDismantle.REGEN
const TEMPO := HuntDismantle.TEMPO
const EXPOSED := HuntDismantle.EXPOSED
## What a split may name (exposed is only the original fallback)
const SPLITTABLE: Array[StringName] = [ARMOR, REGEN, TEMPO]

#region reasons
## plan
const P_OK := ""
const P_NONE := "no_split"                 # no secondary chosen: the original single target
const P_SAME := "same_target"
const P_NOT_SPLITTABLE := "not_splittable"  # exposed or an unknown target named
const P_PRIMARY_MISSING := "primary_missing"
const P_SECONDARY_MISSING := "secondary_missing"
## hits that give no point
const H_POINT := "point"
const H_NOT_MINE := "not_mine"     # the foe's own hit, or a hit on me
const H_NO_ITEM := "no_item"       # no item behind it (uid 0)
const H_DOT := "dot"               # damage over time
const H_EXTRA := "extra"           # an extra hit (reaction / effect), not a weapon's own
const H_CANCELLED := "cancelled"
const H_ZERO := "zero"             # cost no Health (armour or block took all of it)
const H_GAP := "gap"               # too soon after the last point
const H_DEAD := "foe_dead"
## stage decisions
const D_STAGE1 := "stage1"         # the primary's first stage, as before
const D_ORIGINAL := "original"     # the primary deepens, as before
const D_REPLACE := "replace"       # the secondary's first stage instead
## why a second stage stays original
const W_NO_SPLIT := "no_split"
const W_GONE := "secondary_gone"   # the secondary no longer applies when the second stage comes
#endregion


#region numbers
## The hunt perk that compiles the rule (the god's base line, part 0), from the real faith data
static func hunt_perk() -> HuntDismantlePerk:
	var faiths := FaithDef.load_all()
	var hunt := faiths.get(&"hunt") as FaithDef
	if hunt != null:
		for p in hunt.perks:
			if p is HuntDismantlePerk and (p as HuntDismantlePerk).part == 0:
				return p as HuntDismantlePerk
	return HuntDismantlePerk.new()


## The dismantle numbers of [param perk] (the real hunt perk when null): {gap, stage1, stage2, weaken1, weaken2,
## exposed1, exposed2}
static func params(perk: HuntDismantlePerk = null) -> Dictionary:
	var p := perk if perk != null else hunt_perk()
	return {"gap": p.point_gap_sec, "stage1": p.stage1, "stage2": p.stage2, "weaken1": p.weaken1, "weaken2": p.weaken2,
		"exposed1": p.exposed1, "exposed2": p.exposed2}


## Percent target [param m] is weakened by in total at [param stage] (0 = none)
static func stage_total(par: Dictionary, m: StringName, stage: int) -> int:
	if stage <= 0:
		return 0
	if m == EXPOSED:
		return int(par["exposed2"]) if stage >= 2 else int(par["exposed1"])
	return int(par["weaken2"]) if stage >= 2 else int(par["weaken1"])
#endregion


#region facts
## What the dismantle reads of a foe, as plain numbers (fixed point): {armor_max, armor, regen, rules, slow (attack
## tempo slow stacks), vuln (damage taken stacks), dead}
static func facts_of(foe: CombatantRuntime) -> Dictionary:
	if foe == null:
		return {}
	var has_armor := foe.resources.has(BattleStats.RES_ARMOR)
	return {"armor_max": foe.resources.maximum(BattleStats.RES_ARMOR) if has_armor else 0,
		"armor": foe.resources.current(BattleStats.RES_ARMOR) if has_armor else 0,
		"regen": foe.stat(BattleStats.REGEN_HP, 0), "rules": foe.rules.size(),
		"slow": -foe.axis_stacks(StatAxes.ATTACK_SPEED), "vuln": foe.axis_stacks(StatAxes.DAMAGE_TAKEN), "dead": foe.dead}


## [HuntDismantle.applies] on facts (the same three tests)
static func applies(m: StringName, f: Dictionary) -> bool:
	if f.is_empty():
		return false
	match m:
		ARMOR:
			return int(f.get("armor_max", 0)) > 0
		REGEN:
			return int(f.get("regen", 0)) > 0
		TEMPO:
			return int(f.get("rules", 0)) > 0
		EXPOSED:
			return true
	return false


## [HuntDismantle.recommended] on facts
static func recommended(f: Dictionary) -> StringName:
	for m in HuntDismantle.MARKS:
		if applies(m, f):
			return m
	return EXPOSED


## The splittable targets the foe really has, in the original order
static func targets(f: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for m in SPLITTABLE:
		if applies(m, f):
			out.append(m)
	return out
#endregion


#region plan
## The choice made before the fight, checked against the foe as the fight starts. [param primary] "" = the original
## recommendation; [param secondary] "" = no split. {primary (the target the first stage goes to), secondary ("" = the
## original single target), split, reason (P_*)}
static func plan(primary: StringName, secondary: StringName, f: Dictionary) -> Dictionary:
	var first := primary if primary != &"" and applies(primary, f) else recommended(f)
	var out := {"primary": first, "secondary": &"", "split": false, "reason": P_NONE}
	if secondary == &"":
		return out
	var named := primary if primary != &"" else first     # left empty: the recommendation is the primary
	if not (named in SPLITTABLE) or not (secondary in SPLITTABLE):
		out["reason"] = P_NOT_SPLITTABLE
	elif named == secondary:
		out["reason"] = P_SAME
	elif not applies(named, f):
		out["reason"] = P_PRIMARY_MISSING
	elif not applies(secondary, f):
		out["reason"] = P_SECONDARY_MISSING
	else:
		out["secondary"] = secondary
		out["split"] = true
		out["reason"] = P_OK
	return out
#endregion


#region points
## A battle event as a hit the dismantle reads: {t, from (source side), on (victim side), uid, route, cancelled, amount}
static func hit_of(e: BattleEvent) -> Dictionary:
	return {"t": e.time, "from": e.get_int(&"source_side", -1), "on": e.side, "uid": e.get_int(&"uid"),
		"route": DamagePacket.route_of_event(e), "cancelled": e.get_bool(&"cancelled"), "amount": e.get_int(&"amount")}


## The DAMAGE events of [param events] as hits, in order
static func hits_of(events: Array) -> Array:
	var out: Array = []
	for raw in events:
		var e := raw as BattleEvent
		if e != null and e.name == BattleEvent.DAMAGE:
			out.append(hit_of(e))
	return out


## Which hits of [param hits] give a point to side [param me] (the dismantle's own tests, in its order), with the
## points so far: [{t, uid, amount, why (H_*), pt}]. [param dead_at] = when the foe fell (-1 = never)
static func points(hits: Array, me: int, gap_sec: float, dead_at: int = -1) -> Array:
	var out: Array = []
	var last := -1
	var pt := 0
	var gap := StatMath.from_float(gap_sec)
	for raw in hits:
		var h := raw as Dictionary
		var t := int(h.get("t", 0))
		var why := H_POINT
		if dead_at >= 0 and t > dead_at:
			why = H_DEAD
		elif int(h.get("from", -1)) != me or int(h.get("on", me)) == me:
			why = H_NOT_MINE
		elif int(h.get("uid", 0)) == 0:
			why = H_NO_ITEM
		elif int(h.get("route", DamagePacket.Route.EFFECT)) == DamagePacket.Route.DOT:
			why = H_DOT
		elif int(h.get("route", DamagePacket.Route.EFFECT)) != DamagePacket.Route.ATTACK:
			why = H_EXTRA
		elif bool(h.get("cancelled", false)):
			why = H_CANCELLED
		elif int(h.get("amount", 0)) <= 0:
			why = H_ZERO
		elif last >= 0 and t - last < gap:
			why = H_GAP
		if why == H_POINT:
			last = t
			pt += 1
		out.append({"t": t, "uid": int(h.get("uid", 0)), "amount": int(h.get("amount", 0)), "why": why, "pt": pt})
	return out
#endregion


#region stages
## The one decision for stage [param stage] under [param p] (see [method plan]) with the foe as it is then
## ([param f]): {stage, kind (D_*), target, percent (that target's total after it), why (W_* for a second stage that
## stays original)}. A runtime applies exactly this and nothing else
static func decide(par: Dictionary, p: Dictionary, stage: int, f: Dictionary) -> Dictionary:
	var first := StringName(p.get("primary", EXPOSED))
	if stage <= 1:
		return {"stage": 1, "kind": D_STAGE1, "target": first, "percent": stage_total(par, first, 1), "why": ""}
	var second := StringName(p.get("secondary", &""))
	if not bool(p.get("split", false)) or second == &"":
		return {"stage": 2, "kind": D_ORIGINAL, "target": first, "percent": stage_total(par, first, 2), "why": W_NO_SPLIT}
	if not applies(second, f):
		return {"stage": 2, "kind": D_ORIGINAL, "target": first, "percent": stage_total(par, first, 2), "why": W_GONE}
	return {"stage": 2, "kind": D_REPLACE, "target": second, "percent": stage_total(par, second, 1), "why": ""}


## What [param d] does to a foe with facts [param f], given [param had] (target -> percent already on it): {target,
## delta (percent added), before, after, unit, real (something really changed)}. The same arithmetic as
## [method HuntDismantle._reach]: armour loses the max's share from what is left, regen loses at least 1 a second,
## tempo and exposed add axis stacks folded on the total (at least 1)
static func effect_of(d: Dictionary, f: Dictionary, had: Dictionary) -> Dictionary:
	var m := StringName(d.get("target", EXPOSED))
	var total := int(d.get("percent", 0))
	var delta := total - int(had.get(m, 0))
	var out := {"target": m, "delta": maxi(0, delta), "before": 0, "after": 0, "unit": String(m), "real": false}
	match m:
		ARMOR:
			var cur := int(f.get("armor", 0))
			var cut := StatMath.mul(int(f.get("armor_max", 0)), StatMath.from_percent(maxi(0, delta)))
			out["before"] = cur
			out["after"] = maxi(0, cur - cut) if delta > 0 else cur
		REGEN:
			var regen := int(f.get("regen", 0))
			var flat := maxi(1, ceili(StatMath.to_float(StatMath.mul(regen, StatMath.from_percent(maxi(0, delta)))))) if delta > 0 else 0
			out["before"] = regen
			out["after"] = maxi(0, regen - StatMath.from_float(flat))
		TEMPO:
			var had_stacks := _stacks(StatAxes.ATTACK_SPEED, int(had.get(m, 0)))
			var more := maxi(0, _stacks(StatAxes.ATTACK_SPEED, total) - had_stacks) if delta > 0 else 0
			out["before"] = int(f.get("slow", 0))
			out["after"] = int(f.get("slow", 0)) + more
		EXPOSED:
			var had_v := _stacks(StatAxes.DAMAGE_TAKEN, int(had.get(m, 0)))
			var more_v := maxi(0, _stacks(StatAxes.DAMAGE_TAKEN, total) - had_v) if delta > 0 else 0
			out["before"] = int(f.get("vuln", 0))
			out["after"] = int(f.get("vuln", 0)) + more_v
	out["real"] = out["after"] != out["before"]
	return out


## Axis stacks a total of [param percent] folds into (at least 1, as [method HuntDismantle._more_stacks]); 0 for 0
static func _stacks(axis: StringName, percent: int) -> int:
	if percent <= 0:
		return 0
	return maxi(1, roundi(float(percent) / StatAxes.step_of(axis)))


## Book a fight: hits [param hits] by side [param me] under [param p] against facts [param f] at the start;
## [param changes] = {"<point>": facts that differ just before that point's stage (constructed: "the secondary is
## gone by then", "the armour is already broken")}. {plan, rows (see [method points]), stages: [{stage, t, pt, kind,
## target, percent, delta, before, after, unit, real, why}], decision (the second stage's, {} when not reached),
## discovered (the split really weakened the secondary), facts (after the last stage), cuts: {target: [before, after]}}
static func judge(par: Dictionary, p: Dictionary, hits: Array, me: int, f: Dictionary, changes: Dictionary = {}, dead_at: int = -1) -> Dictionary:
	var rows := points(hits, me, float(par["gap"]), dead_at)
	var facts := f.duplicate()
	var had := {}
	var stages: Array = []
	var reached := 0
	var decision := {}
	var cuts := {}
	for row in rows:
		var r := row as Dictionary
		if String(r["why"]) != H_POINT:
			continue
		var pt := int(r["pt"])
		var stage := 0
		if reached < 1 and pt >= int(par["stage1"]):
			stage = 1
		elif reached < 2 and pt >= int(par["stage2"]):
			stage = 2
		if stage == 0:
			continue
		reached = stage
		if changes.has(str(pt)):
			facts.merge(changes[str(pt)] as Dictionary, true)
		var d := decide(par, p, stage, facts)
		var fx := effect_of(d, facts, had)
		had[d["target"]] = int(d["percent"])
		_apply(facts, fx)
		var key := String(d["target"])
		if not cuts.has(key):
			cuts[key] = [int(fx["before"]), int(fx["after"])]
		else:
			(cuts[key] as Array)[1] = int(fx["after"])
		stages.append({"stage": stage, "t": int(r["t"]), "pt": pt, "kind": d["kind"], "target": d["target"], "percent": d["percent"],
			"delta": fx["delta"], "before": fx["before"], "after": fx["after"], "unit": fx["unit"], "real": fx["real"], "why": d["why"]})
		if stage == 2:
			decision = d
	var discovered := not decision.is_empty() and String(decision["kind"]) == D_REPLACE and bool((stages[stages.size() - 1] as Dictionary)["real"])
	return {"plan": p, "rows": rows, "stages": stages, "decision": decision, "discovered": discovered, "facts": facts, "cuts": cuts}


static func _apply(facts: Dictionary, fx: Dictionary) -> void:
	match StringName(fx["target"]):
		ARMOR:
			facts["armor"] = fx["after"]
		REGEN:
			facts["regen"] = fx["after"]
		TEMPO:
			facts["slow"] = fx["after"]
		EXPOSED:
			facts["vuln"] = fx["after"]
#endregion
