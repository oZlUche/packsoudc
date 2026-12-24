extends RefCounted

static func capture(spec: CombatantSpec, run: RunState) -> Dictionary:
	if spec == null or run == null or run.board == null or spec.board != run.board:
		return {}
	var est: Dictionary = StaminaEstimate.of(spec)
	var numbers: Dictionary = {
		"dps": float(spec.rough_dps()),
		"cost": float(est.get("cost", 0.0)),
		"regen": float(est.get("regen", 0.0)),
		"hp": float(spec.max_hp_int()),
		"weight": float(run.carry_weight()),
		"free": float(run.board.free_cell_count()),
	}
	var names: Dictionary = {}
	for it: ItemInstance in run.board.items():
		if it == null or it.def == null or it.uid <= 0:
			continue
		names[it.uid] = str(Names.of_item(it))
	var links: Array[Vector2i] = []
	var seen: Dictionary = {}
	for item: CompiledItem in spec.items:
		if item == null:
			continue
		var src: int = item.source_uid
		if not names.has(src):
			continue
		for dst: int in item.linked_uids + item.above:
			if dst == src or not names.has(dst):
				continue
			var edge: Vector2i = Vector2i(mini(src, dst), maxi(src, dst))
			if seen.has(edge):
				continue
			seen[edge] = true
			links.append(edge)
	links.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x < b.x or (a.x == b.x and a.y < b.y))
	return {"numbers": numbers, "names": names, "links": links}
