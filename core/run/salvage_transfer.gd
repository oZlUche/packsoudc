extends RefCounted


static func preview(source: ItemInstance, target: ItemInstance, db: ItemDatabase, products: Array, rank: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if source == null or target == null or db == null:
		return out
	if source == target:
		return out
	var source_def: ItemDef = source.def
	var target_def: ItemDef = target.def
	if source_def == null or target_def == null:
		return out
	if source_def.is_bag or target_def.is_bag:
		return out
	var source_has: bool = source.state.has(ItemAffixes.KEY)
	var source_data: Dictionary = ItemAffixes.of(source)
	if not source_has or source_data.is_empty():
		return out
	if not ItemAffixes.malformed(source_data).is_empty():
		return out
	var source_problems: Array[String] = ItemAffixes.problems(source_def, source_data, db)
	if not source_problems.is_empty():
		return out
	var target_has: bool = target.state.has(ItemAffixes.KEY)
	var target_data: Dictionary = ItemAffixes.of(target)
	if target_has:
		if target_data.is_empty():
			return out
		if not ItemAffixes.malformed(target_data).is_empty():
			return out
		var target_problems: Array[String] = ItemAffixes.problems(target_def, target_data, db)
		if not target_problems.is_empty():
			return out
	var source_rolls_raw: Variant = source_data.get("rolls", [])
	if not (source_rolls_raw is Array):
		return out
	var source_rolls: Array = source_rolls_raw as Array
	var target_rolls: Array = []
	var target_base: Dictionary = {}
	if target_has:
		target_base = target_data.duplicate(true)
		var target_rolls_raw: Variant = target_base.get("rolls", [])
		if not (target_rolls_raw is Array):
			return out
		target_rolls = target_rolls_raw as Array
	else:
		target_base = {"v": ItemAffixes.RULES_VERSION, "rolls": []}
	var parts: Array = _parts(products, db)
	var chance: int = 0
	if not parts.is_empty():
		chance = clampi(rank, 0, 3) * 25
	var source_count: int = source_rolls.size()
	var target_count: int = target_rolls.size()
	for source_index in range(source_count):
		var source_raw: Variant = source_rolls[source_index]
		if not (source_raw is Dictionary):
			continue
		var source_roll: Dictionary = source_raw as Dictionary
		var source_id_text: String = String(source_roll.get("id", ""))
		var source_id: StringName = StringName(source_id_text)
		if not _is_ordinary_numeric(source_id):
			continue
		var source_value: int = int(source_roll.get("value", 0))
		var moving_roll: Dictionary = {"id": source_id_text, "value": source_value}
		for target_index in range(target_count + 1):
			var is_new: bool = target_index == target_count
			if not is_new:
				var old_raw: Variant = target_rolls[target_index]
				if not (old_raw is Dictionary):
					continue
				var old_roll: Dictionary = old_raw as Dictionary
				var old_id: StringName = StringName(String(old_roll.get("id", "")))
				if not _is_ordinary_numeric(old_id):
					continue
			var final_rolls: Array = []
			for k in range(target_count):
				if k == target_index:
					final_rolls.append(moving_roll.duplicate(true))
				else:
					var existing_raw: Variant = target_rolls[k]
					if existing_raw is Dictionary:
						final_rolls.append((existing_raw as Dictionary).duplicate(true))
					else:
						final_rolls.append(existing_raw)
			if is_new:
				final_rolls.append(moving_roll.duplicate(true))
			var candidate_data: Dictionary = target_base.duplicate(true)
			candidate_data["rolls"] = final_rolls
			var why: Array[String] = ItemAffixes.problems(target_def, candidate_data, db)
			if not why.is_empty():
				continue
			var covered: Dictionary = {}
			if not is_new:
				var covered_raw: Variant = target_rolls[target_index]
				if covered_raw is Dictionary:
					var covered_roll: Dictionary = covered_raw as Dictionary
					covered = _roll_view(String(covered_roll.get("id", "")), int(covered_roll.get("value", 0)))
			var entry: Dictionary = {
				"source_index": source_index,
				"target_index": target_index,
				"gain": _roll_view(source_id_text, source_value),
				"covered": covered,
				"chance": chance,
				"parts": parts.duplicate()
			}
			out.append(entry)
	return out


static func _parts(products: Array, db: ItemDatabase) -> Array:
	var out: Array = []
	for i in range(products.size()):
		var raw: Variant = products[i]
		if raw == null:
			continue
		var id_text: String = String(raw)
		if id_text.is_empty():
			continue
		var def: ItemDef = db.get_def(StringName(id_text))
		if def != null and _is_pure_component(def):
			out.append(raw)
	return out


static func _is_ordinary_numeric(id: StringName) -> bool:
	return id == ItemAffixes.FLAT or id == ItemAffixes.PCT


static func _roll_view(id_text: String, value: int) -> Dictionary:
	return {
		"id": id_text,
		"value": value,
		"text": "%s +%d" % [id_text, value]
	}


static func _is_pure_component(def: ItemDef) -> bool:
	if def == null:
		return false
	if def.has_method("is_pure_component"):
		var direct: Variant = def.call("is_pure_component")
		if direct is bool:
			return bool(direct)
	var kind: String = _kind_of(def)
	var component: bool = _has_tag(def, &"component") or _marker(def, &"component") or kind.contains("component")
	var material: bool = _has_tag(def, &"material") or _marker(def, &"material") or kind.contains("material")
	return component and not material


static func _kind_of(def: ItemDef) -> String:
	var keys: Array[StringName] = [&"kind", &"type", &"category", &"item_type"]
	for i in range(keys.size()):
		var raw: Variant = def.get(keys[i])
		if raw is String or raw is StringName:
			return String(raw).to_lower()
	return ""


static func _has_tag(def: ItemDef, tag: StringName) -> bool:
	if def == null:
		return false
	if def.has_method("has_tag"):
		var one: Variant = def.call("has_tag", tag)
		if one is bool and bool(one):
			return true
	if def.has_method("has_any_tag"):
		var wanted: Array[StringName] = [tag]
		var any: Variant = def.call("has_any_tag", wanted)
		if any is bool and bool(any):
			return true
	var tags_raw: Variant = def.get("tags")
	if tags_raw is Array:
		var tags: Array = tags_raw as Array
		for i in range(tags.size()):
			if StringName(String(tags[i])) == tag:
				return true
	return false


static func _marker(def: ItemDef, key: StringName) -> bool:
	if def == null:
		return false
	var direct_key: StringName = StringName("is_%s" % String(key))
	var direct: Variant = def.get(direct_key)
	if direct is bool:
		return bool(direct)
	if direct is int:
		return int(direct) != 0
	var prop: Variant = def.get(key)
	if prop is bool:
		return bool(prop)
	if prop is int:
		return int(prop) != 0
	if prop is String or prop is StringName:
		var prop_text: String = String(prop).to_lower()
		if prop_text == String(key).to_lower() or prop_text == "true" or prop_text == "1" or prop_text == "yes":
			return true
	var method_name: String = "is_%s" % String(key)
	if def.has_method(method_name):
		var called: Variant = def.call(method_name)
		if called is bool:
			return bool(called)
		if called is int:
			return int(called) != 0
	return false
