extends RefCounted

static func match_slots(slots: Array, catalog: Dictionary, allow_same: bool) -> Array[int]:
	var empty_result: Array[int] = []
	if slots.size() == 0:
		return empty_result
	var slot_count: int = slots.size()
	var slot_uids: Array[int] = []
	var slot_kinds: Array[StringName] = []
	slot_uids.resize(slot_count)
	slot_kinds.resize(slot_count)
	var seen_uids: Dictionary = {}
	for i: int in range(slot_count):
		var slot_value: Variant = slots[i]
		if typeof(slot_value) != TYPE_DICTIONARY:
			return empty_result
		var slot: Dictionary = slot_value as Dictionary
		if not slot.has("uid") or not slot.has("kind"):
			return empty_result
		var uid_value: Variant = slot["uid"]
		var kind_value: Variant = slot["kind"]
		if typeof(uid_value) != TYPE_INT or typeof(kind_value) != TYPE_STRING_NAME:
			return empty_result
		var uid: int = uid_value as int
		var kind: StringName = kind_value as StringName
		if uid <= 0 or kind.is_empty():
			return empty_result
		if seen_uids.has(uid):
			return empty_result
		seen_uids[uid] = true
		slot_uids[i] = uid
		slot_kinds[i] = kind
	var catalog_kinds: Dictionary = {}
	var sorted_uids: Array[int] = []
	var catalog_keys: Array = catalog.keys()
	for i: int in range(catalog_keys.size()):
		var key_value: Variant = catalog_keys[i]
		if typeof(key_value) != TYPE_INT:
			return empty_result
		var key: int = key_value as int
		if key <= 0:
			return empty_result
		var val_value: Variant = catalog[key]
		if typeof(val_value) != TYPE_STRING_NAME:
			return empty_result
		var val: StringName = val_value as StringName
		if val.is_empty():
			return empty_result
		if catalog_kinds.has(key):
			return empty_result
		catalog_kinds[key] = val
		sorted_uids.append(key)
	sorted_uids.sort()
	var assignments: Array[int] = []
	assignments.resize(slot_count)
	for i: int in range(slot_count):
		assignments[i] = -1
	var used_uids: Dictionary = {}
	for i: int in range(slot_count):
		var uid: int = slot_uids[i]
		var kind: StringName = slot_kinds[i]
		if catalog_kinds.has(uid):
			var catalog_kind: StringName = catalog_kinds[uid] as StringName
			if catalog_kind == kind:
				assignments[i] = uid
				used_uids[uid] = true
	if not allow_same:
		for i: int in range(slot_count):
			if assignments[i] == -1:
				return empty_result
		var exact_result: Array[int] = []
		exact_result.resize(slot_count)
		for i: int in range(slot_count):
			exact_result[i] = assignments[i]
		return exact_result
	for i: int in range(slot_count):
		if assignments[i] == -1:
			var kind: StringName = slot_kinds[i]
			var found: bool = false
			for candidate: int in sorted_uids:
				if used_uids.has(candidate):
					continue
				var candidate_kind: StringName = catalog_kinds[candidate] as StringName
				if candidate_kind == kind:
					assignments[i] = candidate
					used_uids[candidate] = true
					found = true
					break
			if not found:
				return empty_result
	var final_result: Array[int] = []
	final_result.resize(slot_count)
	for i: int in range(slot_count):
		final_result[i] = assignments[i]
	return final_result
