## P07-L2-09: the practice of Marcus's phalera cards. Nothing here is saved; item uids are practice ones and the game's
## counter is put back.
##
## Your side: Marcus as the data has him (195 Health, 130 stamina, 10 a second, his drill: weapons cost a fifth less)
## on his 8 x 6 board with the phalera where he starts it ([constant AT]) and real items around it. Fight 1 has the
## phalera bronze (no honor yet); fight 5 has it silver (4 normal wins before it give 4 honor: weapons next to it +5%
## damage, +5% speed, -5% stamina cost, as the game's growth says). What is borrowed is named: the foe (a short sword
## copy with the scene's numbers) and, in some scenes, a second foe weapon.
##
## The cards' picks are item keys of the layout ("sword", "axe"...) turned into this build's uids.
class_name P07MarcusFormationPractice
extends RefCounted

const UID_BASE := 1_791_000_000
## The foe's items start here (never the same uid as yours)
const FOE_UID_BASE := 1_791_000_500
const SEED := 20261216
const SECONDS := 12.0
const FOE_HP := 400.0
## The phalera's cell (Marcus's start)
const AT := Vector2i(3, 2)
## Fight number -> honor on the phalera (fight 5: four normal wins before it)
const FIGHTS := {1: 0, 5: 4}
const FIGHT_ORDER: Array[int] = [1, 5]
const BORROW := &"shortsword"

## Layouts: key -> [def id, origin, rotation] (rotation 1 = turned a quarter). The phalera is at [constant AT].
## line: the two weapons in a row left and right, the two shields up and down.
## corner: the same four items, the axe moved up and the buckler to the right (no axis has two weapons).
## off: the weapons only touch corners (diagonal), the shields as in line.
## hook: an L-shaped cleaver touches up and left (one item, two sides), the axe right, the kite shield down.
## apart: the weapons as in line, the two shields away from the phalera.
## bare: the line items without the phalera.
const LAYOUTS := {
	"line": {"sword": ["shortsword", Vector2i(0, 2), 1], "axe": ["hand_axe", Vector2i(4, 2), 1],
		"buckler": ["riposte_buckler", Vector2i(3, 0), 0], "kite": ["kite_shield", Vector2i(3, 3), 0]},
	"corner": {"sword": ["shortsword", Vector2i(0, 2), 1], "axe": ["hand_axe", Vector2i(3, 1), 1],
		"buckler": ["riposte_buckler", Vector2i(4, 2), 0], "kite": ["kite_shield", Vector2i(2, 3), 0]},
	"off": {"sword": ["shortsword", Vector2i(0, 3), 1], "axe": ["hand_axe", Vector2i(4, 1), 1],
		"buckler": ["riposte_buckler", Vector2i(3, 0), 0], "kite": ["kite_shield", Vector2i(3, 3), 0]},
	"hook": {"cleaver": ["cleaver", Vector2i(2, 1), 0], "axe": ["hand_axe", Vector2i(4, 2), 1],
		"kite": ["kite_shield", Vector2i(3, 3), 0]},
	"apart": {"sword": ["shortsword", Vector2i(0, 2), 1], "axe": ["hand_axe", Vector2i(4, 2), 1],
		"buckler": ["riposte_buckler", Vector2i(6, 0), 0], "kite": ["kite_shield", Vector2i(0, 3), 0]},
	"bare": {"sword": ["shortsword", Vector2i(0, 2), 1], "axe": ["hand_axe", Vector2i(4, 2), 1],
		"buckler": ["riposte_buckler", Vector2i(3, 0), 0], "kite": ["kite_shield", Vector2i(3, 3), 0]},
}
const LAYOUT_ORDER: Array[String] = ["line", "corner", "off", "hook", "apart", "bare"]
const NO_PHALERA: Array[String] = ["bare"]

## Foe weapons: {dmg, cd (seconds), segs (hits a fire)} borrowed onto a short sword copy
const FOE_DEFAULT := [{"dmg": 28.0, "cd": 2.5}]

