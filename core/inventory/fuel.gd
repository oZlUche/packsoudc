## MAP05 冰封渡口：什么能烧（火堆和手炉共用一份口径），以及手炉的「头顶放着能烧的东西才热」。
## 能烧的：木材料、布材料，加上名单里的几件成品。武器、背包、任务物、随身之物和借来的不能烧。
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


## 这一件能不能烧：借来的（钉死在棋盘上的）不行
static func can_burn(inst: ItemInstance) -> bool:
	return inst != null and burnable(inst.def) and not inst.is_pinned()


## 手炉热不热。没有棋盘（图鉴、敌人基线）当热着
static func hot(board: GridInventory, inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or not inst.def.needs_fuel_above:
		return true
	if board == null or not board.has_item(inst.uid):
		return true
	return above(board, inst) != null


## 手炉头顶那件燃料（几件都行时取最左的）；没有返回 null。自动添火烧的就是它
static func above(board: GridInventory, inst: ItemInstance) -> ItemInstance:
	for c in ClearAbove.cells_above(inst):
		var uid := board.cell_uid(c)
		if uid == GridInventory.EMPTY_UID or uid == inst.uid:
			continue
		var it := board.get_item(uid)
		if can_burn(it):
			return it
	return null
