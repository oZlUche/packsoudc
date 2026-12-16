## P07-L2-03: the practice of Andreus's opener cards. Nothing here is saved; item uids are practice ones and the game's
## counter is put back.
##
## Fights: real [BattleSim] fights. Your side is Andreus as the data has him (160 Health, 110 stamina, 8 a second) with
## the real club; the ambush is the character's real skill ([method P07AndreusOpener.cut]). What is borrowed is named:
## the foe's weapon numbers (a short sword copy that hits 15 every 1.2 s, or what a scene says), a second weapon of yours
## in some scenes, and stand-ins - "hide" (01P3: the first foe hit that would take Health loses up to 18), "extra"
## (an extra fire of your club, as a god's extra action does), "heal" (30 Health once), "self_hit" (5 direct damage you
## deal yourself) and, on the foe, "immune" (its first direct hit taken is stopped whole).
##
## Map: a small built map for 01P4 (marks), walked step by step; [method route] plays a whole way there and the fight.
class_name P07AndreusOpenerPractice
extends RefCounted

const UID_BASE := 1_790_000_000
## The foe's items start here (never the same uid as yours)
const FOE_UID_BASE := 1_790_000_500
const SEED := 20261216
const SECONDS := 12.0
const FOE_HP := 200.0
const CLUB := &"club"
const AXE := &"hand_axe"
const BORROW := &"shortsword"
const HIDE_CAP := 18.0
const HEAL := 30.0

const GROUP_A1 := "a1"
const GROUP_A2 := "a2"
const GROUPS: Array[String] = [GROUP_A1, GROUP_A2]

## Scenes. want = P07AndreusOpener.C_*; marks = marks on the point; prep = 01P1 held; hide / extra / heal = stand-ins;
## foe = the foe's weapons ({def, dmg, cd, cost, segs} borrowed onto a copy of def, or {def} = the real item);
## b = a second weapon of yours (borrowed numbers on a short sword); stamina / regen = yours
const SCENES := {
	"a1_plain": {"group": GROUP_A1, "want": "fight"},
	"a1_direct": {"group": GROUP_A1, "want": "ambush"},
	"a1_side": {"group": GROUP_A1, "want": "ambush", "marks": 2},
	"a1_rush": {"group": GROUP_A1, "want": "rush", "marks": 2},
	"a1_rush_prep": {"group": GROUP_A1, "want": "rush", "marks": 2, "prep": true},
	"a2_hide": {"group": GROUP_A2, "want": "feint", "prep": true, "hide": true},
	"a2_full": {"group": GROUP_A2, "want": "feint", "prep": true},
	"a2_edge_29": {"group": GROUP_A2, "want": "feint", "prep": true, "hide": true, "foe": [{"def": "shortsword", "dmg": 15.0, "cd": 2.9}]},
	"a2_edge_30": {"group": GROUP_A2, "want": "feint", "prep": true, "hide": true, "foe": [{"def": "shortsword", "dmg": 15.0, "cd": 3.0}]},
	"a2_timeout": {"group": GROUP_A2, "want": "feint", "prep": true, "hide": true, "foe": [{"def": "shortsword", "dmg": 15.0, "cd": 3.5}]},
	"a2_dot": {"group": GROUP_A2, "want": "feint", "prep": true, "hide": true, "foe": [{"def": "hand_axe", "cd": 1.5}]},
	"a2_multi": {"group": GROUP_A2, "want": "feint", "prep": true, "hide": true, "foe": [{"def": "shortsword", "dmg": 15.0, "cd": 1.2, "segs": 2}]},
	"a2_between": {"group": GROUP_A2, "want": "feint", "prep": true, "hide": true,
		"foe": [{"def": "shortsword", "dmg": 15.0, "cd": 1.2}, {"def": "shortsword", "dmg": 10.0, "cd": 1.2}], "b": {"dmg": 8.0, "cd": 1.5, "cost": 5.0}},
	"a2_between_ref": {"group": GROUP_A2, "want": "feint", "prep": true, "hide": true, "b": {"dmg": 8.0, "cd": 1.5, "cost": 5.0}},
	"a2_extra": {"group": GROUP_A2, "want": "feint", "prep": true, "hide": true, "extra": 0.5},
	"a2_short": {"group": GROUP_A2, "want": "feint", "prep": true, "hide": true, "stamina": 20.0, "regen": 2.0, "b": {"dmg": 4.0, "cd": 1.0, "cost": 15.0}},
	"a2_heal": {"group": GROUP_A2, "want": "feint", "prep": true, "heal": 1.5},
}
const A1_SCENES: Array[String] = ["a1_plain", "a1_direct", "a1_side", "a1_rush", "a1_rush_prep"]
const A2_SCENES: Array[String] = ["a2_hide", "a2_full", "a2_edge_29", "a2_edge_30", "a2_timeout", "a2_dot", "a2_multi",
	"a2_between", "a2_between_ref", "a2_extra", "a2_short", "a2_heal"]
