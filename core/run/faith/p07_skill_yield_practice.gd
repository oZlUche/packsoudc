## P07-L2-06: the yield practice. Every sample is a real [BattleSim] fight: your weapons' own scheduled rules in the
## scheduler's own order, the skill god's real combo ([SkillMomentum] as [SkillMomentumPerk] compiles it from real cards
## where a sample takes them), real stamina costs, real misses and [P07SkillYield] on top.
## Borrowed: your weapons' numbers (copies of the Knife, the Issue Shortsword and the Quenched Dagger with set stamina
## costs and cooldowns, no crits), your stamina (a set maximum you start with, a set recovery) and a foe that only stands
## there. Two runs per look: the plain fight (no trial at all) and the same fight with the pair named.
##
## The order is the scheduler's own: the item placed first takes its turn first when two are due at the same instant.
## Nothing here is saved; item uids are practice ones and the game's counter is put back.
class_name P07SkillYieldPractice
extends RefCounted

const UID_BASE := 1_900_001_000
const FOE_UID_BASE := 1_900_001_500
const SEED := 20261216
const SECONDS := 1.5
const ME_HP := 100.0
const FOE_HP := 1000.0
const COOLDOWN := 1.0
## One step of the scheduler's clock (fixed point 1 = 0.0001 s)
const STEP_SEC := 0.0001

const MODE_BASE := "base"
const MODE_YIELD := "yield"
const MODES: Array[String] = [MODE_BASE, MODE_YIELD]

const GROUP_A1 := "a1"
const GROUP_A2 := "a2"
const GROUPS: Array[String] = [GROUP_A1, GROUP_A2]

## Weapons by short name: the definition copied and its stamina cost
const WEAPONS := {
	"knife": {"id": &"knife", "cost": 2.0},
	"sword": {"id": &"shortsword", "cost": 5.0},
	"third": {"id": &"quenched_dagger", "cost": 3.0},
}
const ORDER_KNIFE := "knife_first"
const ORDER_SWORD := "sword_first"
const ORDERS := {ORDER_KNIFE: ["knife", "sword"], ORDER_SWORD: ["sword", "knife"]}

## Cards that work on a broken combo (or make it bigger), by short name ([SkillMomentumPerk])
const CARD_NONE := "none"
const CARDS := {"ready": &"god_skill_ready", "steady": &"god_skill_steady", "zanshin": &"god_skill_zanshin", "clumsy": &"god_skill_clumsy"}
const CARD_CHOICES: Array[String] = [CARD_NONE, "ready", "steady", "zanshin", "clumsy"]

## Samples. stamina = the maximum you start with; regen = per second; order = short names in placing order; yielder /
## receiver = short names; cost / cd = {short name: number} over the defaults; cards = {short name: count}; seconds;
## replaced = the receiver was swapped for a fresh copy after it was named; preview = run the trial once before the
## plain fight (the plain fight must come out the same)
const SCENES := {
	"a1_five": {"group": GROUP_A1, "stamina": 5.0},
	"a1_seven": {"group": GROUP_A1, "stamina": 7.0},
	"a1_one": {"group": GROUP_A1, "stamina": 1.0},
	"a1_three": {"group": GROUP_A1, "stamina": 3.0},
	"a2_third": {"group": GROUP_A2, "stamina": 5.0, "order": ["knife", "sword", "third"]},
	"a2_step": {"group": GROUP_A2, "stamina": 5.0, "cd": {"sword": COOLDOWN + STEP_SEC}},
	"a2_second": {"group": GROUP_A2, "stamina": 5.0, "regen": 5.0, "seconds": 2.5},
	"a2_same": {"group": GROUP_A2, "stamina": 5.0, "yielder": "sword"},
	"a2_swap": {"group": GROUP_A2, "stamina": 5.0, "replaced": true},
	"a2_zero": {"group": GROUP_A2, "stamina": 5.0, "cost": {"sword": 0.0}},
	"a2_steady": {"group": GROUP_A2, "stamina": 5.0, "cards": {"ready": 1, "steady": 1}},
	"a2_zanshin": {"group": GROUP_A2, "stamina": 5.0, "cards": {"ready": 1, "zanshin": 1}},
	"a2_preview": {"group": GROUP_A2, "stamina": 5.0, "preview": true},
}
const A1_SCENES: Array[String] = ["a1_five", "a1_seven", "a1_one", "a1_three"]
const A2_SCENES: Array[String] = ["a2_third", "a2_step", "a2_second", "a2_same", "a2_swap", "a2_zero", "a2_steady", "a2_zanshin", "a2_preview"]

