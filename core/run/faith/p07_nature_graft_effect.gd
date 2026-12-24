## P07-L2-05: the graft in a fight. Two rules around the nature rule ([method rules_for], [method P07NatureGraft.attach]):
## the one before it ([constant LOOK]) sees a heal of its side before the nature rule turns it into renewal; on the
## fight's first heal that gives at least two stacks it takes the grafted half off the renewal the nature rule is about
## to show (and off what the cycle counts), so the nature rule shows only the kept part, its own way. The one after it
## ([constant ACT]) checks the nature rule really took that heal and hands the grafted part to the foe as wither through
## the nature rule's own wither step marked as not natural (the way the cycle's wither comes: no renewal back, its own
## Withering Blight and marks as usual). It never rolls, never deals or takes damage, never heals and adds no beat of
## its own (Health regeneration is settled at every beat, so an extra beat would change a fight).
##
## Lines: [constant BattleEvent.EFFECT_RESOLVED] with "effect" = [constant P07NatureGraft.KEY] and "act" one of
## open / closed / skip / graft / found / not_taken / undo / end.
class_name P07NatureGraftEffect
extends CombatEffect

## Which of the two rules this is
@export var role: int = ACT

const LOOK := 0
const ACT := 1

const LED := "graft_led"
const CLOSED := "graft_closed"
const PENDING := "graft_pending"

const A_OPEN := "open"            # cycle, guard, harvest (what the nature rule has)
const A_CLOSED := "closed"        # why
const A_SKIP := "skip"            # n, heal, why (a heal not grafted; one-stack lines only for the first)
const A_GRAFT := "graft"          # heal, reason, n, keep, move, landed, before, after
const A_FOUND := "found"          # move, landed
const A_NOT_TAKEN := "not_taken"  # move (grafted, nothing landed)
const A_UNDO := "undo"            # the nature rule did not take the heal: the renewal is given back
const A_END := "end"              # why, ones, heals


## The two rules: [look, act]. Put the first right before the nature rule and the second right after it
static func rules_for() -> Array[AbilityRule]:
	var out: Array[AbilityRule] = []
	for role_of in [LOOK, ACT]:
		var fx := P07NatureGraftEffect.new()
		fx.role = role_of
		var trig := FaithMechanicTrigger.new()
		var evs: Array[StringName] = [BattleEvent.RESOURCE_CHANGED]
		if role_of == ACT:
			evs = [BattleEvent.BATTLE_START, BattleEvent.RESOURCE_CHANGED, BattleEvent.BATTLE_END]
		trig.events = evs
		var rule := AbilityRule.new()
		rule.trigger = trig
		rule.cadence = Always.new()
		rule.effects.append(fx)
		out.append(rule)
	return out


## The trial effect inside [param rule] (null = not one)
static func of(rule: AbilityRule) -> P07NatureGraftEffect:
	if rule != null:
		for fx in rule.effects:
			if fx is P07NatureGraftEffect:
				return fx as P07NatureGraftEffect
	return null


func apply(ctx: RuleContext) -> void:
	var me := ctx.owner
	if me == null:
		return
	var e := ctx.event
	if e == null:
		return
	var act := _act_rt(ctx)
	if act == null:
		return
	var st := act.state
	if role == LOOK:
		if not me.dead and P07NatureGraft.is_heal(e, me.side):
			_look(ctx, st, e)
		return
	match e.name:
		BattleEvent.BATTLE_START:
			_led(ctx, st)
		BattleEvent.RESOURCE_CHANGED:
			if P07NatureGraft.is_heal(e, me.side):
				_after(ctx, st, e)
		BattleEvent.BATTLE_END:
			_end(ctx, st)


## Both rules keep the fight's ledger on the act rule
func _act_rt(ctx: RuleContext) -> RuleRuntime:
	if role == ACT:
		return ctx.runtime
	for r in ctx.owner.rules:
		var o := of((r as RuleRuntime).rule)
		if o != null and o.role == ACT:
			return r
	return null


func _emit(ctx: RuleContext, act: String, fields: Dictionary = {}) -> void:
	var payload := {"effect": P07NatureGraft.KEY, "act": act}
	payload.merge(fields)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, payload)


## The fight's ledger, opened on first use ({} = closed)
func _led(ctx: RuleContext, st: Dictionary) -> Dictionary:
	if st.has(CLOSED):
		return {}
	if st.has(LED):
		return st[LED]
	var nature := P07NatureGraft.nature_of(ctx.owner)
	var why := P07NatureGraft.refusal(nature.get("effect", null) as NatureCycle)
	if why != P07NatureGraft.R_OK:
		st[CLOSED] = why
		_emit(ctx, A_CLOSED, {"why": String(why)})
		return {}
	var fx := nature["effect"] as NatureCycle
	var led := {"nature": nature, "done": false, "ones": 0, "heals": 0, "no_target": false, "immune": false, "graft": {}}
	st[LED] = led
	_emit(ctx, A_OPEN, {"cycle": fx.cycle_stacks > 0, "guard": fx.guard_every > 0.0, "harvest": fx.harvest_at > 0.0, "min": P07NatureGraft.MIN_GAIN})
	return led


