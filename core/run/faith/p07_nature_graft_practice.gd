## P07-L2-05: the graft practice. Every sample is a real [BattleSim] fight with the nature god's real rule as
## [NatureCyclePerk] compiles it from real cards (none, Sheltering Bark, Reaping, Cycle where a sample takes them), real
## healing ([ChangeResource] through the one heal entry, or Health regeneration from the Renewal axis), real damage and
## [P07NatureGraftEffect].
## Borrowed: your weapon's numbers (a copy of the short sword), the heals (a copy of the Healing Draught giving set
## amounts at set times, or a Renewal axis switched on and off at set times), the foe's blows (a copy of the short sword
## striking set amounts at set times, nothing else) and Health.
##
## Two runs per look: the plain fight (no trial at all) and the same fight with the graft. Nothing here is saved; item
## uids are practice ones and the game's counter is put back.
class_name P07NatureGraftPractice
extends RefCounted

const UID_BASE := 1_900_000_000
const FOE_UID_BASE := 1_900_000_500
const SEED := 20261216
const SECONDS := 12.0
const ME_HP := 100.0
const FOE_HP := 1000.0
const WEAPON := &"shortsword"
const POTION := &"healing_draught"

const MODE_BASE := "base"
const MODE_GRAFT := "graft"

const GROUP_A1 := "a1"
const GROUP_A2 := "a2"
const GROUPS: Array[String] = [GROUP_A1, GROUP_A2]

## Heal sources
const SOURCE_POTION := "potion"
const SOURCE_REGEN := "regen"
const SOURCES: Array[String] = [SOURCE_POTION, SOURCE_REGEN]
## Regeneration: the rated amount comes over this many seconds
const REGEN_SEC := 2.0

## Situations (A1): no card, Sheltering Bark (a blow after the guard shows the armour), Reaping (a foe the harvest can
## just reach)
const SIT_NONE := "none"
const SIT_GUARD := "guard"
const SIT_HARVEST := "harvest"
const SITUATIONS: Array[String] = [SIT_NONE, SIT_GUARD, SIT_HARVEST]
const GUARD_BLOW := [11.0, 30.0]
const HARVEST_FOE_HP := 152.0

## Card ids by short name ([NatureCyclePerk])
const CARDS := {"guard": &"god_nature_guard", "reap": &"god_nature_reap", "cycle": &"god_nature_cycle", "decay": &"god_nature_decay"}

## Samples. blows = the foe's [[t, damage]] on you; heals = [[t, rated amount]]; source = SOURCE_*; me = your weapon
## [damage, cooldown]; drain = your weapon heals you this percent of what it really took (the killing blow too);
## cards = {short name: count}; seconds; hp = yours; foe_hp; immune = the foe takes no wither
const SCENES := {
	"a1_ten": {"group": GROUP_A1, "blows": [[0.5, 20.0]], "heals": [[1.0, 10.0]]},
	"a1_one": {"group": GROUP_A1, "blows": [[0.5, 1.0]], "heals": [[1.0, 10.0]]},
	"a1_full": {"group": GROUP_A1, "blows": [], "heals": [[1.0, 10.0]]},
	"a1_five": {"group": GROUP_A1, "blows": [[0.5, 20.0]], "heals": [[1.0, 5.0]]},
	"a1_later": {"group": GROUP_A1, "blows": [[0.5, 1.0], [2.5, 20.0]], "heals": [[1.0, 10.0], [3.0, 10.0]]},
	"a2_twice": {"group": GROUP_A2, "blows": [[0.5, 20.0], [2.5, 20.0]], "heals": [[1.0, 10.0], [3.0, 10.0]]},
	"a2_cycle": {"group": GROUP_A2, "blows": [[0.5, 20.0]], "heals": [[1.0, 10.0]], "cards": {"cycle": 1}},
	"a2_no_guard": {"group": GROUP_A2, "blows": [[0.5, 20.0], GUARD_BLOW], "heals": [[1.0, 10.0]]},
	"a2_no_target": {"group": GROUP_A2, "blows": [[0.5, 20.0]], "heals": [], "drain": 50, "foe_hp": 20.0},
	"a2_end": {"group": GROUP_A2, "blows": [[0.5, 20.0]], "heals": [[1.0, 10.0]], "foe_hp": 60.0, "cards": {"guard": 1}},
	"a2_immune": {"group": GROUP_A2, "blows": [[0.5, 20.0]], "heals": [[1.0, 10.0]], "immune": true},
}
const A1_SCENES: Array[String] = ["a1_ten", "a1_one", "a1_full", "a1_five", "a1_later"]
const A2_SCENES: Array[String] = ["a2_twice", "a2_cycle", "a2_no_guard", "a2_no_target", "a2_end", "a2_immune"]