static var _items: ItemDatabase = null


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


static func scenes_of(group: String) -> Array[String]:
	return A2_SCENES if group == GROUP_A2 else A1_SCENES


static func row_of(scene: String) -> Dictionary:
	return SCENES.get(scene, SCENES["a1_five"])


static func group_of(scene: String) -> String:
	return String(row_of(scene).get("group", GROUP_A1))


## [param scene]'s row with [param tune] on top
static func tuned(scene: String, tune: Dictionary = {}) -> Dictionary:
	var row := row_of(scene).duplicate(true)
	row.merge(tune, true)
	return row


## The overrides for an A1 sample: placing [param order] (ORDER_*), the [param yielder] (short name; the other one
## receives) and one [param card] (CARD_NONE or a [constant CARDS] short name). A2 samples are fixed: {}
static func tune_of(scene: String, order: String, yielder: String, card: String) -> Dictionary:
	if group_of(scene) != GROUP_A1:
		return {}
	var out := {"order": (ORDERS.get(order, ORDERS[ORDER_KNIFE]) as Array).duplicate()}
	var y := yielder if yielder in ["knife", "sword"] else "knife"
	out["yielder"] = y
	out["receiver"] = "sword" if y == "knife" else "knife"
	out["cards"] = {card: 1} if CARDS.has(card) else {}
	return out


## A card's shown name ([constant CARDS] short name)
static func card_name(short: String) -> String:
	var def: Resource = load(ContentPaths.RUN_BUFFS.path_join(String(CARDS[short]) + ".tres")) if CARDS.has(short) else null
	return Names.of(def) if def != null else short


## A weapon's shown name (short name)
static func weapon_name(short: String) -> String:
	var def := items().get_def(StringName(WEAPONS.get(short, WEAPONS["knife"])["id"]))
	return Names.of(def) if def != null else short


## The skill rule as [SkillMomentumPerk] compiles it with [param cards] ({short name: count}) taken
static func skill_rule(cards: Dictionary) -> AbilityRule:
	var state := RunState.new()
	var lv := LevelModule.new()
	lv.install(state)
	for k in cards:
		if CARDS.has(k):
			lv.taken[String(CARDS[k])] = int(cards[k])
	return SkillMomentumPerk.new().rule_for(lv)


## A copy of weapon [param short] costing [param cost] stamina every [param cooldown] seconds, never critting (the real
## definition is not touched)
static func borrowed(short: String, cost: float, cooldown: float) -> ItemDef:
	var base := items().get_def(StringName(WEAPONS[short]["id"]))
	var d := base.duplicate() as ItemDef
	d.combat = base.combat.duplicate() as CombatProfile
	d.combat.base_stats = base.combat.base_stats.duplicate()
	d.combat.base_stats[String(BattleStats.CRIT_CHANCE)] = 0.0
	var rules: Array[AbilityRule] = []
	for r in base.combat.rules:
		var rr := (r as AbilityRule).duplicate() as AbilityRule
		if rr.cadence is CooldownCadence:
			rr.cadence = rr.cadence.duplicate() as CooldownCadence
			(rr.cadence as CooldownCadence).seconds = cooldown
		var costs: Array[Cost] = []
		for c in rr.costs:
			if c is ResourceCost and (c as ResourceCost).resource_key == BattleStats.RES_STAMINA:
				var cc := (c as ResourceCost).duplicate() as ResourceCost
				cc.amount = cost
				cc.amount_stat = &""
				costs.append(cc)
			else:
				costs.append(c)
		rr.costs = costs
		rules.append(rr)
	d.combat.rules = rules
	return d


## Build with practice uids starting at [param base]; the game's counter is put back
static func _guarded(base: int, build: Callable) -> Variant:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = base
	var out: Variant = build.call()
	ItemInstance._next_uid = saved
	return out


