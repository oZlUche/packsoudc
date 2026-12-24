## TECH-NEW-01【换柄】：在休息点把一件长条形的武器折短一格，伤害 −15%，下次休息能装回去；二级时折下来的那一格留作柄（1×1），
## 能装在另一件长条武器上，它伤害 +10%、长一格，下次休息能卸下来。
##
## 记在武器的 [code]state["handle"] = {"by": -1 折短 / 1 加长, "at": 哪一次休息}[/code]，形状装在它私有的定义上，
## 原来的定义留在 [constant META] 里；回营变回原样（[method drop]）。
## 这里只管武器和形状；休息点里怎么折、怎么装在 一局那边
class_name HandleShape
extends RefCounted

const KEY := "handle"
const META := &"spare_handle"
const ITEM := &"spare_handle"
const CUT := -1
const ADD := 1
const CUT_PCT := -15.0
const ADD_PCT := 10.0
const MIN_CELLS := 3


#region 哪些武器
static func plain(def: ItemDef) -> ItemDef:
	return def.get_meta(META) if def != null and def.has_meta(META) else def


static func by_of(inst: ItemInstance) -> int:
	return int((inst.state[KEY] as Dictionary)["by"]) if inst != null and inst.state.has(KEY) else 0


static func def_ok(def: ItemDef) -> bool:
	if def == null or def.is_bag or def.shape == null or not def.has_tag(&"weapon") or def.is_commission() or def.shape.cell_count() < MIN_CELLS:
		return false
	var size := def.shape.size_rotated(0)
	return mini(size.x, size.y) == 1


static func weapon_ok(inst: ItemInstance) -> bool:
	return inst != null and def_ok(plain(inst.def)) and not inst.is_pinned() and not inst.is_loan() and not inst.is_issued() and not inst.is_staked() \
		and not inst.state.has(BagTune.LINING_KEY) and not inst.state.has(Makeshift.KEY)
#endregion


#region 形状
## 改了长短的定义：从最后一格（柄那头）去掉或接上一格；贴着那一格的邻接标记跟着挪
static func _sized(def: ItemDef, by: int) -> ItemDef:
	var out := def.duplicate() as ItemDef
	var cells: Array[Vector2i] = def.shape.cells.duplicate()
	cells.sort()
	var step := Vector2i.RIGHT if def.shape.size_rotated(0).x > 1 else Vector2i.DOWN
	var tail: Vector2i = cells.back()
	var shape := ItemShape.new()
	if by == CUT:
		cells.pop_back()
	else:
		cells.append(tail + step)
	shape.cells = cells
	out.shape = shape
	if def.adjacency != null:
		out.adjacency = def.adjacency.duplicate() as AdjacencyProfile
		for field: String in ["grant_cells", "receive_cells", "load_cells"]:
			var moved: Array[Vector2i] = []
			for c: Vector2i in def.adjacency.get(field):
				var far := (c - tail).x * step.x + (c - tail).y * step.y     # 沿着武器量：柄那格是 0
				var to := c + step * by if (far >= 0 and by == CUT) or far > 0 else c
				if not cells.has(to) and not moved.has(to):
					moved.append(to)
			out.adjacency.set(field, moved)
	out.value = ItemValue.of(def)     # 长短不改价钱
	out.set_meta(META, def)
	return out


static func _dress(inst: ItemInstance, by: int, at: String) -> void:
	inst.def = _sized(plain(inst.def), by)
	inst.state[KEY] = {"by": by, "at": at}


## 变回原样
static func drop(inst: ItemInstance) -> void:
	if inst != null and inst.state.has(KEY):
		inst.state.erase(KEY)
		inst.def = plain(inst.def)


static func restore(inst: ItemInstance) -> void:
	if inst == null or not inst.state.has(KEY) or inst.def.has_meta(META):
		return
	var m: Variant = inst.state[KEY]
	if m is Dictionary and m.get("at") is String and int(m.get("by", 0)) in [CUT, ADD] and def_ok(inst.def):
		_dress(inst, int(m["by"]), m["at"])
	else:
		inst.state.erase(KEY)


static func apply(board: GridInventory, fighters: Array[int], stats: Dictionary) -> void:
	for uid in fighters:
		var by := by_of(board.get_item(uid))
		if by != 0:
			StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, CUT_PCT if by == CUT else ADD_PCT).apply_to(stats[uid], 1)
#endregion


static func tip_line(inst: ItemInstance) -> String:
	match by_of(inst):
		CUT:
			return UiText.t("handle.tip_cut")
		ADD:
			return UiText.t("handle.tip_add")
	return ""
