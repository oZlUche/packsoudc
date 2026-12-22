extends RefCounted

const BUNDLE_KEY := "bundle_members"
const Rules = preload("res://core/run/role_rules.gd")


static func accepts(def: ItemDef) -> bool:
	if def == null:
		return false
	if def.stackable or def.is_unique() or def.is_ticket() or def.is_commission():
		return false
	if not def.has_tag(&"material") or def.has_tag(&"component"):
		return false
	for tag in [&"food", &"ingredient", &"protected", &"temporary", &"non_consumable", &"unconsumable"]:
		if def.has_tag(tag):
			return false
	return true


static func compile(run: RunState, spec: CombatantSpec) -> void:
	if spec == null:
		return
	var launcher := {}
	if run != null and run.board != null and int(Rules.rank(run, "launcher")) > 0:
		var mode := "normal"
		if int(Rules.rank(run, "guard")) > 0:
			mode = "guard"
		elif int(Rules.rank(run, "salvo")) > 0:
			mode = "salvo"
		var pressure := clampi(int(Rules.rank(run, "pressure")), 0, 3)
		var ammo: Array = []
		var bag := _launcher_bag(run.board)
		if bag != null:
			var rows: Array[Dictionary] = []
			for value in run.board.items():
				if not (value is ItemInstance):
					continue
				var it := value as ItemInstance
				if it.def == null or not accepts(it.def):
					continue
				if not _in_bag(run.board, it, bag) or _blocked(run, it):
					continue
				var cells := it.cells()
				if cells.is_empty():
					continue
				var units := _units(it)
				if units.is_empty():
					continue
				var damage := _damage(it, pressure)
				if damage <= 0:
					continue
				var key := Vector2i(1 << 30, 1 << 30)
				for cell: Vector2i in cells:
					var global_cell: Vector2i = it.origin + cell
					if global_cell.y < key.y or (global_cell.y == key.y and global_cell.x < key.x):
						key = global_cell
				rows.append({"it": it, "key": key, "units": units, "damage": damage, "uid": it.uid})
			for i in range(1, rows.size()):
				var current: Dictionary = rows[i]
				var j := i - 1
				while j >= 0 and _row_before(current, rows[j]):
					rows[j + 1] = rows[j]
					j -= 1
				rows[j + 1] = current
			for row in rows:
				ammo.append({"uid": int(row["uid"]), "units": row["units"], "damage": int(row["damage"])})
		launcher = {"mode": mode, "ammo": ammo}
	_store_launcher(spec, launcher)


static func settle(run: RunState, spec: CombatantSpec, fired: Array[int]) -> bool:
	if fired.is_empty():
		return true
	if run == null or run.board == null or spec == null:
		return false
	var data := _load_launcher(spec)
	if data.is_empty():
		return false
	var mode := String(data.get("mode", ""))
	if mode != "normal" and mode != "salvo" and mode != "guard":
		return false
	var ammo_value = data.get("ammo", [])
	if not (ammo_value is Array):
		return false
	var ammo: Array = ammo_value
	var normalized: Array[Dictionary] = []
	var uid_entry: Dictionary = {}
	for value in ammo:
		if not (value is Dictionary):
			return false
		var entry := value as Dictionary
		var units_value = entry.get("units", [])
		if not (units_value is Array):
			return false
		var source_units: Array = units_value
		if source_units.is_empty():
			return false
		var main_uid := int(entry.get("uid", 0))
		if main_uid <= 0:
			return false
		var units: Array[int] = []
		for raw in source_units:
			var uid := int(raw)
			if uid <= 0 or uid_entry.has(uid):
				return false
			uid_entry[uid] = normalized.size()
			units.append(uid)
		if units[units.size() - 1] != main_uid:
			return false
		normalized.append({"uid": main_uid, "units": units})
	var schedule: Array[int] = []
	if mode == "salvo":
		var rounds := 0
		for entry in normalized:
			rounds = maxi(rounds, (entry["units"] as Array).size())
		for round_index in rounds:
			for entry in normalized:
				var units: Array = entry["units"]
				if round_index < units.size():
					schedule.append(int(units[round_index]))
	else:
		for entry in normalized:
			for raw in (entry["units"] as Array):
				schedule.append(int(raw))
	if fired.size() > schedule.size():
		return false
	for i in fired.size():
		if fired[i] != schedule[i]:
			return false
	var counts: Array[int] = []
	counts.resize(normalized.size())
	counts.fill(0)
	for i in fired.size():
		var entry_index := int(uid_entry[fired[i]])
		counts[entry_index] += 1
	var board = run.board
	var by_uid: Dictionary = {}
	for value in board.items():
		if value is ItemInstance:
			var board_item := value as ItemInstance
			by_uid[board_item.uid] = board_item
	var plans: Array[Dictionary] = []
	for entry_index in normalized.size():
		var take := counts[entry_index]
		if take <= 0:
			continue
		var entry: Dictionary = normalized[entry_index]
		var units: Array = entry["units"]
		var main_uid := int(entry["uid"])
		if take > units.size():
			return false
		var found = by_uid.get(main_uid)
		if not (found is ItemInstance):
			return false
		var it := found as ItemInstance
		var raw_members = it.state.get(BUNDLE_KEY, [])
		if not (raw_members is Array):
			return false
		var current_members: Array = raw_members
		var expected_size := units.size() - 1
		if current_members.size() != expected_size or it.stack_count() != expected_size + 1:
			return false
		var expected: Array[int] = []
		for i in expected_size:
			var expected_uid := int(units[i])
			if int(current_members[i]) != expected_uid:
				return false
			expected.append(expected_uid)
		plans.append({"it": it, "take": take, "expected": expected, "full": take == units.size(), "main_uid": main_uid})
	board.begin_batch()
	for plan in plans:
		if bool(plan["full"]):
			board.remove(int(plan["main_uid"]))
		else:
			var expected: Array = plan["expected"]
			var remaining: Array[int] = []
			for i in range(int(plan["take"]), expected.size()):
				remaining.append(int(expected[i]))
			_set_members(plan["it"] as ItemInstance, remaining)
	board.touch()
	board.end_batch()
	return true


