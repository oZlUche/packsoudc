## MAP04-D（矿灯）：「正上方留空才亮」—— 这件每一列最上面那格的正上方一格，都得是棋盘上能放东西的空格（[method GridInventory.is_covered] 且没人占）。
## 「上方」按屏幕算，不跟着物品转：转了朝向，量的还是屏幕上方那一排。
## 贴着棋盘上沿、或者头顶是包外的空地，都不算空着 —— 让出来的得是一格能用的位置，这才是代价。
## 熄着的在编译时不参战（[BattleCompiler]），像展示柜里的展品一样留在棋盘上
class_name ClearAbove
extends RefCounted


## 亮不亮。没有棋盘（图鉴、敌人基线）当亮着
static func lit(board: GridInventory, inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or not inst.def.needs_clear_above:
		return true
	if board == null or not board.has_item(inst.uid):
		return true
	for c in cells_above(inst):
		if not board.is_covered(c) or board.cell_uid(c) != GridInventory.EMPTY_UID:
			return false
	return true


## 要留空的那几格（棋盘坐标）：每一列最上面那格的上一格
static func cells_above(inst: ItemInstance) -> Array[Vector2i]:
	var top := {}
	for local in inst.cells():
		var c := inst.origin + local
		if not top.has(c.x) or c.y < int(top[c.x]):
			top[c.x] = c.y
	var out: Array[Vector2i] = []
	var xs := top.keys()
	xs.sort()
	for x in xs:
		out.append(Vector2i(int(x), int(top[x]) - 1))
	return out
