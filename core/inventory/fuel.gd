## MAP05 冰封渡口：什么能给手炉当燃料，以及「头顶放着能烧的东西才热」。
## 能烧的：木材料、布材料，加上名单里的几件成品。武器、背包、任务物、随身之物不能烧。
## 渡口火堆的名单写在章节配置里（[ChillRule]），手炉离了渡口也能用，所以这里另有一份；两份一致由用例盯着
## 「头顶」和矿灯同一套算法（[method ClearAbove.cells_above]）：按屏幕算，不跟着物品转；横放占两列时，有一列头顶是燃料就热
class_name Fuel
extends RefCounted

## 不带「材料」标签也能烧的成品（设计稿「寒意与火堆」点了挂毯、木雕神像；松脂、羊毛、丝绸本来就是木、布材料）
const ALSO: Array[StringName] = [&"brocade_tapestry", &"wooden_idol"]
const MATERIALS: Array[String] = ["wood", "cloth"]


## 这种东西能不能烧
static func burnable(def: ItemDef) -> bool:
	if def == null or def.is_bag or def.tags.has(&"weapon"):
		return false
	if def.is_commission() or def.is_keepsake() or def.is_token() or def.is_ticket():
		return false
	return ALSO.has(def.id) or (def.tags.has(&"material") and MATERIALS.has(def.material))


## 手炉热不热。没有棋盘（图鉴、敌人基线）当热着
static func hot(board: GridInventory, inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or not inst.def.needs_fuel_above:
		return true
	if board == null or not board.has_item(inst.uid):
		return true
	return not above(board, inst).is_empty()


## 手炉头顶能烧的东西，从左到右，不重复。只看是什么东西；自动添火烧不烧得动另有一道（[HandWarmer]）
static func above(board: GridInventory, inst: ItemInstance) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for c in ClearAbove.cells_above(inst):
		var uid := board.cell_uid(c)
		if uid == GridInventory.EMPTY_UID or uid == inst.uid:
			continue
		var it := board.get_item(uid)
		if it != null and burnable(it.def) and not out.has(it):
			out.append(it)
	return out
