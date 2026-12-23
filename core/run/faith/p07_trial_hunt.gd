## P07-T01 hunt trial ("一战削弱两项"): an optional goal on top of the L2-01 split practice. The player looks at a
## sample's armour (now and max) and recovery, picks the main target, the second target (or none) and how long the
## fight goes, and only after pressing it sees what happened: the same start run twice, the original (main target
## alone) and the choice, each stage's target with its value before and after. The goal is met when both armour and
## recovery really went down in the chosen run; it is judged from the run's own stage events, never from the keys
## pressed, a fixed answer, total damage or who won.
##
## Two kinds of sample, kept apart in every result: isolated ledgers (a written foe and only your effective hits, booked
## by [method P07HuntSplit.judge]) and real fights ([BattleSim] with the real hunt rule, items and battle rules, the
## practice foes of [P07HuntSplitPractice]). Nothing here writes a run, a save, a discovery or a reward; items take the
## practice's uids and the game's counter is put back; the global random stream is not used.
class_name P07TrialHunt
extends RefCounted

const ARMOR := P07HuntSplit.ARMOR
const REGEN := P07HuntSplit.REGEN
const TEMPO := P07HuntSplit.TEMPO
## The two things that must both really go down
const GOAL: Array[StringName] = [ARMOR, REGEN]

#region samples
## Isolated ledgers (constructed hits, nothing absorbed, the foe never strikes)
const S_FULL := "iso_full"       # armour 100/100, recovery 10 a second
const S_BARE := "iso_bare"       # armour 0/100 (the max is still there), recovery 10 a second
const S_FADE := "iso_fade"       # as full, but the recovery is gone just before the 6th point
## Real fights (the practice foes)
const S_ARMORED := P07HuntSplitPractice.SCENE_ARMORED   # armour 100, recovery 10, a bow
const S_REGEN := P07HuntSplitPractice.SCENE_REGEN       # no armour, recovery 10, a bow
const S_SHORT := P07HuntSplitPractice.SCENE_SHORT       # falls before the second stage
## A real fight of this trial's own: the armoured archer who heals, and you carry a real armour-piercing weapon
## ([constant PIERCE_WEAPON]) instead of the practice's axe, so your hits cost Health while the armour is still there
const S_PIERCE := "pierce"
const PIERCE_WEAPON := &"armor_piercer"
const ISOLATED: Array[String] = [S_FULL, S_BARE, S_FADE]
const REAL: Array[String] = [S_PIERCE, S_ARMORED, S_REGEN, S_SHORT]
const SAMPLES: Array[String] = [S_FULL, S_BARE, S_FADE, S_PIERCE, S_ARMORED, S_REGEN, S_SHORT]
## Isolated hits: one every [constant STEP] seconds, [constant HIT] each
const STEP := 1.0
const HIT := 6.0
## The point (by count) just before which the fading sample's recovery is gone
const FADE_AT := 6
#endregion

#region lengths
const L_SHORT := "short"
const L_LONG := "long"
const LENGTHS: Array[String] = [L_SHORT, L_LONG]
## Seconds a fight (or an isolated ledger) lasts
const SECONDS := {L_SHORT: 4.0, L_LONG: 30.0}
#endregion

#region gaps (why the goal was not met, in the order they are told)
const G_NO_ARMOR := "no_armor"            # the foe has no armour at all
const G_NO_REGEN := "no_regen"            # the foe has no recovery at all
const G_NO_SECOND := "no_second"          # no second target chosen (the main target takes both stages)
const G_OFF_GOAL := "off_goal"            # the two targets chosen are not armour and recovery
const G_NO_STAGE := "no_stage"            # not even the first stage came
const G_SHORT := "short"                  # the fight ended before the second stage
const G_GONE := "second_gone"             # the second target was gone at the second stage: the original increment
const G_EMPTY_ARMOR := "empty_armor"      # armour was a target but there was none left to take
const G_EMPTY_REGEN := "empty_regen"      # recovery was a target but there was none left to take
#endregion

#region hints (one level at a time)
const HINT_MAX := 2
#endregion


static func is_isolated(sample: String) -> bool:
	return sample in ISOLATED


## The foe of [param sample] as the fight starts: {armor_max, armor, regen, rules, slow, vuln, dead} (fixed point)
static func facts(sample: String) -> Dictionary:
	match sample:
		S_FULL, S_FADE:
			return _iso_facts(100.0, 100.0, 10.0)
		S_BARE:
			return _iso_facts(100.0, 0.0, 10.0)
	if sample in REAL:
		return P07HuntSplitPractice.foe_facts(foe_scene(sample))
	return {}


## The foe a real sample fights (the practice foes; the piercing sample fights the armoured archer)
static func foe_scene(sample: String) -> String:
	return S_ARMORED if sample == S_PIERCE else sample


