## 【折起来】：一格宽、四格以上长的武器能对折（docs/plans/2026-12-25-weather-stagger-handle.md「折起来」）。
## 四格变 2×2，六格变 2×3（横着的长条往下折，变 3×2）；五格、七格折完缺一个角，格数不变。折着上战场，第一次出手晚 [constant LATE_SEC] 秒，别的都不变。
##
## 折没折看这一件的定义：折着的是私有副本，原来的定义留在 [constant META] 里。
## [code]state["half"][/code] 只给存读、摆法快照用（[method restore]、[method saved]）。
class_name WeaponFold
extends RefCounted

const KEY := "half"
const META := &"weapon_fold"
const MIN_LENGTH := 4
const LATE_SEC := 1.0
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


#region 哪些能折
static func is_folded(def: ItemDef) -> bool:
	return def != null and def.has_meta(META)


## 没折时的定义
static func plain(def: ItemDef) -> ItemDef:
	return def.get_meta(META) if is_folded(def) else def


static func def_ok(def: ItemDef) -> bool:
	if def == null or def.is_bag or def.shape == null or not def.has_tag(&"weapon") or def.is_commission():
		return false
	var size := def.shape.size_rotated(0)
	return mini(size.x, size.y) == 1 and maxi(size.x, size.y) >= MIN_LENGTH and def.shape.cell_count() == maxi(size.x, size.y)


## 本来就横着写的长条（顶门杠、挑担）。折的时候当竖的算，算完再横回来
static func lies_flat(def: ItemDef) -> bool:
	return plain(def).shape.size_rotated(0).y == 1


## 形状已经被别的规则改过的不折：改过长短的、拼出来的。镜子只翻得了折着的（直的一条左右一样），翻过的照样能展开，再折还是翻着的
static func can(inst: ItemInstance) -> bool:
	return inst != null and def_ok(plain(inst.def)) and not inst.state.has(HandleShape.KEY) and not Makeshift.is_product(inst)
#endregion


#region 形状
## 竖着量第 [param t] 格、离武器 [param side] 列的一格，折完在哪。前一半不动，后一半绕着折的地方转半圈，贴到右边
static func _bend(side: int, t: int, half: int) -> Vector2i:
	return Vector2i(side, t) if t < half else Vector2i(1 - side, 2 * half - 1 - t)


static func half_of(def: ItemDef) -> int:
	@warning_ignore("integer_division")
	return (plain(def).shape.cell_count() + 1) / 2


static func folded_def(def: ItemDef) -> ItemDef:
	if is_folded(def) or not def_ok(def):
		return def
	var out := def.duplicate() as ItemDef
	var off := ItemShape.min_of(def.shape.cells)
	var half := half_of(def)
	var flat := lies_flat(def)
	var cells: Array[Vector2i] = []
	for i in def.shape.cell_count():
		cells.append(_bend(0, i, half))
	out.shape = ItemShape.new()
	out.shape.cells = _swapped(cells, flat)
	if def.adjacency != null:
		out.adjacency = def.adjacency.duplicate() as AdjacencyProfile
		for field: String in ["grant_cells", "receive_cells", "load_cells"]:
			out.adjacency.set(field, _swapped(_marks(_swapped(def.adjacency.get(field), flat), Vector2i(off.y, off.x) if flat else off, cells, half), flat))
	out.set_meta(META, def)
	return out


## 横竖对调
static func _swapped(from: Array[Vector2i], flat: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in from:
		out.append(Vector2i(c.y, c.x) if flat else c)
	return out


## 邻接标记跟着自己那半截走；被另一半压住的挪到外侧，两个挤到一格的找最近的空边，四周都满了就少一个
static func _marks(from: Array[Vector2i], off: Vector2i, cells: Array[Vector2i], half: int) -> Array[Vector2i]:
	var rim: Array[Vector2i] = []
	for c in cells:
		for d in DIRS:
			if not cells.has(c + d) and not rim.has(c + d):
				rim.append(c + d)
	var out: Array[Vector2i] = []
	for m in from:
		var p := m - off
		var to := _bend(p.x, p.y, half)
		if cells.has(to):
			to.x = 2 if p.y < half else -1
		if out.has(to):
			var open := rim.filter(func(c: Vector2i) -> bool: return not out.has(c))
			if open.is_empty():
				continue
			open.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return [a.distance_squared_to(to), a] < [b.distance_squared_to(to), b])
			to = open[0]
		out.append(to)
	return out
