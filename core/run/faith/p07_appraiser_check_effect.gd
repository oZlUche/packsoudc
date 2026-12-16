## P07-L2-12: the appraiser's prechecked pieces in a fight. One rule of the fighter's own (its trigger hears
## [constant BattleEvent.BATTLE_START], [constant BattleEvent.BEFORE_DAMAGE], [constant BattleEvent.BATTLE_END]; see
## [method rule_for]). It never rolls and never fires anything.
##
## What counts is decided before the fight on the equipment area ([P07AppraiserCheck.p1_of] / [method
## P07AppraiserCheck.p3_of]); here it is played:
## - 08P1: an opening shield pool rebuilt each fight and gone at its end; it takes the part of an enemy direct hit
##   that would still cost Health after block and armour (the game has no temporary shield of its own: a stand-in,
##   as in the earlier practices).
## - 08P3: the named weapons' direct hits (attack route, not true damage) deal that many percent more, added to the
##   hit's other percent changes.
##
## Lines: [constant BattleEvent.EFFECT_RESOLVED] with "effect" = [constant KEY] and "act" one of the A_* below.
class_name P07AppraiserCheckEffect
extends CombatEffect

## 08P1: the opening shield (whole points, 0 = none)
@export var shield: int = 0
## 08P3: percent more direct damage (whole percent, 0 = none)
@export var pct: int = 0
## 08P3: the weapons it is for (instance uids on the fighter's board)
@export var weapons: Array[int] = []

const KEY := "p07_appraiser_check"
const LED := "appraiser_led"

const A_OPEN := "open"
const A_SHIELD_UP := "shield_up"   # {pool}
const A_SHIELD := "shield"         # {src_uid, loss, take, left}
const A_END := "end"               # {pool_left, boosted (hits made stronger)}


## The rule for [param plan] (null when nothing plays): {shield, pct, weapons [instance uids]}
static func rule_for(plan: Dictionary) -> AbilityRule:
	var fx := P07AppraiserCheckEffect.new()
	fx.shield = maxi(0, int(plan.get("shield", 0)))
	fx.pct = maxi(0, int(plan.get("pct", 0)))
	var ws: Array[int] = []
	for w in plan.get("weapons", []):
		ws.append(int(w))
	fx.weapons = ws
	if fx.shield + fx.pct <= 0:
		return null
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.BEFORE_DAMAGE, BattleEvent.BATTLE_END] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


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
		BattleEvent.BATTLE_END:
			_emit(ctx, A_END, {"pool_left": int(led["pool"]), "boosted": int(led["boosted"])})
			led["pool"] = 0


func _emit(ctx: RuleContext, act: String, fields: Dictionary = {}) -> void:
	var payload := {"effect": KEY, "act": act}
	payload.merge(fields)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, payload)


func _start(ctx: RuleContext, st: Dictionary) -> void:
	if st.has(LED):
		return
	st[LED] = {"pool": StatMath.from_float(float(shield)), "boosted": 0}
	_emit(ctx, A_OPEN, {"shield": shield, "pct": pct, "weapons": weapons.size()})
	if shield > 0:
		_emit(ctx, A_SHIELD_UP, {"pool": int(st[LED]["pool"])})


func _before(ctx: RuleContext, led: Dictionary) -> void:
	var p := ctx.damage()
	if p == null or p.converting or p.cancelled:
		return
	if p.victim == ctx.owner:
		_incoming(ctx, led, p)
	elif pct > 0 and p.source_side == ctx.owner.side and p.route == DamagePacket.Route.ATTACK and not p.pure \
			and weapons.has(p.source_uid):
		p.add_percent(StatMath.from_float(float(pct) / 100.0))
		led["boosted"] = int(led["boosted"]) + 1


func _incoming(ctx: RuleContext, led: Dictionary, p: DamagePacket) -> void:
	var pool := int(led["pool"])
	if pool <= 0 or p.pure or p.route != DamagePacket.Route.ATTACK or p.source_side == ctx.owner.side:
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