const FOE_DEFAULT := [{"def": "shortsword", "dmg": 15.0, "cd": 1.2}]

static var _items: ItemDatabase = null


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


static func scenes_of(group: String) -> Array[String]:
	return A2_SCENES if group == GROUP_A2 else A1_SCENES


static func row_of(scene: String) -> Dictionary:
	return SCENES.get(scene, SCENES["a1_plain"])


static func group_of(scene: String) -> String:
	return String(row_of(scene).get("group", GROUP_A1))


static func held_of(scene: String) -> Array[String]:
	var row := row_of(scene)
	var out: Array[String] = []
	if bool(row.get("prep", false)):
		out.append(P07AndreusOpener.PREP)
	if int(row.get("marks", 0)) > 0:
		out.append(P07AndreusOpener.MARKS)
	if String(row.get("want", "")) == P07AndreusOpener.C_RUSH:
		out.append(P07AndreusOpener.RUSH)
	if String(row.get("want", "")) == P07AndreusOpener.C_FEINT:
		out.append(P07AndreusOpener.FEINT)
	return out


#region building
## A copy of [param id] with borrowed numbers (dmg / cd / cost, segs = how many hits one fire deals)
static func borrowed(id: StringName, nums: Dictionary) -> ItemDef:
	var base := items().get_def(id)
	if base == null or nums.size() <= 1:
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


## Andreus's own numbers (stamina / regen overridden by a scene)
static func baseline_of(row: Dictionary) -> CombatantBaseline:
	var c := P07AndreusOpener.character()
	var b := c.baseline() if c != null else CombatantBaseline.with_hp(160.0)
	if row.has("stamina"):
		b.base_stats["max_stamina"] = float(row["stamina"])
	if row.has("regen"):
		b.base_stats["regen_stamina"] = float(row["regen"])
	return b


## Stand-in for 01P3 (the 1V ruling): the first enemy direct hit that would still cost Health after block and armour
## loses up to [constant HIDE_CAP] of that loss; a hit the defence stops anyway does not use it; damage over time never
## does. Damage-taken multipliers and "see through" flat cuts are not modelled (the formal hide is settled by 1V's side)
static func hide_rule() -> AbilityRule:
	var trig := OnBeforeDamage.new()
	trig.direction = DamageTrigger.Direction.TAKEN
	trig.source_filter = DamageTrigger.SourceFilter.ENEMY
	trig.route_filter = DamageTrigger.RouteFilter.ATTACK
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(HideAfterDefense.new())
	return rule


## The Health [param p] would cost [param who] after flat / percent changes, block (or aegis) and armour, as the
## resolver takes them in that order (damage-taken multipliers left out)
static func loss_after_defence(who: CombatantRuntime, p: DamagePacket) -> int:
	var amount := p.pending()
	if p.percent != 0:
		amount = StatMath.mul(amount, StatMath.ONE + p.percent)
	amount = maxi(0, amount + p.flat)
	var block := who.stat(BattleStats.BLOCK, 0) if p.type == DamageTypes.PHYSICAL else 0
	var aegis := who.aegis_value() if DamageResolver.AEGIS_TYPES.has(p.type) else 0
	var off := aegis if aegis > maxi(0, block) else block
	if off > 0:
		off = mini(off, amount)
	amount = maxi(0, amount - off)
	var armour := who.resources.current(BattleStats.RES_ARMOR) if who.resources.has(BattleStats.RES_ARMOR) else 0
	return maxi(0, amount - maxi(0, armour))