static func _nstate(led: Dictionary) -> Dictionary:
	return (led["nature"]["rt"] as RuleRuntime).state


#region the heal
## Before the nature rule: is this the heal to graft; if so take the grafted part off what it will show and count
func _look(ctx: RuleContext, st: Dictionary, e: BattleEvent) -> void:
	var led := _led(ctx, st)
	if led.is_empty():
		return
	led["heals"] = int(led["heals"]) + 1
	if bool(led["done"]):
		return
	var ns := _nstate(led)
	var delta := e.get_int(&"delta")
	var gained := P07NatureGraft.gained_of(int(ns.get("r_pts", 0)), delta)
	if gained < P07NatureGraft.MIN_GAIN:
		if gained > 0:
			led["ones"] = int(led["ones"]) + 1
			if int(led["ones"]) == 1:
				_emit(ctx, A_SKIP, {"n": gained, "heal": delta, "why": P07NatureGraft.G_ONE})
		return
	var foe := ctx.opponent()
	if foe == null or foe.dead:
		if not bool(led["no_target"]):
			led["no_target"] = true
			_emit(ctx, A_SKIP, {"n": gained, "heal": delta, "why": P07NatureGraft.G_NO_TARGET})
		return
	if P07NatureGraft.immune_to_wither(foe):     # QA-Nature-Graft: nothing would take it; once a reason, as for no foe
		if not bool(led["immune"]):
			led["immune"] = true
			_emit(ctx, A_SKIP, {"n": gained, "heal": delta, "why": P07NatureGraft.G_IMMUNE})
		return
	var parts := P07NatureGraft.split(gained)
	var move := int(parts["move"])
	var fx := led["nature"]["effect"] as NatureCycle
	ns["renewal"] = int(ns.get("renewal", 0)) - move
	if fx.cycle_stacks > 0:
		ns["r_nat"] = int(ns.get("r_nat", 0)) - move
	st[PENDING] = {"move": move, "keep": int(parts["keep"]), "gained": gained, "heal": delta, "points": int(ns.get("r_pts", 0)),
		"reason": String(e.payload.get("reason", "")), "cycle": fx.cycle_stacks > 0}


## After the nature rule: it took the heal, so the grafted part goes to the foe
func _after(ctx: RuleContext, st: Dictionary, e: BattleEvent) -> void:
	var pend: Dictionary = st.get(PENDING, {})
	if pend.is_empty():
		return
	st.erase(PENDING)
	var led: Dictionary = st[LED]
	var ns := _nstate(led)
	var move := int(pend["move"])
	if int(ns.get("r_pts", 0)) != int(pend["points"]) + e.get_int(&"delta"):
		ns["renewal"] = int(ns.get("renewal", 0)) + move
		if bool(pend["cycle"]):
			ns["r_nat"] = int(ns.get("r_nat", 0)) + move
		_emit(ctx, A_UNDO, {"move": move})
		return
	led["done"] = true
	var foe := ctx.opponent()
	var before := foe.stacks_of(NatureCycle.WITHER) if foe != null else 0
	var fx := led["nature"]["effect"] as NatureCycle
	fx._gain_wither(RuleContext.create(ctx.battle, ctx.owner, led["nature"]["rt"] as RuleRuntime), move * StatMath.ONE, false)
	var after := foe.stacks_of(NatureCycle.WITHER) if foe != null else 0
	var landed := maxi(0, after - before)
	var row := {"heal": pend["heal"], "reason": pend["reason"], "n": pend["gained"], "keep": pend["keep"], "move": move, "landed": landed,
		"before": before, "after": after}
	led["graft"] = row
	_emit(ctx, A_GRAFT, row)
	if landed > 0:
		_emit(ctx, A_FOUND, {"move": move, "landed": landed})
	else:
		_emit(ctx, A_NOT_TAKEN, {"move": move})
#endregion


func _end(ctx: RuleContext, st: Dictionary) -> void:
	if not st.has(LED):
		return
	var led: Dictionary = st[LED]
	var g: Dictionary = led["graft"]
	var why := P07NatureGraft.E_NO_HEAL
	if not g.is_empty():
		why = P07NatureGraft.E_FOUND if int(g["landed"]) > 0 else P07NatureGraft.E_NOT_TAKEN
	elif bool(led["immune"]):
		why = P07NatureGraft.E_IMMUNE
	elif bool(led["no_target"]):
		why = P07NatureGraft.E_NO_TARGET
	elif int(led["ones"]) > 0:
		why = P07NatureGraft.E_ONE
	elif int(ctx.owner.resources.overflow.get(BattleStats.RES_HP, 0)) > 0:
		why = P07NatureGraft.E_FULL
	_emit(ctx, A_END, {"why": why, "ones": led["ones"], "heals": led["heals"]})
