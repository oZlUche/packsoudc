## P07-T04 nature trial ("护己与接枝"): an optional goal on top of the L2-05 graft practice. The player picks a heal
## sample and the foe's trait, then whether to keep the renewal or graft it, and only after pressing it sees what
## happened: the same start twice, the original path (no graft) and the chosen one, heal by heal with the four reads
## (the Health really restored, the renewal it gave, what went to the foe, what the foe really took), and the guard or the
## reaping on both paths so the cost of grafting can be compared. The goal is met when one heal both left renewal with
## you and made the foe really take wither (the fight's own graft line: kept > 0 and landed > 0); never from the keys
## pressed, a fixed answer, the rated heal, total damage or who won. A heal of 0 or 1 stack keeps the fight's chance; a
## foe that takes no wither is sent some but takes none; a second heal is never grafted again.
##
## Every sample is a real [BattleSim] fight with the nature god's real rule and [P07NatureGraftEffect] (the L2-05
## scenes, the heal's source and the foe's trait set by the choice). Nothing here writes a run, a save, a discovery or a
## reward; items take the practice's uids and the game's counter is put back; the global random stream is not used.
class_name P07TrialNature
extends RefCounted

#region heal samples: {scene, source}
const H_TEN := "ten"           # one draught of 10 after a blow of 20
const H_FIVE := "five"         # one draught of 5
const H_REGEN := "regen"       # 10 as Health regeneration over 2 s (settled beat by beat)
const H_ONE := "one"           # a blow of 1, then a draught of 10: restores 1
const H_FULL := "full"         # no blow: the draught goes over full
const H_LATER := "later"       # 1 first, a bigger one later
const H_TWICE := "twice"       # two draughts of 10
const HEALS: Array[String] = [H_TEN, H_FIVE, H_REGEN, H_ONE, H_FULL, H_LATER, H_TWICE]
const HEAL_ROWS := {
	H_TEN: ["a1_ten", P07NatureGraftPractice.SOURCE_POTION],
	H_FIVE: ["a1_five", P07NatureGraftPractice.SOURCE_POTION],
	H_REGEN: ["a1_ten", P07NatureGraftPractice.SOURCE_REGEN],
	H_ONE: ["a1_one", P07NatureGraftPractice.SOURCE_POTION],
	H_FULL: ["a1_full", P07NatureGraftPractice.SOURCE_POTION],
	H_LATER: ["a1_later", P07NatureGraftPractice.SOURCE_POTION],
	H_TWICE: ["a2_twice", P07NatureGraftPractice.SOURCE_POTION],
}
#endregion

#region foe traits
const F_PLAIN := "plain"       # nothing more
const F_GUARD := "guard"       # you have Sheltering Bark; a blow of 30 at 11 s shows the armour
const F_HARVEST := "harvest"   # you have Reaping; the foe has 152 Health, the reaping can just take it
const F_IMMUNE := "immune"     # the foe takes no wither
const TRAITS: Array[String] = [F_PLAIN, F_GUARD, F_HARVEST, F_IMMUNE]
#endregion

#region gaps (why the goal was not met, the most basic first)
const G_KEPT := "kept"              # the renewal was kept: the chosen path is the original one
const G_NO_HEAL := "no_heal"        # no heal at all
const G_FULL := "full"              # the heals only went over full: no renewal
const G_ONE := "one_stack"          # only gains of one stack: the chance is kept
const G_NO_TARGET := "no_target"    # no foe to take it
const G_IMMUNE := "immune"          # the foe takes no wither: nothing was sent
const G_NOT_TAKEN := "not_taken"    # sent to the foe, but none landed
#endregion

const HINT_MAX := 2


static func scene_of(heal: String) -> String:
	return String((HEAL_ROWS.get(heal, HEAL_ROWS[H_TEN]) as Array)[0])


static func source_of(heal: String) -> String:
	return String((HEAL_ROWS.get(heal, HEAL_ROWS[H_TEN]) as Array)[1])


