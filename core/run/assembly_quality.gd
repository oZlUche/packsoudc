extends RefCounted

const RoleRules := preload('res://core/run/role_rules.gd')
const ScavengerBlue := preload('res://core/run/scavenger_blue.gd')

const Bundle := preload('res://core/run/scavenger_bundle.gd')
const RED_QUALITY := 5
const MAX_POLISH_RANK := 2


static func preview(run: RunState, slots: Array, blueprint: String) -> Dictionary:
	if run == null:
		return {}
	if not ScavengerBlue.valid(run, slots):
		return {}
	var book_rank: int = clampi(int(RoleRules.rank(run, 'book')), 0, ScavengerBlue.MAX_BOOK_RANK)
	var learned: Array[String] = ScavengerBlue.known(run.run_seed, book_rank)
	if not learned.has(blueprint):
		return {}
	var polish_rank: int = clampi(int(RoleRules.rank(run, 'polish')), 0, MAX_POLISH_RANK)
	var q_values: Array[int] = []
	var total_weight: float = 0.0
	for slot_var: Variant in slots:
		var row: Dictionary = slot_var as Dictionary
		var snapshot_var: Variant = row.get('snapshot')
		if not (snapshot_var is Dictionary):
			return {}
		var snapshot: Dictionary = snapshot_var as Dictionary
		var rarity_var: Variant = snapshot.get('rarity')
		if not (rarity_var is int or rarity_var is float):
			return {}
		q_values.append(clampi(int(rarity_var), 0, RED_QUALITY))
		var owner_var: Variant = row.get('owner')
		if not (owner_var is ItemInstance):
			return {}
		var owner: ItemInstance = owner_var as ItemInstance
		if owner == null or owner.def == null:
			return {}
		total_weight += float(ItemWeight.of_in(Bundle.single(owner, int(row['uid'])), null))
	if q_values.size() != 3:
		return {}
	if polish_rank > 0:
		var lowest_index: int = 0
		var lowest_value: int = q_values[0]
		for i: int in range(1, q_values.size()):
			if q_values[i] < lowest_value:
				lowest_value = q_values[i]
				lowest_index = i
		q_values[lowest_index] = mini(RED_QUALITY, q_values[lowest_index] + polish_rank)
	var q1: int = q_values[0]
	var q2: int = q_values[1]
	var q3: int = q_values[2]
	var size: Vector2i = Vector2i.ZERO
	var values: Array = []
	match blueprint:
		'单手武器':
			size = Vector2i(1, 3)
			values = [8 + 2 * q1, 1.2 - 0.1 * q2, 7 - q3]
		'小盾牌':
			size = Vector2i(2, 2)
			values = [2 + q1, 2 + q2, 5 + 3 * q3]
		'双手武器':
			size = Vector2i(2, 3)
			values = [18 + 4 * q1, 2.6 - 0.15 * q2, 13 - q3]
		'远程武器':
			size = Vector2i(1, 4)
			values = [9 + 2 * q1, 1.6 - 0.1 * q2, 6 - q3]
		'护甲':
			size = Vector2i(2, 3)
			values = [6 + 2 * q1, 1 + q2, 15 + 5 * q3]
		'配件':
			size = Vector2i(1, 1)
			values = [10 + 5 * q1, 1 + q2, 5 + 3 * q3]
		'特殊装备':
			size = Vector2i(1, 2)
			values = [8 + 3 * q1, 1 + q2, 2 + q3]
		_:
			return {}
	return {
		'q': q_values,
		'weight': total_weight,
		'size': size,
		'values': values,
	}