## Your side: {spec, uids {short name: uid}, yielder, receiver, order [uid...]}. [param mode] = MODE_*
static func me(scene: String, mode: String, tune: Dictionary = {}) -> Dictionary:
	var row := tuned(scene, tune)
	return _guarded(UID_BASE, func() -> Dictionary:
		var b := GridInventory.new(Vector2i(6, 4), 1, false)
		var uids := {}
		var placed: Array[int] = []
		var costs: Dictionary = row.get("cost", {})
		var cds: Dictionary = row.get("cd", {})
		var x := 0
		var receiver := String(row.get("receiver", "sword"))
		for short in row.get("order", ORDERS[ORDER_KNIFE]):
			var s := String(short)
			var def := borrowed(s, float(costs.get(s, WEAPONS[s]["cost"])), float(cds.get(s, COOLDOWN)))
			var inst := ItemInstance.create(def)
			uids[s] = inst.uid
			if bool(row.get("replaced", false)) and s == receiver:
				inst = ItemInstance.create(borrowed(s, float(costs.get(s, WEAPONS[s]["cost"])), float(cds.get(s, COOLDOWN))))
				uids["spare"] = inst.uid
			b.place(inst, Vector2i(x, 0), 0)
			placed.append(inst.uid)
			x += 1
		var base := CombatantBaseline.with_hp(ME_HP)
		base.base_stats[String(BattleStats.MAX_STAMINA)] = float(row.get("stamina", 5.0))
		base.base_stats[String(BattleStats.REGEN_STAMINA)] = float(row.get("regen", 0.0))
		var rules: Array[AbilityRule] = [skill_rule(row.get("cards", {}))]
		var spec := BattleCompiler.compile_board(b, base, [] as Array[StatModifier], rules)
		var y := int(uids.get(String(row.get("yielder", "knife")), 0))
		var r := int(uids.get(receiver, 0))
		if mode == MODE_YIELD:
			P07SkillYield.attach(spec, y, r)
		return {"spec": spec, "uids": uids, "yielder": y, "receiver": r, "order": placed}) as Dictionary


## The foe: Health only
static func foe_spec() -> CombatantSpec:
	return _guarded(FOE_UID_BASE, func() -> CombatantSpec:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		return BattleCompiler.compile_board(b, CombatantBaseline.with_hp(FOE_HP), [] as Array[StatModifier], [] as Array[AbilityRule])) as CombatantSpec