const GROUP_A1 := "a1"
const GROUP_A2 := "a2"
## Scenes: layout, fight, held cards, picks (keys), foe (borrowed numbers). Group a1 = the layout cards
const SCENES := {
	"a1_line": {"group": GROUP_A1, "layout": "line", "held": ["02P2", "02P4"]},
	"a1_corner": {"group": GROUP_A1, "layout": "corner", "held": ["02P2", "02P4"]},
	"a1_off": {"group": GROUP_A1, "layout": "off", "held": ["02P2", "02P4", "02S1"], "s1": ["sword", "axe"]},
	"a1_hook": {"group": GROUP_A1, "layout": "hook", "held": ["02P2", "02P4"]},
	"a1_step": {"group": GROUP_A1, "layout": "line", "held": ["02S1"], "s1": ["sword", "axe"]},
	"a1_hold": {"group": GROUP_A1, "layout": "line", "held": ["02S2"], "s2": "kite"},
	"a1_all": {"group": GROUP_A1, "layout": "line", "held": ["02P2", "02P4", "02S1", "02S2"], "s1": ["sword", "axe"], "s2": "kite"},
	"a1_bare": {"group": GROUP_A1, "layout": "bare", "held": ["02P2", "02P4", "02S1", "02S2"], "s1": ["sword", "axe"], "s2": "kite"},
}
const A1_SCENES: Array[String] = ["a1_line", "a1_corner", "a1_off", "a1_hook", "a1_step", "a1_hold", "a1_all", "a1_bare"]

static var _items: ItemDatabase = null


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


static func row_of(scene: String) -> Dictionary:
	return SCENES.get(scene, SCENES["a1_line"])


static func scenes_of(group: String) -> Array[String]:
	var out: Array[String] = []
	for s in A1_SCENES:
		if String(row_of(s).get("group", "")) == group:
			out.append(s)
	return out


#region building
## A copy of [param id] with borrowed numbers (dmg / cd / cost, segs = how many hits one fire deals)
static func borrowed(id: StringName, nums: Dictionary) -> ItemDef:
	var base := items().get_def(id)
	if base == null or nums.is_empty():
		return base
	var d := base.duplicate() as ItemDef
	d.combat = base.combat.duplicate() as CombatProfile
	d.combat.base_stats = base.combat.base_stats.duplicate()
	if nums.has("dmg"):
		d.combat.base_stats["damage"] = float(nums["dmg"])
	var rules: Array[AbilityRule] = []
	for r in base.combat.rules:
		var rr := (r as AbilityRule).duplicate() as AbilityRule
		if rr.cadence is CooldownCadence and nums.has("cd"):
			rr.cadence = rr.cadence.duplicate() as CooldownCadence
			(rr.cadence as CooldownCadence).seconds = float(nums["cd"])
		var costs: Array[Cost] = []
		for c in rr.costs:
			var cc := (c as Cost).duplicate() as Cost
			if cc is ResourceCost and nums.has("cost"):
				(cc as ResourceCost).amount = float(nums["cost"])
			costs.append(cc)
		rr.costs = costs
		var fx: Array[CombatEffect] = []
		for f in rr.effects:
			fx.append(f as CombatEffect)
			if f is DealDamage:
				for i in int(nums.get("segs", 1)) - 1:
					fx.append(f as CombatEffect)
		rr.effects = fx
		rules.append(rr)
	d.combat.rules = rules
	return d


## Build with practice uids; the game's counter is put back
static func _guarded(build: Callable, base: int = UID_BASE) -> Variant:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = base
	var out: Variant = build.call()
	ItemInstance._next_uid = saved
	return out


## Marcus's board for [param layout] at fight [param fight]: {board, keys {key: uid}, phalera (uid, 0 = none),
## placed {key: bool}}. [param moves] {key: [origin, rot]} overrides the layout (tests: rotation, a moved item)
static func board_of(layout: String, fight: int = 1, moves: Dictionary = {}) -> Dictionary:
	return _guarded(_board.bind(layout, fight, moves)) as Dictionary


