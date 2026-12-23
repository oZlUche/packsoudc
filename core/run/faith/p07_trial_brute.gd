## P07-T03 brute trial ("让晚一击吃到压怒"): an optional goal on top of the L2-04 held-rage practice. The player picks
## the weapon's rhythm and how long the fight goes, then whether to hold the rage, and only after pressing it sees what
## happened: the same start twice, the original path (no trial) and the chosen one, hit by hit on one timeline (the stacks
## each hit had, what it dealt each way, what the early hits gave up and what the late ones got). The goal is met when,
## after the original rage has run out, at least one real own hit dealt more because of the held part: the fight's own
## find line (the held part still in, the split batch gone, a per-stack change that really landed) and that same hit
## taking more off the target than on the original path; never from the keys pressed, a fixed answer, total damage or
## who won. Times are the fight's own fixed-point beats (a hit on the same beat as a batch coming in or running out uses
## the stacks from before that beat), never the rounded seconds on screen.
##
## Every sample is a real [BattleSim] fight with the brute god's real rage rule and [P07BruteDelayEffect] (the L2-04
## samples, your weapon's cooldown and the fight's length set by the choice). Nothing here writes a run, a save, a
## discovery or a reward; items take the practice's uids and the game's counter is put back; the global random stream is
## not used.
class_name P07TrialBrute
extends RefCounted

#region samples (L2-04 scenes)
const S_FAST := "a1_fast"        # one blow of 16 at 1 s: 8 stacks, Hot Temper
const S_ODD := "a1_odd"          # one blow of 10 at 1 s: 5 stacks (3 now, 2 held)
const S_BARE := "a1_bare"        # 8 stacks, no card: nothing per stack
const S_BLOCK := "a2_block"      # a block of 20: the first blow takes nothing, the second gives 10 stacks at 1.4 s
const S_OVERLAP := "a2_overlap"  # a second batch of 4 at 2 s keeps its own clock
const S_BLOOD := "a2_blood"      # 30 stacks with Blood for Blood: the free strike takes the whole gain once
const SAMPLES: Array[String] = [S_FAST, S_ODD, S_BARE, S_BLOCK, S_OVERLAP, S_BLOOD]
#endregion

#region rhythm and length
const R_QUICK := "quick"         # 1 s: strikes on the beats where the held part comes in and the batches run out
const R_FAST := "fast"           # 2 s
const R_SLOW := "slow"           # 2.6 s
const RHYTHMS: Array[String] = [R_QUICK, R_FAST, R_SLOW]
const COOLDOWN := {R_QUICK: 1.0, R_FAST: 2.0, R_SLOW: 2.6}

const L_EARLY := "early"         # 4.5 s: over before the original rage runs out
const L_FULL := "full"           # 8 s
const LENGTHS: Array[String] = [L_EARLY, L_FULL]
const SECONDS := {L_EARLY: 4.5, L_FULL: 8.0}
#endregion

#region gaps (why the goal was not met, the most basic first)
const G_NOT_HELD := "not_held"      # the rage was not held: the chosen path is the original one
const G_CLOSED := "closed"          # the trial is off this fight (see the reason)
const G_NO_SPLIT := "no_split"      # no batch of two or more came
const G_NOT_IN := "not_in"          # the held part never came in (the fight ended or you fell first)
const G_ENDED := "ended"            # the fight ended before the original rage ran out
const G_NO_LATE := "no_late"        # no own hit between the original end and the held part's end
const G_NO_SOURCE := "no_source"    # late hits had more stacks, but nothing turns stacks into damage
const G_NO_CHANGE := "no_change"    # a late hit had the stacks and the source, but the target lost the same
#endregion

const HINT_MAX := 2


static func cooldown_of(rhythm: String) -> float:
	return float(COOLDOWN.get(rhythm, COOLDOWN[R_FAST]))


static func seconds_of(length: String) -> float:
	return float(SECONDS.get(length, SECONDS[L_FULL]))


## The practice overrides for a choice
static func tune(sample: String, rhythm: String, length: String) -> Dictionary:
	var nums: Array = P07BruteDelayPractice.row_of(sample).get("me", [40.0, 2.0])
	return {"me": [float(nums[0]), cooldown_of(rhythm)], "seconds": seconds_of(length)}


