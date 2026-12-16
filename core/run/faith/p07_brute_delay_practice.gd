## P07-L2-04: the held-rage practice. Every sample is a real [BattleSim] fight with the brute god's real rage rule as
## [BruteRagePerk] compiles it from real cards (Hot Temper = more damage per stack; Sunder, Spite, Blood for Blood,
## Lasting Rage and Lingering Rage where a sample takes them), real damage resolution and [P07BruteDelayEffect].
## Borrowed: your weapon's numbers (a copy of the short sword: damage and cooldown), the foe's blows (a copy of the short
## sword striking set amounts at set times, nothing else), Health and block.
##
## Two runs per look: the plain fight (no trial at all) and the same fight with the rage held. A watcher on both writes
## the stacks every own hit had. Nothing here is saved; item uids are practice ones and the game's counter is put back.
class_name P07BruteDelayPractice
extends RefCounted

const UID_BASE := 1_800_000_000
const FOE_UID_BASE := 1_800_000_500
const SEED := 20261216
const SECONDS := 8.0
const ME_HP := 400.0
const FOE_HP := 5000.0
const WEAPON := &"shortsword"
const WATCH := "p07_brute_watch"

const MODE_BASE := "base"
const MODE_HELD := "held"

const GROUP_A1 := "a1"
const GROUP_A2 := "a2"
const GROUPS: Array[String] = [GROUP_A1, GROUP_A2]

## Card ids by short name ([BruteRagePerk])
const CARDS := {"temper": &"god_brute_damage", "sunder": &"god_brute_break", "blood": &"god_brute_blood", "spite": &"god_brute_hate",
	"lasting": &"god_brute_persist", "linger": &"god_brute_linger"}

## Samples. blows = the foe's [[t, damage]] (each from its own borrowed sword when "split" is set, else one sword);
## me = your weapon [damage, cooldown]; cards = {short name: count} (default Hot Temper once); seconds = the fight's
## length (a shorter fight = ended early); hp / block = yours; foe_hp = the foe's
const SCENES := {
	"a1_fast": {"group": GROUP_A1, "blows": [[1.0, 16.0]], "me": [40.0, 2.0]},
	"a1_slow": {"group": GROUP_A1, "blows": [[1.0, 16.0]], "me": [40.0, 2.6]},
	"a1_short": {"group": GROUP_A1, "blows": [[1.0, 16.0]], "me": [40.0, 2.0], "seconds": 4.5},
	"a1_odd": {"group": GROUP_A1, "blows": [[1.0, 10.0]], "me": [40.0, 2.0]},
	"a1_odd_short": {"group": GROUP_A1, "blows": [[1.0, 10.0]], "me": [40.0, 2.0], "seconds": 4.5},
	"a1_bare": {"group": GROUP_A1, "blows": [[1.0, 16.0]], "me": [40.0, 2.0], "cards": {}},
	"a2_block": {"group": GROUP_A2, "blows": [[1.0, 16.0], [1.4, 40.0]], "me": [40.0, 2.0], "block": 20.0},
	"a2_one": {"group": GROUP_A2, "blows": [[1.0, 2.0]], "me": [40.0, 2.0]},
	"a2_second": {"group": GROUP_A2, "blows": [[1.0, 2.0], [1.4, 12.0]], "me": [40.0, 2.0]},
	"a2_overlap": {"group": GROUP_A2, "blows": [[1.0, 16.0], [2.0, 8.0]], "me": [40.0, 2.0], "split": true},
	"a2_edge": {"group": GROUP_A2, "blows": [[1.0, 16.0]], "me": [20.0, 1.0]},
	"a2_dead": {"group": GROUP_A2, "blows": [[1.0, 16.0], [2.4, 40.0]], "me": [40.0, 2.0], "hp": 40.0},
	"a2_end": {"group": GROUP_A2, "blows": [[1.0, 16.0]], "me": [40.0, 2.0], "foe_hp": 40.0},
	"a2_blood": {"group": GROUP_A2, "blows": [[1.0, 60.0]], "me": [40.0, 2.0], "hp": 1000.0, "cards": {"temper": 1, "blood": 1}},
	"a2_lasting": {"group": GROUP_A2, "blows": [[1.0, 16.0]], "me": [40.0, 2.0], "cards": {"temper": 1, "lasting": 1}},
	"a2_linger": {"group": GROUP_A2, "blows": [[1.0, 16.0]], "me": [40.0, 2.0], "cards": {"temper": 1, "linger": 1}},
}
const A1_SCENES: Array[String] = ["a1_fast", "a1_slow", "a1_short", "a1_odd", "a1_odd_short", "a1_bare"]
const A2_SCENES: Array[String] = ["a2_block", "a2_one", "a2_second", "a2_overlap", "a2_edge", "a2_dead", "a2_end", "a2_blood",
	"a2_lasting", "a2_linger"]