## The weapon you carry in a real sample
static func my_weapon(sample: String) -> StringName:
	return PIERCE_WEAPON if sample == S_PIERCE else P07HuntSplitPractice.ME_WEAPON


## You in a real sample: one real weapon and the hunt rule [param rule] (practice uids; the game's counter is put back)
static func me_spec(sample: String, rule: AbilityRule) -> CombatantSpec:
	if my_weapon(sample) == P07HuntSplitPractice.ME_WEAPON:
		return P07HuntSplitPractice.me_spec(rule)
	return P07HuntSplitPractice._guarded(func() -> CombatantSpec:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		b.place(ItemInstance.create(P07HuntSplitPractice.items().get_def(my_weapon(sample))), Vector2i(0, 0), 0)
		var rules: Array[AbilityRule] = []
		if rule != null:
			rules.append(rule)
		return BattleCompiler.compile_board(b, CombatantBaseline.with_hp(P07HuntSplitPractice.ME_HP), [] as Array[StatModifier], rules)) as CombatantSpec


static func _iso_facts(armor_max: float, armor: float, regen: float) -> Dictionary:
	return {"armor_max": StatMath.from_float(armor_max), "armor": StatMath.from_float(armor), "regen": StatMath.from_float(regen), "rules": 1,
		"slow": 0, "vuln": 0, "dead": false}


## The foe's max Health of a real sample (0 for an isolated one)
static func foe_hp(sample: String) -> float:
	return P07HuntSplitPractice.foe_hp(foe_scene(sample)) if sample in REAL else 0.0


## What the foe has that the hunt can take apart (the original order)
static func targets(sample: String) -> Array[StringName]:
	return P07HuntSplit.targets(facts(sample))


## Room left on each goal target at the start: {armor: {has (the target exists), left (something to take)}, regen: {...}}
static func room(sample: String) -> Dictionary:
	var f := facts(sample)
	return {String(ARMOR): {"has": int(f.get("armor_max", 0)) > 0, "left": int(f.get("armor", 0)) > 0},
		String(REGEN): {"has": int(f.get("regen", 0)) > 0, "left": int(f.get("regen", 0)) > 0}}


#region running
## The written hits of an isolated sample lasting [param length]: your weapon (side 0) on the foe (side 1), all effective
static func iso_hits(length: String) -> Array:
	var out: Array = []
	var n := int(floorf(float(SECONDS.get(length, SECONDS[L_LONG])) / STEP))
	for i in n:
		out.append({"t": StatMath.from_float(STEP * (i + 1)), "from": 0, "on": 1, "uid": P07HuntSplitPractice.UID_BASE, "route": DamagePacket.Route.ATTACK,
			"cancelled": false, "amount": StatMath.from_float(HIT)})
	return out


## The constructed change of an isolated sample: {"<point>": facts that differ just before that point's stage}
static func iso_changes(sample: String) -> Dictionary:
	if sample == S_FADE:
		return {str(FADE_AT): {"regen": 0}}
	return {}


## One run: [param primary] ("" = the recommendation), [param secondary] ("" = the original single target), lasting
## [param length]. {sample, length, isolated, plan {primary, secondary, split, reason}, stages: [{stage, t, pt, kind,
## target, why, from, to, real}], points (effective hits counted), end (fixed-point seconds), winner (-1 for an isolated
## ledger or time out), cuts {target: [before, after]}, sig (the fight's event text, "" for a ledger)}
static func run(sample: String, primary: StringName, secondary: StringName, length: String) -> Dictionary:
	if is_isolated(sample):
		return _ledger(sample, primary, secondary, length)
	return _fight(sample, primary, secondary, length)


static func _ledger(sample: String, primary: StringName, secondary: StringName, length: String) -> Dictionary:
	var f := facts(sample)
	var p := P07HuntSplit.plan(primary, secondary, f)
	var hits := iso_hits(length)
	var j := P07HuntSplit.judge(P07HuntSplit.params(), p, hits, 0, f, iso_changes(sample))
	var stages: Array = []
	for raw in j["stages"]:
		var s := raw as Dictionary
		stages.append({"stage": int(s["stage"]), "t": int(s["t"]), "pt": int(s["pt"]), "kind": String(s["kind"]), "target": String(s["target"]),
			"why": String(s["why"]), "from": int(s["before"]), "to": int(s["after"]), "real": bool(s["real"])})
	return {"sample": sample, "length": length, "isolated": true, "plan": _plan_out(p), "stages": stages, "points": _count(j["rows"]),
		"end": StatMath.from_float(float(SECONDS.get(length, SECONDS[L_LONG]))), "winner": -1, "cuts": _cuts(stages), "sig": ""}