static func _launcher_bag(board) -> ItemInstance:
	for value in board.bags():
		if value is ItemInstance:
			var it := value as ItemInstance
			if it.def != null and it.def.id == &"scrap_launcher":
				return it
	for value in board.items():
		if value is ItemInstance:
			var it := value as ItemInstance
			if it.def != null and it.def.id == &"scrap_launcher":
				return it
	return null


static func _in_bag(board, it: ItemInstance, bag: ItemInstance) -> bool:
	if board == null or it == null or bag == null or bag.uid <= 0:
		return false
	return board.bag_of(it.uid) == bag.uid


static func _blocked(run: RunState, it: ItemInstance) -> bool:
	if it.is_pinned() or it.is_locked_by_player() or it.is_stone() or it.is_benched():
		return true
	return run != null and run._merchant_owns(it.uid)


static func _units(it: ItemInstance) -> Array[int]:
	var units: Array[int] = []
	var raw = it.state.get(BUNDLE_KEY, [])
	if not (raw is Array):
		return units
	var members: Array = raw
	if it.stack_count() != members.size() + 1:
		return []
	var seen: Dictionary = {}
	for value in members:
		var uid := int(value)
		if uid <= 0 or uid == it.uid or seen.has(uid):
			return []
		seen[uid] = true
		units.append(uid)
	if it.uid <= 0 or seen.has(it.uid):
		return []
	units.append(it.uid)
	return units


static func _damage(it: ItemInstance, pressure: int) -> int:
	var cell_count := it.cells().size()
	if cell_count <= 0:
		return 0
	var rarity := maxi(0, it.rarity())
	var base_damage := 2 * cell_count * (4 + rarity)
	var percent := 100 + 15 * clampi(pressure, 0, 3)
	return floori(float(base_damage * percent * StatMath.ONE) / 100.0)


static func _row_before(a: Dictionary, b: Dictionary) -> bool:
	var ka: Vector2i = a["key"]
	var kb: Vector2i = b["key"]
	if ka.y != kb.y:
		return ka.y < kb.y
	if ka.x != kb.x:
		return ka.x < kb.x
	return int(a["uid"]) < int(b["uid"])


static func _set_members(it: ItemInstance, members: Array[int]) -> void:
	if members.is_empty():
		it.state.erase(BUNDLE_KEY)
	else:
		var stored: Array = []
		for uid in members:
			stored.append(uid)
		it.state[BUNDLE_KEY] = stored
	it.set_stack(members.size() + 1)


static func _store_launcher(spec: CombatantSpec, data: Dictionary) -> void:
	spec.launcher = data


static func _load_launcher(spec: CombatantSpec) -> Dictionary:
	return spec.launcher