## The window's A1 samples: the rhythm and the fight's length are picked on top ([method tune_of]); a1_slow, a1_short and
## a1_odd_short are the same fights as presets
const PICK_A1: Array[String] = ["a1_fast", "a1_odd", "a1_bare"]
const RHYTHM_FAST := "fast"
const RHYTHM_SLOW := "slow"
## Your weapon's cooldown by rhythm
const RHYTHMS := {RHYTHM_FAST: 2.0, RHYTHM_SLOW: 2.6}
const LENGTH_FULL := "full"
const LENGTH_EARLY := "early"
## The fight's length by choice (early = it ends before the held part is spent)
const LENGTHS := {LENGTH_FULL: 8.0, LENGTH_EARLY: 4.5}

static var _items: ItemDatabase = null


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


static func scenes_of(group: String) -> Array[String]:
	return A2_SCENES if group == GROUP_A2 else A1_SCENES


static func row_of(scene: String) -> Dictionary:
	return SCENES.get(scene, SCENES["a1_fast"])


static func group_of(scene: String) -> String:
	return String(row_of(scene).get("group", GROUP_A1))


static func cards_of(scene: String) -> Dictionary:
	return row_of(scene).get("cards", {"temper": 1})


## The samples a window lists for [param group]
static func picks_of(group: String) -> Array[String]:
	return A2_SCENES if group == GROUP_A2 else PICK_A1


## The overrides for [param scene] fought at [param rhythm] ([constant RHYTHMS]) for [param length] ([constant LENGTHS]);
## A2 samples are fixed ({})
static func tune_of(scene: String, rhythm: String, length: String) -> Dictionary:
	if group_of(scene) != GROUP_A1:
		return {}
	var nums: Array = row_of(scene).get("me", [40.0, 2.0])
	return {"me": [float(nums[0]), float(RHYTHMS.get(rhythm, RHYTHMS[RHYTHM_FAST]))], "seconds": float(LENGTHS.get(length, LENGTHS[LENGTH_FULL]))}


## A card's shown name ([constant CARDS] short name)
static func card_name(short: String) -> String:
	var def: Resource = load(ContentPaths.RUN_BUFFS.path_join(String(CARDS[short]) + ".tres")) if CARDS.has(short) else null
	return Names.of(def) if def != null else short


static func seconds_of(scene: String) -> float:
	return float(row_of(scene).get("seconds", SECONDS))


## The brute's rage rule as [BruteRagePerk] compiles it with [param cards] ({short name: count}) taken
static func rage_rule(cards: Dictionary) -> AbilityRule:
	var state := RunState.new()
	var lv := LevelModule.new()
	lv.install(state)
	for k in cards:
		lv.taken[String(CARDS[k])] = int(cards[k])
	return BruteRagePerk.new().rule_for(lv)


static func rage_in(rule: AbilityRule) -> BruteRage:
	return P07BruteDelay.rage_effect(rule)