## The practice overrides for a choice
static func tune(heal: String, foe: String) -> Dictionary:
	var scene := scene_of(heal)
	var row := P07NatureGraftPractice.row_of(scene)
	var out := {"source": source_of(heal), "cards": {}}
	match foe:
		F_GUARD:
			var blows: Array = (row.get("blows", []) as Array).duplicate(true)
			blows.append(P07NatureGraftPractice.GUARD_BLOW)
			out["blows"] = blows
			out["cards"] = {"guard": 1}
		F_HARVEST:
			out["cards"] = {"reap": 1}
			out["foe_hp"] = P07NatureGraftPractice.HARVEST_FOE_HP
		F_IMMUNE:
			out["immune"] = true
	return out


## The nature rule of a choice
static func nature(heal: String, foe: String) -> NatureCycle:
	return P07NatureGraftPractice.nature_in(P07NatureGraftPractice.nature_rule(tune(heal, foe)["cards"]))


## What the player reads before choosing: {heals [[t, rated]], source, blows [[t, damage]], hp, foe_hp, immune, guard
## {every, per, percent} ({} = none), harvest {at, percent} ({} = none)}
static func facts(heal: String, foe: String) -> Dictionary:
	var row := P07NatureGraftPractice.tuned(scene_of(heal), tune(heal, foe))
	var heals: Array = []
	for h in row.get("heals", []):
		heals.append([StatMath.from_float(float(h[0])), float(h[1])])
	var blows: Array = []
	for b in row.get("blows", []):
		blows.append([StatMath.from_float(float(b[0])), float(b[1])])
	var fx := nature(heal, foe)
	var out := {"heals": heals, "source": String(row.get("source", P07NatureGraftPractice.SOURCE_POTION)), "blows": blows,
		"hp": float(row.get("hp", P07NatureGraftPractice.ME_HP)), "foe_hp": float(row.get("foe_hp", P07NatureGraftPractice.FOE_HP)),
		"immune": bool(row.get("immune", false)), "guard": {}, "harvest": {}}
	if fx.guard_every > 0.0:
		out["guard"] = {"every": fx.guard_every, "per": fx.guard_per, "percent": fx.guard_percent}
	if fx.harvest_at > 0.0:
		out["harvest"] = {"at": fx.harvest_at, "percent": fx.harvest_percent}
	return out


## One fight: the shape of [method P07NatureGraftPractice.run]
static func run(heal: String, foe: String, graft: bool) -> Dictionary:
	var mode := P07NatureGraftPractice.MODE_GRAFT if graft else P07NatureGraftPractice.MODE_BASE
	return P07NatureGraftPractice.run(scene_of(heal), mode, P07NatureGraftPractice.SEED, tune(heal, foe))


#region attempt
## The player's choice put to the test on one start. {heal, foe, graft, base, chosen, account (the chosen run's graft
## lines; {} when kept), rows [{t, reason, heal, base_n, n, move, landed}] (each heal that really restored Health, in
## order; base_n / n = renewal it gave on each path; move / landed only on the grafted heal), graft {t, heal, n, keep,
## move, landed} ({} = none), wither [base, chosen] (the foe's at the end), guard {base [[t, used, armor]], chosen},
## harvest {base [t, stacks] or [], chosen}, reaped [base, chosen] (-1 = never), end [base, chosen], met, gaps}
static func attempt(heal: String, foe: String, graft: bool) -> Dictionary:
	var base := run(heal, foe, false)
	var chosen := run(heal, foe, true) if graft else base
	var acc: Dictionary = chosen["account"] if graft else {}
	var g: Dictionary = acc.get("graft", {})
	var gt := -1
	if not g.is_empty():
		gt = int(g["t"])
	var out := {"heal": heal, "foe": foe, "graft": graft, "base": base, "chosen": chosen, "account": acc, "rows": [], "grafted": {},
		"wither": [_last(base, "wither"), _last(chosen, "wither")], "guard": {"base": _guards(base), "chosen": _guards(chosen)},
		"harvest": {"base": base["harvest"], "chosen": chosen["harvest"]}, "reaped": [int(base["reaped"]), int(chosen["reaped"])],
		"end": [int(base["end"]), int(chosen["end"])]}
	for h in chosen["heals"]:
		var t := int((h as Array)[0])
		var row := {"t": t, "reason": String((h as Array)[2]), "heal": int((h as Array)[1]), "base_n": P07NatureGraftPractice.gained_at(base, "renewal", t),
			"n": P07NatureGraftPractice.gained_at(chosen, "renewal", t), "move": 0, "landed": 0}
		if t == gt and int(row["heal"]) == int(g["heal"]):
			row["move"] = int(g["move"])
			row["landed"] = int(g["landed"])
			gt = -1
		(out["rows"] as Array).append(row)
	if not g.is_empty():
		out["grafted"] = {"t": int(g["t"]), "heal": int(g["heal"]), "n": int(g["n"]), "keep": int(g["keep"]), "move": int(g["move"]), "landed": int(g["landed"])}
	out["met"] = met(out)
	out["gaps"] = [] if bool(out["met"]) else gaps(out)
	return out


