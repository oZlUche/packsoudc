## 仅供试摆桌的制式短剑、匕首普通物理直击，不替换正式战斗规则。
extends RefCounted

const Encounter := preload("res://core/battle/star_encounter.gd")
const Endurance := preload("res://core/battle/star_endurance.gd")


class TrialState extends RefCounted:
	var adapter: Encounter
	var guard: Endurance
	var spent: int = 0

	func on_resource_changed(key: StringName, delta: int, reason: StringName) -> void:
		if key == BattleStats.RES_STAMINA and reason == BattleEvent.REASON_COST and delta < 0:
			spent -= delta

	func take_spent() -> int:
		var value: int = spent
		spent = 0
		return value


class TrialStrike extends CombatEffect:
	var _state_ref: WeakRef
	var _is_player: bool = false

	func _init(state: TrialState = null, is_player: bool = false) -> void:
		_state_ref = weakref(state) if state != null else null
		_is_player = is_player

	func apply(rc: RuleContext) -> void:
		if _state_ref == null:
			return
		var state: TrialState = _state_ref.get_ref() as TrialState
		if state == null or state.adapter == null:
			return
		var raw: int = rc.item_stat(BattleStats.DAMAGE, 0)
		var packet: DamagePacket = DamagePacket.create(DamageTypes.PHYSICAL, raw, rc.opponent(), rc.owner.side, rc.source_uid(), DamagePacket.Route.ATTACK)
		if _is_player:
			var spent: int = state.take_spent()
			state.adapter.paid(rc.source_uid(), spent)
			state.adapter.strike(packet)
			DamageResolver.resolve(rc.battle, packet)
		else:
			DamageResolver.resolve(rc.battle, packet)
			state.guard.after_damage(rc.battle, rc.opponent(), packet, Callable(state.adapter, &"heal"))


static func _prepare_armor(actor: CombatantRuntime) -> void:
	actor.resources.define(BattleStats.RES_ARMOR, 100 * StatMath.ONE)
	actor.resources.change(BattleStats.RES_ARMOR, -100 * StatMath.ONE, &"trial_setup")


static func _rewrite_weapon_rules(actor: CombatantRuntime, state: TrialState, is_player: bool) -> void:
	for rr: RuleRuntime in actor.rules:
		if rr == null or rr.rule == null:
			continue
		var tags: Array = actor.item_tags.get(rr.source_uid, []) as Array
		if not tags.has(&"weapon"):
			continue
		var rule: AbilityRule = rr.rule.duplicate(false) as AbilityRule
		var effects: Array[CombatEffect] = []
		for effect: CombatEffect in rr.rule.effects:
			if effect is DealDamage:
				effects.append(TrialStrike.new(state, is_player))
			else:
				effects.append(effect)
		rule.effects = effects
		rr.rule = rule


static func run(player: CombatantSpec, enemy: CombatantSpec, hits: Array, weight: float, limit: float) -> BattleResult:
	if player == null or enemy == null or hits == null:
		return null
	var actor: CombatantRuntime = CombatantRuntime.from_spec(player, 0)
	var foe: CombatantRuntime = CombatantRuntime.from_spec(enemy, 1)
	if actor == null or foe == null:
		return null
	_prepare_armor(actor)
	_prepare_armor(foe)

	var state: TrialState = TrialState.new()
	var on_changed: Callable = Callable(state, &"on_resource_changed")
	actor.resources.changed.connect(on_changed)

	_rewrite_weapon_rules(actor, state, true)
	_rewrite_weapon_rules(foe, state, false)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var ctx: BattleContext = BattleContext.create(actor, foe, rng)
	ctx.overtime = OvertimeRules.or_default(null)

	state.adapter = Encounter.new(ctx, 0, hits, weight, limit)
	state.guard = Endurance.new(hits)

	var result: BattleResult = BattleSim.run_context(ctx)

	if actor.resources.changed.is_connected(on_changed):
		actor.resources.changed.disconnect(on_changed)
	state.adapter = null
	state.guard = null
	return result
