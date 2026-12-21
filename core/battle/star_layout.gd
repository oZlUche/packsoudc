## 试摆桌的实物子集。保留盘面空位，交给正式编译器判断方向与邻接。
extends RefCounted


static func compile_layout(db: ItemDatabase, size: Vector2i, entries: Array) -> CombatantSpec:
	if db == null or size not in [Vector2i(4, 2), Vector2i(3, 3), Vector2i(4, 4)]:
		return null
	var indexed := {}
	for entry in entries:
		if not entry is Dictionary or not entry.get("uid") is int:
			return null
		var uid: int = entry.uid
		if uid <= 0 or uid >= ItemInstance.PREVIEW_UID_BASE or indexed.has(uid):
			return null
		if not entry.get("origin") is Vector2i or not entry.get("turns") is int:
			return null
		if entry.turns < 0 or entry.turns > 3 or not entry.get("id") is StringName:
			return null
		if entry.id not in [&"shortsword", &"knife", &"whetstone"]:
			return null
		indexed[uid] = entry
	var ids := indexed.keys()
	ids.sort()
	var grid := GridInventory.new(size, 1, false)
	var weapons: Array[int] = []
	for uid in ids:
		var entry: Dictionary = indexed[uid]
		var definition := db.get_def(entry.id)
		if definition == null:
			return null
		var item := ItemInstance.create_preview(definition, entry.turns, uid)
		if not grid.place(item, entry.origin, entry.turns):
			return null
		if entry.id != &"whetstone":
			weapons.append(item.uid)
	if weapons.is_empty():
		return null
	var spec := BattleCompiler.compile_board(grid, CombatantBaseline.with_hp(100.0))
	if spec == null:
		return null
	for uid in weapons:
		var weapon := spec.item_of(uid)
		if weapon == null or not weapon.tags.has(&"weapon") or weapon.rules.is_empty():
			return null
		if weapon.stats == null or weapon.stats.total_of(BattleStats.DAMAGE) <= 0:
			return null
	return spec
