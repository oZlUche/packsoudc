## P07-L2-05: the nature god's graft, the pure rules (no battle, no save, no UI).
##
## In a fight, the first heal that really gives at least [constant MIN_GAIN] stacks of renewal (N stacks, from the Health
## it really restored: a heal or Health regeneration, never the part over full, a raised Health maximum, renewal the cycle
## gives or renewal already there) is grafted: floor(N / 2) of that renewal goes to the foe as wither instead, the rest
## stays with you. The heal itself is unchanged. The grafted wither gives no renewal back through the cycle, is not
## grafted again and heals nothing. A heal that gives one stack does not use the fight's chance; with no foe to take it,
## nothing is grafted (the renewal stays) and the chance is kept.
##
## In battle: [P07NatureGraftEffect] (two rules put around the nature rule, [method attach]).
class_name P07NatureGraft
extends RefCounted

const KEY := "p07_nature_graft"
## The smallest renewal gain that is grafted
const MIN_GAIN := 2

#region reasons
## Why the trial is closed for a fight
const R_OK := &""
const R_NO_NATURE := &"no_nature"     # no nature rule on this side

## Why a heal's renewal is not grafted
const G_ONE := "one_stack"            # one stack only (the chance is kept)
const G_NO_TARGET := "no_target"      # no foe to take it (the renewal stays, the chance is kept)
const G_IMMUNE := "immune"            # QA-Nature-Graft: the foe takes no Withering Blight at all (the renewal stays, the chance is kept)

## How a fight ended for the trial
const E_FOUND := "found"              # grafted and the foe really took wither
const E_NOT_TAKEN := "not_taken"      # grafted, but no wither landed on the foe
const E_ONE := "one_stack"            # only one-stack gains
const E_FULL := "full"                # heals only went over full: no renewal
const E_NO_TARGET := "no_target"      # no foe to take it
const E_IMMUNE := "immune"            # the foe took no Withering Blight at all
const E_NO_HEAL := "no_heal"          # no heal at all
#endregion


## QA-Nature-Graft (ruling 2026-12-16, 5): [param foe] surely takes no Withering Blight at all, the way a status is refused
## ([method CombatantRuntime.apply_buff]): then the graft gives it nothing (no points, stacks, marks, decay or reaping),
## keeps the renewal and does not use the fight's chance
static func immune_to_wither(foe: CombatantRuntime) -> bool:
	if foe == null:
		return false
	if foe.is_immune(NatureCycle.WITHER):
		return true
	var def := NatureCycle.buff_of(NatureCycle.WITHER)
	return def != null and foe.has_element_aura(def.element)


#region the nature rule
## The nature rule on [param who]: {rt, effect} (empty = none)
static func nature_of(who: CombatantRuntime) -> Dictionary:
	if who == null:
		return {}
	for r in who.rules:
		var rt := r as RuleRuntime
		var fx := nature_effect(rt.rule)
		if fx != null:
			return {"rt": rt, "effect": fx}
	return {}


## The nature effect inside [param rule] (null = not the nature rule)
static func nature_effect(rule: AbilityRule) -> NatureCycle:
	if rule != null:
		for fx in rule.effects:
			if fx is NatureCycle:
				return fx as NatureCycle
	return null


## Where the nature rule is in [param rules] (-1 = none)
static func nature_index(rules: Array[AbilityRule]) -> int:
	for i in rules.size():
		if nature_effect(rules[i]) != null:
			return i
	return -1


## Put the trial around the nature rule in [param rules]: one rule right before it (it sees a heal before the nature rule
## turns it into renewal), one right after (it hands the grafted part to the foe). Returns false (nothing changed) when
## there is no nature rule
static func attach(rules: Array[AbilityRule]) -> bool:
	var at := nature_index(rules)
	if at < 0:
		return false
	var pair := P07NatureGraftEffect.rules_for()
	rules.insert(at + 1, pair[1])
	rules.insert(at, pair[0])
	return true


## Why the trial cannot run with [param nature] ([constant R_OK] = it can)
static func refusal(nature: NatureCycle) -> StringName:
	return R_NO_NATURE if nature == null else R_OK
#endregion


