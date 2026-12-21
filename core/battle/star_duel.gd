## 试摆桌的固定交锋。战斗对象只在本次试战内有效，不注册全局回调。
extends RefCounted

const Encounter := preload("res://core/battle/star_encounter.gd")
const Endurance := preload("res://core/battle/star_endurance.gd")
const UNIT := StatMath.ONE
const WEAPON := 1
var ctx: BattleContext
var effects: Encounter
var guard: Endurance
var opening: int


func _init(hits: Array, weight: float, limit: float, weapon: ItemDef) -> void:
	var player := CombatantSpec.new()
	player.max_hp = 100 * UNIT
	player.baseline = StatSet.new()
	player.baseline.ensure(BattleStats.MAX_STAMINA).base = 20 * UNIT
	player.baseline.ensure(BattleStats.MAX_ARMOR).base = 100 * UNIT
	var item := CompiledItem.new()
	item.source_uid = WEAPON
	item.def_id = weapon.id
	item.tags.assign(weapon.tags)
	item.stats = StatSet.new()
	player.add(item)
	var enemy := CombatantSpec.new()
	enemy.max_hp = 500 * UNIT
	var actor := CombatantRuntime.from_spec(player, 0)
	actor.resources.change(BattleStats.RES_ARMOR, -100 * UNIT, &"trial_setup")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	ctx = BattleContext.create(actor, CombatantRuntime.from_spec(enemy, 1), rng)
	effects = Encounter.new(ctx, 0, hits, weight, limit)
	guard = Endurance.new(hits)
	opening = actor.resources.current(BattleStats.RES_ARMOR)


func receive(amount: int) -> int:
	var actor := ctx.sides[0]
	var packet := DamagePacket.create(DamageTypes.PHYSICAL, amount, actor, 1, 2, DamagePacket.Route.ATTACK)
	DamageResolver.resolve(ctx, packet)
	var restored := guard.after_damage(ctx, actor, packet, effects.heal)
	ctx.drain()
	return restored


func attack(cost: int, damage: int) -> Dictionary:
	var actor := ctx.sides[0]
	var foe := ctx.sides[1]
	if actor.dead or foe.dead or cost < 0 or not actor.resources.can_afford(BattleStats.RES_STAMINA, cost):
		return {}
	var paid := -actor.resources.change(BattleStats.RES_STAMINA, -cost, BattleEvent.REASON_COST)
	var refund := effects.paid(WEAPON, paid)
	var packet := DamagePacket.create(DamageTypes.PHYSICAL, damage, foe, 0, WEAPON, DamagePacket.Route.ATTACK)
	effects.strike(packet)
	var dealt := DamageResolver.resolve(ctx, packet)
	ctx.drain()
	return {"damage": dealt, "refund": refund}
