## TECH-NEW-01【夹层】：出征前给一只有加成的包选一行当夹层。撤离失败时那一行里的东西照样带得回来，代价是这一趟这只包的加成全都不生效。
##
## 记号在包的 [code]state["bottom"] = {"cells": [[x, y], …], "lv"}[/code]（没转时的格子，包怎么转那一行跟着走），
## 包换上一份去掉加成的私有定义，原来的留在定义的 [constant META] 里。一次出征一只；回营、放回包架时拆掉。
## 二级：夹层里的东西不算重量（[method ItemWeight.of_in]）
class_name FalseBottom
extends RefCounted

const TECH := &"false_bottom"
const KEY := "bottom"
const META := &"false_bottom"
const MAX_LEVEL := 2


#region 哪只包、哪一行
## 有加成可丢的包才行：没有加成的包装夹层等于白拿
static func has_bonus(def: ItemDef) -> bool:
	return def != null and (not def.bag_mods.is_empty() or def.bag_amount_mult != 1.0 or def.bag_give_mult != 1.0 or def.bag_extra_uses != 0 \
		or def.bag_wear_free or def.bag_wear_save_chance > 0.0 or def.bag_value_mult != 1.0 or not def.bag_solo.is_empty() or def.bag_weight_mult != 1.0 \
		or String(def.haul.get("kind", "")) == "rack" or not def.pack.is_empty() or not def.effects.is_empty())


static func plain(def: ItemDef) -> ItemDef:
	return def.get_meta(META) if def != null and def.has_meta(META) else def


static func bag_ok(bag: ItemInstance) -> bool:
	return bag != null and has_bonus(plain(bag.def)) and OddBags.kind_of(plain(bag.def)) != OddBags.WELL and BagStrap.bag_ok(bag) and String(bag.def.haul.get("kind", "rack")) == "rack" and BagTune.kind_of(bag) == ""


## 照现在的朝向，从上往下每一行：没转时的格子
static func rows(bag: ItemInstance) -> Array:
	var out := []
	for y in bag.size().y:
		var row: Array[Vector2i] = []
		for c in bag.cells():
			if c.y == y:
				row.append(bag.def.shape.untransform_point(c, bag.rotation))
		if not row.is_empty():
			row.sort()
			out.append(row)
	return out


static func is_on(bag: ItemInstance) -> bool:
	return bag != null and bag.state.has(KEY)


static func level_of(bag: ItemInstance) -> int:
	return int((bag.state[KEY] as Dictionary)["lv"]) if is_on(bag) else 0