static var _items: ItemDatabase = null


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


static func scenes_of(group: String) -> Array[String]:
	return A2_SCENES if group == GROUP_A2 else A1_SCENES


static func row_of(scene: String) -> Dictionary:
	return SCENES.get(scene, SCENES["a1_ten"])


static func group_of(scene: String) -> String:
	return String(row_of(scene).get("group", GROUP_A1))


## [param scene]'s row with [param tune] on top
static func tuned(scene: String, tune: Dictionary = {}) -> Dictionary:
	var row := row_of(scene).duplicate(true)
	row.merge(tune, true)
	return row


## The overrides for an A1 sample healed by [param source] in [param situation] (A2 samples are fixed: {})
static func tune_of(scene: String, source: String, situation: String) -> Dictionary:
	if group_of(scene) != GROUP_A1:
		return {}
	var out := {"source": source if source in SOURCES else SOURCE_POTION}
	match situation:
		SIT_GUARD:
			var blows: Array = (row_of(scene).get("blows", []) as Array).duplicate(true)
			blows.append(GUARD_BLOW)
			out["blows"] = blows
			out["cards"] = {"guard": 1}
		SIT_HARVEST:
			out["cards"] = {"reap": 1}
			out["foe_hp"] = HARVEST_FOE_HP
	return out


## A card's shown name ([constant CARDS] short name)
static func card_name(short: String) -> String:
	var def: Resource = load(ContentPaths.RUN_BUFFS.path_join(String(CARDS[short]) + ".tres")) if CARDS.has(short) else null
	return Names.of(def) if def != null else short


## The nature rule as [NatureCyclePerk] compiles it with [param cards] ({short name: count}) taken
static func nature_rule(cards: Dictionary) -> AbilityRule:
	var state := RunState.new()
	var lv := LevelModule.new()
	lv.install(state)
	for k in cards:
		lv.taken[String(CARDS[k])] = int(cards[k])
	return NatureCyclePerk.new().rule_for(lv)


static func nature_in(rule: AbilityRule) -> NatureCycle:
	return P07NatureGraft.nature_effect(rule)


static func _copy(id: StringName) -> ItemDef:
	var base := items().get_def(id)
	var d := base.duplicate() as ItemDef
	d.combat = base.combat.duplicate() as CombatProfile
	d.combat.base_stats = base.combat.base_stats.duplicate()
	return d


## A copy of the short sword with [param damage] and [param cooldown] (the real definition is not touched); with
## [param drain] > 0 it heals you that percent of the Health each of its hits really took
static func borrowed(damage: float, cooldown: float, drain: int = 0) -> ItemDef:
	var d := _copy(WEAPON)
	d.combat.base_stats["damage"] = damage
	var rules: Array[AbilityRule] = []
	for r in items().get_def(WEAPON).combat.rules:
		var rr := (r as AbilityRule).duplicate() as AbilityRule
		if rr.cadence is CooldownCadence:
			rr.cadence = rr.cadence.duplicate() as CooldownCadence
			(rr.cadence as CooldownCadence).seconds = cooldown
		rules.append(rr)
	if drain > 0:
		var trig := OnDamage.new()
		trig.direction = DamageTrigger.Direction.DEALT
		trig.own_only = true
		var heal := ChangeResource.new()
		heal.resource_key = BattleStats.RES_HP
		heal.amount = 0.0
		heal.percent_of_damage = drain
		var rule := AbilityRule.new()
		rule.trigger = trig
		rule.cadence = Always.new()
		rule.effects.append(heal)
		rules.append(rule)
	d.combat.rules = rules
	return d


## A rule that does [param fx] once at [param t] seconds
static func _once(t: float, fx: CombatEffect) -> AbilityRule:
	var cd := CooldownCadence.new()
	cd.seconds = t
	cd.use_haste = false
	var uses := UsesCost.new()
	uses.max_uses = 1
	var rule := AbilityRule.new()
	rule.trigger = OnSchedule.new()
	rule.cadence = cd
	rule.costs.append(uses)
	rule.effects.append(fx)
	return rule


## A copy of the short sword that strikes [param blows] ([[t, damage], ...]) once each and nothing else
static func striker(blows: Array) -> ItemDef:
	var d := _copy(WEAPON)
	var rules: Array[AbilityRule] = []
	for b in blows:
		var hit := DealDamage.new()
		hit.damage_stat = &""
		hit.amount = float(b[1])
		rules.append(_once(float(b[0]), hit))
	d.combat.rules = rules
	return d