## The rage of [param sample]: {hp_per, dur, damage_per, armor_per, step, sources, cards}
static func rage(sample: String) -> Dictionary:
	var cards := P07BruteDelayPractice.cards_of(sample)
	var fx := P07BruteDelayPractice.rage_in(P07BruteDelayPractice.rage_rule(cards))
	return {"hp_per": fx.hp_per_stack, "dur": StatMath.from_float(fx.duration_sec), "damage_per": fx.damage_per, "armor_per": fx.armor_per,
		"step": StatMath.from_float(BruteRage.STEP), "sources": P07BruteDelay.sources_of(fx), "cards": cards}


## What the player reads before choosing: {damage, blows [[t, damage]], hp, block, foe_hp}
static func facts(sample: String) -> Dictionary:
	var row := P07BruteDelayPractice.row_of(sample)
	var blows: Array = []
	for b in row.get("blows", []):
		blows.append([StatMath.from_float(float(b[0])), float(b[1])])
	var nums: Array = row.get("me", [40.0, 2.0])
	return {"damage": float(nums[0]), "blows": blows, "hp": float(row.get("hp", P07BruteDelayPractice.ME_HP)),
		"block": float(row.get("block", 0.0)), "foe_hp": float(row.get("foe_hp", P07BruteDelayPractice.FOE_HP))}


## One fight: the shape of [method P07BruteDelayPractice.run]
static func run(sample: String, rhythm: String, length: String, held: bool) -> Dictionary:
	var mode := P07BruteDelayPractice.MODE_HELD if held else P07BruteDelayPractice.MODE_BASE
	return P07BruteDelayPractice.run(sample, mode, P07BruteDelayPractice.SEED, tune(sample, rhythm, length))


## Own hit times on the original path (fixed point) — the visible schedule, the trial never changes when anything strikes
static func strikes(sample: String, rhythm: String, length: String) -> Array:
	var out: Array = []
	for h in run(sample, rhythm, length, false)["hits"]:
		out.append(int((h as Dictionary)["t"]))
	return out


## The batch that would be held on this start (the fight's first gain of two or more, by the original path's own gain
## lines): {t0, n, now, later, due, end, now_end} ({} = none)
static func plain_batch(r: Dictionary, dur: int) -> Dictionary:
	for g in r.get("gains", []):
		var n := int((g as Array)[1])
		if n >= P07BruteDelay.MIN_GAIN:
			var t0 := int((g as Array)[0])
			var w := P07BruteDelay.times_of(t0, dur)
			var parts := P07BruteDelay.split(n)
			return {"t0": t0, "n": n, "now": parts["now"], "later": parts["later"], "due": w["due"], "end": w["end"], "now_end": w["now_end"]}
	return {}


#region attempt
## The player's choice put to the test on one start. {sample, rhythm, length, held, base, chosen, account (the chosen
## run's trial lines; {} when not held), batch (the batch the hold acts on), rows [{t, base_stacks, stacks, waiting,
## base_raw, raw, base_amount, amount, change, phase}] (own hits in order; phase "early" = before the original rage ran
## out, "late" = after it while the held part runs, "" = otherwise), cost (early hits, what the target lost less),
## got (late hits, what it lost more), net, found {t, amount, base_amount, change} ({} = none), end, met, gaps}
static func attempt(sample: String, rhythm: String, length: String, held: bool) -> Dictionary:
	var base := run(sample, rhythm, length, false)
	var chosen := run(sample, rhythm, length, true) if held else base
	var rg := rage(sample)
	var acc: Dictionary = chosen["account"] if held else {}
	var out := {"sample": sample, "rhythm": rhythm, "length": length, "held": held, "base": base, "chosen": chosen, "account": acc,
		"batch": plain_batch(base, int(rg["dur"])), "rows": [], "cost": 0, "got": 0, "net": 0, "found": {}, "end": int(chosen["end"])}
	var sp: Dictionary = acc.get("split", {})
	var lines: Array = P07BruteDelayPractice.lines(chosen, P07BruteDelayEffect.A_HIT) if held else []
	var bh: Array = base["hits"]
	var ch: Array = chosen["hits"]
	for i in mini(bh.size(), ch.size()):
		var b := bh[i] as Dictionary
		var c := ch[i] as Dictionary
		var t := int(c["t"])
		var line: Dictionary = lines[i] if i < lines.size() else {}
		var phase := ""
		if held and not sp.is_empty():
			if t < int(sp["now_end"]) and int(b["stacks"]) != int(c["stacks"]):
				phase = "early"
			elif bool(line.get("after", false)) and int(c["stacks"]) != int(b["stacks"]):
				phase = "late"
		var row := {"t": t, "base_stacks": int(b["stacks"]), "stacks": int(c["stacks"]), "waiting": int(line.get("held", 0)),
			"base_raw": int(b["raw"]), "raw": int(c["raw"]), "base_amount": int(b["amount"]), "amount": int(c["amount"]),
			"change": int(c["amount"]) - int(b["amount"]), "phase": phase}
		(out["rows"] as Array).append(row)
		if phase == "early":
			out["cost"] = int(out["cost"]) - int(row["change"])
		elif phase == "late":
			out["got"] = int(out["got"]) + int(row["change"])
	out["net"] = int(out["got"]) - int(out["cost"])
	var fd: Dictionary = acc.get("found", {})
	if not fd.is_empty():
		for r in out["rows"]:
			if int((r as Dictionary)["t"]) == int(fd["at"]) and String((r as Dictionary)["phase"]) == "late":
				out["found"] = {"t": int(fd["at"]), "amount": int((r as Dictionary)["amount"]), "base_amount": int((r as Dictionary)["base_amount"]),
					"change": int((r as Dictionary)["change"])}
				break
	out["met"] = met(out)
	out["gaps"] = [] if bool(out["met"]) else gaps(out)
	return out


