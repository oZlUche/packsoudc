## Samples and helpers for the "keep one earth card away" rule ([P07EarthPoolPlan]), used by its suite.
## Sample: the real "default" start of tools/p07/earth_pool.gd (free mode, real card table and buff content,
## earth god, level 1, the opening qual slot owed), with [constant REROLLS] rerolls as the pantheon would give.
extends RefCounted

const P := preload("res://tools/p07/earth_pool.gd")
const REROLLS := 2
## Shows in the default trip's first normal batch: the "hit" group keeps it away
const HIT := &"god_earth_thick"
## Needs Compress first: not drawable until Compress is taken, then kept away (the eligibility change)
const MISS := &"god_earth_refine"
## The draft after departing (only the next departure uses it)
const NEXT := &"god_earth_gem"
## An id that is not in the card table (an old save or a typo)
const OLD_ID := &"god_earth_retired"
## Pick policy: Compress when it is offered (it unlocks Refine), otherwise the first card
const PREFER: Array[StringName] = [&"god_earth_compress"]
const BATCHES := 8
## Batch (0-based) rerolled once in each group
const REROLL_AT := 2
## Batches played before the save / load check, and after it
const SAVE_AT := 3
const AFTER_SAVE := 3
const GROUPS: Array[String] = ["none", "hit", "miss"]


## The sample: a real earth start with [constant REROLLS] rerolls (null when no run starts)
static func make_sample() -> RunState:
	var one := P.make("default")
	if one != null:
		one.faith_rerolls = REROLLS
	return one


## Which card the policy takes from [param ids]
static func policy(ids: Array) -> int:
	for want in PREFER:
		var at := ids.find(String(want))
		if at < 0:
			at = ids.find(want)
		if at >= 0:
			return at
	return 0


## What the same state deals without any plan (the default original run): {dealt, draws, after (reroll), left}
static func control_of(src_run: RunState, reroll: bool) -> Dictionary:
	var c := P07EarthPoolPlan.copy_run(src_run)
	var cl := LevelModule.of(c)
	if cl.offer_ids.is_empty() and cl.pending() <= 0:
		P07EarthPoolPlan.level_up(cl)
	var dealt := P07EarthPoolPlan._strs(cl.offer())
	var out := {"dealt": dealt, "draws": cl.draws, "after": [], "left": cl.rerolls_left(), "removed": cl.removed.duplicate(), "removals": cl.removals_used}
	if reroll and cl.reroll():
		out["after"] = P07EarthPoolPlan._strs(cl.offer())
		out["draws"] = cl.draws
		out["left"] = cl.rerolls_left()
	c.dispose()
	return out


## Play [param n] batches of [param s]'s trip (reroll once at [param reroll_at], take by [method policy]).
## Returns one control row per batch ([method control_of] on the state just before it was dealt)
static func play(s: P07EarthPoolPlan, n: int, reroll_at: int = REROLL_AT) -> Array[Dictionary]:
	var controls: Array[Dictionary] = []
	for i in n:
		var lv := s.practice_level()
		if lv.offer_ids.is_empty() and lv.pending() <= 0:
			P07EarthPoolPlan.level_up(lv)
		controls.append(control_of(s.run, i == reroll_at))
		s.next_batch()
		if i == reroll_at:
			s.reroll_batch()
		s.choose_card(policy(lv.offer_ids))
	return controls


## A departed session for [param prefs] with [param n] batches played; the caller closes it
static func group(src: RunState, prefs: Dictionary, n: int = BATCHES) -> Array:
	var s := P07EarthPoolPlan.new(src, prefs)
	s.depart()
	var controls := play(s, n)
	return [s, controls]


static func prefs_of(key: String) -> Dictionary:
	match key:
		"hit":
			return {String(P07EarthPoolPlan.GOD): [String(HIT)]}
		"miss":
			return {String(P07EarthPoolPlan.GOD): [String(MISS)]}
	return {}


## Each batch against its control: [{same_dealt, same_draws, same_left, same_removed, plan_absent}]
static func compare(s: P07EarthPoolPlan, controls: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in mini(controls.size(), s.trip.batches.size()):
		var row: Dictionary = s.trip.batches[i]
		var c: Dictionary = controls[i]
		var rr: Array = row["rerolls"]
		var now: Array = rr[-1]["after"] if not rr.is_empty() else row["dealt"]
		var left := int(rr[-1]["left"][1]) if not rr.is_empty() else int(row["rerolls_left"])
		var draws := int(rr[-1]["draws"][1]) if not rr.is_empty() else int(row["draws"][1])
		var c_now: Array = c["after"] if not (c["after"] as Array).is_empty() else c["dealt"]
		var ban := String(s.trip.ban)
		out.append({"same_dealt": row["dealt"] == c["dealt"] and now == c_now, "same_draws": draws == int(c["draws"]), "same_left": left == int(c["left"]),
			"plan_absent": ban == "" or row["state"] != P07EarthPoolPlan.V_APPLIED or (not (row["dealt"] as Array).has(ban) and not now.has(ban))})
	return out


## Every file under [param dir] (recursive) with its md5: the real save (user://meta.json), a run save, settings.
## Logs and the shader / object caches are left out (the engine writes those by itself)
static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out
