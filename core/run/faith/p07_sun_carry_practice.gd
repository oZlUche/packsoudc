## P07-L2-02: the carry-the-light practice. Every sample is a real [BattleSim] fight with the sun god's real core rule
## (data/faiths/sun.tres), real item definitions (one sample, a1, borrows two weapons' numbers: 40 by day, 80 at night)
## and [P07SunCarryEffect]. Three runs per look: the original path (no trial at all), the same fight with the trial only
## previewing (it must come out the same, line for line), and the fight with the difference really carried.
##
## Groups: "single" = one weapon that gives by day and takes at night; "pair" = two weapons, either can be picked.
## Nothing here is saved; item uids are practice ones and the game's counter is put back.
class_name P07SunCarryPractice
extends RefCounted

const UID_BASE := 1_780_000_000
const SEED := 20261216
const SECONDS := 24.0
const ME_HP := 3000.0
const WEAPON_A := &"pendulum_blade"
const WEAPON_B := &"meteor_maul"
const SHIELD := &"steel_round_shield"
## a1's borrowed numbers: [damage, cooldown]
const A1_A := [40.0, 2.0]
const A1_B := [80.0, 7.0]

const GROUP_SINGLE := "single"
const GROUP_PAIR := "pair"
const GROUPS: Array[String] = [GROUP_SINGLE, GROUP_PAIR]

const MODE_BASE := "base"      # no trial
const MODE_DRY := "dry"        # the trial only previews
const MODE_CARRY := "carry"    # the trial carries

## Samples. hp / block = the foe's (block: a flat block all fight); shield + veil = a foe with a shield whose block grows
## at night (its own sun rule's veil); stamina / regen_stamina = yours; a1 = borrowed numbers
const SCENES := {
	"s_even": {"group": GROUP_SINGLE, "hp": 5000.0},
	"s_short": {"group": GROUP_SINGLE, "hp": 80.0},
	"s_guard": {"group": GROUP_SINGLE, "hp": 5000.0, "shield": true, "veil": 1100.0},
	"s_drained": {"group": GROUP_SINGLE, "hp": 5000.0, "stamina": 30.0, "regen_stamina": 0.2},
	"p_a1": {"group": GROUP_PAIR, "hp": 5000.0, "a1": true},
	"p_even": {"group": GROUP_PAIR, "hp": 5000.0},
	"p_short": {"group": GROUP_PAIR, "hp": 170.0},
	"p_block": {"group": GROUP_PAIR, "hp": 5000.0, "block": 38.0},
	"p_guard": {"group": GROUP_PAIR, "hp": 5000.0, "shield": true, "veil": 1100.0},
}
const SINGLE_SCENES: Array[String] = ["s_even", "s_short", "s_guard", "s_drained"]
const PAIR_SCENES: Array[String] = ["p_a1", "p_even", "p_short", "p_block", "p_guard"]

static var _items: ItemDatabase = null


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


static func scenes_of(group: String) -> Array[String]:
	return PAIR_SCENES if group == GROUP_PAIR else SINGLE_SCENES


static func group_of(scene: String) -> String:
	return String((SCENES.get(scene, {}) as Dictionary).get("group", GROUP_SINGLE))


static func is_borrowed(scene: String) -> bool:
	return bool((SCENES.get(scene, {}) as Dictionary).get("a1", false))


## The weapons of [param scene]'s group: "a" (and "b" in a pair)
static func keys_of(scene: String) -> Array[String]:
	return ["a", "b"] if group_of(scene) == GROUP_PAIR else ["a"]


## The sun god's core rule as the data compiles it; [param tune] sets fields of its [SunCycle] (tests: eclipse, rest...)
static func sun_rule(tune: Dictionary = {}) -> AbilityRule:
	var rule := P07SunCarry.sun_perk().rule_for(null)
	var e := rule.effects[0] as SunCycle
	for k in tune:
		e.set(k, tune[k])
	return rule


static func sun_effect(rule: AbilityRule) -> SunCycle:
	for fx in rule.effects:
		if fx is SunCycle:
			return fx as SunCycle
	return null


## Weapon [param key] of [param scene] (a1 borrows numbers onto copies of the real definitions)
static func weapon_def(scene: String, key: String) -> ItemDef:
	var base := items().get_def(WEAPON_A if key == "a" else WEAPON_B)
	if not is_borrowed(scene) or base == null:
		return base
	var nums: Array = A1_A if key == "a" else A1_B
	var d := base.duplicate() as ItemDef
	d.combat = base.combat.duplicate() as CombatProfile
	d.combat.base_stats = base.combat.base_stats.duplicate()
	d.combat.base_stats["damage"] = float(nums[0])
	var rules: Array[AbilityRule] = []
	for r in base.combat.rules:
		var rr := (r as AbilityRule).duplicate() as AbilityRule
		if rr.cadence is CooldownCadence:
			rr.cadence = rr.cadence.duplicate() as CooldownCadence
			(rr.cadence as CooldownCadence).seconds = float(nums[1])
		rules.append(rr)
	d.combat.rules = rules
	return d


