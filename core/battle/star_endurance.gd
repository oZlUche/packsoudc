extends RefCounted

var _enabled := false
var _extra_a := 0
var _extra_b := 0


func _init(hits: Array) -> void:
	for hit in hits:
		if hit is Dictionary and hit.get("id", "") == "BAB":
			var extra: Dictionary = hit.get("extra", {})
			_extra_a = maxi(0, int(extra.get("A", 0)))
			_extra_b = maxi(0, int(extra.get("B", 0)))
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
	var heal_percent: int = StatMath.from_percent(15 + 5 * _extra_b)
	var heal_amount: int = StatMath.mul(missing, heal_percent)
	var healed: int = heal.call(heal_amount) if heal.is_valid() else owner.heal(ctx, heal_amount)
	if healed > 0 and _extra_a > 0:
		var armor_amount: int = StatMath.mul(healed, StatMath.from_percent(10 * _extra_a))
		owner.resources.change(BattleStats.RES_ARMOR, armor_amount, &"star_guard")
	return healed
