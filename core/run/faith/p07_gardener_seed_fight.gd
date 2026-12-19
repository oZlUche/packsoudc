## P07-L2-11: the gardener's fights for the practice (never a real run's fight).
##
## The gardener has no character data in the game yet: a constructed fighter with the values the plan gives it (220
## Health, 110 stamina, 8 a second back, a board of 8 x 6) holding a real shortsword (stamina cost kept) and a real
## salve (45 Health once, at 40% Health or lower). The crops are carried, not laid out: they only count for the pouch.
## The foe is a constructed one: a borrowed common sword with stated damage and cooldown and lots of Health, so each
## scene shows exactly the hits it names. "salve_full" is a constructed salve that heals as soon as stamina is spent
## (at full Health: not an effective heal).
##
## One fight: [method play] (a scene and its tune) or [method play_plan] (a plan made by the practice). Fights use
## temporary uids (the global counter is handed back) and their own random stream.
class_name P07GardenerSeedFight
extends RefCounted

const R := preload("res://core/run/faith/p07_gardener_seed.gd")

const UID_BASE := 1_811_000_000
const FOE_UID_BASE := 1_811_000_500
const SEED := 20261216
const SECONDS := 12.0
const FOE_HP := 5000.0
const BORROW := &"shortsword"
const BASE := {"max_hp": 220.0, "max_stamina": 110.0, "regen_stamina": 8.0}
const BOARD := Vector2i(8, 6)
const SALVE_FULL := "salve_full"

const KITS := {"std": ["shortsword", "salve"], "full": ["shortsword", SALVE_FULL, "salve"], "bare": ["shortsword"]}

const FOE_DEFAULT := [{"dmg": 30.0, "cd": 1.5}]
const FOE_HARD := [{"dmg": 60.0, "cd": 1.0}]
## A scene: kinds (counted kinds at the start), held, soup (06S1 used), kit (a key of [constant KITS]), foe, seconds
const SCENES := {
	"a1_none": {"kinds": 0, "held": []},
	"a1_one": {"kinds": 1, "held": []},
	"a1_four": {"kinds": 4, "held": []},
	"a1_mix": {"kinds": 4, "held": ["06P1"], "foe": FOE_HARD, "seconds": 4.5},
	"a1_mix_two": {"kinds": 2, "held": ["06P1"], "foe": FOE_HARD, "seconds": 4.5},
	"a1_mix_one": {"kinds": 1, "held": ["06P1"], "foe": FOE_HARD, "seconds": 4.5},
	"a1_mix_full": {"kinds": 4, "held": ["06P1"], "kit": "full", "foe": [{"dmg": 60.0, "cd": 2.0}], "seconds": 8.5},
	"a1_soup": {"kinds": 0, "held": ["06S1"], "soup": true, "kit": "bare", "foe": FOE_HARD, "seconds": 2.5},
	"a1_soup_half": {"kinds": 0, "held": ["06S1"], "soup": true, "kit": "bare", "foe": [{"dmg": 55.0, "cd": 1.0}],
		"seconds": 2.5},
	"a1_soup_full": {"kinds": 0, "held": ["06S1"], "soup": true, "kit": "bare", "foe": FOE_HARD, "seconds": 0.5},
	"a1_soup_lethal": {"kinds": 0, "held": ["06S1"], "soup": true, "kit": "bare", "foe": [{"dmg": 230.0, "cd": 1.0}],
		"seconds": 1.5},
	"a1_soup_mix": {"kinds": 3, "held": ["06S1", "06P1"], "soup": true, "foe": FOE_HARD, "seconds": 3.5},
}
const SCENE_ORDER: Array[String] = ["a1_none", "a1_one", "a1_four", "a1_mix", "a1_mix_two", "a1_mix_one", "a1_mix_full",
	"a1_soup", "a1_soup_half", "a1_soup_full", "a1_soup_lethal", "a1_soup_mix"]


static func items() -> ItemDatabase:
	return R.items()


static func row_of(scene: String) -> Dictionary:
	return SCENES.get(scene, SCENES["a1_none"])


## What plays in a fight with [param kinds] counted kinds: {kinds, shield, p1, soup}
static func plan_of(kinds: int, held: Array, soup: bool) -> Dictionary:
	var k := clampi(kinds, 0, int(R.NUMBERS["max_kinds"]))
	return {"kinds": k, "shield": k * int(R.NUMBERS["per_kind"]),
		"p1": R.mix_extra(k) if held.has("06P1") else 0,
		"soup": int(R.NUMBERS["s1_heal"]) if soup and held.has("06S1") else 0}


