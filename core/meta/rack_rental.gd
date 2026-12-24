## RACK-01 驮具作坊（后勤部队 50 声望，docs/plans/2026-12-23-camp-facilities.md 第一节）：出发前花 [constant FEE] 金租一只空背架，三种选一种。
##
## 背架就是一只包，凭实例上的记号认（[constant ItemInstance.LOAN_KEY] = [constant TAG]，同时算本局配发的 [constant ItemInstance.ISSUED_KEY]）：
## 不能卖、不能托付、不能加工，结算时本体回收，里面的东西照常各自结算。
## 租金在 [method GameFlow.begin] 按出发的布局收，试摆、换一种、返回基地都不扣
class_name RackRental
extends RefCounted

const EFFECT := &"rack_rental"
const RACKS := ItemAffixes.RENTED_BAGS
const FEE := 25
const WEIGHT := 3
const TAG := "rack"


static func open(meta: MetaState) -> bool:
	return LogisticsDeals.has(meta, EFFECT)


static func is_rack(inst: ItemInstance) -> bool:
	return inst != null and String(inst.state.get(ItemInstance.LOAN_KEY, "")) == TAG


static func make(def: ItemDef, uid: int) -> ItemInstance:
	if def == null or not RACKS.has(def.id):
		return null
	var inst := ItemInstance.create(def, 0)
	inst.uid = uid
	inst.state[ItemInstance.LOAN_KEY] = TAG
	inst.state[ItemInstance.ISSUED_KEY] = TAG
	inst.state[ItemInstance.WEIGHT_ADD_KEY] = WEIGHT     # 包本来不算重
	return inst


static func on_board(board: GridInventory) -> ItemInstance:
	if board != null:
		for inst: ItemInstance in board.items():
			if is_rack(inst):
				return inst
	return null


## 出发的布局（[method RunState.layout_of]）里有几只背架
static func count_in(layout: Array) -> int:
	var n := 0
	for row in layout:
		var state: Variant = (row as Dictionary).get("state") if row is Dictionary else null
		if state is Dictionary and String((state as Dictionary).get(ItemInstance.LOAN_KEY, "")) == TAG:
			n += 1
	return n


static func fee_of(layout: Array) -> int:
	return FEE * count_in(layout)


## 把棋盘上的背架换成 [param next]（null = 不租了）。原来架子里的东西尽量留在原位，不行就在棋盘上另找地方，
## 再放不下的交回来（`left`）；[param may_leave] 说哪件能离开棋盘。做不成时棋盘一格不动。返回 {"ok", "left"}
static func swap(board: GridInventory, next: ItemInstance, may_leave: Callable) -> Dictionary:
	if board == null:
		return {"ok": false, "left": []}
	var draft := _move(board.layout_copy(), next.layout_copy() if next != null else null)
	for inst: ItemInstance in draft["left"]:
		if not may_leave.call(inst.uid):
			return {"ok": false, "left": []}
	return _move(board, next) if draft["ok"] else {"ok": false, "left": []}


static func _move(board: GridInventory, next: ItemInstance) -> Dictionary:
	var old := on_board(board)
	var left: Array[ItemInstance] = []
	var inside: Array[ItemInstance] = []
	board.begin_batch()
	if old != null:
		for uid in board.contents_of(old.uid) + board.straddlers_of(old.uid):
			inside.append(board.get_item(uid))
	var spots := inside.map(func(i: ItemInstance) -> Array: return [i.origin, i.rotation])
	for inst in inside:
		board.remove(inst.uid)
	var ok := old == null or board.remove(old.uid) != null
	if ok and next != null:
		ok = (old != null and board.place(next, old.origin, 0)) or board.try_add(next, true)
	for i in inside.size():
		if not board.place(inside[i], spots[i][0], spots[i][1]) and not board.try_add(inside[i], true):
			left.append(inside[i])
	board.end_batch()
	return {"ok": ok, "left": left}
