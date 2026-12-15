## P06-2 保护判定（docs/collaboration/推进/发布/P06-2.md）：牺牲匣和旅人的旧背包在一局里的认法，结算（[RunResult]）与界面共用。
##
## 牺牲匣（[member ItemDef.bag_sacrifice]）：放在棋盘上生效的包。战败时，完整落在匣里的自有实物送回（「牺牲」去向），匣子本身消耗；
## 空匣同样消耗。同时有几只，只有编号最小的那只生效。正常撤离匣子照常带出。匣里的东西局内照用，用掉的不返还。
## 旅人的旧背包（[member ItemDef.bag_homing]）：每档唯一。丢在地上或战败，结算时包体自己回包架；里面的东西逐件另判。
class_name P06Protection
extends RefCounted


## 棋盘上生效的牺牲匣（编号最小的那只）；没有 null
static func active_box(board: GridInventory) -> ItemInstance:
	if board == null:
		return null
	var best: ItemInstance = null
	for raw in board.bags():
		var inst := raw as ItemInstance
		if inst.def.bag_sacrifice and (best == null or inst.uid < best.uid):
			best = inst
	return best


## 棋盘上的牺牲匣有几只（生效的只有一只）
static func box_count(board: GridInventory) -> int:
	if board == null:
		return 0
	return board.bags().filter(func(i: ItemInstance) -> bool: return i.def.bag_sacrifice).size()


## 生效的匣里完整装着的那几件（编号升序）。跨在匣边上的不算
static func boxed(board: GridInventory) -> Array[int]:
	var box := active_box(board)
	var out: Array[int] = []
	if box == null:
		return out
	out = board.contents_of(box.uid)
	out.sort()
	return out