#region the gain and the split
## Whether [param e] is a heal of side [param side] that the nature rule turns into renewal (Health really restored by a
## heal or by regeneration)
static func is_heal(e: BattleEvent, side: int) -> bool:
	if e == null or e.name != BattleEvent.RESOURCE_CHANGED or e.side != side:
		return false
	if String(e.payload.get("key", "")) != String(BattleStats.RES_HP) or e.get_int(&"delta") <= 0:
		return false
	var reason := String(e.payload.get("reason", ""))
	return reason == String(BattleEvent.REASON_HEAL) or reason == String(BattleEvent.REASON_REGEN)


## The renewal stacks a heal of [param delta] (fixed point) gives when [param points] (fixed point) were already counted:
## the nature rule's own whole-point count
static func gained_of(points: int, delta: int) -> int:
	if delta <= 0:
		return 0
	return floori(StatMath.to_float(points + delta)) - floori(StatMath.to_float(points))


## The graft of a gain of [param n]: {keep, move} (move = floor(n / 2); nothing below [constant MIN_GAIN])
static func split(n: int) -> Dictionary:
	if n < MIN_GAIN:
		return {"keep": maxi(0, n), "move": 0}
	@warning_ignore("integer_division")
	var move := n / 2
	return {"keep": n - move, "move": move}


## Armour a guard turns [param stacks] of renewal into with [param nature]'s guard ({n, armor} fixed point; n = stacks
## used); {} = no guard
static func guard_of(nature: NatureCycle, stacks: int) -> Dictionary:
	if nature == null or nature.guard_every <= 0.0:
		return {}
	var n := floori(maxi(0, stacks) * nature.guard_share / 100.0)
	var armor := StatMath.from_float(n * nature.guard_per if nature.guard_per > 0.0 else n * nature.guard_percent / 100.0)
	return {"n": n, "armor": armor}


## The harvest [param wither] stacks make with [param nature]'s reaping (stacks; -1 = no reaping)
static func harvest_of(nature: NatureCycle, wither: int) -> int:
	if nature == null or nature.harvest_at <= 0.0:
		return -1
	return floori(maxi(0, wither) * nature.harvest_percent / 100.0)
#endregion


#region reading a fight
## The trial's lines of a fight log ([constant BattleEvent.EFFECT_RESOLVED] with "effect" = [constant KEY]):
## [{t, act, ...}]
static func lines_of(events: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		var ev := e as BattleEvent
		if ev == null or ev.name != BattleEvent.EFFECT_RESOLVED or String(ev.payload.get("effect", "")) != KEY:
			continue
		var row := ev.payload.duplicate()
		row["t"] = ev.time
		out.append(row)
	return out


## The heals of side [param side] in a fight log: [[t, delta, reason], ...] (Health really restored)
static func heals_of(events: Array, side: int) -> Array:
	var out: Array = []
	for e in events:
		var ev := e as BattleEvent
		if is_heal(ev, side):
			out.append([ev.time, ev.get_int(&"delta"), String(ev.payload.get("reason", ""))])
	return out


## Stack changes of status [param id] on side [param side]: [[t, delta, stacks], ...] (gains and losses)
static func stacks_of(events: Array, side: int, id: StringName) -> Array:
	var out: Array = []
	for e in events:
		var ev := e as BattleEvent
		if ev == null or ev.side != side or ev.get_name(&"buff") != id:
			continue
		if ev.name == BattleEvent.STATUS_STACKED or ev.name == BattleEvent.STATUS_UNSTACKED:
			out.append([ev.time, ev.get_int(&"delta"), ev.get_int(&"stacks")])     # the loss line's delta is already negative
	return out


## The sum of a fight: {open, closed, graft, found, not_taken, skips, end}
static func account(lines: Array) -> Dictionary:
	var out := {"open": {}, "closed": {}, "graft": {}, "found": {}, "not_taken": {}, "skips": [], "end": {}}
	for l in lines:
		var row := l as Dictionary
		match String(row.get("act", "")):
			P07NatureGraftEffect.A_OPEN:
				out["open"] = row
			P07NatureGraftEffect.A_CLOSED:
				out["closed"] = row
			P07NatureGraftEffect.A_GRAFT:
				out["graft"] = row
			P07NatureGraftEffect.A_FOUND:
				out["found"] = row
			P07NatureGraftEffect.A_NOT_TAKEN:
				out["not_taken"] = row
			P07NatureGraftEffect.A_SKIP:
				(out["skips"] as Array).append(row)
			P07NatureGraftEffect.A_END:
				out["end"] = row
	return out
#endregion
