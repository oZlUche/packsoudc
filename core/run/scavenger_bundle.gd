## 打捆保留每件的 UID，来源仍由 RunState.item_sources 持有。拆摞和结算不重新掷词条。
extends RefCounted

const Patch := preload("res://core/run/scavenger_patch.gd")
const KEY := "bundle_members"


static func limit(run: RunState, it: ItemInstance) -> int:
	if run == null or run.character_id != &"scavenger" or it == null or it.def == null:
		return 0
	if it.is_pinned() or it.is_stone() or it.is_locked_by_player() or it.def.stackable or run._merchant_owns(it.uid):
		return 0
	if not it.def.has_tag(&"material") and not it.def.has_tag(&"component"):
		return 0
	if it.stack_count() != it.state.get(KEY, []).size() + 1:
		return 0
	var cap := capacity(run, it.def)
	if cap > 1 and run.board.get_item(it.uid) == it and Patch.covered(run.board, it):
		cap += preload("res://core/run/role_rules.gd").rank(run, "stitch")
	return cap


static func capacity(run: RunState, def: ItemDef) -> int:
	return _capacity_at(run, def, preload("res://core/run/role_rules.gd").rank(run, "sort"))


static func _capacity_at(run: RunState, def: ItemDef, sorting: int) -> int:
	const Rules = preload("res://core/run/role_rules.gd")
	var level := Rules.rank(run, "bind")
	if def.has_tag(&"component") and Rules.rank(run, "ballast") > 0:
		if def.rarity < 2:
			return (10 + 5 * sorting + level) * (2 if def.rarity == 0 else 1)
		var rng := RandomNumberGenerator.new()
		var trip_seed := int(run.link.get("first", {}).get("seed", run.run_seed))
		rng.seed = hash("%d:sort:%d" % [trip_seed, def.rarity])
		var cap := 1
		for i in sorting:
			cap += rng.randi_range(1, 3 if def.rarity == 2 else 2)
		return cap
	match def.rarity:
		0: return 10 + 2 * level
		1: return 5 + level
	return 0


static func sort_preview(run: RunState) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if run == null or run.character_id != &"scavenger" or run.items == null:
		return rows
	var level_module := LevelModule.of(run)
	if level_module == null or level_module.paused or not level_module.eligible(&"card_scavenger_sort"):
		return rows
	var tiers: Dictionary = {}
	for id in run.items.ids(true):
		var candidate := run.items.get_def(id)
		if candidate == null or candidate.rarity < 0 or candidate.rarity > 5:
			continue
		if not candidate.has_tag(&"component") or candidate.is_bag or candidate.has_effect() or candidate.has_tag(&"material"):
			continue
		tiers[candidate.rarity] = candidate
	if tiers.is_empty():
		return rows
	var sorting := int(preload("res://core/run/role_rules.gd").rank(run, "sort"))
	var rarities: Array = tiers.keys()
	rarities.sort()
	for rarity in rarities:
		var tier_def: ItemDef = tiers[rarity]
		rows.append({
			"rarity": int(rarity),
			"before": _capacity_at(run, tier_def, sorting),
			"after": _capacity_at(run, tier_def, sorting + 1),
		})
	return rows


static func weight(run: RunState, parts_only: bool, reduction_only := false) -> int:
	var total := 0
	var eligible := 0
	for it: ItemInstance in run.board.items():
		if not it.def.has_tag(&"component") and (parts_only or not it.def.has_tag(&"material")):
			continue
		var amount := ItemWeight.of_in(it, run.board)
		total += amount
		if not it.def.stackable and capacity(run, it.def) > 1:
			eligible += amount
	var level := preload("res://core/run/role_rules.gd").rank(run, "light")
	var discount := eligible - roundi(eligible * (1.0 - 0.1 * level))
	return discount if reduction_only else total - discount


static func single_state(it: ItemInstance) -> Dictionary:
	var state := it.state.duplicate(true)
	state.erase(KEY)
	state.erase(FoldedGoods.KEY)
	state.erase(FoldedGoods.BALED)
	state.erase(ItemInstance.STACK_KEY)
	return state


static func can_join(run: RunState, a: ItemInstance, b: ItemInstance) -> bool:
	return a != null and b != null and a.uid != b.uid and a.def == b.def and limit(run, b) > b.stack_count() \
		and limit(run, a) > 0 and single_state(a) == single_state(b)