static func _fight(sample: String, primary: StringName, secondary: StringName, length: String) -> Dictionary:
	var rule := P07HuntSplitEffect.swap_into(P07HuntSplitPractice.hunt_rule(), primary, secondary)
	var rng := RandomNumberGenerator.new()
	rng.seed = P07HuntSplitPractice.SEED
	var res := BattleSim.run(me_spec(sample, rule), P07HuntSplitPractice.foe_spec(foe_scene(sample)), rng, float(SECONDS.get(length, SECONDS[L_LONG])))
	var par := P07HuntSplit.params()
	var p := {}
	var stages: Array = []
	var dead_at := -1
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.DIED and e.side == 1 and dead_at < 0:
			dead_at = e.time
		if e.name != BattleEvent.EFFECT_RESOLVED:
			continue
		var key := String(e.payload.get("key", ""))
		if key == P07HuntSplitEffect.KEY + "_plan":
			p = {"primary": StringName(String(e.payload["primary"])), "secondary": StringName(String(e.payload["secondary"])),
				"split": bool(e.payload["split"]), "reason": String(e.payload["reason"])}
		elif key == P07HuntSplitEffect.KEY:
			var stage := int(e.payload["stage"])
			var field := _field(StringName(String(e.payload["target"])))
			var a := int((e.payload["before"] as Dictionary).get(field, 0))
			var b := int((e.payload["after"] as Dictionary).get(field, 0))
			stages.append({"stage": stage, "t": e.time, "pt": int(par["stage2"]) if stage >= 2 else int(par["stage1"]), "kind": String(e.payload["kind"]),
				"target": String(e.payload["target"]), "why": String(e.payload["why"]), "from": a, "to": b, "real": a != b})
	if p.is_empty():
		p = P07HuntSplit.plan(primary, secondary, facts(sample))
	var rows := P07HuntSplit.points(P07HuntSplit.hits_of(res.log), 0, float(par["gap"]), dead_at)
	return {"sample": sample, "length": length, "isolated": false, "plan": _plan_out(p), "stages": stages, "points": _count(rows), "end": res.duration,
		"winner": res.winner, "cuts": _cuts(stages), "sig": P07HuntSplitPractice._sig(res.log)}


static func _plan_out(p: Dictionary) -> Dictionary:
	return {"primary": String(p.get("primary", "")), "secondary": String(p.get("secondary", "")), "split": bool(p.get("split", false)),
		"reason": String(p.get("reason", ""))}


static func _count(rows: Array) -> int:
	var n := 0
	for raw in rows:
		if String((raw as Dictionary)["why"]) == P07HuntSplit.H_POINT:
			n += 1
	return n


static func _field(m: StringName) -> String:
	match m:
		ARMOR:
			return "armor"
		REGEN:
			return "regen"
		TEMPO:
			return "slow"
	return "vuln"


## Each target's value before its first stage and after its last, from the stage events
static func _cuts(stages: Array) -> Dictionary:
	var out := {}
	for raw in stages:
		var s := raw as Dictionary
		var key := String(s["target"])
		if not out.has(key):
			out[key] = [int(s["from"]), int(s["to"])]
		else:
			(out[key] as Array)[1] = int(s["to"])
	return out


## How much [param m] really went down in a run: the sum of what each of its stages took (tempo and exposed count
## stacks added); a constructed change between stages (the fading recovery) is not the hunt's and is not counted
static func lost(r: Dictionary, m: StringName) -> int:
	var n := 0
	for raw in r.get("stages", []):
		var s := raw as Dictionary
		if StringName(String(s["target"])) != m:
			continue
		n += int(s["to"]) - int(s["from"]) if m in [TEMPO, P07HuntSplit.EXPOSED] else int(s["from"]) - int(s["to"])
	return maxi(0, n)
#endregion


#region attempt
## The player's choice put to the test: the original (the main target alone) and the choice on the same start.
## {sample, isolated, length, choice {primary, secondary}, original (see [method run]), chosen, met, lost {target:
## [original, chosen]} (each target apart, never added up), changed: [{stage, original {target, from, to}, chosen
## {...}}] (the stages that went another way), gaps: [G_*] (empty when met), facts (the start)}
static func attempt(sample: String, primary: StringName, secondary: StringName, length: String) -> Dictionary:
	var original := run(sample, primary, &"", length)
	var chosen := run(sample, primary, secondary, length) if secondary != &"" else original.duplicate(true)
	var out := {"sample": sample, "isolated": is_isolated(sample), "length": length, "choice": {"primary": String(primary), "secondary": String(secondary)},
		"original": original, "chosen": chosen, "facts": facts(sample)}
	var lost_by := {}
	for m in HuntDismantle.MARKS:
		var a := lost(original, m)
		var b := lost(chosen, m)
		if a != 0 or b != 0:
			lost_by[String(m)] = [a, b]
	out["lost"] = lost_by
	out["changed"] = changed(original, chosen)
	out["met"] = met(chosen)
	out["gaps"] = [] if bool(out["met"]) else gaps(sample, chosen)
	return out


