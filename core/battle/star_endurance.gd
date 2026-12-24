extends RefCounted

const Numbers := preload("res://core/inventory/star_numbers.gd")

var _enabled := false
var _extra := {}


func _init(hits: Array) -> void:
	for hit in hits:
		if hit is Dictionary and hit.get("id", "") == "BAB":
			_extra = hit.get("extra", {})
			_enabled = true
			break


func after_damage(ctx: BattleContext, owner: CombatantRuntime, packet: DamagePacket, heal: Callable = Callable()) -> int:
	if not _enabled or ctx == null or owner == null or packet == null:
		return 0
	if owner.dead or packet.victim != owner:
		return 0
	if owner.side != 0 and owner.side != 1:
		return 0
	if packet.source_side != 1 - owner.side:
		return 0
	if packet.applied >= 0:     # DamageResolver 写入的是生命变化量，受伤为负。
		return 0
	var max_hp: int = owner.resources.maximum(BattleStats.RES_HP)
	var cur_hp: int = owner.resources.current(BattleStats.RES_HP)
	if cur_hp <= 0 or max_hp <= 0:
		return 0
	if cur_hp * 5 >= max_hp * 2:
		return 0
	_enabled = false
	var missing: int = max_hp - cur_hp
	var heal_percent: int = StatMath.from_percent(Numbers.main("BAB", _extra))
	var heal_amount: int = StatMath.mul(missing, heal_percent)
	var healed: int = heal.call(heal_amount) if heal.is_valid() else owner.heal(ctx, heal_amount)
	var armor := Numbers.side("BAB", _extra)
	if healed > 0 and armor > 0:
		DamageResolver.expand_resource(owner, BattleStats.RES_ARMOR, StatMath.mul(healed, StatMath.from_percent(armor)), &"star_guard")
	return healed
