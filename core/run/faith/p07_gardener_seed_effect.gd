## P07-L2-11: the gardener's pouch and cards in a fight. One rule of the fighter's own (its trigger hears
## [constant BattleEvent.BATTLE_START], [constant BattleEvent.BEFORE_DAMAGE], [constant BattleEvent.RESOURCE_CHANGED],
## [constant BattleEvent.BATTLE_END]; see [method rule_for]). It never rolls and never fires anything.
##
## What counts is decided before the fight from what is carried ([P07GardenerSeed]); here it is played:
## - the pouch: a temporary shield pool (3 a kind) rebuilt each fight and gone at its end; it takes the part of an enemy
##   direct hit that would still cost Health after block and armour (the game has no temporary shield of its own: a
##   stand-in).
## - 06P1: the first effective heal of the fight (Health really went up by a heal, not by regeneration) gets an extra
##   heal of 4 / 8 / 12; a heal at full Health is not effective and leaves it for the next one.
## - 06S1: the first time Health drops below half while still alive, a heal of 24 (a dish: it is a heal like a meal's);
##   a drop to 0 gets nothing and uses it up.
##
## Lines: [constant BattleEvent.EFFECT_RESOLVED] with "effect" = [constant KEY] and "act" one of the A_* below.
class_name P07GardenerSeedEffect
extends CombatEffect

## The pouch's shield (whole points, 0 = none)
@export var shield: int = 0
## 06P1: the extra heal (whole points, 0 = none)
@export var mix: int = 0
## 06S1: the soup's heal (whole points, 0 = none)
@export var soup: int = 0

const KEY := "p07_gardener_seed"
const LED := "gardener_led"
const SOUP_PCT := 50
const HEAL_TAGS: Array[StringName] = [&"food"]

const A_OPEN := "open"
const A_SHIELD_UP := "shield_up"   # the pouch: {pool}
const A_SHIELD := "shield"         # the pool took part of a hit: {src_uid, loss, take, left}
const A_MIX := "mix"               # 06P1: {after (the heal it followed), want, got, hp}
const A_SOUP := "soup"             # 06S1: {hp, max, want, got}
const A_SOUP_DEAD := "soup_dead"   # 06S1: Health fell below half to 0: nothing
const A_END := "end"               # {pool_left, mixed, souped}


## The rule for [param plan] (null when nothing plays). [param plan]: {shield, p1, soup}
static func rule_for(plan: Dictionary) -> AbilityRule:
	var fx := P07GardenerSeedEffect.new()
	fx.shield = maxi(0, int(plan.get("shield", 0)))
	fx.mix = maxi(0, int(plan.get("p1", 0)))
	fx.soup = maxi(0, int(plan.get("soup", 0)))
	if fx.shield + fx.mix + fx.soup <= 0:
		return null
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.BEFORE_DAMAGE, BattleEvent.RESOURCE_CHANGED,
		BattleEvent.BATTLE_END] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


static func of(rule: AbilityRule) -> P07GardenerSeedEffect:
	if rule != null:
		for fx in rule.effects:
			if fx is P07GardenerSeedEffect:
				return fx as P07GardenerSeedEffect
	return null


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	if e == null or ctx.owner == null:
		return
	var st := ctx.state()
	if e.name == BattleEvent.BATTLE_START:
		_start(ctx, st)
		return
	if not st.has(LED):
		return
	var led: Dictionary = st[LED]
	match e.name:
		BattleEvent.BEFORE_DAMAGE:
			_before(ctx, led)
		BattleEvent.RESOURCE_CHANGED:
			_hp(ctx, led, e)
		BattleEvent.BATTLE_END:
			_end(ctx, led)


func _emit(ctx: RuleContext, act: String, fields: Dictionary = {}) -> void:
	var payload := {"effect": KEY, "act": act}
	payload.merge(fields)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, payload)


func _start(ctx: RuleContext, st: Dictionary) -> void:
	if st.has(LED):
		return
	var led := {"pool": StatMath.from_float(float(shield)), "mixed": false, "souped": false}
	st[LED] = led
	_emit(ctx, A_OPEN, {"shield": shield, "mix": mix, "soup": soup})
	if shield > 0:
		_emit(ctx, A_SHIELD_UP, {"pool": int(led["pool"])})


func _before(ctx: RuleContext, led: Dictionary) -> void:
	var p := ctx.damage()
	if p == null or p.converting or p.victim != ctx.owner:
		return
	var pool := int(led["pool"])
	if pool <= 0 or p.cancelled or p.pure or p.route != DamagePacket.Route.ATTACK or p.source_side == ctx.owner.side:
		return
	var loss := loss_after_defence(ctx.owner, p)
	if loss <= 0:
		return
	var take := mini(pool, loss)
	led["pool"] = pool - take
	_emit(ctx, A_SHIELD, {"src_uid": p.source_uid, "loss": loss, "take": take, "left": int(led["pool"])})
	p.add_flat(-take)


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


func _hp(ctx: RuleContext, led: Dictionary, e: BattleEvent) -> void:
	if e.side != ctx.owner.side or String(e.payload.get("key", "")) != String(BattleStats.RES_HP):
		return
	var delta := int(e.payload.get("delta", 0))
	if delta > 0:
		_after_heal(ctx, led, e, delta)
	elif delta < 0:
		_after_loss(ctx, led)


## 06P1: the first heal that really raised Health (regeneration is not a heal)
func _after_heal(ctx: RuleContext, led: Dictionary, e: BattleEvent, delta: int) -> void:
	if mix <= 0 or bool(led["mixed"]) or String(e.payload.get("reason", "")) != String(BattleEvent.REASON_HEAL):
		return
	led["mixed"] = true
	var me := ctx.owner
	var want := StatMath.from_float(float(mix))
	var got := me.heal(ctx.battle, want, BattleEvent.REASON_HEAL, HEAL_TAGS)
	_emit(ctx, A_MIX, {"after": delta, "want": want, "got": maxi(0, got),
		"hp": me.resources.current(BattleStats.RES_HP)})


## 06S1: Health went down; the first time it is below half, the soup
func _after_loss(ctx: RuleContext, led: Dictionary) -> void:
	if soup <= 0 or bool(led["souped"]):
		return
	var me := ctx.owner
	var cur := me.resources.current(BattleStats.RES_HP)
	var top := me.resources.maximum(BattleStats.RES_HP)
	if cur * 100 >= top * SOUP_PCT:
		return
	led["souped"] = true
	if cur <= 0 or me.dead:
		_emit(ctx, A_SOUP_DEAD, {"hp": cur, "max": top})
		return
	var want := StatMath.from_float(float(soup))
	var got := me.heal(ctx.battle, want, BattleEvent.REASON_HEAL, HEAL_TAGS)
	_emit(ctx, A_SOUP, {"hp": cur, "max": top, "want": want, "got": maxi(0, got)})


func _end(ctx: RuleContext, led: Dictionary) -> void:
	_emit(ctx, A_END, {"pool_left": int(led["pool"]), "mixed": bool(led["mixed"]), "souped": bool(led["souped"])})
	led["pool"] = 0
