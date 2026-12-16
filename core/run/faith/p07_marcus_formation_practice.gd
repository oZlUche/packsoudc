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
	"twin": {"sword": ["shortsword", Vector2i(0, 2), 1], "sword2": ["shortsword", Vector2i(4, 2), 1],
		"buckler": ["riposte_buckler", Vector2i(3, 0), 0], "kite": ["kite_shield", Vector2i(3, 3), 0]},
	"solo": {"sword": ["shortsword", Vector2i(0, 2), 1],
		"buckler": ["riposte_buckler", Vector2i(3, 0), 0], "kite": ["kite_shield", Vector2i(3, 3), 0]},
}
## twin: two short swords left and right (both ready at the same time). solo: one weapon only (the passives that want
## two different weapons have nothing to count)
const LAYOUT_ORDER: Array[String] = ["line", "corner", "off", "hook", "apart", "bare", "twin", "solo"]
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

## A2, the order cards. Tune keys beyond A1's: own {key: borrowed numbers (dmg / cd / cost / segs, counter = true adds a
## stand-in counter)}, extra {key, at} (a stand-in extra action: that item fires once more at that time, free), stamina /
## regen (Marcus's stamina cap / regen a second), drop [keys] (taken off the board after the picks were made: a change
## of gear after choosing), foe_immune n (the foe's first n direct hits are stopped whole)
const SCENES_A2 := {
	"a2_pair": {"group": GROUP_A2, "layout": "line", "held": ["02P1"]},
	"a2_pair_wait": {"group": GROUP_A2, "layout": "line", "held": ["02P1"], "own": {"sword": {"cd": 2.0}}},
	"a2_pair_full": {"group": GROUP_A2, "layout": "line", "held": ["02P1"], "own": {"sword": {"cost": 0.5}, "axe": {"cost": 0.5}}},
	"a2_swap": {"group": GROUP_A2, "layout": "line", "held": ["02P3"]},
	"a2_swap_same": {"group": GROUP_A2, "layout": "line", "held": ["02P3"], "own": {"sword": {"cd": 2.0}}},
	"a2_short": {"group": GROUP_A2, "layout": "line", "held": ["02P1", "02P3"], "stamina": 12.0, "regen": 0.0},
	"a2_stagger": {"group": GROUP_A2, "layout": "line", "held": ["02S3"], "s3": "axe", "s3_sec": 0.5},
	"a2_stagger_late": {"group": GROUP_A2, "layout": "line", "held": ["02S3"], "s3": "sword", "s3_sec": 1.0},
	"a2_relay": {"group": GROUP_A2, "layout": "line", "held": ["02S4"], "s4": ["axe", "sword"]},
	"a2_relay_miss": {"group": GROUP_A2, "layout": "line", "held": ["02S4"], "s4": ["sword", "axe"]},
	"a2_relay_aab": {"group": GROUP_A2, "layout": "line", "held": ["02S3", "02S4"], "s3": "sword", "s3_sec": 1.0, "s4": ["axe", "sword"]},
	"a2_relay_flip": {"group": GROUP_A2, "layout": "line", "held": ["02S3", "02S4"], "s3": "axe", "s3_sec": 0.5, "s4": ["sword", "axe"]},
	"a2_twin": {"group": GROUP_A2, "layout": "twin", "held": ["02P1", "02P3", "02S4"], "s4": ["sword", "sword2"]},
	"a2_extra": {"group": GROUP_A2, "layout": "line", "held": ["02P1", "02P3", "02S4"], "s4": ["axe", "sword"],
		"extra": {"key": "sword", "at": 0.5}},
	"a2_counter": {"group": GROUP_A2, "layout": "line", "held": ["02P1", "02P3"], "own": {"axe": {"counter": true}}},
	"a2_cancel": {"group": GROUP_A2, "layout": "line", "held": ["02P1", "02S1", "02S4"], "s1": ["sword", "axe"], "s4": ["axe", "sword"],
		"foe_immune": 1},
	"a2_gear": {"group": GROUP_A2, "layout": "line", "held": ["02S1", "02S3", "02S4"], "s1": ["sword", "axe"], "s3": "axe",
		"s3_sec": 0.5, "s4": ["axe", "sword"], "drop": ["axe"]},
	"a2_edges": {"group": GROUP_A2, "layout": "line", "held": ["02P2", "02P4"], "foe": [{"dmg": 28.0, "cd": 2.45}, {"dmg": 28.0, "cd": 2.5}]},
}
const A2_SCENES: Array[String] = ["a2_pair", "a2_pair_wait", "a2_pair_full", "a2_swap", "a2_swap_same", "a2_short", "a2_stagger",
	"a2_stagger_late", "a2_relay", "a2_relay_miss", "a2_relay_aab", "a2_relay_flip", "a2_twin", "a2_extra", "a2_counter", "a2_cancel",
	"a2_gear", "a2_edges"]