## Build with practice uids; the game's counter is put back
static func _guarded(build: Callable) -> Variant:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var out: Variant = build.call()
	ItemInstance._next_uid = saved
	return out


## Your side in [param scene]: {spec, uids {a, b}}. [param mode] = MODE_*; [param recv] = "a" / "b" (the pick);
## [param sun_tune] tunes the sun rule; [param recv_uid] overrides the pick's uid (tests: a pick that is not there)
static func me(scene: String, recv: String, mode: String, sun_tune: Dictionary = {}, recv_uid: int = -1) -> Dictionary:
	var row: Dictionary = SCENES.get(scene, SCENES["s_even"])
	return _guarded(func() -> Dictionary:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		var uids := {}
		var at := {"a": Vector2i(0, 0), "b": Vector2i(1, 0)}
		for key in keys_of(scene):
			var inst := ItemInstance.create(weapon_def(scene, key))
			b.place(inst, at[key], 0)
			uids[key] = inst.uid
		var rules: Array[AbilityRule] = [sun_rule(sun_tune)]
		if mode != MODE_BASE:
			var uid := recv_uid if recv_uid >= 0 else int(uids.get(recv, 0))
			rules.append(P07SunCarryEffect.rule_for(uid, -1.0, mode == MODE_DRY))
		var base := CombatantBaseline.with_hp(ME_HP)
		if row.has("stamina"):
			base.base_stats["max_stamina"] = float(row["stamina"])
		if row.has("regen_stamina"):
			base.base_stats["regen_stamina"] = float(row["regen_stamina"])
		return {"spec": BattleCompiler.compile_board(b, base, [] as Array[StatModifier], rules), "uids": uids}) as Dictionary


## The foe of [param scene]: no weapon; Health, maybe a flat block, maybe a shield with a night veil
static func foe_spec(scene: String) -> CombatantSpec:
	var row: Dictionary = SCENES.get(scene, SCENES["s_even"])
	return _guarded(func() -> CombatantSpec:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		var rules: Array[AbilityRule] = []
		if bool(row.get("shield", false)):
			b.place(ItemInstance.create(items().get_def(SHIELD)), Vector2i(0, 0), 0)
			rules.append(sun_rule({"veil": float(row.get("veil", 0.0))}))
		var base := CombatantBaseline.with_hp(float(row.get("hp", 5000.0)))
		if float(row.get("block", 0.0)) > 0.0:
			base.base_stats[String(BattleStats.BLOCK)] = float(row["block"])
		return BattleCompiler.compile_board(b, base, [] as Array[StatModifier], rules)) as CombatantSpec


static func seconds_of(scene: String) -> float:
	return float((SCENES.get(scene, {}) as Dictionary).get("seconds", SECONDS))