class HideAfterDefense extends CombatEffect:
	const USED := "p07_hide_used"

	func apply(ctx: RuleContext) -> void:
		var p := ctx.damage()
		var st := ctx.state()
		if p == null or p.converting or p.cancelled or p.pure or st.has(USED) or p.route != DamagePacket.Route.ATTACK:
			return
		var loss := P07AndreusOpenerPractice.loss_after_defence(ctx.owner, p)
		if loss <= 0:
			return
		var cut := mini(loss, StatMath.from_float(P07AndreusOpenerPractice.HIDE_CAP))
		p.add_flat(-cut)
		st[USED] = {"at": ctx.battle.now, "cut": cut, "left": loss - cut}


## The foe's stand-in immunity (tests): the first direct hit on it is stopped whole
static func immune_rule() -> AbilityRule:
	var trig := OnBeforeDamage.new()
	trig.direction = DamageTrigger.Direction.TAKEN
	trig.route_filter = DamageTrigger.RouteFilter.ATTACK
	var uses := UsesCost.new()
	uses.max_uses = 1
	var fx := ModifyDamage.new()
	fx.cancel = true
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.costs.append(uses)
	rule.effects.append(fx)
	return rule


## A rule that runs [param fx] once, at [param at] seconds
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
		var rt := P07AndreusOpener.own_rule(ctx.owner, uid)
		if rt != null:
			RuleEngine.fire_free(ctx.battle, ctx.owner, rt)


## Your side in [param scene]: {spec, uids {a, b}}. [param p] = the decided plan ([method P07AndreusOpener.plan]);
## [param tune] overrides the scene's row (tests)
static func me(scene: String, p: Dictionary, tune: Dictionary = {}) -> Dictionary:
	var row := row_of(scene).duplicate()
	row.merge(tune, true)
	return _guarded(func() -> Dictionary:
		var c := P07AndreusOpener.character()
		var size := c.board_size if c != null else Vector2i(7, 6)
		var b := GridInventory.new(size, 1, false)
		var uids := {}
		var club := ItemInstance.create(items().get_def(StringName(String(row.get("club", CLUB)))))
		b.place(club, Vector2i(0, 0), 0)
		uids["a"] = club.uid
		if row.has("b"):
			var second := ItemInstance.create(borrowed(BORROW, row["b"]))
			b.place(second, Vector2i(3, 0), 0)
			uids["b"] = second.uid
		var rules: Array[AbilityRule] = []
		if bool(row.get("hide", false)):
			rules.append(hide_rule())
		if row.has("extra"):
			var fx := ExtraFire.new()
			fx.uid = club.uid
			rules.append(once_at(float(row["extra"]), fx))
		if row.has("self_hit"):
			var hurt := DealDamage.new()
			hurt.target = CombatEffect.Target.SELF
			hurt.damage_stat = &""
			hurt.amount = 5.0
			hurt.direct_override = 1
			rules.append(once_at(float(row["self_hit"]), hurt))
		if row.has("heal"):
			var heal := ChangeResource.new()
			heal.target = CombatEffect.Target.SELF
			heal.resource_key = BattleStats.RES_HP
			heal.amount = HEAL
			rules.append(once_at(float(row["heal"]), heal))
		var held := held_of(scene)
		if tune.has("held"):
			held.assign(tune["held"])
		var opener := P07AndreusOpener.rule_of(held, _with_uids(p, uids))
		if opener != null:
			rules.append(opener)
		return {"spec": BattleCompiler.compile_board(b, baseline_of(row), [] as Array[StatModifier], rules), "uids": uids}) as Dictionary


## A plan whose weapon picks are keys ("a" / "b") turned into this build's uids
static func _with_uids(p: Dictionary, uids: Dictionary) -> Dictionary:
	var out := p.duplicate()
	for k in ["rush", "feint"]:
		var v: Variant = p.get(k, 0)
		if v is String:
			out[k] = int(uids.get(v, 0))
	return out