## Keys a scene row may carry beyond the picks (what [method play] passes to [method me])
const EXTRA_KEYS: Array[String] = ["own", "extra", "stamina", "regen", "drop"]

static var _items: ItemDatabase = null


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


static func row_of(scene: String) -> Dictionary:
	if SCENES_A2.has(scene):
		return SCENES_A2[scene]
	return SCENES.get(scene, SCENES["a1_line"])


static func has_scene(scene: String) -> bool:
	return SCENES.has(scene) or SCENES_A2.has(scene)


static func scenes_of(group: String) -> Array[String]:
	var out: Array[String] = []
	for s in A1_SCENES + A2_SCENES:
		if String(row_of(s).get("group", "")) == group:
			out.append(s)
	return out


#region building
## A copy of [param id] with borrowed numbers (dmg / cd / cost, segs = how many hits one fire deals)
static func borrowed(id: StringName, nums: Dictionary) -> ItemDef:
	var base := items().get_def(id)
	if base == null or nums.is_empty():
		return base
	var plain := nums.duplicate()
	plain.erase("counter")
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
	if bool(nums.get("counter", false)):
		rules.append(counter_rule(float(plain.get("dmg", base.combat.base_stats.get("damage", 1.0)))))
	d.combat.rules = rules
	return d


## Stand-in counter (no real weapon in the content counters): when an enemy's direct hit lands on you, this item hits
## back once for [param dmg] (no cost; the game fires it as a chained fire, not the item's own timed one)
static func counter_rule(dmg: float) -> AbilityRule:
	var trig := OnDamage.new()
	trig.direction = DamageTrigger.Direction.TAKEN
	trig.source_filter = DamageTrigger.SourceFilter.ENEMY
	trig.route_filter = DamageTrigger.RouteFilter.ATTACK
	var hit := DealDamage.new()
	hit.damage_stat = &""
	hit.amount = dmg
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(hit)
	return rule


## A rule that runs [param fx] once, at [param at] seconds (the stand-in extra action)
static func once_at(at: float, fx: CombatEffect) -> AbilityRule:
	var cd := CooldownCadence.new()
	cd.seconds = at
	cd.use_haste = false
	var uses := UsesCost.new()
	uses.max_uses = 1
	var rule := AbilityRule.new()
	rule.trigger = OnSchedule.new()
	rule.cadence = cd
	rule.costs.append(uses)
	rule.effects.append(fx)
	return rule


## Stand-in for an extra action: your item [member uid] fires once more right now, no cost, its cooldown untouched
class ExtraFire extends CombatEffect:
	var uid: int = 0

	func apply(ctx: RuleContext) -> void:
		var rt := P07MarcusFormationEffect.own_rule(ctx.owner, uid)
		if rt != null:
			RuleEngine.fire_free(ctx.battle, ctx.owner, rt)


## The foe's stand-in dodge: its first [param n] direct hits taken are stopped whole
static func immune_rule(n: int) -> AbilityRule:
	var trig := OnBeforeDamage.new()
	trig.direction = DamageTrigger.Direction.TAKEN
	trig.route_filter = DamageTrigger.RouteFilter.ATTACK
	var uses := UsesCost.new()
	uses.max_uses = n
	var fx := ModifyDamage.new()
	fx.cancel = true
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.costs.append(uses)
	rule.effects.append(fx)
	return rule


## Build with practice uids; the game's counter is put back
static func _guarded(build: Callable, base: int = UID_BASE) -> Variant:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = base
	var out: Variant = build.call()
	ItemInstance._next_uid = saved
	return out


## Marcus's board for [param layout] at fight [param fight]: {board, keys {key: uid}, phalera (uid, 0 = none),
## placed {key: bool}}. [param moves] {key: [origin, rot]} overrides the layout (tests: rotation, a moved item)
static func board_of(layout: String, fight: int = 1, moves: Dictionary = {}, own: Dictionary = {}) -> Dictionary:
	return _guarded(_board.bind(layout, fight, moves, own)) as Dictionary


