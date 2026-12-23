## P07-L2-10 A2: Brutus's fights for the "keep the goods or stay alive" practice (never a real run's fight).
##
## Brutus as the character data has him (300 Health, the board 9 x 6, his own rules); his fight pieces among the carried
## goods are laid on his board, the rest only count for weight and cells. The foe is a constructed one: a borrowed
## common sword with stated damage and cooldown, lots of Health, so each scene shows exactly the hits it names. Block
## from the real tower shield, armour from the real plate.
##
## One fight: [method play] (a scene and its tune). A run of fights: [method trip] (lost fights cost explore vitality
## through [method P07BrutusLoad.loss_of], 03P3's layers grow from what was really lost while you live on).
## Fights use temporary uids (the global counter is handed back) and their own random stream.
class_name P07BrutusLoadFight
extends RefCounted

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const K := preload("res://core/run/faith/p07_brutus_load_cards.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")

const UID_BASE := 1_801_000_000
const FOE_UID_BASE := 1_801_000_500
const SEED := 20261216
const SECONDS := 12.0
const FOE_HP := 5000.0
const BORROW := &"shortsword"
const VITALITY := 8                 # Brutus's explore vitality (the character data)

const HEAVY: Array[String] = ["maul", "plate", "tower", "mortar", "log", "copper", "ore", "steel", "hide", "cabbage"]
const PAIR: Array[String] = ["maul", "tower", "log", "copper", "ore", "steel"]
const BARE: Array[String] = ["maul", "mortar", "log", "copper", "ore", "steel", "hide", "cabbage"]
## No weapon: the foe's hits keep their own times (the maul slows the foe's attacks)
const GUARD: Array[String] = ["plate", "tower", "mortar", "hide", "cabbage", "log", "copper"]
## 24 of 64, nothing of 4 cells: under half load, nothing for 03P4
const LIGHT: Array[String] = ["log", "copper", "ore", "steel"]
const KITS := {"heavy": HEAVY, "pair": PAIR, "bare": BARE, "guard": GUARD, "light": LIGHT}

const FOE_DEFAULT := [{"dmg": 30.0, "cd": 1.5}]
## A scene: kit (a key of [constant KITS]), held, s4 (a good key), layers (03P3), foe, seconds
const SCENES := {
	"a2_none": {"kit": "heavy", "held": []},
	"a2_ballast": {"kit": "heavy", "held": ["03P4"]},
	"a2_ballast_two": {"kit": "pair", "held": ["03P4"]},
	"a2_unload": {"kit": "heavy", "held": ["03S4"], "s4": "steel"},
	"a2_unload_fight": {"kit": "heavy", "held": ["03S4"], "s4": "tower"},
	"a2_both": {"kit": "heavy", "held": ["03P4", "03S4"], "s4": "hide", "foe": [{"dmg": 30.0, "cd": 2.0}], "seconds": 7.0},
	"a2_edges": {"kit": "guard", "held": ["03P4", "03S4"], "s4": "copper", "foe": [{"dmg": 30.0, "cd": 2.0}], "seconds": 6.5},
	"a2_shield": {"kit": "pair", "held": ["03P1"]},
	"a2_endure_40": {"kit": "bare", "held": ["03P3"], "layers": 2, "foe": [{"dmg": 60.0, "cd": 1.0}], "seconds": 3.5},
	"a2_endure_below": {"kit": "bare", "held": ["03P3"], "layers": 2, "foe": [{"dmg": 60.0, "cd": 1.0}], "seconds": 4.5},
	"a2_endure_lethal": {"kit": "bare", "held": ["03P3"], "layers": 5, "foe": [{"dmg": 150.0, "cd": 1.0}], "seconds": 2.5},
	"a2_endure_cross": {"kit": "bare", "held": ["03P3"], "layers": 5,
		"foe": [{"dmg": 181.0, "cd": 1.0}, {"dmg": 30.0, "cd": 1.4}], "seconds": 1.9},
	"a2_lose": {"kit": "bare", "held": [], "foe": [{"dmg": 200.0, "cd": 1.0}]},
}
const SCENE_ORDER: Array[String] = ["a2_none", "a2_ballast", "a2_ballast_two", "a2_unload", "a2_unload_fight", "a2_both",
	"a2_edges", "a2_shield", "a2_endure_40", "a2_endure_below", "a2_endure_lethal", "a2_endure_cross", "a2_lose"]

static func items() -> ItemDatabase:
	return M.items()


static func character() -> CharacterDef:
	var path := ContentPaths.asset_file("characters", M.CHARACTER)
	return load(path) as CharacterDef if ResourceLoader.exists(path) else null