static func _last(r: Dictionary, key: String) -> int:
	return P07NatureGraftPractice.stacks_at(r, key, int(r["end"]))


## The guard's turns of a run: [[t, renewal used, armour]] (fixed point armour)
static func _guards(r: Dictionary) -> Array:
	var out: Array = []
	var armor: Array = r.get("armor", [])
	for i in (r.get("guards", []) as Array).size():
		var gd: Array = r["guards"][i]
		out.append([int(gd[0]), int(gd[1]), int((armor[i] as Array)[1]) if i < armor.size() else 0])
	return out


## The goal: the renewal was grafted, one heal kept renewal with you and the foe really took wither from it
static func met(a: Dictionary) -> bool:
	var g: Dictionary = a.get("grafted", {})
	return bool(a.get("graft", false)) and not g.is_empty() and int(g["keep"]) > 0 and int(g["landed"]) > 0


## Why an attempt missed the goal (G_*), the most basic first
static func gaps(a: Dictionary) -> Array:
	if not bool(a["graft"]):
		return [G_KEPT]
	var acc: Dictionary = a["account"]
	var why := String((acc.get("end", {}) as Dictionary).get("why", ""))
	match why:
		P07NatureGraft.E_NOT_TAKEN:
			return [G_NOT_TAKEN]
		P07NatureGraft.E_NO_TARGET:
			return [G_NO_TARGET]
		P07NatureGraft.E_IMMUNE:
			return [G_IMMUNE]
		P07NatureGraft.E_ONE:
			return [G_ONE]
		P07NatureGraft.E_FULL:
			return [G_FULL]
	return [G_NO_HEAL]
#endregion


#region hints
## The hint at [param level] for a missed attempt (1 = which heal really gave enough renewal; 2 = how much the foe could
## take, and what can change): [{key, ...}] for the caller to word. Never picks for the player
static func hint(a: Dictionary, level: int) -> Array:
	var out: Array = []
	if a.is_empty() or bool(a.get("met", false)) or level <= 0:
		return out
	var base: Dictionary = a["base"]
	if level == 1:
		var rated: Array = facts(String(a["heal"]), String(a["foe"]))["heals"]
		var real: Array = base["heals"]
		if real.is_empty():
			out.append({"key": "no_real", "rated": rated.size()})
			return out
		var enough := false
		for h in real:
			var t := int((h as Array)[0])
			var n := P07NatureGraftPractice.gained_at(base, "renewal", t)
			out.append({"key": "heal_row", "t": t, "heal": int((h as Array)[1]), "n": n, "enough": n >= P07NatureGraft.MIN_GAIN and not enough})
			if n >= P07NatureGraft.MIN_GAIN:
				enough = true
		return out
	var gs: Array = a.get("gaps", [])
	var any_enough := false
	for h in base["heals"]:
		if P07NatureGraftPractice.gained_at(base, "renewal", int((h as Array)[0])) >= P07NatureGraft.MIN_GAIN:
			any_enough = true
	if not any_enough:
		out.append({"key": "change_heal"})
		return out
	var g: Dictionary = a.get("grafted", {})
	if not g.is_empty():
		out.append({"key": "landed", "move": int(g["move"]), "landed": int(g["landed"])})
	if bool(facts(String(a["heal"]), String(a["foe"]))["immune"]):
		out.append({"key": "immune"})
		out.append({"key": "change_foe"})
	elif G_NO_TARGET in gs:
		out.append({"key": "no_target"})
		out.append({"key": "change_heal"})
	elif G_KEPT in gs:
		out.append({"key": "could_take", "wither": int((a["wither"] as Array)[0])})
		out.append({"key": "try_graft"})
	return out
#endregion


## A read-only example: one draught of 10, a plain foe, grafted
static func example() -> Dictionary:
	return attempt(H_TEN, F_PLAIN, true)