## One fight: {scene, mode, end, uids, yielder, receiver, order, turns [[t, uid, what, kind, paid, next, combo]] (what =
## fired / skipped / yield; kind = the fire's kind, "free" for an extra fire, the missing resource for a miss; paid =
## stamina really paid for it; next = its next ready time, -1 = none; combo = the combo's stacks once this turn settled), stamina [[t, delta, after]], combo [[t, delta, stacks]],
## resets [[t, n]], dealt {uid: damage} (fixed point), dealt_total, pure (true damage dealt), ready {uid: [ready time
## after each turn]}, start (stamina), lines, account, sig, log}
static func run(scene: String, mode: String, seed_value: int = SEED, tune: Dictionary = {}) -> Dictionary:
	var row := tuned(scene, tune)
	if bool(row.get("preview", false)) and mode == MODE_BASE:
		run(scene, MODE_YIELD, seed_value, _no_preview(tune))     # the trial once first: the plain fight must not change
	var mine := me(scene, mode, tune)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var res := BattleSim.run(mine["spec"] as CombatantSpec, foe_spec(), rng, float(row.get("seconds", SECONDS)))
	var start := StatMath.from_float(float(row.get("stamina", 5.0)))
	var out := {"scene": scene, "mode": mode, "end": res.duration, "uids": mine["uids"], "yielder": mine["yielder"],
		"receiver": mine["receiver"], "order": mine["order"], "start": start, "turns": [], "stamina": [], "combo": [],
		"resets": [], "dealt": {}, "dealt_total": 0, "pure": 0, "ready": {}}
	var have := start
	var paying := 0
	var stacks := 0
	var open := -1     # the turn whose consequences are still coming in
	var sig := []
	for raw in res.log:
		var e := raw as BattleEvent
		if open >= 0 and (e.time > int(out["turns"][open][0]) or _is_turn(e)):
			(out["turns"][open] as Array).append(stacks)
			open = -1
		match e.name:
			BattleEvent.ITEM_FIRED:
				if e.side == 0:
					var free := bool(e.payload.get("free", false))
					var kind := "free" if free else String(e.payload.get("kind", ""))
					(out["turns"] as Array).append([e.time, e.get_int(&"uid"), "fired", kind, 0 if free else paying, e.get_int(&"ready_at") if e.payload.has("ready_at") else -1])
					open = (out["turns"] as Array).size() - 1
					paying = 0
					_ready(out, e)
			BattleEvent.ITEM_SKIPPED:
				if e.side == 0:
					(out["turns"] as Array).append([e.time, e.get_int(&"uid"), "skipped", String(e.payload.get("short", "")), 0, e.get_int(&"ready_at") if e.payload.has("ready_at") else -1])
					open = (out["turns"] as Array).size() - 1
					paying = 0
					_ready(out, e)
			BattleEvent.RESOURCE_CHANGED:
				if e.side == 0 and String(e.payload.get("key", "")) == String(BattleStats.RES_STAMINA) and e.get_int(&"delta") != 0:
					have += e.get_int(&"delta")
					(out["stamina"] as Array).append([e.time, e.get_int(&"delta"), have])
					if String(e.payload.get("reason", "")) == String(BattleEvent.REASON_COST) and e.get_int(&"delta") < 0:
						paying -= e.get_int(&"delta")
			BattleEvent.STATUS_STACKED, BattleEvent.STATUS_UNSTACKED:
				if e.side == 0 and e.get_name(&"buff") == SkillMomentum.BUFF_ID:
					(out["combo"] as Array).append([e.time, e.get_int(&"delta"), e.get_int(&"stacks")])
					stacks = e.get_int(&"stacks")
			BattleEvent.DAMAGE:
				if e.side == 1:
					var uid := e.get_int(&"uid")
					var dmg := absi(e.get_int(&"amount"))
					(out["dealt"] as Dictionary)[uid] = int((out["dealt"] as Dictionary).get(uid, 0)) + dmg
					out["dealt_total"] = int(out["dealt_total"]) + dmg
					if bool(e.payload.get("pure", false)):
						out["pure"] = int(out["pure"]) + dmg
			BattleEvent.EFFECT_RESOLVED:
				if e.side == 0 and String(e.payload.get("key", "")) == "skill_reset":
					(out["resets"] as Array).append([e.time, e.get_int(&"count")])
				if String(e.payload.get("effect", "")) == P07SkillYield.KEY and String(e.payload.get("act", "")) == P07SkillYield.A_YIELD:
					(out["turns"] as Array).append([e.time, int(e.payload.get("yielder", 0)), "yield", "", 0, int(e.payload.get("next", -1))])
					open = (out["turns"] as Array).size() - 1
					paying = 0
					var list: Array = (out["ready"] as Dictionary).get_or_add(int(e.payload.get("yielder", 0)), [])
					list.append(int(e.payload.get("next", -1)))
		if e.name != BattleEvent.EFFECT_RESOLVED or String(e.payload.get("effect", "")) != P07SkillYield.KEY:
			sig.append("%d|%s|%d|%s" % [e.time, e.name, e.side, _sig_payload(e)])
	if open >= 0:
		(out["turns"][open] as Array).append(stacks)
	out["lines"] = P07SkillYield.lines_of(res.log)
	out["account"] = P07SkillYield.account(out["lines"])
	out["sig"] = "\n".join(sig)
	out["log"] = res.log
	return out


## A line that is a turn of one of your weapons (fired, missed or let go)
static func _is_turn(e: BattleEvent) -> bool:
	if e.side != 0:
		return false
	if e.name == BattleEvent.ITEM_FIRED or e.name == BattleEvent.ITEM_SKIPPED:
		return true
	return e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P07SkillYield.KEY and String(e.payload.get("act", "")) == P07SkillYield.A_YIELD


static func _no_preview(tune: Dictionary) -> Dictionary:
	var t := tune.duplicate(true)
	t["preview"] = false
	return t


static func _ready(out: Dictionary, e: BattleEvent) -> void:
	if e.payload.has("ready_at"):
		var list: Array = (out["ready"] as Dictionary).get_or_add(e.get_int(&"uid"), [])
		list.append(e.get_int(&"ready_at"))


## The parts of a line kept for the same-fight check (the trial's own lines left out)
static func _sig_payload(e: BattleEvent) -> String:
	var keep := {}
	for k in ["uid", "amount", "key", "count", "delta", "reason", "stacks", "buff", "ready_at", "short", "kind", "free"]:
		if e.payload.has(k):
			keep[k] = e.payload[k]
	return JSON.stringify(keep)


