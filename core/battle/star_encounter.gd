extends RefCounted

const StarTrial := preload("res://core/inventory/star_trial.gd")

var _ctx: BattleContext = null
var _side: int = -1
var _actor: CombatantRuntime = null
var _trial: StarTrial = null
var _heal_done: bool = false
var _refund_done: bool = false
var _hit_done: bool = false


func _init(ctx: BattleContext, side: int, hits: Array, weight: float, limit: float) -> void:
	_trial = StarTrial.new()
	_trial.start(hits, weight, limit)
	if ctx == null or side < 0 or side >= ctx.sides.size():
		return
	_ctx = ctx
	_side = side
	_actor = ctx.sides[side]
	if _actor == null or _actor.dead:
		return
	var armor: float = _trial.armor
	if armor != 0.0:
		_actor.resources.change(BattleStats.RES_ARMOR, StatMath.from_float(armor), &"star_open")


func heal(amount: int) -> int:
	if amount <= 0 or not _actor_ok():
		return 0
	var actual: int = _actor.heal(_ctx, amount)
	if actual <= 0 or _heal_done:
		return maxi(actual, 0)
	_heal_done = true
	var bonus: int = _trial.heal_bonus * StatMath.ONE
	_trial.heal_bonus = 0
	if bonus > 0 and not _actor.dead:
		actual += maxi(_actor.heal(_ctx, bonus), 0)
	return actual


func paid(uid: int, spent: int) -> int:
	if _refund_done or spent <= 0 or not _actor_ok() or not _is_weapon(uid):
		return 0
	_refund_done = true
	var amount: int = _trial.refund * StatMath.ONE
	_trial.refund = 0
	if amount <= 0:
		return 0
	return _actor.resources.change(BattleStats.RES_STAMINA, amount, &"star_refund")


func strike(packet: DamagePacket) -> void:
	if _hit_done or packet == null or not _actor_ok():
		return
	if packet.source_side != _side or packet.source_uid <= 0 or not _is_weapon(packet.source_uid):
		return
	if not packet.direct or packet.raw <= 0 or packet.cancelled:
		return
	var foe: int = 1 - _side
	if foe < 0 or foe >= _ctx.sides.size():
		return
	var victim: CombatantRuntime = _ctx.sides[foe]
	if victim == null or packet.victim != victim or victim.dead:
		return
	_hit_done = true
	var pct: int = _trial.hit_percent
	_trial.hit_percent = 0
	if pct != 0:
		packet.raw = StatMath.mul(packet.raw, StatMath.ONE + StatMath.from_percent(pct))


func _actor_ok() -> bool:
	return _ctx != null and _actor != null and not _actor.dead


func _is_weapon(uid: int) -> bool:
	if uid <= 0 or not _actor.item_tags.has(uid):
		return false
	var tags: Variant = _actor.item_tags[uid]
	return tags is Array and (tags as Array).has(&"weapon")