## The foe of [param scene]: {spec, uids {e1, e2}}
static func foe(scene: String, tune: Dictionary = {}) -> Dictionary:
	var row := row_of(scene).duplicate()
	row.merge(tune, true)
	return _guarded(func() -> Dictionary:
		var b := GridInventory.new(Vector2i(6, 4), 1, false)
		var uids := {}
		var i := 0
		for w in (row.get("foe", FOE_DEFAULT) as Array):
			var nums := w as Dictionary
			var inst := ItemInstance.create(borrowed(StringName(String(nums["def"])), nums))
			b.place(inst, Vector2i(i * 2, 0), 0)
			i += 1
			uids["e%d" % i] = inst.uid
		var base := CombatantBaseline.with_hp(float(row.get("hp", FOE_HP)))
		var rules: Array[AbilityRule] = []
		if bool(row.get("immune", false)):
			rules.append(immune_rule())
		return {"spec": BattleCompiler.compile_board(b, base, [] as Array[StatModifier], rules), "uids": uids}, FOE_UID_BASE) as Dictionary
#endregion


#region a fight
## What you choose in [param scene] (the plan; weapons as keys): {why, want, ambush, pct, use, rush, feint, marks}
static func plan_of(scene: String, tune: Dictionary = {}) -> Dictionary:
	var row := row_of(scene).duplicate()
	row.merge(tune, true)
	var want := String(row.get("want", P07AndreusOpener.C_FIGHT))
	var pick := String(row.get("pick", "a"))
	var held: Array = tune.get("held", held_of(scene))
	var mine := me(scene, {}, tune)
	var why_of := {}
	for r in P07AndreusOpener.picks(mine["spec"] as CombatantSpec):
		why_of[int(r["uid"])] = StringName(String(r["why"]))
	var uid := int((mine["uids"] as Dictionary).get(pick, 0))
	var p := P07AndreusOpener.plan(held, String(row.get("fight", P07AndreusOpener.F_NORMAL)), bool(row.get("ambush_ok", true)),
		int(row.get("uses", 3)), want, uid, why_of, int(row.get("marks", 0)), String(row.get("locked", "")))
	for k in ["rush", "feint"]:
		if int(p[k]) != 0:
			p[k] = pick
	return p