## The goal, from the run's own stage events: armour and recovery both really went down
static func met(r: Dictionary) -> bool:
	for m in GOAL:
		if lost(r, m) <= 0:
			return false
	return true


## The stages that differ between the two runs, side by side
static func changed(original: Dictionary, chosen: Dictionary) -> Array:
	var out: Array = []
	for stage in [1, 2]:
		var a := stage_of(original, stage)
		var b := stage_of(chosen, stage)
		if a.is_empty() and b.is_empty():
			continue
		if not a.is_empty() and not b.is_empty() and a["target"] == b["target"] and a["from"] == b["from"] and a["to"] == b["to"]:
			continue
		out.append({"stage": stage, "original": _brief(a), "chosen": _brief(b)})
	return out


static func _brief(s: Dictionary) -> Dictionary:
	if s.is_empty():
		return {}
	return {"target": s["target"], "from": s["from"], "to": s["to"], "t": s["t"], "kind": s["kind"]}


## The stage row [param stage] of a run ({} = not reached)
static func stage_of(r: Dictionary, stage: int) -> Dictionary:
	for raw in r.get("stages", []):
		if int((raw as Dictionary)["stage"]) == stage:
			return raw as Dictionary
	return {}


## Why a run missed the goal, the most basic first (G_*)
static func gaps(sample: String, r: Dictionary) -> Array:
	var out: Array = []
	var rm := room(sample)
	if not bool((rm[String(ARMOR)] as Dictionary)["has"]):
		out.append(G_NO_ARMOR)
	if not bool((rm[String(REGEN)] as Dictionary)["has"]):
		out.append(G_NO_REGEN)
	if not out.is_empty():
		return out
	var p: Dictionary = r.get("plan", {})
	var pair := [StringName(String(p.get("primary", ""))), StringName(String(p.get("secondary", "")))]
	if not bool(p.get("split", false)):
		out.append(G_NO_SECOND)
	elif not (ARMOR in pair and REGEN in pair):
		out.append(G_OFF_GOAL)
	var one := stage_of(r, 1)
	var two := stage_of(r, 2)
	if one.is_empty():
		out.append(G_NO_STAGE)
	elif two.is_empty():
		out.append(G_SHORT)
	elif String(two["why"]) == P07HuntSplit.W_GONE:
		out.append(G_GONE)
	for s in [one, two]:
		if s.is_empty() or bool(s["real"]):
			continue
		var code := G_EMPTY_ARMOR if StringName(String(s["target"])) == ARMOR else (G_EMPTY_REGEN if StringName(String(s["target"])) == REGEN else "")
		if code != "" and not (code in out):
			out.append(code)
	return out
#endregion


#region hints
## The hint at [param level] for a missed attempt [param a] (1 = the key condition, 2 = what can be changed): a list of
## {key, args} for the caller to word. Level 1 says which goal targets have room at the start and where each stage of
## this run went; level 2 names what to change, never the change itself picked for the player
static func hint(a: Dictionary, level: int) -> Array:
	var out: Array = []
	if a.is_empty() or bool(a.get("met", false)) or level <= 0:
		return out
	var sample := String(a["sample"])
	var f: Dictionary = a["facts"]
	var r: Dictionary = a["chosen"]
	if level == 1:
		var rm := room(sample)
		for m in GOAL:
			var info: Dictionary = rm[String(m)]
			var key := "room_none" if not bool(info["has"]) else ("room_empty" if not bool(info["left"]) else "room_ok")
			out.append({"key": key, "target": String(m), "now": int(f.get(_field(m), 0)), "max": int(f.get("armor_max", 0)) if m == ARMOR else -1})
		for s in [stage_of(r, 1), stage_of(r, 2)]:
			if not s.is_empty():
				out.append({"key": "went", "stage": int(s["stage"]), "target": String(s["target"]), "real": bool(s["real"])})
		return out
	var gs: Array = a.get("gaps", [])
	if G_NO_ARMOR in gs or G_NO_REGEN in gs:
		out.append({"key": "change_sample"})
		return out
	if G_NO_SECOND in gs or G_OFF_GOAL in gs:
		out.append({"key": "change_second"})
	if G_NO_STAGE in gs or G_SHORT in gs:
		out.append({"key": "change_length"})
	if G_GONE in gs:
		out.append({"key": "second_gone"})
	if G_EMPTY_ARMOR in gs or G_EMPTY_REGEN in gs:
		out.append({"key": "change_order"})
	if out.is_empty():
		out.append({"key": "change_sample"})
	return out
#endregion


## A read-only example: the full isolated sample, armour then recovery, long
static func example() -> Dictionary:
	return attempt(S_FULL, ARMOR, REGEN, L_LONG)
