## MAP04-D（矿灯）：「指着的那格留空才亮」—— 指着的每一格（[ItemSide]，没转时朝上，跟着道具转）都得是棋盘上能放东西的空格（[method GridInventory.is_covered] 且没人占）。
## 指着棋盘外、或者包外的空地，都不算空着 —— 让出来的得是一格能用的位置，这才是代价。
## 熄着的在编译时不参战（[BattleCompiler]），像展示柜里的展品一样留在棋盘上
class_name ClearAbove
extends RefCounted


## 亮不亮。没有棋盘（图鉴、敌人基线）当亮着
static func lit(board: GridInventory, inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or not inst.def.needs_clear_above:
		return true
	if board == null or not board.has_item(inst.uid):
		return true
	return clear(board, inst)


## 要留空的那几格是不是都空着，不管这件要不要（灯钩的摆法条件也走这里）
static func clear(board: GridInventory, inst: ItemInstance) -> bool:
	for c in ItemSide.of(inst):
		if not board.is_covered(c) or board.cell_uid(c) != GridInventory.EMPTY_UID:
			return false
	return true


## 顺着指的方向往前数，连着空几格，加起来（灯钩）；碰到东西、包外或者边就停
static func depth(board: GridInventory, inst: ItemInstance) -> int:
	var n := 0
	var step := ItemSide.way(inst.def, inst.rotation)
	for start in ItemSide.of(inst):
		var c := start
		while board.is_covered(c) and board.cell_uid(c) == GridInventory.EMPTY_UID:
			n += 1
			c += step
	return n
