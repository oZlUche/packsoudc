## EXTRACT-01 货车的车厢：4×4，和矿车的车斗（[MineCart]）同一套放进取出。
## 包也能上车，占它自己的格子，上面照样摆东西；没有包的格子直接摆。整个大小就是 4×4，包装不出更多地方
class_name WagonBed
extends MineCart

const SIZE := Vector2i(4, 4)


func _init() -> void:
	bed = GridInventory.new(SIZE, BED_ID, true)
	bed.loose_cells = true


static func open(run: RunState) -> WagonBed:
	var c := WagonBed.new()
	c._board_up(run)
	return c


## 自己锁上的、扎了根的、压在桌上的搬不动；没付钱的、借来的不能带走。受托的和本趟才有用的照样占地方
func why_not(inst: ItemInstance) -> String:
	if inst == null or inst.def == null:
		return WHY_GONE
	if _run._merchant_owns(inst.uid):
		return WHY_MERCHANT
	if inst.is_issued() or _run.issued_by_record(inst) or inst.state.has("role_loan"):
		return WHY_BORROWED
	if inst.is_pinned() or inst.is_locked_by_player() or (_run.board.has_item(inst.uid) and _run.board.keeps(inst.uid)):
		return WHY_KEPT
	var blank := GridInventory.new(SIZE, 0, true)
	blank.loose_cells = true
	if not bool(blank.find_first_fit(inst.def, true)["found"]):
		return WHY_SIZE
	if _run.board.has_item(inst.uid) and _run.board.acts_as_bag(inst.def):     # 包带着里面的一起上车：里面有一件不行就都不行
		for uid in _run.board.contents_of(inst.uid):
			var why := why_not(_run.board.get_item(uid))
			if why != "":
				return why
	return ""
