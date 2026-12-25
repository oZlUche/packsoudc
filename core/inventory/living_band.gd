## MAP06-E 活根环：每打赢一场，往旁边一个空格长一格，最多 [constant MAX_CELLS] 格；占一格加一份定义里写的数值。
## 四周（同一只包里）没有空格就不长。撤离回基地缩回一格（[method shrink]）。
##
## 占的格子记在实例的 `band_cells`（没转时的坐标，最小处为 0），形状和数值只改这一件的私有定义：重量、价值照一格时写死。
## 什么时候长由 [GrowthModule] 管，读档还原走 [method restore]
class_name LivingBand
extends RefCounted

const ID := &"living_band"
const KEY := "band_cells"
const MAX_CELLS := 6
const FLAT := &"flat_def"


static func held(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.id == ID


## 占几格
static func count(inst: ItemInstance) -> int:
	return inst.def.cell_count() if held(inst) else 0


## 能长过去的格子（棋盘坐标）：挨着它、空着、和它在同一只包里、那只包收它
static func room(board: GridInventory, inst: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if board == null or not held(inst) or not board.has_item(inst.uid) or count(inst) >= MAX_CELLS:
		return out
	var own := {}
	for c in inst.cells():
		own[inst.origin + c] = true
	for at: Vector2i in own:
		for d: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var to := at + d
			if own.has(to) or out.has(to) or board.cell_uid(to) != GridInventory.EMPTY_UID or board.bag_at(to) != board.bag_at(at):
				continue
			var next := _with(inst, to)
			if board.can_place_def(next["def"], next["origin"], inst.rotation, inst.uid) and BoardStack.stays(board, inst, next["def"], next["origin"], inst.rotation):
				out.append(to)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	return out


## 长一格。往哪格长只看 [param p_seed]、这一件和现在几格：读档重来长在同一处。长了返回 true
static func grow(board: GridInventory, inst: ItemInstance, p_seed: int) -> bool:
	var cells := room(board, inst)
	if cells.is_empty():
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([p_seed, inst.uid, "band", count(inst)])
	var next := _with(inst, cells[rng.randi_range(0, cells.size() - 1)])
	var order := board.order_snapshot()
	var home := inst.container_id
	board.begin_batch()
	board.remove(inst.uid)
	inst.container_id = home     # 原地长大，不算重新放进来
	inst.def = next["def"]
	inst.state[KEY] = _raw((next["def"] as ItemDef).shape.cells)
	inst.state.erase(BoardVow.SPOT_KEY)     # 自己长的，不是玩家挪的
	board.place(inst, next["origin"], inst.rotation)
	board.restore_order(order)
	board.end_batch()
	return true


## 回基地：缩回一格
static func shrink(inst: ItemInstance) -> void:
	if not held(inst) or not inst.state.has(KEY):
		return
	inst.state.erase(KEY)
	inst.def = _flat(inst.def)
	inst.rotation = 0


## 读档：照记下的格子还原。读不懂的当没长过
static func restore(inst: ItemInstance) -> void:
	if not held(inst) or not inst.state.has(KEY):
		return
	var cells: Array[Vector2i] = []
	var raw: Variant = inst.state[KEY]
	for v: Variant in (raw if raw is Array else []):
		if v is Array and (v as Array).size() == 2:
			var c := Vector2i(int(v[0]), int(v[1]))
			if not cells.has(c):
				cells.append(c)
	if cells.is_empty() or cells.size() > MAX_CELLS:
		inst.state.erase(KEY)
		return
	inst.state[KEY] = _raw(cells)
	inst.def = _sized(_flat(inst.def), cells)


## 多占棋盘上 [param to] 这一格之后的定义和原点（旧格子都留在原处）
static func _with(inst: ItemInstance, to: Vector2i) -> Dictionary:
	var was := inst.def.shape
	var cells: Array[Vector2i] = was.cells.duplicate()
	var fresh := was.untransform_point(to - inst.origin, inst.rotation)
	cells.append(fresh)
	var least := fresh
	for c in cells:
		least = least.min(c)
	for i in cells.size():
		cells[i] -= least
	var def := _sized(_flat(inst.def), cells)
	return {"def": def, "origin": to - def.shape.transform_point(fresh - least, inst.rotation)}


static func _sized(flat: ItemDef, cells: Array[Vector2i]) -> ItemDef:
	var out := flat.duplicate() as ItemDef
	var shape := ItemShape.new()
	shape.cells = cells
	out.shape = shape
	out.weight = ItemWeight.of(flat)
	out.value = ItemValue.of(flat)
	if flat.combat != null:
		var combat := flat.combat.duplicate() as CombatProfile
		var stats := {}
		for k in flat.combat.base_stats:
			stats[k] = flat.combat.base_stats[k] * cells.size()
		combat.base_stats = stats
		out.combat = combat
	out.set_meta(FLAT, flat)
	return out


static func _flat(def: ItemDef) -> ItemDef:
	return def.get_meta(FLAT) as ItemDef if def.has_meta(FLAT) else def


static func _raw(cells: Array[Vector2i]) -> Array:
	return cells.map(func(c: Vector2i) -> Array: return [c.x, c.y])
