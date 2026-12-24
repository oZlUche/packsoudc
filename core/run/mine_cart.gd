## HIDDEN-04 矿车的车斗：一块 4×2 的小棋盘（[member bed]）。做法同 [ChillModule] 的火堆：
## 没推走的在关窗时退回原处；放着东西存了档，读回来时直接退回背包，放不下落地
class_name MineCart
extends RefCounted

const BED_ID := 5

## 放不进车斗的原因（文案在 [CartScreen]）
const WHY_GONE := "gone"
const WHY_MERCHANT := "merchant"
const WHY_BAG := "bag"
const WHY_COMMISSION := "commission"
const WHY_RUN_ONLY := "run_only"     # GARDENER-02
const WHY_BORROWED := "borrowed"
const WHY_KEPT := "kept"
const WHY_SIZE := "size"

var bed := GridInventory.new(Bunkhouse.CART_SIZE, BED_ID, false)
var _run: RunState = null
## 装车时棋盘上每件的位置（uid → [origin, rotation]；空数组 = 原来就在地上），退回原位用
var _homes: Dictionary = {}


static func make(run: RunState) -> MineCart:
	var c := MineCart.new()
	c._board_up(run)
	return c


func _board_up(run: RunState) -> void:
	_run = run
	for inst: ItemInstance in run.board.items():
		_homes[inst.uid] = [inst.origin, inst.rotation]
	for inst: ItemInstance in run.storage.items():
		_homes[inst.uid] = []


## 整块棋盘一件件摘下来（包最后摘，不然带着东西的包摘不动），交回时包在前（放的时候要先铺包）
static func unpack(box: GridInventory) -> Array:
	var out := bags_first(box.items())
	for i in range(out.size() - 1, -1, -1):
		box.remove((out[i] as ItemInstance).uid)
	return out


static func bags_first(list: Array) -> Array:
	return list.filter(func(i: ItemInstance) -> bool: return i.def.is_bag) + list.filter(func(i: ItemInstance) -> bool: return not i.def.is_bag)


## 存档里还在车斗上的：没推走，退回背包，放不下落地
static func give_back(run: RunState, d: Dictionary) -> void:
	var lost: Array = []
	var box := GridInventory.from_dict(d, run.items, Vector2i.ZERO, lost)
	lost.append_array(unpack(box))
	for inst: ItemInstance in bags_first(lost):
		if not run.board.try_add(inst) and not run.storage.insert(inst):
			run.rehome(inst, null, "mine_cart")


## 这一件为什么放不进车斗；能放返回空串。不看现在还有没有空位
func why_not(inst: ItemInstance) -> String:
	var why := held_back(_run, inst)
	if why == "" and not bool(GridInventory.new(bed.size, 0, false).find_first_fit(inst.def, true)["found"]):
		return WHY_SIZE
	return why


## 这件东西能不能离手（卖掉、装车、换出去都看它）；能返回空串。不看大小
static func held_back(run: RunState, inst: ItemInstance) -> String:
	if inst == null or inst.def == null:
		return WHY_GONE
	if run._merchant_owns(inst.uid):
		return WHY_MERCHANT
	if inst.def.is_commission():
		return WHY_RUN_ONLY if inst.def.is_run_only() else WHY_COMMISSION
	if inst.is_issued() or inst.state.has("role_loan"):
		return WHY_BORROWED
	if inst.def.is_bag or not MetaState.keeps(inst.def):
		return WHY_BAG
	if inst.is_pinned() or inst.is_locked_by_player() or (run.board.has_item(inst.uid) and run.board.keeps(inst.uid)):
		return WHY_KEPT
	return ""


## 全拿出来（推走用），原件照旧
func empty() -> Array:
	return unpack(bed)


## 没推走的全退回去：原来在棋盘上的回原位，占了就另找空位；原来在地上的回地上。返回落到地上的几件（本来就在地上的不算）
func unload() -> int:
	var dropped := 0
	for inst: ItemInstance in unpack(bed):
		var home: Array = _homes.get(inst.uid, [Vector2i(-1, -1), 0])
		var here := [inst.origin, inst.rotation]
		if home.is_empty():
			if _run.storage.insert(inst):
				continue
		elif _run.board.place(inst, home[0], int(home[1])):
			continue
		if _run.board.try_add(inst):
			continue
		if _run.storage.insert(inst):
			dropped += 1
		else:
			bed.place(inst, here[0], int(here[1]))     # 两边都收不下（不该发生）：留在车斗里，别丢
	return dropped