static func row_of(scene: String) -> Dictionary:
	return SCENES.get(scene, SCENES["a2_none"])


static func kit_of(name: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(KITS.get(name, HEAVY))
	return out


#region before the fight
## What the cards do in a fight with [param carried] at capacity [param cap]: {weight, shield (03P1), counted /
## p4_block (03P4), s4 / s4_why / s4_block (03S4), layers (03P3)}
static func plan_of(carried: Array, held: Array, picks: Dictionary = {}, cap: int = -1) -> Dictionary:
	var c := cap if cap >= 0 else M.brutus_cap()
	var w := M.weight_of(carried)
	var rows: Array = []
	for k in carried:
		rows.append(M.good(String(k)))
	var out := {"weight": w, "cap": c, "held": held.duplicate(), "shield": 0, "counted": [], "p4_block": 0, "s4": "",
		"s4_why": "", "s4_block": 0, "layers": 0}
	if held.has("03P1"):
		out["shield"] = R.shield_of(w, c)
	if held.has("03P4"):
		var b := R.ballast(rows)
		out["counted"] = b["counted"]
		out["p4_block"] = int(b["block"])
	var s4 := String(picks.get("s4", ""))
	if s4 != "":
		var why := R.unload_why(held, M.good(s4) if M.GOODS.has(s4) else {"key": s4}, carried)
		out["s4"] = s4
		out["s4_why"] = why
		if why == R.W_OK:
			out["s4_block"] = int(R.NUMBERS["s4_block"])
	if held.has("03P3"):
		out["layers"] = mini(int(picks.get("layers", 0)), int(R.NUMBERS["p3_max"]))
	return out
#endregion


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


static func _guarded(build: Callable, base: int = UID_BASE) -> Variant:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = base
	var out: Variant = build.call()
	ItemInstance._next_uid = saved
	return out


## Brutus: {spec, keys {key: uid} (his fight pieces on the board)}
static func me(carried: Array, plan: Dictionary) -> Dictionary:
	return _guarded(_me.bind(carried, plan)) as Dictionary


static func _me(carried: Array, plan: Dictionary) -> Dictionary:
	var ch := character()
	var size := ch.board_size if ch != null else Vector2i(9, 6)
	var b := GridInventory.new(size, 1, false)
	var keys := {}
	for k in carried:
		var g := M.good(String(k))
		if not bool(g["fight"]):
			continue
		var inst := ItemInstance.create(items().get_def(StringName(String(g["id"]))))
		if _put(b, inst):
			keys[String(k)] = inst.uid
	var base := ch.baseline() if ch != null else CombatantBaseline.with_hp(300.0)
	var rules: Array[AbilityRule] = []
	if ch != null:
		rules.append_array(ch.combat_rules())
	var rule := P07BrutusLoadEffect.rule_for(plan)
	if rule != null:
		rules.append(rule)
	var inp := CompileInput.of(base, [] as Array[StatModifier], rules)
	if ch != null:
		var run := RunContext.new()
		for e in ch.run_effects():
			(e as RunEffect).modify(run)
		inp.scoped.append_array(run.scoped)
	inp.faith = FaithState.board_tag(b)
	return {"spec": BattleCompiler.compile(b, inp), "keys": keys}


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
## One fight. [param tune] overrides the scene (kit, carried, held, s4, layers, foe, seconds, cap). Returns
## [method read]'s fields plus scene, plan, keys
static func play(scene: String, tune: Dictionary = {}, seed_value: int = SEED) -> Dictionary:
	var row := row_of(scene).duplicate()
	for k in tune:
		row[k] = tune[k]
	var carried: Array = row.get("carried", kit_of(String(row.get("kit", "heavy"))))
	var picks := {"s4": String(row.get("s4", "")), "layers": int(row.get("layers", 0))}
	var plan := plan_of(carried, row.get("held", []), picks, int(row.get("cap", -1)))
	var mine := me(carried, plan)
	var them := foe(row.get("foe", FOE_DEFAULT), float(row.get("foe_hp", FOE_HP)))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var res := BattleSim.run(mine["spec"] as CombatantSpec, them["spec"] as CombatantSpec, rng,
		float(row.get("seconds", SECONDS)))
	var out := read(res, mine["keys"], them["uids"])
	out["scene"] = scene
	out["plan"] = plan
	out["keys"] = mine["keys"]
	return out


## A fight read for the practice: {end, winner, my_hp, my_max, taken [{t, key, raw, block, shield, armor, amount}],
## lines (the cards' own), guards [[t, to]], endure {} (the 03P3 line, empty = none)}. Amounts are fixed point
static func read(res: BattleResult, keys: Dictionary, foe_uids: Dictionary) -> Dictionary:
	var fnames := {}
	for k in foe_uids:
		fnames[int(foe_uids[k])] = String(k)
	var out := {"end": res.duration, "winner": res.winner, "my_hp": 0, "my_max": 0, "taken": [], "lines": [],
		"guards": [], "endure": {}, "pieces": keys.keys()}
	var shield_of := {}
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P07BrutusLoadEffect.KEY:
			var l: Dictionary = e.payload.duplicate()
			l["t"] = e.time
			(out["lines"] as Array).append(l)
			match String(l["act"]):
				P07BrutusLoadEffect.A_SHIELD:
					shield_of["%d:%d" % [e.time, int(l["src_uid"])]] = int(l["take"])
				P07BrutusLoadEffect.A_GUARD:
					(out["guards"] as Array).append([e.time, int(l["to"])])
				P07BrutusLoadEffect.A_ENDURE, P07BrutusLoadEffect.A_ENDURE_DEAD:
					out["endure"] = l
	for raw in res.log:
		var e := raw as BattleEvent
		match e.name:
			BattleEvent.RESOURCE_CHANGED:
				if e.side == 0 and String(e.payload.get("key", "")) == String(BattleStats.RES_HP):
					out["my_hp"] = int(e.payload.get("current", out["my_hp"]))
					out["my_max"] = maxi(int(out["my_max"]), int(e.payload.get("max", 0)))
			BattleEvent.DAMAGE:
				if e.side == 0 and e.get_int(&"source_side", -1) == 1:
					var uid := e.get_int(&"uid")
					(out["taken"] as Array).append({"t": e.time, "key": String(fnames.get(uid, "?")), "raw": e.get_int(&"raw"),
						"block": e.get_int(&"block"), "shield": int(shield_of.get("%d:%d" % [e.time, uid], 0)),
						"armor": e.get_int(&"absorbed"), "amount": e.get_int(&"amount")})
	if int(out["my_max"]) <= 0:
		var ch := character()
		var top := StatMath.from_float(float(ch.baseline().base_stats.get("max_hp", 300.0)) if ch != null else 300.0)
		out["my_max"] = top
		out["my_hp"] = top
	return out


static func line(out: Dictionary, act: String) -> Dictionary:
	for l in out["lines"]:
		if String((l as Dictionary)["act"]) == act:
			return l
	return {}


static func taken_total(out: Dictionary, upto: float = 999.0) -> int:
	var sum := 0
	for h in out["taken"]:
		if int(h["t"]) < StatMath.from_float(upto):
			sum += int(h["amount"])
	return sum


static func blocked_total(out: Dictionary) -> int:
	var sum := 0
	for h in out["taken"]:
		sum += int(h["block"])
	return sum
#endregion


#region a run of fights
## Sample runs of fights for the window and the tool: made = the card's case (a constructed elite loss of 3, then four
## fights falling below 40%: the first fight and the fifth after it); real = the real node rules' losses (elite 2,
## battle 1). "s3" marks the fights 03S3 is booked before when booking is on
const TRIP_MADE := "made"
const TRIP_REAL := "real"
const TRIP_ORDER: Array[String] = [TRIP_MADE, TRIP_REAL]
const TRIP_SAMPLES := {
	TRIP_MADE: [{"scene": "a2_endure_below"}, {"scene": "a2_lose", "kind": "elite", "cost": 3, "s3": true},
		{"scene": "a2_endure_below"}, {"scene": "a2_endure_below"}, {"scene": "a2_endure_below"},
		{"scene": "a2_endure_below"}],
	TRIP_REAL: [{"scene": "a2_lose", "kind": "elite", "s3": true}, {"scene": "a2_lose", "kind": "battle", "s3": true},
		{"scene": "a2_endure_below"}],
}


## A sample run: [param book] false takes every 03S3 booking off
static func trip_sample(key: String, held: Array, book: bool = true) -> Array:
	var fights: Array = []
	for f in TRIP_SAMPLES.get(key, []):
		var row := (f as Dictionary).duplicate(true)
		if not book:
			row["s3"] = false
		fights.append(row)
	return trip(fights, held)


## Fights one after another with the cards [param held]: each row {scene, tune, kind ("battle" / "elite"), cost (the
## fight's own loss; default the real node rules: battle 1, elite 2), s3 (book 03S3), tech (不屈)}. Vitality starts at
## [param vitality]; 03P3's layers start at 0. Returns rows {n, kind, winner, cost, cut, by, lost, vit, layers_in,
## layers_out, endure, booked, why, hp}
static func trip(fights: Array, held: Array, vitality: int = VITALITY) -> Array:
	var out: Array = []
	var vit := vitality
	var layers := 0
	var n := 0
	for f in fights:
		n += 1
		var row := f as Dictionary
		var kind := String(row.get("kind", "battle"))
		var tune: Dictionary = (row.get("tune", {}) as Dictionary).duplicate()
		tune["held"] = held
		tune["layers"] = layers
		var booked := bool(row.get("s3", false))
		var why := R.breather_why(held, kind) if booked else ""
		if why != R.W_OK:
			booked = false
		var fight := play(String(row.get("scene", "a2_none")), tune)
		var lost := int(fight["winner"]) == 1
		var cost := int(row.get("cost", 2 if kind == "elite" else 1))
		var bill := R.loss_of(cost if lost else 0, booked, int(row.get("tech", 0)))
		vit -= int(bill["lost"])
		var layers_in := layers
		if held.has("03P3"):
			layers = R.layers_after(layers, int(bill["lost"]), vit > 0)
		out.append({"n": n, "kind": kind, "winner": int(fight["winner"]), "cost": int(bill["cost"]), "cut": int(bill["cut"]),
			"by": String(bill["by"]), "lost": int(bill["lost"]), "vit": vit, "layers_in": layers_in, "layers_out": layers,
			"endure": fight["endure"], "booked": booked, "why": why, "hp": int(fight["my_hp"])})
		if vit <= 0:
			break
	return out
#endregion


#region no card / held but not used / used
## Each card: where it cannot act (unused) and where it does (used). Fights: [scene, tune]; routes: [route, variant];
## 03S3: [cost, booked]. metric: through (what got past block and the shield: Health + armour lost), hp (Health left),
## time (route time), lost (vitality lost)
const THREE := {
	"03P1": {"how": "fight", "metric": "through", "unused": ["a2_shield", {"kit": "light"}], "used": ["a2_shield", {}]},
	"03P2": {"how": "route", "metric": "time", "unused": ["carry", "hold"], "used": ["light", "hold"]},
	"03P3": {"how": "fight", "metric": "hp", "unused": ["a2_endure_below", {"layers": 0}], "used": ["a2_endure_below", {}]},
	"03P4": {"how": "fight", "metric": "through", "unused": ["a2_ballast", {"kit": "light"}], "used": ["a2_ballast", {}]},
	"03S1": {"how": "route", "metric": "time", "unused": ["carry", "hold"], "used": ["carry", "use"]},
	"03S2": {"how": "route", "metric": "time", "unused": ["light", "hold"], "used": ["light", "use"]},
	"03S3": {"how": "loss", "metric": "lost", "unused": [2, false], "used": [2, true]},
	"03S4": {"how": "fight", "metric": "through", "unused": ["a2_unload", {"s4": ""}], "used": ["a2_unload", {}]},
}


static func through(out: Dictionary) -> int:
	var sum := 0
	for h in out["taken"]:
		sum += int(h["amount"]) + int(h["armor"])
	return sum


static func _measure(card: String, at: Array, with_card: bool) -> int:
	var d: Dictionary = THREE[card]
	match String(d["how"]):
		"fight":
			var tune: Dictionary = (at[1] as Dictionary).duplicate()
			if not with_card:
				tune["held"] = []
			var out := play(String(at[0]), tune)
			return through(out) if String(d["metric"]) == "through" else int(out["my_hp"])
		"route":
			var variant := String(at[1]) if with_card else P.NONE
			return int(P.run_route(String(at[0]), variant, {"cards": [card]}).result()["time"])
		"loss":
			return int(R.loss_of(int(at[0]), bool(at[1]) and with_card)["lost"])
	return 0


## {card, metric, none_unused, held_unused, none_used, used, held_same, used_differs}
static func three_way(card: String) -> Dictionary:
	var d: Dictionary = THREE[card]
	var out := {"card": card, "metric": String(d["metric"]),
		"none_unused": _measure(card, d["unused"], false), "held_unused": _measure(card, d["unused"], true),
		"none_used": _measure(card, d["used"], false), "used": _measure(card, d["used"], true)}
	out["held_same"] = out["none_unused"] == out["held_unused"]
	out["used_differs"] = out["none_used"] != out["used"]
	return out


## The eight ids: {expected, tested (held but unused = no card, and used differs), diff, rows}
static func eight_ids() -> Dictionary:
	var tested: Array[String] = []
	var rows: Array = []
	for c in K.ALL:
		var r := three_way(c)
		rows.append(r)
		if bool(r["held_same"]) and bool(r["used_differs"]):
			tested.append(c)
	var diff: Array[String] = []
	for c in K.ALL:
		if not tested.has(c):
			diff.append(c)
	return {"expected": K.ALL.duplicate(), "tested": tested, "diff": diff, "rows": rows}
#endregion