## One fight: {scene, group, recv, mode, borrowed, uids, end, winner, dead_at, foe_hp, fires [[t, key]], skipped
## [[t, key]], hits [{t, key, raw, landed, crit}], dealt (sum of landed), lines, account, rolls [[t, purpose, value]],
## sig}. Keys of weapons are "a" / "b"
static func run(scene: String, recv: String, mode: String, seed_value: int = SEED, sun_tune: Dictionary = {}, recv_uid: int = -1) -> Dictionary:
	var mine := me(scene, recv, mode, sun_tune, recv_uid)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var trace := BattleTrace.new()
	var res := BattleSim.run(mine["spec"] as CombatantSpec, foe_spec(scene), rng, seconds_of(scene), null, trace)
	var uids: Dictionary = mine["uids"]
	var keys := {}
	for k in uids:
		keys[int(uids[k])] = String(k)
	var out := {"scene": scene, "group": group_of(scene), "recv": recv, "mode": mode, "borrowed": is_borrowed(scene), "uids": uids,
		"end": res.duration, "winner": res.winner, "dead_at": -1, "foe_hp": 0, "fires": [], "skipped": [], "hits": [], "dealt": 0}
	var hp := StatMath.from_float(float((SCENES.get(scene, {}) as Dictionary).get("hp", 5000.0)))
	for raw in res.log:
		var e := raw as BattleEvent
		match e.name:
			BattleEvent.ITEM_FIRED:
				if e.side == 0 and keys.has(e.get_int(&"uid")):
					(out["fires"] as Array).append([e.time, keys[e.get_int(&"uid")]])
			BattleEvent.ITEM_SKIPPED:
				if e.side == 0 and keys.has(e.get_int(&"uid")):
					(out["skipped"] as Array).append([e.time, keys[e.get_int(&"uid")]])
			BattleEvent.DAMAGE:
				if e.side == 1 and e.get_int(&"source_side", -1) == 0 and keys.has(e.get_int(&"uid")) and not e.get_bool(&"pure"):
					var landed := e.get_int(&"absorbed") + e.get_int(&"amount")
					(out["hits"] as Array).append({"t": e.time, "key": keys[e.get_int(&"uid")], "raw": e.get_int(&"raw"), "landed": landed,
						"crit": e.get_bool(&"crit"), "cancelled": e.get_bool(&"cancelled")})
					out["dealt"] = int(out["dealt"]) + landed
			BattleEvent.RESOURCE_CHANGED:
				if e.side == 1 and String(e.payload.get("key", "")) == String(BattleStats.RES_HP):
					hp = int(e.payload.get("current", hp))
			BattleEvent.DIED:
				if e.side == 1 and int(out["dead_at"]) < 0:
					out["dead_at"] = e.time
	out["foe_hp"] = hp
	out["lines"] = P07SunCarry.lines_of(res.log)
	out["account"] = P07SunCarry.account(out["lines"])
	var rolls: Array = []
	for row in trace.of_kind(BattleTrace.RNG):
		rolls.append([int(row["t"]), String((row["data"] as Dictionary).get("purpose", "")), int((row["data"] as Dictionary).get("value", 0))])
	out["rolls"] = rolls
	out["sig"] = _sig(res.log)
	return out


## A short text of a fight's log without the trial's own lines (event names, sides, times, amounts, raws)
static func _sig(events: Array) -> String:
	var parts: PackedStringArray = []
	for raw in events:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P07SunCarry.KEY:
			continue
		parts.append("%s/%d/%d/%d/%d" % [e.name, e.side, e.time, e.get_int(&"amount", e.get_int(&"delta")), e.get_int(&"raw")])
	return str(hash("|".join(parts)))


## The three runs of a look at [param scene] with pick [param recv]: {base, keep (= the preview), carry, checks}. checks:
## same_as_base (the preview changed nothing), fires_same / rolls_same (up to the earlier end: the same strikes at the same
## moments and the same random draws, so night haste and crits are untouched), window (that earlier end)
static func compare(scene: String, recv: String, seed_value: int = SEED) -> Dictionary:
	var base := run(scene, recv, MODE_BASE, seed_value)
	var keep := run(scene, recv, MODE_DRY, seed_value)
	var carry := run(scene, recv, MODE_CARRY, seed_value)
	var window := mini(int(base["end"]), int(carry["end"]))
	if int(base["dead_at"]) >= 0:
		window = mini(window, int(base["dead_at"]))
	if int(carry["dead_at"]) >= 0:
		window = mini(window, int(carry["dead_at"]))
	var checks := {"same_as_base": String(base["sig"]) == String(keep["sig"]), "window": window,
		"fires_same": _upto(base["fires"], window) == _upto(carry["fires"], window),
		"rolls_same": _upto(base["rolls"], window) == _upto(carry["rolls"], window),
		"fires": [_upto(base["fires"], window).size(), _upto(carry["fires"], window).size()],
		"rolls": [_upto(base["rolls"], window).size(), _upto(carry["rolls"], window).size()]}
	return {"base": base, "keep": keep, "carry": carry, "checks": checks}


## The rows of [param rows] ([t, ...]) before [param t] (a row at the earlier end itself is left out: one side may already
## have stopped there)
static func _upto(rows: Array, t: int) -> Array:
	var out: Array = []
	for r in rows:
		if int((r as Array)[0]) < t:
			out.append(r)
	return out


## The hit of [param run_out] at time [param t] by weapon [param key] ({} = none)
static func hit_at(run_out: Dictionary, t: int, key: String) -> Dictionary:
	for h in run_out["hits"]:
		if int((h as Dictionary)["t"]) == t and String((h as Dictionary)["key"]) == key:
			return h
	return {}


## The weapon key of uid [param uid] in [param run_out] ("" = none)
static func key_of(run_out: Dictionary, uid: int) -> String:
	var uids: Dictionary = run_out["uids"]
	for k in uids:
		if int(uids[k]) == uid:
			return String(k)
	return ""
