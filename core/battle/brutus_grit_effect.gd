extends RefCounted

## 【咬牙坚持】：把本次新增百分点转为生命上限与耐力回复的加算增益。
## points 是本次新增的百分点（例如 10 = 10%），不是累计总量。
## 同一场多次加点只加算：生命上限与每秒回耐都以第一次加成前的数值为基准，
## 避免「先加 10% 再按新上限加 10%」的复利。
static func apply(actor: CombatantRuntime, points: int) -> void:
	if points == 0:
		return
	var pct := StatMath.from_float(points / 100.0)
	var state: Dictionary = actor.brutus_grit_state

	if not state.has('base_max_hp'):
		state['base_max_hp'] = actor.resources.maximum(BattleStats.RES_HP) if actor.resources.has(BattleStats.RES_HP) else actor.stat(BattleStats.MAX_HP)
	if not state.has('base_regen_stamina'):
		state['base_regen_stamina'] = actor.stat(BattleStats.REGEN_STAMINA)

	var hp_delta := StatMath.mul(int(state['base_max_hp']), pct)
	if hp_delta != 0:
		actor.add_max(BattleStats.RES_HP, hp_delta)

	var regen_delta := StatMath.mul(int(state['base_regen_stamina']), pct)
	if regen_delta != 0:
		actor.base.ensure(BattleStats.REGEN_STAMINA).add_flat(regen_delta)
		actor._dirty = true
