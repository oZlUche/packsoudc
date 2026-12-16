## P07-L2-01 hunt split practice: the same fight twice on copies, the original single-target dismantle (the
## recommendation or a hand-picked target) against a split (two different targets the foe has, in an order), with the
## real hunt numbers, real items and the real battle rules. Each run books when the points came, which stage went
## where, the foe's numbers before and after, when the fight ended and who won.
##
## Real: the hunt perk and its rule (data/faiths/hunt.tres), item definitions, the compiler, [BattleSim] and its rules.
## Constructed: the practice foes (stats written for the practice, carrying a real weapon or nothing), the player's
## board (one real weapon), the fixed seed. Items take uids from [constant UID_BASE] on and the game's counter is put
## back; the global random stream is not used.
class_name P07HuntSplitPractice
extends RefCounted

const UID_BASE := 1_770_000_000
const SECONDS := 30.0
const SEED := 20261216
const ME_HP := 400.0
const ME_WEAPON := &"hand_axe"
const FOE_WEAPON := &"shortbow"
const SCENE_ARMORED := "armored"         # armour 100, regen 10 a second, a bow
const SCENE_REGEN := "regen_tempo"       # no armour, regen 10 a second, a bow
const SCENE_CLOSE := "close"             # as above with less Health: where the second stage goes decides the kill
const SCENE_SHORT := "short"             # falls before the second stage comes
const SCENE_TEMPO := "tempo_only"        # only a bow: one target
const SCENE_DUMMY := "dummy"             # nothing to take: exposed
const SCENES: Array[String] = [SCENE_ARMORED, SCENE_REGEN, SCENE_CLOSE, SCENE_SHORT, SCENE_TEMPO, SCENE_DUMMY]
## Borrowed comparisons (the design's 借物对照): no fight, a written foe and a written list of your effective hits only
## (nothing else hits, nothing is absorbed), booked by [method P07HuntSplit.judge]
const SCENE_A1 := "a1"                   # armour max 100 and full, regen 10 a second
const SCENE_A1_BARE := "a1_bare"         # the same with no armour left
const BORROWED: Array[String] = [SCENE_A1, SCENE_A1_BARE]
const ALL_SCENES: Array[String] = [SCENE_A1, SCENE_A1_BARE, SCENE_ARMORED, SCENE_REGEN, SCENE_CLOSE, SCENE_SHORT, SCENE_TEMPO, SCENE_DUMMY]
## The borrowed hits: [constant BORROWED_HITS] of them, one every [constant BORROWED_STEP] seconds, [constant BORROWED_HIT] each
const BORROWED_HITS := 8
const BORROWED_STEP := 1.0
const BORROWED_HIT := 6.0
## Practice foes: [max_hp, max_armor, regen_hp, weapon]
const FOES := {
	SCENE_ARMORED: [300.0, 100.0, 10.0, FOE_WEAPON],
	SCENE_REGEN: [300.0, 0.0, 10.0, FOE_WEAPON],
	SCENE_CLOSE: [24.0, 0.0, 10.0, FOE_WEAPON],
	SCENE_SHORT: [26.0, 0.0, 1.0, FOE_WEAPON],
	SCENE_TEMPO: [300.0, 0.0, 0.0, FOE_WEAPON],
	SCENE_DUMMY: [300.0, 0.0, 0.0, &""],
}

static var _items: ItemDatabase = null


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


## The hunt rule as the god compiles it (the real perk)
static func hunt_rule() -> AbilityRule:
	return P07HuntSplit.hunt_perk().rule_at()


## The dismantle inside [method hunt_rule]
static func hunt_effect() -> HuntDismantle:
	for fx in hunt_rule().effects:
		if fx is HuntDismantle:
			return fx as HuntDismantle
	return null


## Build specs with practice uids; the game's counter is put back
static func _guarded(build: Callable) -> Variant:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var out: Variant = build.call()
	ItemInstance._next_uid = saved
	return out


## The practice foe of [param scene]
static func foe_spec(scene: String) -> CombatantSpec:
	var row: Array = FOES.get(scene, FOES[SCENE_DUMMY])
	return _guarded(func() -> CombatantSpec:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		var weapon := StringName(row[3])
		if weapon != &"" and items().get_def(weapon) != null:
			b.place(ItemInstance.create(items().get_def(weapon)), Vector2i(0, 0), 0)
		var base := CombatantBaseline.with_hp(float(row[0]))
		if float(row[1]) > 0.0:
			base.base_stats[String(BattleStats.MAX_ARMOR)] = float(row[1])
		if float(row[2]) > 0.0:
			base.base_stats[String(BattleStats.REGEN_HP)] = float(row[2])
		return BattleCompiler.compile_board(b, base)) as CombatantSpec