#region building
static func borrowed(id: StringName, nums: Dictionary) -> ItemDef:
	var base := items().get_def(id)
	if base == null or nums.is_empty():
		return base
	var d := base.duplicate() as ItemDef
	d.combat = base.combat.duplicate() as CombatProfile
	d.combat.base_stats = base.combat.base_stats.duplicate()
	if nums.has("dmg"):
		d.combat.base_stats["damage"] = float(nums["dmg"])
	if nums.has("crit"):
		d.combat.base_stats["crit_chance"] = float(nums["crit"])
	var rules: Array[AbilityRule] = []
	for r in base.combat.rules:
		var rr := (r as AbilityRule).duplicate() as AbilityRule
		if rr.cadence is CooldownCadence and nums.has("cd"):
			rr.cadence = rr.cadence.duplicate() as CooldownCadence
			(rr.cadence as CooldownCadence).seconds = float(nums["cd"])
		var costs: Array[Cost] = []
		for cost in rr.costs:
			if not (cost is ResourceCost):
				costs.append(cost)
		rr.costs = costs
		rules.append(rr)
	d.combat.rules = rules
	return d


## The constructed salve: heals once as soon as stamina is spent
static func salve_full() -> ItemDef:
	var base := items().get_def(&"salve")
	if base == null:
		return null
	var d := base.duplicate() as ItemDef
	d.combat = base.combat.duplicate() as CombatProfile
	var rules: Array[AbilityRule] = []
	for r in base.combat.rules:
		var rr := (r as AbilityRule).duplicate() as AbilityRule
		if rr.trigger is OnResourceBelow:
			var t := OnResourceBelow.new()
			t.resource_key = BattleStats.RES_STAMINA
			t.percent = 99
			rr.trigger = t
		rules.append(rr)
	d.combat.rules = rules
	return d


static func _guarded(build: Callable, base: int = UID_BASE) -> Variant:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = base
	var out: Variant = build.call()
	ItemInstance._next_uid = saved
	return out


static func baseline() -> CombatantBaseline:
	var b := CombatantBaseline.new()
	b.base_stats = BASE.duplicate()
	return b


## The gardener: {spec, keys {key: uid}}
static func me(plan: Dictionary, kit: String = "std") -> Dictionary:
	return _guarded(_me.bind(plan, kit)) as Dictionary


static func _me(plan: Dictionary, kit: String) -> Dictionary:
	var b := GridInventory.new(BOARD, 1, false)
	var keys := {}
	for k in KITS.get(kit, KITS["std"]):
		var key := String(k)
		var def := salve_full() if key == SALVE_FULL else items().get_def(StringName(key))
		if def == null:
			continue
		var inst := ItemInstance.create(def)
		if _put(b, inst):
			keys[key] = inst.uid
	var rules: Array[AbilityRule] = []
	var rule := P07GardenerSeedEffect.rule_for(plan)
	if rule != null:
		rules.append(rule)
	return {"spec": BattleCompiler.compile_board(b, baseline(), [] as Array[StatModifier], rules), "keys": keys}


## The first place (row by row, then turned) the item fits
static func _put(b: GridInventory, inst: ItemInstance) -> bool:
	for rot in [0, 1]:
		for y in b.size.y:
			for x in b.size.x:
				if b.can_place_item(inst, Vector2i(x, y), rot) and b.place(inst, Vector2i(x, y), rot):
					return true
	return false


static func foe(weapons: Array = FOE_DEFAULT, hp: float = FOE_HP) -> Dictionary:
	return _guarded(_foe.bind(weapons, hp), FOE_UID_BASE) as Dictionary


static func _foe(weapons: Array, hp: float) -> Dictionary:
	var b := GridInventory.new(Vector2i(6, 4), 1, false)
	var uids := {}
	var i := 0
	for w in weapons:
		var nums := (w as Dictionary).duplicate()
		if not nums.has("crit"):
			nums["crit"] = 0.0
		var inst := ItemInstance.create(borrowed(BORROW, nums))
		b.place(inst, Vector2i(i, 0), 0)
		i += 1
		uids["e%d" % i] = inst.uid
	return {"spec": BattleCompiler.compile_board(b, CombatantBaseline.with_hp(hp), [] as Array[StatModifier],
		[] as Array[AbilityRule]), "uids": uids}
#endregion


#region a fight
## One fight of a scene. [param tune] overrides the scene (kinds, held, soup, kit, foe, seconds)
static func play(scene: String, tune: Dictionary = {}, seed_value: int = SEED) -> Dictionary:
	var row := row_of(scene).duplicate()
	for k in tune:
		row[k] = tune[k]
	var plan := plan_of(int(row.get("kinds", 0)), row.get("held", []), bool(row.get("soup", false)))
	var out := play_plan(plan, row, seed_value)
	out["scene"] = scene
	return out


