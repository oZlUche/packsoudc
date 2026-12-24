## ROLE-COLLECTOR-01 展示柜（[member ItemDef.bag_exhibit]）：碰到柜子的东西是展品。
## 展品照常占格、计重、能拖出来，但这一场不参战、不给也不受邻接、不凑套装、不决定信仰。
## 横跨柜子和别的包的也算展品（别借着压一半在柜外绕过停用）。
class_name Showcase
extends RefCounted


## [param board] 上所有展品的 uid → true。没有展示柜返回空
static func exhibits(board: ItemContainer) -> Dictionary:
	var out := {}
	var grid := board as GridInventory
	if grid == null:
		return out
	var cases := {}
	for bag in grid.bags():
		var b := bag as ItemInstance
		if b != null and b.def != null and b.def.bag_exhibit:
			cases[b.uid] = true
	if cases.is_empty():
		return out
	for raw in grid.items():
		var inst := raw as ItemInstance
		if inst == null or inst.def == null or grid.acts_as_bag(inst.def):
			continue
		for b in grid.bags_touching(inst.uid):
			if cases.has(b):
				out[inst.uid] = true
				break
	return out


## 这一件是不是这一场不参战的：展品、整件在护送夹袋里、悬在井口袋洞里（只看它碰到的包，逐件查用这个）
static func shown(board: ItemContainer, inst: ItemInstance) -> bool:
	var grid := board as GridInventory
	if grid == null or inst == null or inst.def == null or grid.acts_as_bag(inst.def) or not grid.has_item(inst.uid):
		return false
	if HaulRelief.held(grid, inst):     # BAG-PACK-03：护送夹袋里的也这样停用（不算展品，不进 [method exhibits]）
		return true
	if OddBags.hung(grid, inst):     # BAG-PACK-04：悬在井口袋洞里的
		return true
	for b in grid.bags_touching(inst.uid):
		var bag := grid.get_item(b)
		if bag != null and bag.def != null and bag.def.bag_exhibit:
			return true
	return false