static func _board(layout: String, fight: int, moves: Dictionary) -> Dictionary:
	var c := P07MarcusFormation.character()
	var size := c.board_size if c != null else Vector2i(8, 6)
	var b := GridInventory.new(size, 1, false)
	var out := {"board": b, "keys": {}, "phalera": 0, "placed": {}}
	if not NO_PHALERA.has(layout):
		var ph := ItemInstance.create(items().get_def(P07MarcusFormation.PHALERA))
		var honor := int(FIGHTS.get(fight, 0))
		if honor > 0:
			GrowthProfile.add_honor(ph, honor)
		b.place(ph, AT, 0)
		out["phalera"] = ph.uid
	var rows: Dictionary = LAYOUTS.get(layout, LAYOUTS["line"])
	var keys: Array = rows.keys()
	keys.sort()
	for k in keys:
		var row: Array = rows[k]
		var at: Vector2i = row[1]
		var rot := int(row[2])
		if moves.has(k):
			at = (moves[k] as Array)[0]
			rot = int((moves[k] as Array)[1])
		var inst := ItemInstance.create(items().get_def(StringName(String(row[0]))), rot)
		var ok := b.place(inst, at, rot)
		out["placed"][k] = ok
		if ok:
			out["keys"][k] = inst.uid
	return out


## The key of [param uid] on a built board ("" = none)
static func key_of(built: Dictionary, uid: int) -> String:
	for k in built["keys"]:
		if int(built["keys"][k]) == uid:
			return String(k)
	return ""


## The plan for [param held] cards and [param picks] (keys) on a built board: what [method P07MarcusFormationEffect.rule_for]
## takes, plus the reasons: {held, c (contacts), p2, p4, s1, s1_why, s2, s2_cut, s2_why, s3, s3_sec, s3_why, s4, s4_why}
static func plan_of(built: Dictionary, held: Array, picks: Dictionary = {}) -> Dictionary:
	var b := built["board"] as GridInventory
	var c := P07MarcusFormation.contacts(b)
	var keys: Dictionary = built["keys"]
	var out := {"held": held.duplicate(), "c": c}
	if held.has(P07MarcusFormation.P2):
		out["p2"] = P07MarcusFormation.discipline(b, c)
	if held.has(P07MarcusFormation.P4):
		out["p4"] = P07MarcusFormation.cover(b, c)
	if held.has(P07MarcusFormation.S1) and picks.has("s1"):
		var pair: Array = picks["s1"]
		var a := int(keys.get(pair[0], 0))
		var bb := int(keys.get(pair[1], 0))
		var why := P07MarcusFormation.step_why(b, c, a, bb)
		out["s1_why"] = String(why)
		out["s1"] = [a, bb] if why == P07MarcusFormation.W_OK else []
	if held.has(P07MarcusFormation.S2) and picks.has("s2"):
		var uid := int(keys.get(picks["s2"], 0))
		var why := P07MarcusFormation.hold_why(b, c, uid)
		out["s2_why"] = String(why)
		if why == P07MarcusFormation.W_OK:
			out["s2"] = uid
			out["s2_cut"] = P07MarcusFormation.hold_cut(P07MarcusFormation.def_of(b, uid))
	if held.has(P07MarcusFormation.S3) and picks.has("s3"):
		var uid := int(keys.get(picks["s3"], 0))
		var why := P07MarcusFormation.stagger_why(b, uid)
		out["s3_why"] = String(why)
		if why == P07MarcusFormation.W_OK:
			out["s3"] = uid
			out["s3_sec"] = float(picks.get("s3_sec", P07MarcusFormation.S3_DELAYS[0]))
	if held.has(P07MarcusFormation.S4) and picks.has("s4"):
		var pair: Array = picks["s4"]
		var a := int(keys.get(pair[0], 0))
		var bb := int(keys.get(pair[1], 0))
		var why := P07MarcusFormation.relay_why(b, a, bb)
		out["s4_why"] = String(why)
		out["s4"] = [a, bb] if why == P07MarcusFormation.W_OK else []
	return out


## Your side: {spec, built, plan}. [param fight] 1 or 5; [param held] / [param picks] as [method plan_of]
static func me(layout: String, fight: int, held: Array, picks: Dictionary = {}, moves: Dictionary = {}) -> Dictionary:
	return _guarded(_me.bind(layout, fight, held, picks, moves)) as Dictionary


static func _me(layout: String, fight: int, held: Array, picks: Dictionary, moves: Dictionary) -> Dictionary:
	var built := _board(layout, fight, moves)
	var p := plan_of(built, held, picks)
	var c := P07MarcusFormation.character()
	var base := CombatantBaseline.with_hp(195.0)
	var rules: Array[AbilityRule] = []
	if c != null:
		base = c.baseline()
		rules.append_array(c.combat_rules())
	var rule := P07MarcusFormationEffect.rule_for(p)
	if rule != null:
		rules.append(rule)
	var inp := CompileInput.of(base, [] as Array[StatModifier], rules)
	if c != null:
		var run := RunContext.new()
		for e in c.run_effects():
			(e as RunEffect).modify(run)
		inp.scoped.append_array(run.scoped)
	var b := built["board"] as GridInventory
	inp.faith = FaithState.board_tag(b)
	return {"spec": BattleCompiler.compile(b, inp), "built": built, "plan": p}