## One fight with [param plan] ({shield, p1, soup}); [param row] kit, foe, seconds
static func play_plan(plan: Dictionary, row: Dictionary = {}, seed_value: int = SEED) -> Dictionary:
	var mine := me(plan, String(row.get("kit", "std")))
	var them := foe(row.get("foe", FOE_DEFAULT), float(row.get("foe_hp", FOE_HP)))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var res := BattleSim.run(mine["spec"] as CombatantSpec, them["spec"] as CombatantSpec, rng,
		float(row.get("seconds", SECONDS)))
	var out := read(res, them["uids"], mine["keys"])
	out["plan"] = plan.duplicate()
	out["keys"] = mine["keys"]
	return out


## A fight read for the practice: {end, winner, my_hp, my_max, taken [{t, key, raw, shield, amount}], heals [{t,
## amount, by ("mix" / "soup" / "item")}], fired [{t, key}] (the gardener's own pieces going off), lines (the
## pouch's and cards' own), mix {} / soup {} (empty = none)}. Amounts are fixed point
static func read(res: BattleResult, foe_uids: Dictionary, my_keys: Dictionary = {}) -> Dictionary:
	var fnames := {}
	for k in foe_uids:
		fnames[int(foe_uids[k])] = String(k)
	var mnames := {}
	for k in my_keys:
		mnames[int(my_keys[k])] = String(k)
	var out := {"end": res.duration, "winner": res.winner, "my_hp": 0, "my_max": 0, "taken": [], "heals": [],
		"fired": [], "lines": [], "mix": {}, "soup": {}}
	var shield_of := {}
	var mine := {}
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P07GardenerSeedEffect.KEY:
			var l: Dictionary = e.payload.duplicate()
			l["t"] = e.time
			(out["lines"] as Array).append(l)
			match String(l["act"]):
				P07GardenerSeedEffect.A_SHIELD:
					shield_of["%d:%d" % [e.time, int(l["src_uid"])]] = int(l["take"])
				P07GardenerSeedEffect.A_MIX:
					out["mix"] = l
					mine["%d:%d" % [e.time, int(l["got"])]] = "mix"
				P07GardenerSeedEffect.A_SOUP, P07GardenerSeedEffect.A_SOUP_DEAD:
					out["soup"] = l
					if String(l["act"]) == P07GardenerSeedEffect.A_SOUP:
						mine["%d:%d" % [e.time, int(l["got"])]] = "soup"
	for raw in res.log:
		var e := raw as BattleEvent
		match e.name:
			BattleEvent.ITEM_FIRED:
				var key := String(mnames.get(e.get_int(&"uid"), ""))
				if e.side == 0 and key != "" and key != "shortsword":
					(out["fired"] as Array).append({"t": e.time, "key": key})
			BattleEvent.RESOURCE_CHANGED:
				if e.side == 0 and String(e.payload.get("key", "")) == String(BattleStats.RES_HP):
					out["my_hp"] = int(e.payload.get("current", out["my_hp"]))
					out["my_max"] = maxi(int(out["my_max"]), int(e.payload.get("max", 0)))
					var d := int(e.payload.get("delta", 0))
					if d > 0 and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_HEAL):
						var by := String(mine.get("%d:%d" % [e.time, d], "item"))
						(out["heals"] as Array).append({"t": e.time, "amount": d, "by": by})
			BattleEvent.DAMAGE:
				if e.side == 0 and e.get_int(&"source_side", -1) == 1:
					var uid := e.get_int(&"uid")
					(out["taken"] as Array).append({"t": e.time, "key": String(fnames.get(uid, "?")),
						"raw": e.get_int(&"raw"), "shield": int(shield_of.get("%d:%d" % [e.time, uid], 0)),
						"amount": e.get_int(&"amount")})
	if int(out["my_max"]) <= 0:
		var top := StatMath.from_float(float(BASE["max_hp"]))
		out["my_max"] = top
		out["my_hp"] = top
	return out


static func line(out: Dictionary, act: String) -> Dictionary:
	for l in out["lines"]:
		if String((l as Dictionary)["act"]) == act:
			return l
	return {}


static func shield_total(out: Dictionary) -> int:
	var sum := 0
	for h in out["taken"]:
		sum += int(h["shield"])
	return sum


static func healed(out: Dictionary, by: String = "") -> int:
	var sum := 0
	for h in out["heals"]:
		if by == "" or String(h["by"]) == by:
			sum += int(h["amount"])
	return sum
#endregion
