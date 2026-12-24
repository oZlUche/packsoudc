## AREA-03：井里的东西。没有光的那几层摆的是影子：形状一样，名字和模样都看不出来，上去以后才换回真的。
## 影子只活在内存里，不登记进 [ItemDatabase]
class_name WellThings
extends RefCounted

const SHADE := "well_shade_"


static func shade(def: ItemDef) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(SHADE + String(def.id))
	d.display_name = UiText.TEXT["well.shade"]["zh"]
	d.display_names = {"en": UiText.TEXT["well.shade"]["en"]}
	d.shape = ItemShape.new()
	d.shape.cells = def.shape.cells.duplicate()
	return d


static func is_shade(def: ItemDef) -> bool:
	return String(def.id).begins_with(SHADE)


## 到底是哪一件
static func real_id(def: ItemDef) -> StringName:
	return StringName(String(def.id).trim_prefix(SHADE))


## 每层摆哪几件：同一趟不重样，长宽都不超过 [member WellRule.item_side]
static func draw(rule: WellRule, items: ItemDatabase, exclude: Array[StringName], rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var pools := {}
	for level in rule.level_rarity.size():
		var row: Array[StringName] = []
		for i in rule.per_level:
			var rarity := rule.bottom_rarity if i == 0 and level == rule.level_rarity.size() - 1 else rule.level_rarity[level]
			if not pools.has(rarity):
				pools[rarity] = LanternRow.stockable(items, exclude, LanternRow.ANY, rarity, rarity).filter(func(d: ItemDef) -> bool: return _short(d, rule.item_side))
			var pool: Array = pools[rarity]
			if not pool.is_empty():
				row.append((pool.pop_at(rng.randi_range(0, pool.size() - 1)) as ItemDef).id)
		LanternRow.shuffle(row, rng)
		out.append(row)
	return out


static func _short(def: ItemDef, side: int) -> bool:
	return def.cells_rotated(0).all(func(c: Vector2i) -> bool: return c.x < side and c.y < side)


## 渗水的先后：从最下面一排起，一排里的先后看种子
static func soak_order(size: Vector2i, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(size.y - 1, -1, -1):
		var row: Array[Vector2i] = []
		for x in size.x:
			row.append(Vector2i(x, y))
		LanternRow.shuffle(row, rng)
		out.append_array(row)
	return out


static func pack(board: GridInventory) -> Array:
	return board.items().map(func(i: ItemInstance) -> Array: return [String(i.def.id), i.origin.x, i.origin.y, i.rotation])


static func unpack(size: Vector2i, rows: Array, items: ItemDatabase) -> GridInventory:
	var out := GridInventory.new(size, 0, false)
	for r: Array in rows:
		var inst := make(String(r[0]), items)
		if inst != null:
			out.place(inst, Vector2i(int(r[1]), int(r[2])), int(r[3]))
	return out


## [param key] 带着影子的前缀就摆影子
static func make(key: String, items: ItemDatabase) -> ItemInstance:
	var def := items.get_def(StringName(key.trim_prefix(SHADE)))
	if def == null:
		return null
	return ItemInstance.create(shade(def) if key.begins_with(SHADE) else def)