## The foe: {spec, uids {e1, e2...}}
static func foe(weapons: Array = FOE_DEFAULT, hp: float = FOE_HP) -> Dictionary:
	return _guarded(_foe.bind(weapons, hp), FOE_UID_BASE) as Dictionary


static func _foe(weapons: Array, hp: float) -> Dictionary:
	var b := GridInventory.new(Vector2i(6, 4), 1, false)
	var uids := {}
	var i := 0
	for w in weapons:
		var inst := ItemInstance.create(borrowed(BORROW, w as Dictionary))
		b.place(inst, Vector2i(i, 0), 0)
		i += 1
		uids["e%d" % i] = inst.uid
	var base := CombatantBaseline.with_hp(hp)
	return {"spec": BattleCompiler.compile_board(b, base, [] as Array[StatModifier], [] as Array[AbilityRule]), "uids": uids}
#endregion


#region a fight
## One fight. [param scene] names the layout / held cards / picks / foe; [param tune] overrides them (layout, fight,
## held, s1..s4, foe, moves, seconds). Returns [method read]'s fields plus scene, fight, plan, built (keys) and sig
static func play(scene: String, fight: int = 1, tune: Dictionary = {}, seed_value: int = SEED) -> Dictionary:
	var row := row_of(scene).duplicate()
	for k in tune:
		row[k] = tune[k]
	var picks := {}
	for k in ["s1", "s2", "s3", "s3_sec", "s4"]:
		if row.has(k):
			picks[k] = row[k]
	var mine := me(String(row.get("layout", "line")), int(row.get("fight", fight)), row.get("held", []), picks,
		row.get("moves", {}))
	var them := foe(row.get("foe", FOE_DEFAULT), float(row.get("foe_hp", FOE_HP)))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var res := BattleSim.run(mine["spec"] as CombatantSpec, them["spec"] as CombatantSpec, rng, float(row.get("seconds", SECONDS)))
	var built: Dictionary = mine["built"]
	var out := read(res, mine["spec"] as CombatantSpec, built["keys"], them["uids"])
	out["scene"] = scene
	out["fight"] = int(row.get("fight", fight))
	out["plan"] = mine["plan"]
	out["keys"] = built["keys"]
	out["sig"] = _sig(res.log)
	return out