## Both runs of [param scene]: {base, yield}
static func play(scene: String, seed_value: int = SEED, tune: Dictionary = {}) -> Dictionary:
	return {"base": run(scene, MODE_BASE, seed_value, tune), "yield": run(scene, MODE_YIELD, seed_value, tune)}


## The turns at time [param t] of run [param out], in order: [[uid, what, kind]]
static func turns_at(out: Dictionary, t: int) -> Array:
	var r := []
	for x in out.get("turns", []):
		if int(x[0]) == t:
			r.append([int(x[1]), String(x[2]), String(x[3])])
	return r


## The same with what each paid, its next ready time and the combo once it settled: [[uid, what, kind, paid, next, combo]]
static func turns_full(out: Dictionary, t: int) -> Array:
	var r := []
	for x in out.get("turns", []):
		if int(x[0]) == t:
			r.append([int(x[1]), String(x[2]), String(x[3]), int(x[4]), int(x[5]), int(x[6]) if (x as Array).size() > 6 else 0])
	return r


## The instants your weapons took a turn in either run, in order
static func instants(runs: Array) -> Array[int]:
	var seen := {}
	for out in runs:
		for x in (out as Dictionary).get("turns", []):
			seen[int(x[0])] = true
	var ts: Array[int] = []
	for k in seen:
		ts.append(int(k))
	ts.sort()
	return ts


## The combo's account of run [param out]: {end (stacks at the end), gained, breaks (how many), lost (stacks cleared),
## kept (stacks a break left standing), free (extra fires), pure (true damage, fixed point), missed (turns lost for
## want of stamina), yielded (turns let go)}
static func combo_account(out: Dictionary) -> Dictionary:
	var acc := {"end": combo_at(out, int(out.get("end", 0))), "gained": 0, "breaks": 0, "lost": 0, "kept": 0, "free": 0,
		"pure": int(out.get("pure", 0)), "missed": 0, "yielded": 0}
	for c in out.get("combo", []):
		if int(c[1]) > 0:
			acc["gained"] = int(acc["gained"]) + int(c[1])
		else:
			acc["lost"] = int(acc["lost"]) - int(c[1])
	var had := 0
	for r in out.get("resets", []):
		acc["breaks"] = int(acc["breaks"]) + 1
		had += int(r[1])
	acc["kept"] = maxi(0, had - int(acc["lost"]))
	for x in out.get("turns", []):
		match String(x[2]):
			"fired":
				if String(x[3]) == "free":
					acc["free"] = int(acc["free"]) + 1
			"skipped":
				acc["missed"] = int(acc["missed"]) + 1
			"yield":
				acc["yielded"] = int(acc["yielded"]) + 1
	return acc


## The combo as the cards make it ([SkillMomentum] of [method skill_rule])
static func skill_effect(cards: Dictionary) -> SkillMomentum:
	for fx in skill_rule(cards).effects:
		if fx is SkillMomentum:
			return fx as SkillMomentum
	return null


## The plain fight run alone is the same as the plain fight run after the trial was tried once (the preview sample)
static func preview_same(scene: String, seed_value: int = SEED, tune: Dictionary = {}) -> bool:
	var alone := run(scene, MODE_BASE, seed_value, _no_preview(tune))
	var after := run(scene, MODE_BASE, seed_value, tune)
	return String(alone["sig"]) == String(after["sig"]) and alone["order"] == after["order"]


## The combo stacks after time [param t] (0 before any)
static func combo_at(out: Dictionary, t: int) -> int:
	var n := 0
	for c in out.get("combo", []):
		if int(c[0]) <= t:
			n = int(c[2])
	return n


## The stamina after time [param t] (fixed point)
static func stamina_at(out: Dictionary, t: int) -> int:
	var n := int(out.get("start", 0))
	for s in out.get("stamina", []):
		if int(s[0]) <= t:
			n = int(s[2])
	return n


## The first instant two of your weapons took their own turn together (-1 = none)
static func first_shared(out: Dictionary) -> int:
	var seen := {}
	for x in out.get("turns", []):
		if String(x[2]) == "fired" and String(x[3]) != String(RuleEngine.KIND_AUTO):
			continue
		var t := int(x[0])
		seen[t] = int(seen.get(t, 0)) + 1
		if int(seen[t]) >= 2:
			return t
	return -1