## A copy of the Healing Draught that heals [param heals] ([[t, amount], ...]) once each: by the one heal entry
## ([param source] potion), or as Health regeneration of amount / [constant REGEN_SEC] a second for
## [constant REGEN_SEC] seconds (the Renewal axis on, then off)
static func healer(heals: Array, source: String) -> ItemDef:
	var d := _copy(POTION)
	var rules: Array[AbilityRule] = []
	for h in heals:
		if source == SOURCE_REGEN:
			var k := roundi(float(h[1]) / REGEN_SEC)
			for step in [[float(h[0]), k], [float(h[0]) + REGEN_SEC, -k]]:
				var sh := ShiftAxis.new()
				sh.axis = StatAxes.REGEN_HP
				sh.delta = int(step[1])
				rules.append(_once(float(step[0]), sh))
		else:
			var heal := ChangeResource.new()
			heal.resource_key = BattleStats.RES_HP
			heal.amount = float(h[1])
			rules.append(_once(float(h[0]), heal))
	d.combat.rules = rules
	return d


## Build with practice uids starting at [param base]; the game's counter is put back
static func _guarded(base: int, build: Callable) -> Variant:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = base
	var out: Variant = build.call()
	ItemInstance._next_uid = saved
	return out


## Your side: {spec, weapon, healer}. [param mode] = MODE_*
static func me(scene: String, mode: String, tune: Dictionary = {}) -> Dictionary:
	var row := tuned(scene, tune)
	return _guarded(UID_BASE, func() -> Dictionary:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		var nums: Array = row.get("me", [20.0, 2.0])
		var weapon := ItemInstance.create(borrowed(float(nums[0]), float(nums[1]), int(row.get("drain", 0))))
		b.place(weapon, Vector2i(0, 0), 0)
		var heal := ItemInstance.create(healer(row.get("heals", []), String(row.get("source", SOURCE_POTION))))
		b.place(heal, Vector2i(3, 0), 0)
		var rules: Array[AbilityRule] = [nature_rule(row.get("cards", {}))]
		if mode == MODE_GRAFT:
			P07NatureGraft.attach(rules)
		var base := CombatantBaseline.with_hp(float(row.get("hp", ME_HP)))
		return {"spec": BattleCompiler.compile_board(b, base, [] as Array[StatModifier], rules), "weapon": weapon.uid, "healer": heal.uid}) as Dictionary


## The foe: Health and the borrowed blows, nothing else (immune to wither when the sample says so)
static func foe_spec(scene: String, tune: Dictionary = {}) -> CombatantSpec:
	var row := tuned(scene, tune)
	return _guarded(FOE_UID_BASE, func() -> CombatantSpec:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		var blows: Array = row.get("blows", [])
		if not blows.is_empty():
			b.place(ItemInstance.create(striker(blows)), Vector2i(0, 0), 0)
		var base := CombatantBaseline.with_hp(float(row.get("foe_hp", FOE_HP)))
		var spec := BattleCompiler.compile_board(b, base, [] as Array[StatModifier], [] as Array[AbilityRule])
		if bool(row.get("immune", false)):
			spec.immune_buffs.append(NatureCycle.WITHER)
		return spec) as CombatantSpec


