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


## The foe of [param scene] as the fight starts, as [method P07HuntSplit.facts_of] reads it
static func foe_facts(scene: String) -> Dictionary:
	return P07HuntSplit.facts_of(CombatantRuntime.from_spec(foe_spec(scene), 1))


## One fight at [param scene]: [param primary] ("" = the recommendation), [param secondary] ("" = the original single
## target). [param real_rule] = use the shared [HuntDismantle] itself (only for the original, to compare against).
## {scene, primary, secondary, plan {primary, secondary, split, reason}, stages: [{stage, t, kind, target, percent, why,
## before, after}], hits_raw (the fight's hits, [method P07HuntSplit.hits_of]), hits (see [method P07HuntSplit.points]),
## dead_at (when the foe fell, -1 = never), end (fixed-point seconds), winner, me_hp, foe_hp, cuts {target: [before,
## after]}, discovered, log_size, marks, sig}
static func run(scene: String, primary: StringName, secondary: StringName, real_rule: bool = false, seed_value: int = SEED) -> Dictionary:
	var rule := hunt_rule() if real_rule else P07HuntSplitEffect.swap_into(hunt_rule(), primary, secondary)
	if real_rule:
		(rule.effects[0] as HuntDismantle).mark = primary
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var res := BattleSim.run(me_spec(rule), foe_spec(scene), rng, SECONDS)
	var out := {"scene": scene, "primary": String(primary), "secondary": String(secondary), "plan": {}, "stages": [], "end": res.duration,
		"winner": res.winner, "me_hp": 0, "foe_hp": 0, "cuts": {}, "discovered": false, "log_size": res.log.size(), "marks": []}
	var dead_at := -1
	var hp := [StatMath.from_float(ME_HP), StatMath.from_float(float((FOES.get(scene, FOES[SCENE_DUMMY]) as Array)[0]))]
	for raw in res.log:
		var e := raw as BattleEvent
		match e.name:
			BattleEvent.EFFECT_RESOLVED:
				var key := String(e.payload.get("key", ""))
				if key == P07HuntSplitEffect.KEY + "_plan":
					out["plan"] = {"primary": String(e.payload["primary"]), "secondary": String(e.payload["secondary"]), "split": bool(e.payload["split"]),
						"reason": String(e.payload["reason"])}
				elif key == P07HuntSplitEffect.KEY:
					(out["stages"] as Array).append({"stage": int(e.payload["stage"]), "t": e.time, "kind": String(e.payload["kind"]),
						"target": String(e.payload["target"]), "percent": int(e.payload["percent"]), "why": String(e.payload["why"]),
						"before": e.payload["before"], "after": e.payload["after"]})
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
		var field := _field(key)
		var b := int((s["before"] as Dictionary).get(field, 0))
		var a := int((s["after"] as Dictionary).get(field, 0))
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


## The original next to the split at [param scene]: {single: run(single target), split: run(split)}
static func compare(scene: String, single: StringName, primary: StringName, secondary: StringName) -> Dictionary:
	return {"single": run(scene, single, &""), "split": run(scene, primary, secondary)}
