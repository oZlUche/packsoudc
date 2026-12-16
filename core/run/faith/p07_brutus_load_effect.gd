## P07-L2-10: Brutus's load cards in a fight. One rule of the fighter's own (its trigger hears
## [constant BattleEvent.BATTLE_START], [constant BattleEvent.BEFORE_DAMAGE], [constant BattleEvent.RESOURCE_CHANGED],
## [constant BattleEvent.BATTLE_END]; see [method rule_for]). It never rolls and never fires anything.
##
## What counts is decided before the fight from what is carried ([P07BrutusLoad]); here it is played:
## - 03P1: an opening shield pool rebuilt each fight and gone at its end; it takes the part of an enemy direct hit
##   that would still cost Health after block and armour (the game has no temporary shield of its own: a stand-in).
## - 03P4 / 03S4: one block layer of "the best other layer + the bonus": 03P4 +1 a counted item (3 at most) before
##   6 s, 03S4 +2 before 4 s. A hit at 4.0 s / 6.0 s or later has the bonus gone (checked before each hit).
## - 03P3: the first time Health drops below 40% of its maximum in a fight and you are still alive, Health back by
##   5 a layer (never past the maximum, never from 0).
##
## Lines: [constant BattleEvent.EFFECT_RESOLVED] with "effect" = [constant KEY] and "act" one of the A_* below.
class_name P07BrutusLoadEffect
extends CombatEffect

## 03P1: the opening shield (whole points, 0 = none)
@export var shield: int = 0
## 03P4: the counted items' block (whole points, 0 = none) and until when (seconds)
@export var p4_block: int = 0
## 03S4: the unloaded good's block (whole points, 0 = none)
@export var s4_block: int = 0
## 03P3: layers (0 = none)
@export var layers: int = 0

const KEY := "p07_brutus_load"
const LED := "brutus_led"
const GUARD_LAYER := &"p07_brutus_ballast"
const P4_SEC := 6.0
const S4_SEC := 4.0
const LOW_PCT := 40
const HEAL_PER := 5

const A_OPEN := "open"
const A_SHIELD_UP := "shield_up"     # 03P1: {pool}
const A_SHIELD := "shield"           # 03P1 pool took part of a hit: {src_uid, loss, take, left}
const A_GUARD := "guard"             # 03P4 / 03S4: the layer changed {from, to, p4, s4}
const A_ENDURE := "endure"           # 03P3: {hp, max, want, got, layers}
const A_ENDURE_DEAD := "endure_dead" # 03P3: Health fell below 40% to 0: nothing
const A_END := "end"                 # {pool_left, endured}


## The rule for [param plan] (null when nothing plays). [param plan]: {shield, p4_block, s4_block, layers}
static func rule_for(plan: Dictionary) -> AbilityRule:
	var fx := P07BrutusLoadEffect.new()
	fx.shield = maxi(0, int(plan.get("shield", 0)))
	fx.p4_block = maxi(0, int(plan.get("p4_block", 0)))
	fx.s4_block = maxi(0, int(plan.get("s4_block", 0)))
	fx.layers = maxi(0, int(plan.get("layers", 0)))
	if fx.shield + fx.p4_block + fx.s4_block + fx.layers <= 0:
		return null
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.BEFORE_DAMAGE, BattleEvent.RESOURCE_CHANGED,
		BattleEvent.BATTLE_END] as Array[StringName]
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = Always.new()
	rule.effects.append(fx)
	return rule


static func of(rule: AbilityRule) -> P07BrutusLoadEffect:
	if rule != null:
		for fx in rule.effects:
			if fx is P07BrutusLoadEffect:
				return fx as P07BrutusLoadEffect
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
	var me := ctx.owner
	var led := {"pool": StatMath.from_float(float(shield)), "from": me.block_effective_layer(), "bonus": 0,
		"endured": false}
	st[LED] = led
	_emit(ctx, A_OPEN, {"shield": shield, "p4": p4_block, "s4": s4_block, "layers": layers})
	if shield > 0:
		_emit(ctx, A_SHIELD_UP, {"pool": int(led["pool"])})
	_guard(ctx, led)


## The bonus in force now: 03P4 before 6 s, 03S4 before 4 s
func bonus_at(now: int) -> int:
	var out := 0
	if p4_block > 0 and now < StatMath.from_float(P4_SEC):
		out += p4_block
	if s4_block > 0 and now < StatMath.from_float(S4_SEC):
		out += s4_block
	return out


func _guard(ctx: RuleContext, led: Dictionary) -> void:
	var bonus := bonus_at(ctx.battle.now)
	if bonus == int(led["bonus"]):
		return
	var me := ctx.owner
	var from := int(led["from"])
	var to := from + StatMath.from_float(float(bonus)) if bonus > 0 else 0
	me.set_block_layer(GUARD_LAYER, to)
	_emit(ctx, A_GUARD, {"from": from + StatMath.from_float(float(int(led["bonus"]))), "to": maxi(from, to),
		"p4": p4_block if ctx.battle.now < StatMath.from_float(P4_SEC) else 0,
		"s4": s4_block if ctx.battle.now < StatMath.from_float(S4_SEC) else 0})
	led["bonus"] = bonus


func _before(ctx: RuleContext, led: Dictionary) -> void:
	var p := ctx.damage()
	if p == null or p.converting:
		return
	_guard(ctx, led)
	if p.victim == ctx.owner:
		_incoming(ctx, led, p)


## 03P1's pool: only enemy direct hits that are not true damage, on what would still take Health after block and armour
func _incoming(ctx: RuleContext, led: Dictionary, p: DamagePacket) -> void:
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


## 03P3: Health went down; the first time it is below 40% and above 0, Health back
func _hp(ctx: RuleContext, led: Dictionary, e: BattleEvent) -> void:
	if layers <= 0 or bool(led["endured"]) or e.side != ctx.owner.side:
		return
	if String(e.payload.get("key", "")) != String(BattleStats.RES_HP) or int(e.payload.get("delta", 0)) >= 0:
		return
	var me := ctx.owner
	var cur := me.resources.current(BattleStats.RES_HP)
	var top := me.resources.maximum(BattleStats.RES_HP)
	if cur * 100 >= top * LOW_PCT:
		return
	led["endured"] = true
	if cur <= 0:
		_emit(ctx, A_ENDURE_DEAD, {"hp": cur, "max": top})
		return
	var want := StatMath.from_float(float(HEAL_PER * layers))
	var got := me.resources.change(BattleStats.RES_HP, want, BattleEvent.REASON_HEAL)
	_emit(ctx, A_ENDURE, {"hp": cur, "max": top, "want": want, "got": maxi(0, got), "layers": layers})


func _end(ctx: RuleContext, led: Dictionary) -> void:
	if int(led["bonus"]) > 0:
		ctx.owner.set_block_layer(GUARD_LAYER, 0)
		led["bonus"] = 0
	_emit(ctx, A_END, {"pool_left": int(led["pool"]), "endured": bool(led["endured"])})
	led["pool"] = 0