## One fight: {scene, mode, end, winner, heals [[t, delta, reason]], renewal / wither [[t, delta, stacks]], guards
## [[t, used]], armor [[t, delta]] (your armour maximum), reaped (t or -1), harvest ([t, stacks] or []), my_hp, foe_hp, lines,
## account, rolls, sig, log}
static func run(scene: String, mode: String, seed_value: int = SEED, tune: Dictionary = {}) -> Dictionary:
	var mine := me(scene, mode, tune)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var row := tuned(scene, tune)
	var trace := BattleTrace.new()
	var res := BattleSim.run(mine["spec"] as CombatantSpec, foe_spec(scene, tune), rng, float(row.get("seconds", SECONDS)), null, trace)
	var rolls: Array = []
	for r in trace.of_kind(BattleTrace.RNG):
		rolls.append([int(r["t"]), String((r["data"] as Dictionary).get("purpose", "")), int((r["data"] as Dictionary).get("value", 0))])
	var out := {"scene": scene, "mode": mode, "end": res.duration, "winner": res.winner, "rolls": rolls, "weapon": mine["weapon"],
		"healer": mine["healer"], "guards": [], "armor": [], "reaped": -1, "harvest": [], "fired": 0}
	var hp := StatMath.from_float(float(row.get("hp", ME_HP)))
	var foe_hp := StatMath.from_float(float(row.get("foe_hp", FOE_HP)))
	var lost := 0
	var sig := []
	for raw in res.log:
		var e := raw as BattleEvent
		match e.name:
			BattleEvent.DAMAGE:
				if e.side == 0:
					hp -= e.get_int(&"amount")
					lost += e.get_int(&"amount")
				else:
					foe_hp -= e.get_int(&"amount")
			BattleEvent.RESOURCE_CHANGED:
				if e.side == 0 and String(e.payload.get("key", "")) == String(BattleStats.RES_HP) and e.get_int(&"delta") > 0:
					hp += e.get_int(&"delta")
				if String(e.payload.get("key", "")) == String(BattleStats.RES_ARMOR) and e.side == 0 and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_MAX_CHANGED):
					(out["armor"] as Array).append([e.time, e.get_int(&"delta")])
			BattleEvent.ITEM_FIRED:
				if e.side == 0 and e.get_int(&"uid") == int(mine["healer"]):
					out["fired"] = int(out["fired"]) + 1
			BattleEvent.EFFECT_RESOLVED:
				var key := String(e.payload.get("key", ""))
				if key == "nature_guard_armor":
					(out["guards"] as Array).append([e.time, e.get_int(&"count")])
				elif key == "nature_reap":
					out["reaped"] = e.time
		if e.name in [BattleEvent.DAMAGE, BattleEvent.ITEM_FIRED, BattleEvent.RESOURCE_CHANGED, BattleEvent.BATTLE_END] \
				or (e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) != P07NatureGraft.KEY):
			sig.append("%d|%s|%d|%s" % [e.time, e.name, e.side, _sig_payload(e)])
	out["my_hp"] = hp
	out["lost"] = lost
	out["foe_hp"] = foe_hp
	out["heals"] = P07NatureGraft.heals_of(res.log, 0)
	out["renewal"] = P07NatureGraft.stacks_of(res.log, 0, NatureCycle.RENEWAL)
	out["wither"] = P07NatureGraft.stacks_of(res.log, 1, NatureCycle.WITHER)
	out["harvest_stacks"] = P07NatureGraft.stacks_of(res.log, 1, NatureCycle.HARVEST)
	out["harvest"] = harvest_in(out, nature_in(nature_rule(row.get("cards", {}))), res.duration)
	out["lines"] = P07NatureGraft.lines_of(res.log)
	out["account"] = P07NatureGraft.account(out["lines"])
	out["sig"] = "\n".join(sig)
	out["log"] = res.log
	return out


## The reaping of run [param out] (fight over at [param end]): [t, stacks] at the reaping second, from the wither the foe
## had then ([] = no Reaping, or the fight was over before it; the status is not shown when the foe falls at once)
static func harvest_in(out: Dictionary, fx: NatureCycle, end: int) -> Array:
	if fx == null or fx.harvest_at <= 0.0:
		return []
	var at := StatMath.from_float(float(roundi(fx.harvest_at)))
	if end < at or (end == at and int(out.get("reaped", -1)) != at):
		return []
	return [at, P07NatureGraft.harvest_of(fx, stacks_at(out, "wither", at))]


## The parts of a line kept for the same-fight check (the graft's own lines left out; status lines are compared apart)
static func _sig_payload(e: BattleEvent) -> String:
	var keep := {}
	for k in ["uid", "raw", "amount", "key", "count", "delta", "reason", "source_side"]:
		if e.payload.has(k):
			keep[k] = e.payload[k]
	return JSON.stringify(keep)


## Both runs of [param scene]: {base, graft}
static func play(scene: String, seed_value: int = SEED, tune: Dictionary = {}) -> Dictionary:
	return {"base": run(scene, MODE_BASE, seed_value, tune), "graft": run(scene, MODE_GRAFT, seed_value, tune)}


## The first line of act [param act] in run [param out] ({} = none)
static func line(out: Dictionary, act: String) -> Dictionary:
	for l in out.get("lines", []):
		if String((l as Dictionary).get("act", "")) == act:
			return l
	return {}


static func lines(out: Dictionary, act: String) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for l in out.get("lines", []):
		if String((l as Dictionary).get("act", "")) == act:
			r.append(l)
	return r


## The renewal (or wither) stacks gained at time [param t] in run [param out]
static func gained_at(out: Dictionary, key: String, t: int) -> int:
	var n := 0
	for s in out.get(key, []):
		if int(s[0]) == t and int(s[1]) > 0:
			n += int(s[1])
	return n


## The last stack count of [param key] ("renewal" / "wither") up to [param t] (fixed point)
static func stacks_at(out: Dictionary, key: String, t: int) -> int:
	var n := 0
	for s in out.get(key, []):
		if int(s[0]) <= t:
			n = int(s[2])
	return n