## A copy of the short sword with [param damage] and [param cooldown] (the real definition is not touched)
static func borrowed(damage: float, cooldown: float) -> ItemDef:
	var base := items().get_def(WEAPON)
	var d := base.duplicate() as ItemDef
	d.combat = base.combat.duplicate() as CombatProfile
	d.combat.base_stats = base.combat.base_stats.duplicate()
	d.combat.base_stats["damage"] = damage
	var rules: Array[AbilityRule] = []
	for r in base.combat.rules:
		var rr := (r as AbilityRule).duplicate() as AbilityRule
		if rr.cadence is CooldownCadence:
			rr.cadence = rr.cadence.duplicate() as CooldownCadence
			(rr.cadence as CooldownCadence).seconds = cooldown
		rules.append(rr)
	d.combat.rules = rules
	return d


## A copy of the short sword that strikes [param blows] ([[t, damage], ...]) once each and nothing else
static func striker(blows: Array) -> ItemDef:
	var base := items().get_def(WEAPON)
	var d := base.duplicate() as ItemDef
	d.combat = base.combat.duplicate() as CombatProfile
	d.combat.base_stats = base.combat.base_stats.duplicate()
	var rules: Array[AbilityRule] = []
	for b in blows:
		var cd := CooldownCadence.new()
		cd.seconds = float(b[0])
		cd.use_haste = false
		var uses := UsesCost.new()
		uses.max_uses = 1
		var hit := DealDamage.new()
		hit.damage_stat = &""
		hit.amount = float(b[1])
		var rule := AbilityRule.new()
		rule.trigger = OnSchedule.new()
		rule.cadence = cd
		rule.costs.append(uses)
		rule.effects.append(hit)
		rules.append(rule)
	d.combat.rules = rules
	return d


## Build with practice uids starting at [param base]; the game's counter is put back
static func _guarded(base: int, build: Callable) -> Variant:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = base
	var out: Variant = build.call()
	ItemInstance._next_uid = saved
	return out


## Writes the stacks of every own direct hit (both runs; it changes nothing)
class Watch extends CombatEffect:
	func apply(ctx: RuleContext) -> void:
		var p := ctx.damage()
		var me := ctx.owner
		if p == null or p.converting or p.pure or p.source_side != me.side or p.victim == me or not p.is_attack() or p.source_uid == 0:
			return
		ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": P07BruteDelayPractice.WATCH, "uid": p.source_uid,
			"stacks": me.stacks_of(BruteRage.BUFF_ID), "raw": p.raw})


static func watch_rule() -> AbilityRule:
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BEFORE_DAMAGE] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(Watch.new())
	return rule


## Your side: {spec, uid}. [param mode] = MODE_*; [param tune] overrides the scene's row (tests, the window's choices)
static func me(scene: String, mode: String, tune: Dictionary = {}) -> Dictionary:
	var row := row_of(scene).duplicate()
	row.merge(tune, true)
	return _guarded(UID_BASE, func() -> Dictionary:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		var nums: Array = row.get("me", [40.0, 2.0])
		var inst := ItemInstance.create(borrowed(float(nums[0]), float(nums[1])))
		b.place(inst, Vector2i(0, 0), 0)
		var rules: Array[AbilityRule] = [rage_rule(row.get("cards", {"temper": 1}))]
		if mode == MODE_HELD:
			P07BruteDelay.attach(rules)
		rules.append(watch_rule())
		var base := CombatantBaseline.with_hp(float(row.get("hp", ME_HP)))
		if float(row.get("block", 0.0)) > 0.0:
			base.base_stats[String(BattleStats.BLOCK)] = float(row["block"])
		return {"spec": BattleCompiler.compile_board(b, base, [] as Array[StatModifier], rules), "uid": inst.uid}) as Dictionary


## The foe: Health and the borrowed blows, nothing else
static func foe_spec(scene: String, tune: Dictionary = {}) -> CombatantSpec:
	var row := row_of(scene).duplicate()
	row.merge(tune, true)
	return _guarded(FOE_UID_BASE, func() -> CombatantSpec:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		var blows: Array = row.get("blows", [])
		if bool(row.get("split", false)):
			for i in blows.size():
				b.place(ItemInstance.create(striker([blows[i]])), Vector2i(i, 0), 0)
		elif not blows.is_empty():
			b.place(ItemInstance.create(striker(blows)), Vector2i(0, 0), 0)
		var base := CombatantBaseline.with_hp(float(row.get("foe_hp", FOE_HP)))
		return BattleCompiler.compile_board(b, base, [] as Array[StatModifier], [] as Array[AbilityRule])) as CombatantSpec