## The goal: the rage was held and a late hit (after the original rage ran out) really took more off the target for it
static func met(a: Dictionary) -> bool:
	if not bool(a.get("held", false)):
		return false
	var f: Dictionary = a.get("found", {})
	return not f.is_empty() and int(f["change"]) > 0


## Why an attempt missed the goal (G_*), the most basic first
static func gaps(a: Dictionary) -> Array:
	if not bool(a["held"]):
		return [G_NOT_HELD]
	var acc: Dictionary = a["account"]
	if not (acc.get("closed", {}) as Dictionary).is_empty():
		return [G_CLOSED]
	var sp: Dictionary = acc.get("split", {})
	if sp.is_empty():
		return [G_NO_SPLIT]
	if (acc.get("entered", {}) as Dictionary).is_empty():
		return [G_NOT_IN]
	if int(a["end"]) < int(sp["now_end"]):
		return [G_ENDED]
	var late := false
	for r in a["rows"]:
		if String((r as Dictionary)["phase"]) == "late":
			late = true
	if not late:
		return [G_NO_LATE]
	if (((acc.get("open", {}) as Dictionary).get("sources", []) as Array)).is_empty():
		return [G_NO_SOURCE]
	return [G_NO_CHANGE]
#endregion


#region hints
## The hint at [param level] for a missed attempt (1 = the hit that would lose its rage on the original path; 2 = whether
## this fight turns stacks into damage, and what can be changed): [{key, ...}] for the caller to word. Never picks for
## the player
static func hint(a: Dictionary, level: int) -> Array:
	var out: Array = []
	if a.is_empty() or bool(a.get("met", false)) or level <= 0:
		return out
	var bt: Dictionary = a["batch"]
	var base: Dictionary = a["base"]
	if level == 1:
		if bt.is_empty():
			out.append({"key": "no_batch"})
			return out
		out.append({"key": "lose_at", "t": int(bt["now_end"]), "n": int(bt["n"]), "t0": int(bt["t0"])})
		var first := -1
		for h in base["hits"]:
			var t := int((h as Dictionary)["t"])
			# the fight's own beat: a hit on the end beat still has the stacks from before it
			if t > int(bt["now_end"]) and t <= int(bt["end"]):
				first = t
				break
		if int(base["end"]) < int(bt["now_end"]):
			out.append({"key": "ends_before", "t": int(base["end"])})
		elif first >= 0:
			out.append({"key": "late_hit", "t": first, "until": int(bt["end"])})
		else:
			out.append({"key": "no_late_hit", "until": int(bt["end"])})
		return out
	var rg := rage(String(a["sample"]))
	if (rg["sources"] as Array).is_empty():
		out.append({"key": "no_source"})
		out.append({"key": "change_sample"})
		return out
	out.append({"key": "per_stack", "pct": float(rg["damage_per"])})
	var gs: Array = a.get("gaps", [])
	if G_NOT_HELD in gs:
		out.append({"key": "try_hold"})
	if G_ENDED in gs or G_NOT_IN in gs:
		out.append({"key": "change_length"})
	if G_NO_LATE in gs:
		out.append({"key": "change_rhythm"})
	if G_NO_SPLIT in gs or G_CLOSED in gs or G_NO_CHANGE in gs:
		out.append({"key": "change_sample"})
	return out
#endregion


## A read-only example: one blow of 16, a 2 s weapon, the full fight, rage held
static func example() -> Dictionary:
	return attempt(S_FAST, R_FAST, L_FULL, true)
