extends RefCounted

const BUNDLE_KEY := "bundle_members"
const MAX_BOOK_RANK := 2

const BASE_NAMES: Array[String] = [
	"单手武器",
	"小盾牌",
	"配件",
]

const ADVANCED_NAMES: Array[String] = [
	"双手武器",
	"远程武器",
	"护甲",
	"特殊装备",
]


static func known(seed_value: int, book_rank: int) -> Array[String]:
	var result: Array[String] = []
	for base_name: String in BASE_NAMES:
		result.append(base_name)
	var rank: int = clampi(book_rank, 0, MAX_BOOK_RANK)
	if rank <= 0:
		return result
	var pool: Array[String] = []
	for advanced_name: String in ADVANCED_NAMES:
		pool.append(advanced_name)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("%d:scavenger_blue" % seed_value)
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var left: String = pool[i]
		pool[i] = pool[j]
		pool[j] = left
	var extra_count: int = mini(rank * 2, pool.size())
	for i: int in range(extra_count):
		result.append(pool[i])
	return result


static func units(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if run == null or run.board == null:
		return out
	for item_var: Variant in run.board.items():
		if not (item_var is ItemInstance):
			continue
		var it: ItemInstance = item_var as ItemInstance
		if not _eligible(run, it):
			continue
		var piece_uids: Array[int] = _piece_uids(it)
		if piece_uids.is_empty():
			continue
		for piece_uid: int in piece_uids:
			if run._merchant_owns(piece_uid):
				continue
			out.append(_make_row(it, piece_uid, piece_uids))
	return out


static func valid(run: RunState, slots: Array) -> bool:
	if run == null or run.board == null:
		return false
	if slots.size() != 3:
		return false
	var seen_uids: Dictionary = {}
	var owner_counts: Dictionary = {}
	for slot_var: Variant in slots:
		if not (slot_var is Dictionary):
			return false
		var row: Dictionary = slot_var as Dictionary
		if not row.has("owner") or not row.has("uid") or not row.has("snapshot"):
			return false
		var owner_var: Variant = row.get("owner")
		if not (owner_var is ItemInstance):
			return false
		var owner: ItemInstance = owner_var as ItemInstance
		if owner == null or owner.def == null:
			return false
		var piece_uid: int = _uid_value(row.get("uid"))
		if piece_uid <= 0:
			return false
		if seen_uids.has(piece_uid):
			return false
		var snapshot_var: Variant = row.get("snapshot")
		if not (snapshot_var is Dictionary):
			return false
		var snapshot: Dictionary = snapshot_var as Dictionary
		if run.board.get_item(owner.uid) != owner:
			return false
		if not _is_legal_def(owner.def):
			return false
		if _blocked(run, owner):
			return false
		if run._merchant_owns(piece_uid):
			return false
		var current_uids: Array[int] = _piece_uids(owner)
		if current_uids.is_empty() or not current_uids.has(piece_uid):
			return false
		if not _snapshot_matches(owner, piece_uid, current_uids, snapshot):
			return false
		seen_uids[piece_uid] = true
		var owner_uid: int = owner.uid
		var count: int = int(owner_counts.get(owner_uid, 0)) + 1
		owner_counts[owner_uid] = count
		if count > current_uids.size():
			return false
		if count > owner.stack_count():
			return false
	return true


static func _eligible(run: RunState, it: ItemInstance) -> bool:
	if run == null or run.board == null or it == null or it.def == null:
		return false
	if run.board.get_item(it.uid) != it:
		return false
	if not _is_legal_def(it.def):
		return false
	if _blocked(run, it):
		return false
	return true


static func _is_legal_def(def: ItemDef) -> bool:
	if def == null:
		return false
	return (def.has_tag(&"material") or def.has_tag(&"component")) and not def.is_commission()


static func _blocked(run: RunState, it: ItemInstance) -> bool:
	if run == null or run.board == null or it == null or it.def == null:
		return true
	if run.board.is_locked(it.uid):
		return true
	if it.is_locked_by_player() or it.is_stone() or it.is_pinned():
		return true
	if it.is_benched() or it.is_issued() or it.is_loan() or run.issued_by_record(it):
		return true
	if run._merchant_owns(it.uid):
		return true
	return _is_bound(it)


static func _is_bound(it: ItemInstance) -> bool:
	if it == null or it.def == null:
		return false
	if bool(it.state.get("bound", false)) or bool(it.state.get("bound_to_player", false)):
		return true
	if bool(it.state.get("soul_bound", false)) or bool(it.state.get("bound_item", false)):
		return true
	if it.def.has_tag(&"bound") or it.def.has_tag(&"bind") or it.def.has_tag(&"soulbound"):
		return true
	return false


static func _uid_value(value: Variant) -> int:
	if value is int:
		var iv: int = int(value)
		if iv > 0:
			return iv
		return 0
	if value is float:
		var fv: float = float(value)
		if not is_finite(fv):
			return 0
		if fv <= 0.0 or fv != floor(fv):
			return 0
		if fv > 9007199254740991.0:
			return 0
		return int(fv)
	return 0


static func _piece_uids(it: ItemInstance) -> Array[int]:
	var out: Array[int] = []
	if it == null or it.def == null:
		return out
	var count: int = it.stack_count()
	if it.state.has(BUNDLE_KEY):
		var raw_members: Variant = it.state.get(BUNDLE_KEY)
		if not (raw_members is Array):
			return out
		var members: Array = raw_members as Array
		if members.is_empty() or members.size() != count - 1:
			return out
		if it.uid <= 0:
			return out
		var seen: Dictionary = {}
		seen[it.uid] = true
		out.append(it.uid)
		for member_var: Variant in members:
			var member_uid: int = _uid_value(member_var)
			if member_uid <= 0 or seen.has(member_uid):
				out.clear()
				return out
			seen[member_uid] = true
			out.append(member_uid)
		return out
	if count != 1 or it.uid <= 0:
		return out
	out.append(it.uid)
	return out


static func _make_row(it: ItemInstance, piece_uid: int, piece_uids: Array[int]) -> Dictionary:
	var snapshot: Dictionary = {}
	snapshot["owner_uid"] = it.uid
	snapshot["uid"] = piece_uid
	snapshot["def"] = it.def
	snapshot["def_id"] = String(it.def.id)
	snapshot["tags"] = it.def.tags.duplicate()
	snapshot["rarity"] = it.def.rarity
	snapshot["stackable"] = it.def.stackable
	snapshot["state"] = it.state.duplicate(true)
	snapshot["stack_count"] = it.stack_count()
	snapshot["pieces"] = piece_uids.duplicate()
	return {
		"owner": it,
		"uid": piece_uid,
		"snapshot": snapshot,
	}


static func _snapshot_matches(it: ItemInstance, piece_uid: int, current_uids: Array[int], snapshot: Dictionary) -> bool:
	if it == null or it.def == null:
		return false
	var snapshot_owner_uid: int = _uid_value(snapshot.get("owner_uid"))
	if snapshot_owner_uid <= 0 or snapshot_owner_uid != it.uid:
		return false
	var snapshot_piece_uid: int = _uid_value(snapshot.get("uid"))
	if snapshot_piece_uid <= 0 or snapshot_piece_uid != piece_uid:
		return false
	var def_var: Variant = snapshot.get("def")
	if not (def_var is ItemDef):
		return false
	if (def_var as ItemDef) != it.def:
		return false
	var def_id_var: Variant = snapshot.get("def_id")
	if String(def_id_var) != String(it.def.id):
		return false
	var state_var: Variant = snapshot.get("state")
	if not (state_var is Dictionary):
		return false
	var saved_state: Dictionary = state_var as Dictionary
	if saved_state != it.state:
		return false
	var stack_count_var: Variant = snapshot.get("stack_count")
	if not (stack_count_var is int or stack_count_var is float):
		return false
	if int(stack_count_var) != it.stack_count():
		return false
	var rarity_var: Variant = snapshot.get("rarity")
	if not (rarity_var is int or rarity_var is float):
		return false
	if int(rarity_var) != it.def.rarity:
		return false
	var stackable_var: Variant = snapshot.get("stackable")
	if not (stackable_var is bool):
		return false
	if bool(stackable_var) != it.def.stackable:
		return false
	var tags_var: Variant = snapshot.get("tags")
	if not (tags_var is Array):
		return false
	var saved_tags: Array = tags_var as Array
	if saved_tags.size() != it.def.tags.size():
		return false
	for i: int in range(saved_tags.size()):
		if str(saved_tags[i]) != str(it.def.tags[i]):
			return false
	var pieces_var: Variant = snapshot.get("pieces")
	if not (pieces_var is Array):
		return false
	var saved_pieces: Array = pieces_var as Array
	if saved_pieces.size() != current_uids.size():
		return false
	for i: int in range(saved_pieces.size()):
		var saved_piece: int = _uid_value(saved_pieces[i])
		if saved_piece <= 0 or saved_piece != current_uids[i]:
			return false
	return true