static func _board(layout: String, fight: int, moves: Dictionary, own: Dictionary = {}) -> Dictionary:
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
		var id := StringName(String(row[0]))
		var def := borrowed(id, own[k]) if own.has(k) else items().get_def(id)
		var inst := ItemInstance.create(def, rot)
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
## [param extras]: own / extra / stamina / regen / drop (see [constant SCENES_A2])
static func me(layout: String, fight: int, held: Array, picks: Dictionary = {}, moves: Dictionary = {}, extras: Dictionary = {}) -> Dictionary:
	return _guarded(_me.bind(layout, fight, held, picks, moves, extras)) as Dictionary


static func _me(layout: String, fight: int, held: Array, picks: Dictionary, moves: Dictionary, extras: Dictionary = {}) -> Dictionary:
	var built := _board(layout, fight, moves, extras.get("own", {}))
	var p := plan_of(built, held, picks)
	var dropped: Array[String] = []
	for k in extras.get("drop", []):
		var uid := int((built["keys"] as Dictionary).get(k, 0))
		if uid != 0 and (built["board"] as GridInventory).remove(uid) != null:
			dropped.append(String(k))
	built["dropped"] = dropped
	var c := P07MarcusFormation.character()
	var base := CombatantBaseline.with_hp(195.0)
	var rules: Array[AbilityRule] = []
	if c != null:
		base = c.baseline()
		rules.append_array(c.combat_rules())
	if extras.has("stamina") or extras.has("regen"):
		base = base.duplicate() as CombatantBaseline
		base.base_stats = base.base_stats.duplicate()
		if extras.has("stamina"):
			base.base_stats["max_stamina"] = float(extras["stamina"])
		if extras.has("regen"):
			base.base_stats["regen_stamina"] = float(extras["regen"])
	if extras.has("extra"):
		var ex: Dictionary = extras["extra"]
		var fx := ExtraFire.new()
		fx.uid = int((built["keys"] as Dictionary).get(ex.get("key", ""), 0))
		rules.append(once_at(float(ex.get("at", 0.5)), fx))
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
static func foe(weapons: Array = FOE_DEFAULT, hp: float = FOE_HP, immune: int = 0) -> Dictionary:
	return _guarded(_foe.bind(weapons, hp, immune), FOE_UID_BASE) as Dictionary


