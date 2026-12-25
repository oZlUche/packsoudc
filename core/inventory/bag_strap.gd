## 跨在几只包上的东西算哪只包的（作者 2026-12-24：穿带不做成工艺，改成默认效果）：不用研究也不用系，[method GridInventory.bag_of] 直接问这里。
##
## 压着哪只包的格子最多就整件算哪只的（吃它的加成、算它的件数和重量）；一样多算靠上的那只，再一样算靠左的。
## 别的包只是被压住几格。拿起包时照旧只带走整件在里面的（[method GridInventory.packed_in]）
class_name BagStrap
extends RefCounted

## 里面的格子各有讲究的（镜面、裂隙、机梭），别的格子进来就乱了
const CELL_PACKS: Array[String] = ["mirror", "rift", "shuttle"]
const StarItems := preload("res://core/inventory/star_items.gd")


## 跨着的东西能不能算进这种包：自己有一套摆法、放进去就不参战（护送夹袋、井口袋）、有寄存规矩、只归某个角色的不行，其余的都行
static func bag_def_ok(def: ItemDef) -> bool:
	if def != null and StarItems.READERS.has(def.id):     # 星轨仪、经尺虽是随身、借来的，跨着的照样按压得多的算（作者 12-25 问起）
		return true
	if def == null or not def.is_bag or def.bag_exhibit or def.bag_sacrifice or def.bag_homing or def.bag_escape or def.bag_entrust_uses != 0:
		return false
	if def.has_any_tag([&"no_random_source", &"run_only"] as Array[StringName]) or CELL_PACKS.has(String(def.pack.get("kind", ""))):
		return false
	if HaulRelief.kind_of(def) == HaulRelief.ESCORT or OddBags.kind_of(def) == OddBags.WELL:
		return false
	return FieldBags.kind_of(def) == "" and TradeKits.kind_of(def) == "" and PackBags.kind_of(def) == ""


## 跨着的这件算哪只包的；没跨着、有一格不在包里、压着的包都不行 = [constant GridInventory.EMPTY_UID]
static func home_of(board: GridInventory, inst: ItemInstance) -> int:
	var held := {}
	for c in inst.cells():
		var uid := board.bag_at(inst.origin + c)
		if uid == GridInventory.EMPTY_UID:
			return GridInventory.EMPTY_UID
		held[uid] = int(held.get(uid, 0)) + 1
	if held.size() < 2:
		return GridInventory.EMPTY_UID
	var best: ItemInstance = null
	for uid: int in held:
		var bag := board.get_item(uid)
		if bag == null or bag.is_pinned() and not StarItems.READERS.has(bag.def.id) or not bag_def_ok(bag.def):
			continue
		if best == null or _rank(bag, held[uid]) < _rank(best, held[best.uid]):
			best = bag
	return best.uid if best != null else GridInventory.EMPTY_UID


static func _rank(bag: ItemInstance, cells: int) -> Array:
	return [-cells, bag.origin.y, bag.origin.x]