static func _marked(bag: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p: Array in (bag.state[KEY] as Dictionary)["cells"] if is_on(bag) else []:
		out.append(Vector2i(int(p[0]), int(p[1])))
	return out


## 夹层现在在棋盘的哪几格
static func cells_of(bag: ItemInstance) -> Dictionary:
	var out := {}
	for c in _marked(bag):
		out[bag.origin + bag.def.shape.transform_point(c, bag.rotation)] = true
	return out


static func bag_on(c: ItemContainer) -> ItemInstance:
	for inst: ItemInstance in c.items() if c != null else []:
		if is_on(inst):
			return inst
	return null
#endregion


#region 装上、拆掉
static func put(board: GridInventory, bag: ItemInstance, row: int, level: int) -> bool:
	if board == null or level <= 0 or not bag_ok(bag) or row < 0 or row >= rows(bag).size():
		return false
	var cells: Array = (rows(bag)[row] as Array).map(func(c: Vector2i) -> Array: return [c.x, c.y])
	for other: ItemInstance in board.items():
		drop(other)
	bag.state[KEY] = {"cells": cells, "lv": clampi(level, 1, MAX_LEVEL)}
	bag.def = _bare(bag.def)
	board.touch()
	return true


static func drop(bag: ItemInstance) -> void:
	if bag == null or not bag.state.has(KEY):
		return
	bag.state.erase(KEY)
	bag.def = plain(bag.def)


## 去掉加成的那一份
static func _bare(def: ItemDef) -> ItemDef:
	var out := def.duplicate() as ItemDef
	out.bag_mods = [] as Array[StatModifier]
	out.effects = [] as Array[Effect]
	out.bag_amount_mult = 1.0
	out.bag_give_mult = 1.0
	out.bag_extra_uses = 0
	out.bag_wear_free = false
	out.bag_wear_save_chance = 0.0
	out.bag_value_mult = 1.0
	out.bag_solo = {}
	out.bag_weight_mult = 1.0
	out.haul = {}
	out.pack = {}
	out.set_meta(META, def)
	return out


## 读档、出发摆进新棋盘：记号认得就把定义换上，不认就去掉
static func restore(inst: ItemInstance) -> void:
	if inst == null or not inst.state.has(KEY) or inst.def.has_meta(META):
		return
	var m: Variant = inst.state[KEY]
	var raw: Variant = m.get("cells") if m is Dictionary else null
	var cells := []
	for p: Variant in (raw if raw is Array else []):
		if p is Array and (p as Array).size() == 2 and inst.def.shape.cells.has(Vector2i(int(p[0]), int(p[1]))):
			cells.append([int(p[0]), int(p[1])])
	if cells.is_empty() or cells.size() != (raw as Array).size() or not has_bonus(inst.def):
		inst.state.erase(KEY)
		return
	inst.state[KEY] = {"cells": cells, "lv": clampi(int(m.get("lv", 1)), 1, MAX_LEVEL)}
	inst.def = _bare(inst.def)


## 悬浮窗上那一颗：再按一下换下一行，转一圈拆掉；这只包装不了、没研究 = null
static func action(board: GridInventory, bag: ItemInstance, level: int, after: Callable = Callable()) -> ItemActions.Action:
	if level <= 0 or not bag_ok(bag):
		return null
	var all := rows(bag)
	var now := -1
	for i in all.size():
		if is_on(bag) and (all[i] as Array).all(func(c: Vector2i) -> bool: return _marked(bag).has(c)):
			now = i
	var next := now + 1
	if is_on(bag) and now < 0:
		next = all.size()     # 装好以后转了向，那一行竖着：先拆
	var label := UiText.t("bottom.drop") if next >= all.size() else UiText.t("bottom.put") % (next + 1)
	var a := ItemActions.make(&"false_bottom", label, func():
		if next >= all.size():
			drop(bag)
			board.touch()
		else:
			put(board, bag, next, level)
		if after.is_valid():
			after.call())
	a.reason = UiText.t("bottom.tip")
	return a
#endregion


#region 里面有什么
## 任务要交的、只在本趟的、借来的、活物放进来不算
static func fits(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and not inst.def.is_bag and not inst.def.is_commission() and not inst.is_loan() and not inst.is_issued() \
		and not inst.is_pinned() and not inst.is_staked() and not inst.def.has_tag(&"pet")


## 整件都在夹层里的几件
static func inside(board: GridInventory) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var cells := cells_of(bag_on(board)) if board != null and bag_on(board) != null else {}
	if cells.is_empty():
		return out
	for inst: ItemInstance in board.items():
		if fits(inst) and _within(inst, cells):
			out.append(inst)
	return out


static func _within(inst: ItemInstance, cells: Dictionary) -> bool:
	return inst.cells().all(func(c: Vector2i) -> bool: return cells.has(inst.origin + c))


## 这一件在不在 [param board] 的夹层里；[param level] = 至少几级的夹层
static func holds(board: ItemContainer, inst: ItemInstance, level: int = 1) -> bool:
	var g := board as GridInventory
	if g == null or not g.requires_bag or inst == null or inst.def.is_bag:
		return false
	var bag := g.get_item(g.bag_at(inst.origin + inst.cells()[0]))
	return is_on(bag) and level_of(bag) >= level and fits(inst) and _within(inst, cells_of(bag))
#endregion