## One fight of [param scene] with plan [param p] (from [method plan_of]). Returns {scene, plan, uids, foe_uids,
## foe_max (after the ambush), end, winner, my_hp, foe_hp, fires [[t, key, kind, cost]], skipped [[t, key, short]],
## hits [{t, key, raw, amount, absorbed, cancelled}] (yours), taken [{t, key, raw, amount, absorbed, block, route}]
## (the foe's on you), first {key: t}, lines, order (the timeline), rolls, sig}
static func run(scene: String, p: Dictionary, seed_value: int = SEED, tune: Dictionary = {}) -> Dictionary:
	var mine := me(scene, p, tune)
	var them := foe(scene, tune)
	var foe_spec := them["spec"] as CombatantSpec
	var foe_max := foe_spec.max_hp
	if bool(p.get("ambush", false)) and String(p.get("why", "")) == "":
		foe_spec.max_hp = P07AndreusOpener.cut(foe_spec.max_hp, int(p["pct"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var trace := BattleTrace.new()
	var res := BattleSim.run(mine["spec"] as CombatantSpec, foe_spec, rng, float(tune.get("seconds", SECONDS)), null, trace)
	var out := read(res, mine["uids"], them["uids"], foe_max, foe_spec.max_hp)
	out["scene"] = scene
	out["plan"] = p
	var rolls: Array = []
	for row in trace.of_kind(BattleTrace.RNG):
		rolls.append([int(row["t"]), String((row["data"] as Dictionary).get("purpose", ""))])
	out["rolls"] = rolls
	out["sig"] = _sig(res.log)
	return out


## A fight's log read for the practice. [param uids] / [param foe_uids] = {key: item uid} of either side. Returns {uids,
## foe_uids, foe_full, foe_max, end, winner, my_hp, foe_hp, fires [[t, key, kind, cost]], skipped [[t, key, short]],
## hits [{t, key, raw, amount, absorbed, block, cancelled, route, src}] (yours), taken (on you, same fields), first
## {key: t} (first autonomous fire), order (the timeline: fire / skip / hit / heal / line), lines (the opener's own)}
static func read(res: BattleResult, uids: Dictionary, foe_uids: Dictionary, foe_full: int, foe_max: int) -> Dictionary:
	var keys := {}
	for k in uids:
		keys[int(uids[k])] = String(k)
	var fkeys := {}
	for k in foe_uids:
		fkeys[int(foe_uids[k])] = String(k)
	var out := {"uids": uids, "foe_uids": foe_uids, "foe_full": foe_full, "foe_max": foe_max,
		"end": res.duration, "winner": res.winner, "fires": [], "skipped": [], "hits": [], "taken": [], "first": {}, "order": []}
	var hp := [0, foe_max]
	var cost := {0: 0, 1: 0}
	for raw in res.log:
		var e := raw as BattleEvent
		match e.name:
			BattleEvent.RESOURCE_CHANGED:
				var key := String(e.payload.get("key", ""))
				if key == String(BattleStats.RES_HP) and e.side >= 0 and e.side <= 1:
					hp[e.side] = int(e.payload.get("current", hp[e.side]))
					if e.side == 0 and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_HEAL):
						(out["order"] as Array).append({"t": e.time, "what": "heal", "side": 0, "amount": int(e.payload.get("delta", 0))})
				elif key == String(BattleStats.RES_STAMINA) and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_COST) and e.side >= 0 and e.side <= 1:
					cost[e.side] = int(cost[e.side]) - int(e.payload.get("delta", 0))
			BattleEvent.ITEM_FIRED:
				var names := keys if e.side == 0 else fkeys
				var k := String(names.get(e.get_int(&"uid"), "?"))
				var row := [e.time, k, String(e.payload.get("kind", "")), int(cost[e.side])]
				cost[e.side] = 0
				if e.side == 0:
					(out["fires"] as Array).append(row)
					if not (out["first"] as Dictionary).has(k) and row[2] == String(RuleEngine.KIND_AUTO):
						out["first"][k] = e.time
				(out["order"] as Array).append({"t": e.time, "what": "fire", "side": e.side, "key": k, "kind": row[2], "cost": row[3]})
			BattleEvent.ITEM_SKIPPED:
				var names := keys if e.side == 0 else fkeys
				var k := String(names.get(e.get_int(&"uid"), "?"))
				cost[e.side] = 0
				if e.side == 0:
					(out["skipped"] as Array).append([e.time, k, String(e.payload.get(RuleEngine.SHORT, ""))])
				(out["order"] as Array).append({"t": e.time, "what": "skip", "side": e.side, "key": k, "short": String(e.payload.get(RuleEngine.SHORT, ""))})
			BattleEvent.DAMAGE:
				var src := e.get_int(&"source_side", -1)
				var hit := {"t": e.time, "raw": e.get_int(&"raw"), "amount": e.get_int(&"amount"), "absorbed": e.get_int(&"absorbed"),
					"block": e.get_int(&"block"), "cancelled": e.get_bool(&"cancelled"), "route": e.get_int(&"route"), "src": src}
				if src == 0 and e.side == 1:
					hit["key"] = String(keys.get(e.get_int(&"uid"), "?"))
					(out["hits"] as Array).append(hit)
				elif e.side == 0:
					hit["key"] = String(fkeys.get(e.get_int(&"uid"), "dot" if e.get_int(&"route") == DamagePacket.Route.DOT else "?"))
					(out["taken"] as Array).append(hit)
				else:
					continue
				var o := hit.duplicate()
				o["what"] = "hit"
				o["side"] = 1 - e.side
				(out["order"] as Array).append(o)
			BattleEvent.EFFECT_RESOLVED:
				if String(e.payload.get("effect", "")) == P07AndreusOpener.KEY:
					var o := e.payload.duplicate()
					o["what"] = "line"
					o["t"] = e.time
					for f in ["uid", "src_uid"]:
						if o.has(f):
							o[f + "_key"] = String(keys.get(int(o[f]), fkeys.get(int(o[f]), "")))
					(out["order"] as Array).append(o)
	out["my_hp"] = hp[0]
	out["foe_hp"] = hp[1]
	out["lines"] = P07AndreusOpener.lines_of(res.log)
	return out


## A short text of a fight's log without the opener's own lines
static func _sig(events: Array) -> String:
	var parts: PackedStringArray = []
	for raw in events:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P07AndreusOpener.KEY:
			continue
		parts.append("%s/%d/%d/%d/%d" % [e.name, e.side, e.time, e.get_int(&"amount", e.get_int(&"delta")), e.get_int(&"raw")])
	return str(hash("|".join(parts)))


## [param scene] played: the plan and the fight
static func play(scene: String, seed_value: int = SEED, tune: Dictionary = {}) -> Dictionary:
	return run(scene, plan_of(scene, tune), seed_value, tune)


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


## Your hits by [param key] in order
static func hits_of(out: Dictionary, key: String) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for h in out["hits"]:
		if String((h as Dictionary)["key"]) == key:
			res.append(h)
	return res
#endregion


#region the map (01P4)
## Points of the built map: [id, type, name]
const S := 0
const L := 1
const R := 2
const B := 3
const J := 4
const C := 5
const E := 6
const U := 7
const V := 8
const K := 9
const MAP_POINTS := [[S, &"spawn"], [L, &"event"], [R, &"shop"], [B, &"battle"], [J, &"junction"], [C, &"core"],
	[E, &"elite"], [U, &"battle"], [V, &"battle"], [K, &"search"]]
const MAP_EDGES := [[S, L], [S, R], [S, J], [L, B], [R, B], [J, B], [L, E], [L, U], [R, U], [R, V], [R, C], [L, K]]
## Where each point is drawn (columns, rows of a small grid)
const MAP_AT := {S: Vector2(0, 2), L: Vector2(1, 1), R: Vector2(1, 3), B: Vector2(2, 2), J: Vector2(1, 2), C: Vector2(2, 4),
	E: Vector2(2, 0), U: Vector2(2, 1), V: Vector2(2, 3), K: Vector2(0, 0)}

## Ways to walk (each starts standing on S). fight = how B (or the last point) is fought; reveal = points whose foe
## becomes known after arriving at a point {after: [ids]}; change = {after: {id: "type"/"enemy"}}; hunter = a hunter
## fight before B's own; chapter = a chapter change after a point
const ROUTES := {
	"r_direct": {"walk": [B], "fight": "ambush"},
	"r_sides": {"walk": [L, S, R, B], "fight": "ambush"},
	"r_sides_rush": {"walk": [L, S, R, B], "fight": "rush"},
	"r_back": {"walk": [L, S, L, B], "fight": "ambush"},
	"r_reveal": {"walk": [L, S, R, B], "fight": "ambush", "unknown": [U], "reveal": {L: [U]}},
	"r_junction": {"walk": [J, B], "fight": "ambush"},
	"r_type": {"walk": [L, S, R], "change": {R: {B: "type"}}, "fight": "none"},
	"r_enemy": {"walk": [L, S, R, B], "change": {R: {B: "enemy"}}, "fight": "ambush"},
	"r_no_ambush": {"walk": [L, S, R, B], "fight": "feint"},
	"r_hunter": {"walk": [L, S, R, B], "fight": "ambush", "hunter": B},
	"r_core": {"walk": [R, C], "fight": "ambush", "at": C},
	"r_search": {"walk": [L, K], "fight": "ambush", "at": K, "kind": "search"},
	"r_chapter": {"walk": [L, S, R], "chapter": R, "fight": "none"},
}
const ROUTE_IDS: Array[String] = ["r_direct", "r_sides", "r_sides_rush", "r_back", "r_reveal", "r_junction", "r_type",
	"r_enemy", "r_no_ambush", "r_hunter", "r_core", "r_search", "r_chapter"]
const FOE_ID := "practice_foe"


## The built map (B, U, V, E, C hold a foe; V was visited already)
static func map() -> MapGraph:
	var g := MapGraph.new()
	for p in MAP_POINTS:
		var n := MapNode.new()
		n.id = int(p[0])
		n.type = p[1] as StringName
		if FIGHT_TYPES_WITH_FOE.has(n.type):
			n.content = {"enemy": FOE_ID}
		g.add_node(n)
	for e in MAP_EDGES:
		g.connect_nodes(int(e[0]), int(e[1]))
	g.get_node(V).state = MapNode.State.VISITED
	g.get_node(S).state = MapNode.State.VISITED
	return g
const FIGHT_TYPES_WITH_FOE: Array[StringName] = [&"battle", &"elite", &"core"]


## Walk [param route_id] (the card held) and fight at the end. Returns {route, steps [{at, why, added, skipped, view}],
## cleared, view (at the end), fight {at, kind, want, ambushed, marks, pct, plan, enter, foe_max, first}}, chapter
static func route(route_id: String, seed_value: int = SEED) -> Dictionary:
	var r: Dictionary = ROUTES.get(route_id, ROUTES["r_direct"])
	var g := map()
	var unknown: Array = (r.get("unknown", []) as Array).duplicate()
	var known := func(id: int) -> bool: return not unknown.has(id)
	var st := P07AndreusOpener.marks_new("ch1")
	var out := {"route": route_id, "steps": [], "cleared": [], "view": [], "fight": {}}
	var last := S
	var walk: Array = r["walk"]
	for i in walk.size():
		var at := int(walk[i])
		var is_last := i == walk.size() - 1
		var target_fight := is_last and String(r.get("fight", "none")) != "none"
		if target_fight and P07AndreusOpener.FIGHT_TYPES.has(P07AndreusOpener.type_of(g.get_node(at))):
			last = at
			break
		var step := P07AndreusOpener.on_arrive(st, g, at, &"step", known)
		g.get_node(at).state = MapNode.State.VISITED
		for id in (r.get("reveal", {}) as Dictionary).get(at, []):
			unknown.erase(id)
		for id in (r.get("change", {}) as Dictionary).get(at, {}):
			var how := String(r["change"][at][id])
			var n := g.get_node(int(id))
			if how == "type":
				n.type = &"event"
				n.content = {}
			else:
				n.content = {"enemy": "other_foe"}
		(out["cleared"] as Array).append_array(P07AndreusOpener.refresh(st, g))
		if r.has("chapter") and int(r["chapter"]) == at:
			step["chapter_cleared"] = P07AndreusOpener.on_chapter(st, "ch2")
		step["view"] = P07AndreusOpener.view(st)
		(out["steps"] as Array).append(step)
		last = at
	out["view"] = P07AndreusOpener.view(st)
	out["marks"] = st
	var fight := String(r.get("fight", "none"))
	if fight == "none":
		return out
	var spot := int(r.get("at", last))
	var held: Array[String] = [P07AndreusOpener.MARKS]
	var fk := P07AndreusOpener.F_NORMAL
	match P07AndreusOpener.type_of(g.get_node(spot)):
		&"core":
			fk = P07AndreusOpener.F_CORE
		&"elite":
			fk = P07AndreusOpener.F_ELITE
		&"search":
			fk = P07AndreusOpener.F_SEARCH
	var f := {"at": spot, "kind": fk, "want": fight}
	if r.has("hunter"):
		f["hunter"] = P07AndreusOpener.on_enter(st, spot, P07AndreusOpener.F_HUNTER, true)
	var marks := P07AndreusOpener.count_on(st, spot)
	var tune := {"want": fight, "marks": marks, "fight": fk, "held": held}
	if fight == P07AndreusOpener.C_RUSH:
		held.append(P07AndreusOpener.RUSH)
	if fight == P07AndreusOpener.C_FEINT:
		held.append(P07AndreusOpener.FEINT)
	tune["held"] = held
	var p := plan_of("a1_direct", tune)
	f["plan"] = p
	f["enter"] = P07AndreusOpener.on_enter(st, spot, fk, bool(p["ambush"]))
	var fought := run("a1_direct", p, seed_value, tune)
	f["foe_full"] = fought["foe_full"]
	f["foe_max"] = fought["foe_max"]
	f["first"] = fought["first"]
	f["marks_left"] = P07AndreusOpener.count_on(st, spot)
	out["fight"] = f
	return out
#endregion
