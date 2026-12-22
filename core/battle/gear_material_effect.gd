extends RefCounted

const POISON_BUFF := preload('res://data/buffs/poison.tres')
const SCORCH_BUFF := preload('res://data/buffs/scorch.tres')

const KIND_GEAR := 'gear'
const KIND_METAL := 'metal'
const KIND_POISON := 'poison'
const KIND_FIRE := 'fire'
const KIND_HERB := 'herb'

static func fire(ctx: BattleContext, owner: CombatantRuntime, uid: int, kind: String, power: float) -> bool:
	if ctx == null or owner == null or power <= 0.0:
		return false
	match kind:
		KIND_GEAR:
			return _apply_temp_buff(ctx, owner, StringName('gear_material_haste'), 1.0 * power, [
				StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, 10.0)
			])
		KIND_METAL:
			return _apply_temp_buff(ctx, owner, StringName('gear_material_damage'), 1.0 * power, [
				StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, 10.0)
			])
		KIND_HERB:
			var regen_amount := StatMath.to_float(owner.stat(BattleStats.MAX_HP)) * 0.01
			return _apply_temp_buff(ctx, owner, StringName('gear_material_herb_regen'), 2.0 * power, [
				StatModifier.make(BattleStats.REGEN_HP, StatModifier.Mode.ADD, regen_amount)
			])
		KIND_POISON:
			return _apply_fractional(ctx, owner, uid, KIND_POISON, _enemy_target(ctx, owner), POISON_BUFF, 2.0, power)
		KIND_FIRE:
			return _apply_fractional(ctx, owner, uid, KIND_FIRE, _enemy_target(ctx, owner), SCORCH_BUFF, 2.0, power)
		_:
			return false

static func _enemy_target(ctx: BattleContext, owner: CombatantRuntime) -> CombatantRuntime:
	return ctx.opponent_of(owner)

static func _apply_fractional(ctx: BattleContext, owner: CombatantRuntime, uid: int, kind: String, target: CombatantRuntime, def: BuffDef, base_stacks: float, power: float) -> bool:
	if owner.dead or target == null or target.dead:
		return false
	var state := _state(owner)
	var key := _stack_key(kind, uid)
	var acc := float(state.get(key, 0.0)) + base_stacks * power
	var full := floori(acc + 0.000001)
	var remainder := acc - float(full)
	if remainder < 0.0:
		remainder = 0.0
	if full > 0:
		var applied := target.apply_buff(def, full, ctx.now)
		if applied < full:
			state[key] = remainder
			return applied > 0
	state[key] = remainder
	return true

static func _apply_temp_buff(ctx: BattleContext, owner: CombatantRuntime, buff_id: StringName, duration: float, mods: Array[StatModifier]) -> bool:
	if owner.dead or duration <= 0.0:
		return false
	var now := ctx.now
	var new_expires := now + StatMath.from_float(duration)
	var existing := owner.find_buff(buff_id)
	if existing != null:
		if existing.expires_at >= 0 and new_expires > existing.expires_at:
			existing.expires_at = new_expires
		return true
	var def := _make_temp_def(buff_id, duration, mods)
	owner.apply_buff(def, 1, now)
	var inst := owner.find_buff(buff_id)
	if inst != null and inst.expires_at >= 0 and new_expires > inst.expires_at:
		inst.expires_at = new_expires
	return true

static func _make_temp_def(p_id: StringName, p_duration: float, p_mods: Array[StatModifier]) -> BuffDef:
	var def := BuffDef.new()
	def.id = p_id
	def.display_name = String(p_id)
	def.stackable = false
	def.duration_sec = p_duration
	def.refresh_on_restack = false
	def.mods = p_mods
	return def

static func _state(owner: CombatantRuntime) -> Dictionary:
	if not (owner.gear_material_state is Dictionary):
		owner.gear_material_state = {}
	return owner.gear_material_state

static func _stack_key(kind: String, uid: int) -> String:
	return '%s:%d' % [kind, int(uid)]