## A fight's log read for the practice: {end, winner, my_hp, foe_hp, stamina (yours at the end), fires [[t, key, kind,
## paid]], skipped [[t, key, short]], hits [{t, key, base, pct, raw, cover, step, relay, crit, block, absorbed, amount,
## cancelled}] (yours), taken [{t, key, raw, block, shield, hold, absorbed, amount}] (on you), lines (the cards' own)}.
## Amounts are fixed point
static func read(res: BattleResult, spec: CombatantSpec, keys: Dictionary, foe_uids: Dictionary) -> Dictionary:
	var names := {}
	for k in keys:
		names[int(keys[k])] = String(k)
	var fnames := {}
	for k in foe_uids:
		fnames[int(foe_uids[k])] = String(k)
	var said := P07MarcusFormation.lines_of(res.log)
	var out := {"end": res.duration, "winner": res.winner, "fires": [], "skipped": [], "hits": [], "taken": [], "lines": said,
		"my_hp": 0, "foe_hp": 0, "stamina": 0}
	var paid := 0
	var bonus := {}     # "t:uid" -> [line...] not yet matched to a hit
	var guard := {}
	for l in said:
		var act := String(l.get("act", ""))
		if act in [P07MarcusFormationEffect.A_COVER, P07MarcusFormationEffect.A_STEP, P07MarcusFormationEffect.A_RELAY]:
			var k := "%d:%d" % [int(l["t"]), int(l["uid"])]
			if not bonus.has(k):
				bonus[k] = []
			(bonus[k] as Array).append(l)
		elif act in [P07MarcusFormationEffect.A_SHIELD, P07MarcusFormationEffect.A_HOLD]:
			var k := "%d:%d" % [int(l["t"]), int(l["src_uid"])]
			if not guard.has(k):
				guard[k] = []
			(guard[k] as Array).append(l)
	var used := {}
	for raw in res.log:
		var e := raw as BattleEvent
		match e.name:
			BattleEvent.RESOURCE_CHANGED:
				var key := String(e.payload.get("key", ""))
				if e.side == 0 and key == String(BattleStats.RES_STAMINA):
					out["stamina"] = int(e.payload.get("current", out["stamina"]))
					if String(e.payload.get("reason", "")) == String(BattleEvent.REASON_COST):
						paid -= int(e.payload.get("delta", 0))
				elif key == String(BattleStats.RES_HP) and e.side >= 0 and e.side <= 1:
					out["my_hp" if e.side == 0 else "foe_hp"] = int(e.payload.get("current", 0))
			BattleEvent.ITEM_FIRED:
				if e.side == 0:
					(out["fires"] as Array).append([e.time, String(names.get(e.get_int(&"uid"), "?")), String(e.payload.get("kind", "")), paid])
					paid = 0
			BattleEvent.ITEM_SKIPPED:
				if e.side == 0:
					(out["skipped"] as Array).append([e.time, String(names.get(e.get_int(&"uid"), "?")), String(e.payload.get(RuleEngine.SHORT, ""))])
					paid = 0
			BattleEvent.DAMAGE:
				var src := e.get_int(&"source_side", -1)
				var uid := e.get_int(&"uid")
				var hit := {"t": e.time, "raw": e.get_int(&"raw"), "block": e.get_int(&"block"), "absorbed": e.get_int(&"absorbed"),
					"amount": e.get_int(&"amount"), "cancelled": e.get_bool(&"cancelled"), "route": e.get_int(&"route"), "crit": e.get_bool(&"crit")}
				if src == 0 and e.side == 1:
					hit["key"] = String(names.get(uid, "?"))
					var item := spec.item_of(uid)
					var dmg: StatValue = item.stats.ensure(BattleStats.DAMAGE) if item != null and item.stats.has(BattleStats.DAMAGE) else null
					hit["base"] = dmg.base if dmg != null else 0
					hit["pct"] = dmg.percent if dmg != null else 0
					for f in ["cover", "step", "relay"]:
						hit[f] = 0
					var k := "%d:%d" % [e.time, uid]
					if bonus.has(k) and not used.has(k):
						used[k] = true
						for l in bonus[k]:
							var act := String((l as Dictionary)["act"])
							hit[act] = int((l as Dictionary)["add"])
					(out["hits"] as Array).append(hit)
				elif e.side == 0 and src == 1:
					hit["key"] = String(fnames.get(uid, "?"))
					hit["shield"] = 0
					hit["hold"] = 0
					var k := "%d:%d" % [e.time, uid]
					if guard.has(k) and not used.has("g" + k):
						used["g" + k] = true
						for l in guard[k]:
							var d := l as Dictionary
							if String(d["act"]) == P07MarcusFormationEffect.A_SHIELD:
								hit["shield"] = int(d["take"])
							else:
								hit["hold"] = int(d["cut"])
					(out["taken"] as Array).append(hit)
	return out


## A short text of a fight's log without the cards' own lines (the same fight gives the same text)
static func _sig(events: Array) -> String:
	var parts: PackedStringArray = []
	for raw in events:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P07MarcusFormation.KEY:
			continue
		parts.append("%s/%d/%d/%d/%d" % [e.name, e.side, e.time, e.get_int(&"amount", e.get_int(&"delta")), e.get_int(&"raw")])
	return str(hash("|".join(parts)))


## The first line of [param out] with act [param act] ({} = none)
static func line(out: Dictionary, act: String) -> Dictionary:
	for l in out["lines"]:
		if String((l as Dictionary).get("act", "")) == act:
			return l
	return {}


## All lines of [param out] with act [param act]
static func lines(out: Dictionary, act: String) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for l in out["lines"]:
		if String((l as Dictionary).get("act", "")) == act:
			res.append(l)
	return res


## The hits of [param out] by [param key] (yours)
static func hits_of(out: Dictionary, key: String) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for h in out["hits"]:
		if String((h as Dictionary)["key"]) == key:
			res.append(h)
	return res
#endregion