static func join(run: RunState, a: ItemInstance, src: ItemContainer, b: ItemInstance, dest: ItemContainer) -> bool:
	if not can_join(run, a, b) or src == null or dest == null or src.get_item(a.uid) != a or dest.get_item(b.uid) != b:
		return false
	if dest != run.board or (src != run.board and src != run.storage and src != run.pending_loot):
		return false
	var left: Array = a.state.get(KEY, []).duplicate()
	var members: Array = b.state.get(KEY, []).duplicate()
	var count := mini(a.stack_count(), limit(run, b) - b.stack_count())
	if count == a.stack_count():
		if src.remove(a.uid) == null:
			return false
		members.append(a.uid)
		members.append_array(left)
	else:
		for i in count:
			members.append(left.pop_back())
		set_members(a, left)
		src.touch()
	set_members(b, members)
	dest.touch()
	return true


static func set_members(it: ItemInstance, members: Array) -> void:
	if members.is_empty():
		it.state.erase(KEY)
	else:
		it.state[KEY] = members
	it.set_stack(1 + members.size())


static func single(it: ItemInstance, uid: int) -> ItemInstance:
	var copy := ItemInstance.new()
	copy.uid = uid
	copy.def = FoldedGoods.flat_def(it.def)
	copy.origin = it.origin
	copy.rotation = it.rotation
	copy.state = single_state(it)
	return copy


## 这一捆有几件（没打捆 = 1；可堆叠的一摞算一件）
static func units(it: ItemInstance) -> int:
	return 1 + (it.state.get(KEY, []) as Array).size() if it != null else 0


## CHK-1225-150：只用掉一件 —— 打了捆的从捆里拿一件，剩下的留在原处；没打捆的整件拿走。返回拿走的那件（没有 = null）
static func take_one(from: ItemContainer, uid: int) -> ItemInstance:
	var it := from.get_item(uid) if from != null else null
	if it == null or units(it) < 2:
		return from.remove(uid) if it != null else null
	var members: Array = it.state[KEY].duplicate()
	var one := single(it, int(members.pop_back()))
	set_members(it, members)
	from.touch()
	return one


## 一捆里各件的编号：先成员，打头那件最后（没打捆 = 只有自己）
static func uids_of(it: ItemInstance) -> Array[int]:
	var out: Array[int] = []
	if it != null:
		for u in it.state.get(KEY, []):
			out.append(int(u))
		out.append(it.uid)
	return out


## 一捆里头一件在 [param book]（按编号记的账，键是文本）里有记录的；都没有 = NONE
static func noted(it: ItemInstance, book: Dictionary) -> int:
	for u in uids_of(it):
		if book.has(str(u)):
			return u
	return ItemInstance.NONE


## 从棋盘上的一捆 [param it] 里拿走编号是 [param uid] 的那件，剩下的留在原处（没打捆 = 整件拿走）
static func take_uid(board: GridInventory, it: ItemInstance, uid: int) -> ItemInstance:
	if units(it) < 2:
		return board.remove(it.uid)
	if uid != it.uid:
		var members: Array = it.state[KEY].filter(func(u: Variant) -> bool: return int(u) != uid)
		if members.size() == units(it) - 1:
			return null
		set_members(it, members)
		board.touch()
		return single(it, uid)
	var rest := rest_of(it)
	board.begin_batch()
	board.remove(it.uid)
	board.put_back(rest, it.origin, it.rotation)
	board.end_batch()
	return single(it, uid)


## 拿走打头那件以后剩下的一捆（没打捆 = null），[param it] 不动
static func rest_of(it: ItemInstance) -> ItemInstance:
	if units(it) < 2:
		return null
	var members: Array = it.state[KEY]
	var rest := single(it, int(members[0]))
	set_members(rest, members.slice(1))
	return rest


static func split(run: RunState, it: ItemInstance) -> bool:
	if limit(run, it) == 0 or run.board.get_item(it.uid) != it or not it.state.has(KEY):
		return false
	var members: Array = it.state[KEY].duplicate()
	var part := single(it, int(members.pop_back()))
	if not run.storage.admit(part):
		return false
	set_members(it, members)
	run.board.touch()
	return true


static func unpack(it: ItemInstance) -> Array[ItemInstance]:
	if not it.state.has(KEY):
		if FoldedGoods.held(it):     # CHK-1225-108：折着的只剩一件，也要展开成原样
			return [single(it, it.uid)]
		if it.def.is_bag and it.state.has(Patch.PATCH_KEY):
			var bag := it.layout_copy()
			Patch.clear_bag(bag)
			return [bag]
		return [it]
	var out: Array[ItemInstance] = [single(it, it.uid)]
	for uid in it.state[KEY]:
		out.append(single(it, int(uid)))
	return out