## One fight: {scene, mode, end, winner, hits [{t, raw, amount, stacks}], blows [{t, raw, lost}], gains [[t, n]],
## strikes (free fires), lines, account, rolls, sig, my_hp, foe_hp}
static func run(scene: String, mode: String, seed_value: int = SEED, tune: Dictionary = {}) -> Dictionary:
	var mine := me(scene, mode, tune)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var row := row_of(scene).duplicate()
	row.merge(tune, true)
	var trace := BattleTrace.new()
	var res := BattleSim.run(mine["spec"] as CombatantSpec, foe_spec(scene, tune), rng, float(row.get("seconds", SECONDS)), null, trace)
	var rolls: Array = []
	for r in trace.of_kind(BattleTrace.RNG):
		rolls.append([int(r["t"]), String((r["data"] as Dictionary).get("purpose", "")), int((r["data"] as Dictionary).get("value", 0))])
	var out := {"scene": scene, "mode": mode, "end": res.duration, "winner": res.winner, "hits": [], "blows": [], "strikes": 0,
		"uid": mine["uid"], "rolls": rolls}
	var watch := []
	var hp := StatMath.from_float(float(row.get("hp", ME_HP)))
	var foe_hp := StatMath.from_float(float(row.get("foe_hp", FOE_HP)))
	var sig := []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED:
			var fx := String(e.payload.get("effect", ""))
			if fx == WATCH:
				watch.append(int(e.payload.get("stacks", 0)))
				continue
			if fx == P07BruteDelay.KEY:
				continue
			if String(e.payload.get("key", "")) == "brute_blood_for_blood":
				out["strikes"] = int(out["strikes"]) + 1
		if e.name == BattleEvent.DAMAGE:
			var lost := e.get_int(&"amount")
			if e.side == 0:
				hp -= lost
				(out["blows"] as Array).append({"t": e.time, "raw": e.get_int(&"raw"), "lost": lost, "block": e.get_int(&"block")})
			else:
				foe_hp -= lost
				(out["hits"] as Array).append({"t": e.time, "raw": e.get_int(&"raw"), "amount": lost, "stacks": -1})
		if e.name in [BattleEvent.DAMAGE, BattleEvent.ITEM_FIRED, BattleEvent.EFFECT_RESOLVED, BattleEvent.BATTLE_END]:
			sig.append("%d|%s|%d|%s" % [e.time, e.name, e.side, _sig_payload(e)])
	var hits: Array = out["hits"]
	for i in mini(hits.size(), watch.size()):
		hits[i]["stacks"] = watch[i]
	out["my_hp"] = hp
	out["foe_hp"] = foe_hp
	out["gains"] = P07BruteDelay.gains_of(res.log, 0)
	out["lines"] = P07BruteDelay.lines_of(res.log)
	out["account"] = P07BruteDelay.account(out["lines"])
	out["sig"] = "\n".join(sig)
	out["log"] = res.log
	return out


## The parts of a line kept for the same-fight check (the held rage's own lines and the watcher left out)
static func _sig_payload(e: BattleEvent) -> String:
	var keep := {}
	for k in ["uid", "raw", "amount", "key", "count", "source_side"]:
		if e.payload.has(k):
			keep[k] = e.payload[k]
	return JSON.stringify(keep)


## Both runs of [param scene]: {base, held}
static func play(scene: String, seed_value: int = SEED, tune: Dictionary = {}) -> Dictionary:
	return {"base": run(scene, MODE_BASE, seed_value, tune), "held": run(scene, MODE_HELD, seed_value, tune)}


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


## The stacks of own hits in order: [[t, stacks], ...]
static func stacks_of_hits(out: Dictionary) -> Array:
	var r := []
	for h in out.get("hits", []):
		r.append([int(h["t"]), int(h["stacks"])])
	return r