## You: one real weapon and the hunt rule [param rule]
static func me_spec(rule: AbilityRule) -> CombatantSpec:
	return _guarded(func() -> CombatantSpec:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		b.place(ItemInstance.create(items().get_def(ME_WEAPON)), Vector2i(0, 0), 0)
		var rules: Array[AbilityRule] = []
		if rule != null:
			rules.append(rule)
		return BattleCompiler.compile_board(b, CombatantBaseline.with_hp(ME_HP), [] as Array[StatModifier], rules)) as CombatantSpec


## The foe of [param scene] as the fight starts, as [method P07HuntSplit.facts_of] reads it (a borrowed scene: its
## written numbers)
static func foe_facts(scene: String) -> Dictionary:
	if is_borrowed(scene):
		return borrowed_facts(scene)
	return P07HuntSplit.facts_of(CombatantRuntime.from_spec(foe_spec(scene), 1))


## The foe's max Health at [param scene] (0 for a borrowed one)
static func foe_hp(scene: String) -> float:
	return 0.0 if is_borrowed(scene) else float((FOES.get(scene, FOES[SCENE_DUMMY]) as Array)[0])


static func is_borrowed(scene: String) -> bool:
	return scene in BORROWED


## The written foe of a borrowed scene: armour max 100 (full, or none left), regen 10 a second, one rule
static func borrowed_facts(scene: String) -> Dictionary:
	return {"armor_max": StatMath.from_float(100.0), "armor": StatMath.from_float(100.0) if scene == SCENE_A1 else 0,
		"regen": StatMath.from_float(10.0), "rules": 1, "slow": 0, "vuln": 0, "dead": false}


## The written hits of a borrowed scene: your weapon (side 0) on the foe (side 1), all effective
static func borrowed_hits() -> Array:
	var out: Array = []
	for i in BORROWED_HITS:
		out.append({"t": StatMath.from_float(BORROWED_STEP * (i + 1)), "from": 0, "on": 1, "uid": UID_BASE, "route": DamagePacket.Route.ATTACK,
			"cancelled": false, "amount": StatMath.from_float(BORROWED_HIT)})
	return out


## A borrowed scene booked by [method P07HuntSplit.judge], in the shape of [method run] (no fight: winner -1, no
## Health, no log; constructed = true)
static func borrowed(scene: String, primary: StringName, secondary: StringName) -> Dictionary:
	var f := borrowed_facts(scene)
	var p := P07HuntSplit.plan(primary, secondary, f)
	var hits := borrowed_hits()
	var j := P07HuntSplit.judge(P07HuntSplit.params(), p, hits, 0, f)
	var stages: Array = []
	for raw in j["stages"]:
		var s := raw as Dictionary
		stages.append({"stage": s["stage"], "t": s["t"], "pt": s["pt"], "kind": String(s["kind"]), "target": String(s["target"]),
			"percent": s["percent"], "why": String(s["why"]), "from": s["before"], "to": s["after"]})
	return {"scene": scene, "primary": String(primary), "secondary": String(secondary), "constructed": true,
		"plan": {"primary": String(p["primary"]), "secondary": String(p["secondary"]), "split": p["split"], "reason": String(p["reason"])},
		"stages": stages, "end": int((hits.back() as Dictionary)["t"]), "winner": -1, "me_hp": -1, "foe_hp": -1, "cuts": j["cuts"],
		"discovered": j["discovered"], "log_size": 0, "marks": [], "hits_raw": hits, "dead_at": -1, "hits": j["rows"], "sig": ""}


