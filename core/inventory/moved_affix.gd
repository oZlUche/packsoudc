## SCAV-MOVE-01（拾荒者【拆东补西】）：临时移到这件上的一条词条。
##
## 单独记在实例上（[constant KEY]：盖在第几条、是哪条、多少），**原有词条一个字不改**。所以：
## - 铁匠铺、再取词条、陈列馆读 [method ItemAffixes.of]，看到的一直是原装备；
## - 再移一次就是换掉这份记录，等于先恢复再移入；
## - 离场时拿掉记录就恢复了（[method revert_all]，[method RunResult.settle] 叫）。
## 只有编译和装备提示读 [method live]。改信时整块棋盘停用（[constant OFF_META]），恢复无信照用
class_name MovedAffix
extends RefCounted

const KEY := "moved_affix"
## 棋盘上的停用标记：信着神的时候移入的词条不算
const OFF_META := &"moved_affix_off"


static func of(inst: ItemInstance) -> Dictionary:
	if inst == null or not (inst.state.get(KEY) is Dictionary):
		return {}
	return inst.state[KEY]


static func put(inst: ItemInstance, at: int, id: String, value: int) -> void:
	inst.state[KEY] = {"at": at, "id": id, "value": value}


static func suspend(board: GridInventory, off: bool) -> void:
	if board == null:
		return
	if off:
		board.set_meta(OFF_META, true)
	elif board.has_meta(OFF_META):
		board.remove_meta(OFF_META)


## 现在算数的词条：原有的加上移入的那一条（那一行带 `moved`）。没有移入、或在 [param board] 上停用着 = 原有的
static func live(inst: ItemInstance, board: GridInventory = null) -> Dictionary:
	var base := ItemAffixes.of(inst)
	var row := of(inst)
	if row.is_empty() or (board != null and board.has_meta(OFF_META)):
		return base
	return with_row(base, int(row["at"]), String(row["id"]), int(row["value"]))


## 把一条盖在第 [param at] 条上（= 条数时加在末尾），返回新的一份，不动 [param base]。
## 原来没有词条的按「旧物」算：主属性跟着品类走
static func with_row(base: Dictionary, at: int, id: String, value: int) -> Dictionary:
	var out := base.duplicate(true) if not base.is_empty() else {"v": ItemAffixes.RULES_VERSION, "src": ItemAffixes.SRC_LEGACY, "rolls": []}
	var rolls: Array = out["rolls"]
	var row := {"id": id, "value": value, "moved": true}
	if at < rolls.size():
		rolls[at] = row
	else:
		rolls.append(row)
	return out


## 读档：值还原成整数，读不懂的拿掉
static func normalize(inst: ItemInstance) -> void:
	if not inst.state.has(KEY):
		return
	var row: Variant = inst.state[KEY]
	if not (row is Dictionary) or not (row as Dictionary).has_all(["at", "id", "value"]):
		inst.state.erase(KEY)
		return
	put(inst, int(row["at"]), String(row["id"]), int(row["value"]))


## 离场复原：这几份清单里的都拿掉移入的那一条
static func revert_all(lists: Array) -> void:
	for list in lists:
		for inst: ItemInstance in list:
			inst.state.erase(KEY)
