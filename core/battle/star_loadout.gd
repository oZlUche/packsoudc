## 独立试战用预览编号，避免影响正式物品序号。
extends RefCounted


static func compile_side(db: ItemDatabase, side: int, weapon: StringName,
		stone: bool, adjacent: bool, horizontal: bool) -> CombatantSpec:
	if db == null or side not in [0, 1] or weapon not in [&"shortsword", &"knife"]:
		return null
	var definition := db.get_def(weapon)
	if definition == null:
		return null
	var grid := GridInventory.new(Vector2i(6, 5), side + 1, false)
	var turns := 1 if horizontal else 0
	var blade := ItemInstance.create_preview(definition, turns, side * 10 + 1)
	if not grid.place(blade, Vector2i.ONE, turns):
		return null
	if stone:
		var buff := db.get_def(&"whetstone")
		if buff == null:
			return null
		var pos := Vector2i(0, 1) if adjacent else Vector2i(5, 3)
		if not grid.place(ItemInstance.create_preview(buff, 0, side * 10 + 2), pos):
			return null
	var spec := BattleCompiler.compile_board(grid, CombatantBaseline.with_hp(100.0))
	if spec == null:
		return null
	var item := spec.item_of(blade.uid)
	if item == null or not item.tags.has(&"weapon") or item.rules.is_empty():
		return null
	if item.stats == null or item.stats.total_of(BattleStats.DAMAGE) <= 0:
		return null
	return spec