## One fight at [param scene]: [param primary] ("" = the recommendation), [param secondary] ("" = the original single
## target). [param real_rule] = use the shared [HuntDismantle] itself (only for the original, to compare against).
## A borrowed scene goes to [method borrowed]. {scene, primary, secondary, constructed, plan {primary, secondary, split,
## reason}, stages: [{stage, t, pt, kind, target, percent, why, before, after (the foe's facts), from, to (the target's
## value)}], hits_raw (the fight's hits, [method P07HuntSplit.hits_of]), hits (see [method P07HuntSplit.points]),
## dead_at (when the foe fell, -1 = never), end (fixed-point seconds), winner, me_hp, foe_hp, cuts {target: [before,
## after]}, discovered, log_size, marks, sig}
static func run(scene: String, primary: StringName, secondary: StringName, real_rule: bool = false, seed_value: int = SEED) -> Dictionary:
	if is_borrowed(scene):
		return borrowed(scene, primary, secondary)
	var rule := hunt_rule() if real_rule else P07HuntSplitEffect.swap_into(hunt_rule(), primary, secondary)
	if real_rule:
		(rule.effects[0] as HuntDismantle).mark = primary
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var res := BattleSim.run(me_spec(rule), foe_spec(scene), rng, SECONDS)
	var out := {"scene": scene, "primary": String(primary), "secondary": String(secondary), "constructed": false, "plan": {}, "stages": [], "end": res.duration,
		"winner": res.winner, "me_hp": 0, "foe_hp": 0, "cuts": {}, "discovered": false, "log_size": res.log.size(), "marks": []}
	var dead_at := -1
	var hp := [StatMath.from_float(ME_HP), StatMath.from_float(foe_hp(scene))]
	var par := P07HuntSplit.params()
	for raw in res.log:
		var e := raw as BattleEvent
		match e.name:
			BattleEvent.EFFECT_RESOLVED:
				var key := String(e.payload.get("key", ""))
				if key == P07HuntSplitEffect.KEY + "_plan":
					out["plan"] = {"primary": String(e.payload["primary"]), "secondary": String(e.payload["secondary"]), "split": bool(e.payload["split"]),
						"reason": String(e.payload["reason"])}
				elif key == P07HuntSplitEffect.KEY:
					var field := _field(String(e.payload["target"]))
					(out["stages"] as Array).append({"stage": int(e.payload["stage"]), "t": e.time,
						"pt": int(par["stage2"]) if int(e.payload["stage"]) >= 2 else int(par["stage1"]), "kind": String(e.payload["kind"]),
						"target": String(e.payload["target"]), "percent": int(e.payload["percent"]), "why": String(e.payload["why"]),
						"before": e.payload["before"], "after": e.payload["after"], "from": int((e.payload["before"] as Dictionary).get(field, 0)),
						"to": int((e.payload["after"] as Dictionary).get(field, 0))})
				elif key == "hunt_mark" or key.begins_with("hunt_stage"):
					(out["marks"] as Array).append([e.time, key, String(e.payload.get("arg", ""))])
			BattleEvent.RESOURCE_CHANGED:
				if String(e.payload.get("key", "")) == String(BattleStats.RES_HP) and e.side >= 0 and e.side <= 1:
					hp[e.side] = int(e.payload.get("current", hp[e.side]))
			BattleEvent.DIED:
				if e.side == 1 and dead_at < 0:
					dead_at = e.time
	out["me_hp"] = hp[0]
	out["foe_hp"] = hp[1]
	out["hits_raw"] = P07HuntSplit.hits_of(res.log)
	out["dead_at"] = dead_at
	out["hits"] = P07HuntSplit.points(out["hits_raw"], 0, hunt_effect().point_gap_sec, dead_at)
	out["sig"] = _sig(res.log)
	var cuts := {}
	for raw in out["stages"]:
		var s := raw as Dictionary
		var key := String(s["target"])
		var b := int(s["from"])
		var a := int(s["to"])
		if not cuts.has(key):
			cuts[key] = [b, a]
		else:
			(cuts[key] as Array)[1] = a
		if int(s["stage"]) == 2 and String(s["kind"]) == P07HuntSplit.D_REPLACE and a != b:
			out["discovered"] = true
	out["cuts"] = cuts
	return out


## The facts field a target changes
static func _field(target: String) -> String:
	match StringName(target):
		P07HuntSplit.ARMOR:
			return "armor"
		P07HuntSplit.REGEN:
			return "regen"
		P07HuntSplit.TEMPO:
			return "slow"
	return "vuln"


## A short text of a fight's log (event names, sides, times and amounts): two runs with the same text went the same way
static func _sig(events: Array) -> String:
	var parts: PackedStringArray = []
	for raw in events:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("key", "")).begins_with(P07HuntSplitEffect.KEY):
			continue     # the practice's own booking lines
		parts.append("%s/%d/%d/%d" % [e.name, e.side, e.time, e.get_int(&"amount", e.get_int(&"delta"))])
	return str(hash("|".join(parts)))


## The original next to the split at [param scene]: {single: run(single target), split: run(split)} (borrowed scenes
## booked the same way)
static func compare(scene: String, single: StringName, primary: StringName, secondary: StringName) -> Dictionary:
	return {"single": run(scene, single, &""), "split": run(scene, primary, secondary)}