static func _foe(weapons: Array, hp: float, immune: int = 0) -> Dictionary:
	var b := GridInventory.new(Vector2i(6, 4), 1, false)
	var uids := {}
	var i := 0
	for w in weapons:
		var inst := ItemInstance.create(borrowed(BORROW, w as Dictionary))
		b.place(inst, Vector2i(i, 0), 0)
		i += 1
		uids["e%d" % i] = inst.uid
	var base := CombatantBaseline.with_hp(hp)
	var rules: Array[AbilityRule] = []
	if immune > 0:
		rules.append(immune_rule(immune))
	return {"spec": BattleCompiler.compile_board(b, base, [] as Array[StatModifier], rules), "uids": uids}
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
		if row.has(k) and not _unset(row[k]):
			picks[k] = row[k]
	var extras := {}
	for k in EXTRA_KEYS:
		if row.has(k):
			extras[k] = row[k]
	var mine := me(String(row.get("layout", "line")), int(row.get("fight", fight)), row.get("held", []), picks,
		row.get("moves", {}), extras)
	var them := foe(row.get("foe", FOE_DEFAULT), float(row.get("foe_hp", FOE_HP)), int(row.get("foe_immune", 0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var res := BattleSim.run(mine["spec"] as CombatantSpec, them["spec"] as CombatantSpec, rng, float(row.get("seconds", SECONDS)))
	var built: Dictionary = mine["built"]
	var out := read(res, mine["spec"] as CombatantSpec, built["keys"], them["uids"])
	out["scene"] = scene
	out["fight"] = int(row.get("fight", fight))
	out["plan"] = mine["plan"]
	out["keys"] = built["keys"]
	out["dropped"] = built.get("dropped", [])
	out["sig"] = _sig(res.log)
	return out


## A pick left empty ([], "", 0): not picked (a tune can clear a scene's own pick this way)
static func _unset(v: Variant) -> bool:
	if v is Array:
		return (v as Array).is_empty()
	if v is String or v is StringName:
		return String(v) == ""
	if v is float or v is int:
		return float(v) == 0.0
	return v == null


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
	var undone := {}
	for l in said:
		if String(l.get("act", "")) == P07MarcusFormationEffect.A_UNDO:
			undone["%d:%d" % [int(l["t"]), int(l["uid"])]] = true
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
					hit["undo"] = undone.has(k)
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


## Stamina given back in a fight: {want, got, rows [{t, card, want, got}]} (fixed point)
static func account(out: Dictionary) -> Dictionary:
	var acts := {P07MarcusFormationEffect.A_PAIR: P07MarcusFormation.P1, P07MarcusFormationEffect.A_SWAP: P07MarcusFormation.P3,
		P07MarcusFormationEffect.A_STAGGER_BACK: P07MarcusFormation.S3}
	var res := {"want": 0, "got": 0, "rows": []}
	for l in out["lines"]:
		var d := l as Dictionary
		var act := String(d.get("act", ""))
		if acts.has(act):
			res["want"] = int(res["want"]) + int(d["want"])
			res["got"] = int(res["got"]) + int(d["got"])
			(res["rows"] as Array).append({"t": int(d["t"]), "card": acts[act], "want": int(d["want"]), "got": int(d["got"])})
	return res


## Your damage dealt before [param upto] seconds (fixed point)
static func dealt(out: Dictionary, upto: float = 999.0) -> int:
	var sum := 0
	for h in out["hits"]:
		if int((h as Dictionary)["t"]) < StatMath.from_float(upto):
			sum += int(h["amount"])
	return sum


## Damage you took (fixed point)
static func taken_total(out: Dictionary) -> int:
	var sum := 0
	for h in out["taken"]:
		sum += int((h as Dictionary)["amount"])
	return sum


## Autonomous fires of yours (count)
static func auto_fires(out: Dictionary) -> int:
	var n := 0
	for f in out["fires"]:
		if String((f as Array)[2]) == String(RuleEngine.KIND_AUTO):
			n += 1
	return n


## A fight with its cards and the same fight without any card: what came back and what really changed.
## {with, without, want, got, rows, fires [with, without], skipped [with, without], stamina [with, without],
## dealt [with, without], taken [with, without]}
static func effect_of(scene: String, fight: int = 1, tune: Dictionary = {}) -> Dictionary:
	var with_cards := play(scene, fight, tune)
	var bare := tune.duplicate()
	bare["held"] = []
	var without := play(scene, fight, bare)
	var acc := account(with_cards)
	return {"with": with_cards, "without": without, "want": acc["want"], "got": acc["got"], "rows": acc["rows"],
		"fires": [auto_fires(with_cards), auto_fires(without)], "skipped": [(with_cards["skipped"] as Array).size(), (without["skipped"] as Array).size()],
		"stamina": [int(with_cards["stamina"]), int(without["stamina"])], "dealt": [dealt(with_cards), dealt(without)],
		"taken": [taken_total(with_cards), taken_total(without)]}


## The hits of [param out] by [param key] (yours)
static func hits_of(out: Dictionary, key: String) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for h in out["hits"]:
		if String((h as Dictionary)["key"]) == key:
			res.append(h)
	return res
#endregion


#region three ways and the eight ids
## Each card three ways: no card, held but not used (its condition does not hold or nothing is picked), used. Rows are
## [held-not-used tune, used tune] for fight 1 (layout, held, picks)
const THREE := {
	"02P1": [{"layout": "solo", "held": ["02P1"]}, {"layout": "line", "held": ["02P1"]}],
	"02P2": [{"layout": "apart", "held": ["02P2"]}, {"layout": "line", "held": ["02P2"]}],
	"02P3": [{"layout": "solo", "held": ["02P3"]}, {"layout": "line", "held": ["02P3"]}],
	"02P4": [{"layout": "corner", "held": ["02P4"]}, {"layout": "line", "held": ["02P4"]}],
	"02S1": [{"layout": "line", "held": ["02S1"]}, {"layout": "line", "held": ["02S1"], "s1": ["sword", "axe"]}],
	"02S2": [{"layout": "line", "held": ["02S2"]}, {"layout": "line", "held": ["02S2"], "s2": "kite"}],
	"02S3": [{"layout": "line", "held": ["02S3"]}, {"layout": "line", "held": ["02S3"], "s3": "sword", "s3_sec": 0.5}],
	"02S4": [{"layout": "line", "held": ["02S4"]}, {"layout": "line", "held": ["02S4"], "s4": ["axe", "sword"]}],
}


## One card three ways: {held_same (held but not used = no card), used_differs (used != no card), held_layout,
## used_layout, dealt [none, used], taken [none, used], stamina [none, used], got (stamina back when used)}
static func three_way(card: String) -> Dictionary:
	var rows: Array = THREE.get(card, [])
	if rows.size() != 2:
		return {}
	var unused_row: Dictionary = rows[0]
	var used_row: Dictionary = rows[1]
	var held := play("a1_line", 1, unused_row)
	var held_none := play("a1_line", 1, {"layout": unused_row["layout"], "held": []})
	var used := play("a1_line", 1, used_row)
	var used_none := play("a1_line", 1, {"layout": used_row["layout"], "held": []})
	return {"card": card, "held_same": held["sig"] == held_none["sig"], "used_differs": used["sig"] != used_none["sig"],
		"held_layout": String(unused_row["layout"]), "used_layout": String(used_row["layout"]),
		"dealt": [dealt(used_none), dealt(used)], "taken": [taken_total(used_none), taken_total(used)],
		"stamina": [int(used_none["stamina"]), int(used["stamina"])], "got": int(account(used)["got"])}


## The eight ids: {expected, tested (held same and used differs), diff (expected minus tested)}
static func eight_ids() -> Dictionary:
	var tested: Array[String] = []
	for c in P07MarcusFormation.CARDS:
		var r := three_way(c)
		if not r.is_empty() and bool(r["held_same"]) and bool(r["used_differs"]):
			tested.append(c)
	var diff: Array[String] = []
	for c in P07MarcusFormation.CARDS:
		if not tested.has(c):
			diff.append(c)
	return {"expected": P07MarcusFormation.CARDS.duplicate(), "tested": tested, "diff": diff}
#endregion


#region the window's state (practice only; it is never written to a save)
const STATE_KEYS: Array[String] = ["scene", "layout", "fight", "held", "s1", "s2", "s3", "s3_sec", "s4", "before"]


## A fresh state from [param scene]: {scene, layout, fight, held, s1..s4, before (the layout compared against)}
static func state_of(scene: String, fight: int = 1) -> Dictionary:
	var row := row_of(scene)
	var st := {"scene": scene if has_scene(scene) else "a1_line", "layout": String(row.get("layout", "line")), "fight": fight,
		"held": (row.get("held", []) as Array).duplicate(), "before": "corner" if String(row.get("layout", "line")) == "line" else "line"}
	for k in ["s1", "s2", "s3", "s3_sec", "s4"]:
		if row.has(k):
			st[k] = row[k].duplicate() if row[k] is Array else row[k]
	return st


## The tune for [method play] from a state (the scene's own extras stay: own numbers, stand-ins, the foe)
static func tune_of(st: Dictionary, layout: String = "") -> Dictionary:
	var tune := {"layout": layout if layout != "" else String(st.get("layout", "line")), "held": (st.get("held", []) as Array).duplicate()}
	const CLEARED := {"s1": [], "s2": "", "s3": "", "s4": []}
	for k in CLEARED:
		tune[k] = st[k] if st.has(k) else CLEARED[k]
	if st.has("s3_sec"):
		tune["s3_sec"] = st["s3_sec"]
	return tune


## A state read back (JSON numbers come back as floats; unknown keys and bad values are dropped)
static func state_from(d: Dictionary) -> Dictionary:
	var scene := String(d.get("scene", "a1_line"))
	var st := state_of(scene if has_scene(scene) else "a1_line", 1)
	if LAYOUTS.has(String(d.get("layout", ""))):
		st["layout"] = String(d["layout"])
	if LAYOUTS.has(String(d.get("before", ""))):
		st["before"] = String(d["before"])
	if FIGHTS.has(int(d.get("fight", 1))):
		st["fight"] = int(d.get("fight", 1))
	if d.get("held", null) is Array:
		var held: Array = []
		for c in d["held"]:
			if P07MarcusFormation.CARDS.has(String(c)) and not held.has(String(c)):
				held.append(String(c))
		st["held"] = held
	for k in ["s1", "s4"]:
		if d.get(k, null) is Array and (d[k] as Array).size() == 2:
			st[k] = [String(d[k][0]), String(d[k][1])]
		elif d.has(k) and d[k] is Array and (d[k] as Array).is_empty():
			st.erase(k)
	for k in ["s2", "s3"]:
		if d.has(k):
			if String(d[k]) == "":
				st.erase(k)
			else:
				st[k] = String(d[k])
	if d.has("s3_sec") and P07MarcusFormation.S3_DELAYS.has(float(d["s3_sec"])):
		st["s3_sec"] = float(d["s3_sec"])
	return st


## The state as JSON text (what a practice window keeps while it is open)
static func state_text(st: Dictionary) -> String:
	var out := {}
	for k in STATE_KEYS:
		if st.has(k):
			out[k] = st[k]
	return JSON.stringify(out, "", true)
#endregion