#endregion


#region 折和展开
## 换形状。只动这一件，不管它在哪块盘上 —— 在盘上的走 [method turn_in_place]，或者先拿下来
static func turn(inst: ItemInstance, on: bool) -> void:
	if inst == null or (on and not can(inst)):
		return
	inst.def = _turned(inst, on)
	if on:
		inst.state[KEY] = true
	else:
		inst.state.erase(KEY)


static func _turned(inst: ItemInstance, on: bool) -> ItemDef:
	if not on:
		return plain(inst.def)
	var out := folded_def(inst.def)
	return Relics.turned_def(out, true) if inst.state.has(Relics.FLIP_KEY) and not Relics.is_flipped(out) else out


## 在原地换：新样子要压着原来占的格，越靠近原来的位置越先。放不下返回 false，什么都不动
static func turn_in_place(box: GridInventory, inst: ItemInstance, on: bool) -> bool:
	if box == null or inst == null or box.get_item(inst.uid) != inst or box.is_locked(inst.uid) or is_folded(inst.def) == on or (on and not can(inst)):
		return false
	if BoardStack.in_stack(box, inst.uid):
		return false     # 叠着的先拿到手上
	var to := _turned(inst, on)
	var at: Variant = _spot(box, inst, to)
	if at == null:
		return false
	var order := box.order_snapshot()
	var home := inst.container_id
	var was := inst.origin
	box.begin_batch()
	box.remove(inst.uid)
	inst.container_id = home     # 原地换样子，不算重新放进来
	turn(inst, on)
	if not box.place(inst, at, inst.rotation):
		push_error("WeaponFold: %s 问过放得下，却没放下" % inst.def.id)
		turn(inst, not on)     # 变回去放回原处，不能丢
		box.place(inst, was, inst.rotation)
	box.restore_order(order)
	box.end_batch()
	return true


static func _spot(box: GridInventory, inst: ItemInstance, to: ItemDef) -> Variant:
	var mine := {}
	for c in inst.cells():
		mine[inst.origin + c] = true
	var tries: Array[Vector2i] = []
	var size := to.shape.size_rotated(inst.rotation)
	for cell: Vector2i in mine:
		for y in size.y:
			for x in size.x:
				var at := cell - Vector2i(x, y)
				if not tries.has(at):
					tries.append(at)
	tries.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return [a.distance_squared_to(inst.origin), a] < [b.distance_squared_to(inst.origin), b])
	for at in tries:
		if to.cells_rotated(inst.rotation).any(func(c: Vector2i) -> bool: return mine.has(at + c)) and box.can_place_def(to, at, inst.rotation, inst.uid) \
				and (box.vow == null or box.vow.may_place(box, inst, at, inst.rotation)):     # 守着规矩的，换样子也不能挪地方
			return at
	return null
#endregion


#region 存读
static func restore(inst: ItemInstance) -> void:
	if inst == null or not inst.state.has(KEY) or is_folded(inst.def):
		return
	inst.state.erase(KEY)
	turn(inst, true)


## 要存的状态：记号照现在的形状写（定义换过、照定义另造的那几件，记号可能没跟上）
static func saved(inst: ItemInstance) -> Dictionary:
	var out := inst.state.duplicate(true)
	if is_folded(inst.def):
		out[KEY] = true
	else:
		out.erase(KEY)
	return out
#endregion


## 折着上战场的，第一次出手往后挪。开战那一刺也是出手，一样往后挪；开战时挂状态的不是，照旧
static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	for inst: ItemInstance in board.items():
		var it := spec.item_of(inst.uid) if is_folded(inst.def) else null
		if it == null or it.stopped:
			continue
		it.late += StatMath.from_float(LATE_SEC)
		for i in it.rules.size():
			if _opens(it.rules[i]):
				var rule := it.rules[i].duplicate() as AbilityRule     # 规则是定义共用的，改之前先抄一份
				rule.trigger = OnSchedule.new()
				var once := OnceLater.new()
				once.seconds = LATE_SEC
				rule.cadence = once
				it.rules[i] = rule


static func _opens(rule: AbilityRule) -> bool:
	return rule != null and rule.trigger is OnBattleStart and rule.effects.any(func(e: CombatEffect) -> bool: return e is DealDamage)
