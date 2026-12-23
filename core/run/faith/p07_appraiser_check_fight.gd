## P07-L2-12: the appraiser's fights for the practice (never a real run's fight).
##
## The appraiser has no character data in the game yet: a constructed fighter with the plan's values (185 Health, 110
## stamina, 8 a second back) on the practice's 8 x 6 equipment area: real bags, real pieces with their sample affixes
## (the battle compiler reads the affixes and their edge / room conditions as in a real run). The foe is constructed:
## a borrowed common sword with stated damage and cooldown and lots of Health.
##
## One fight: [method play] (pieces, layout, record, cards held, 08P1's category). Fights use temporary uids (the global
## counter is handed back) and their own random stream.
class_name P07AppraiserCheckFight
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const PC := preload("res://core/run/faith/p07_appraiser_check_pieces.gd")

const FOE_UID_BASE := 1_812_000_500
const SEED := 20261217
const SECONDS := 6.0
const FOE_HP := 5000.0
const BORROW := &"shortsword"
const BASE := {"max_hp": 185.0, "max_stamina": 110.0, "regen_stamina": 8.0}
const FOE := [{"dmg": 150.0, "cd": 1.5}]


static func baseline() -> CombatantBaseline:
	var b := CombatantBaseline.new()
	b.base_stats = BASE.duplicate()
	return b


## What plays on the built board: {shield, p1 {rows, over, shield}, pct, p3 {rows, over, pct}, weapons [instance uids]}
static func plan_of(built: Dictionary, pieces: Array, rec: Dictionary, held: Array, cat: String) -> Dictionary:
	var b := built["board"] as GridInventory
	var uids: Dictionary = built["uids"]
	var p1 := R.p1_of(rec, b, uids, cat) if held.has(R.P1) else {"rows": [], "over": [], "shield": 0}
	var p3 := R.p3_of(rec, pieces, uids) if held.has(R.P3) else {"rows": [], "over": [], "pct": 0}
	var weapons: Array = []
	for u in uids:
		var inst := b.get_item(int(uids[u]))
		if inst != null and inst.def.tags.has(&"weapon"):
			weapons.append(inst.uid)
	weapons.sort()
	return {"shield": int(p1["shield"]), "p1": p1, "pct": int(p3["pct"]), "p3": p3, "weapons": weapons}


static func _guarded(build: Callable, base: int) -> Variant:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = base
	var out: Variant = build.call()
	ItemInstance._next_uid = saved
	return out


static func borrowed(nums: Dictionary) -> ItemDef:
	var base := R.def_of(String(BORROW))
	var d := base.duplicate() as ItemDef
	d.combat = base.combat.duplicate() as CombatProfile
	d.combat.base_stats = base.combat.base_stats.duplicate()
	d.combat.base_stats["damage"] = float(nums.get("dmg", 10.0))
	d.combat.base_stats["crit_chance"] = 0.0
	var rules: Array[AbilityRule] = []
	for r in base.combat.rules:
		var rr := (r as AbilityRule).duplicate() as AbilityRule
		if rr.cadence is CooldownCadence:
			rr.cadence = rr.cadence.duplicate() as CooldownCadence
			(rr.cadence as CooldownCadence).seconds = float(nums.get("cd", 1.0))
		var costs: Array[Cost] = []
		for cost in rr.costs:
			if not (cost is ResourceCost):
				costs.append(cost)
		rr.costs = costs
		rules.append(rr)
	d.combat.rules = rules
	return d


static func foe(weapons: Array = FOE) -> Dictionary:
	return _guarded(_foe.bind(weapons), FOE_UID_BASE) as Dictionary


static func _foe(weapons: Array) -> Dictionary:
	var b := GridInventory.new(Vector2i(6, 4), 1, false)
	var uids := {}
	var i := 0
	for w in weapons:
		var inst := ItemInstance.create(borrowed(w as Dictionary))
		b.place(inst, Vector2i(i, 0), 0)
		i += 1
		uids["e%d" % i] = inst.uid
	return {"spec": BattleCompiler.compile_board(b, CombatantBaseline.with_hp(FOE_HP), [] as Array[StatModifier],
		[] as Array[AbilityRule]), "uids": uids}


## One fight on the pieces' equipment area. [param row]: foe, seconds
static func play(pieces: Array, layout: String, rec: Dictionary, held: Array, cat: String, row: Dictionary = {},
		seed_value: int = SEED) -> Dictionary:
	var built := PC.board_of(pieces, layout)
	var plan := plan_of(built, pieces, rec, held, cat)
	var rules: Array[AbilityRule] = []
	var rule := P07AppraiserCheckEffect.rule_for(plan)
	if rule != null:
		rules.append(rule)
	var spec := BattleCompiler.compile_board(built["board"] as GridInventory, baseline(), [] as Array[StatModifier], rules)
	var them := foe(row.get("foe", FOE))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var res := BattleSim.run(spec, them["spec"] as CombatantSpec, rng, float(row.get("seconds", SECONDS)))
	var out := read(res, built["uids"])
	out["plan"] = plan
	return out


## A fight read for the practice: {end, my_hp, dealt (my weapons' hits on the foe, fixed point), hits, by {practice
## uid: dealt}, taken [{t, raw, shield, amount}], shield (taken by the pool), boosted, lines}
static func read(res: BattleResult, uids: Dictionary) -> Dictionary:
	var back := {}
	for u in uids:
		back[int(uids[u])] = int(u)
	var out := {"end": res.duration, "my_hp": StatMath.from_float(float(BASE["max_hp"])), "dealt": 0, "hits": 0, "by": {}, "taken": [], "shield": 0,
		"boosted": 0, "lines": []}
	var shield_at := {}
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P07AppraiserCheckEffect.KEY:
			var l: Dictionary = e.payload.duplicate()
			l["t"] = e.time
			(out["lines"] as Array).append(l)
			match String(l["act"]):
				P07AppraiserCheckEffect.A_SHIELD:
					shield_at["%d:%d" % [e.time, int(l["src_uid"])]] = int(l["take"])
					out["shield"] = int(out["shield"]) + int(l["take"])
				P07AppraiserCheckEffect.A_END:
					out["boosted"] = int(l["boosted"])
	for raw in res.log:
		var e := raw as BattleEvent
		match e.name:
			BattleEvent.RESOURCE_CHANGED:
				if e.side == 0 and String(e.payload.get("key", "")) == String(BattleStats.RES_HP):
					out["my_hp"] = int(e.payload.get("current", out["my_hp"]))
			BattleEvent.DAMAGE:
				if e.side == 1 and e.get_int(&"source_side", -1) == 0:
					var who := int(back.get(e.get_int(&"uid"), 0))
					var amount := e.get_int(&"amount")
					out["dealt"] = int(out["dealt"]) + amount
					out["hits"] = int(out["hits"]) + 1
					out["by"][who] = int((out["by"] as Dictionary).get(who, 0)) + amount
				elif e.side == 0 and e.get_int(&"source_side", -1) == 1:
					var uid := e.get_int(&"uid")
					(out["taken"] as Array).append({"t": e.time, "raw": e.get_int(&"raw"),
						"shield": int(shield_at.get("%d:%d" % [e.time, uid], 0)), "amount": e.get_int(&"amount")})
	return out
