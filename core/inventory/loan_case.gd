## FACTION-01：借来的箱子（阵营专精的「本趟借用」）——「封进去、成功带出才兑换」的共用底子。
##
## - 箱子是一件普通占格道具，[constant ItemInstance.ISSUED_KEY] 记成 [constant SOURCE]：不能卖、不带回家，空着也占格。
## - 封进去的东西整件写进箱子的状态（[constant KEY]：原编号、词条、来源账都不变），重量加在箱子上，局内取不出来。
## - 撤离时箱子还在棋盘上：[method SpecialtyEffect.redeem] 说兑成什么（默认原样还原）；战败、丢在地上 = 一起没了。
##
## 只管装和拆；谁能装、装几件是各方专精自己的事（[code]core/run/specialties/<阵营>.gd[/code]）
class_name LoanCase
extends RefCounted

const SOURCE := "specialty"
## ENVOY-02：借展厅的展品，同样是这一趟借的，另外不能加工、不能丢
const EXHIBIT := "exhibit"
## CARGO-01：捎的货，同样是这一趟借的（[Cargo]）
const CARGO := "cargo"
## 箱子状态里的键：{"items": [道具存档], "weight": 封进去时一共多重}
const KEY := "case"


## 是不是阵营专精借来的
static func is_loan(inst: ItemInstance) -> bool:
	return inst != null and String(inst.state.get(ItemInstance.ISSUED_KEY, "")) in [SOURCE, EXHIBIT, CARGO]


static func is_exhibit(inst: ItemInstance) -> bool:
	return inst != null and String(inst.state.get(ItemInstance.ISSUED_KEY, "")) == EXHIBIT


static func make(def: ItemDef, uid: int = ItemInstance.NONE) -> ItemInstance:
	if def == null:
		return null
	var inst := ItemInstance.create(def, 0)
	if uid != ItemInstance.NONE:
		inst.uid = uid
	inst.state[ItemInstance.ISSUED_KEY] = SOURCE
	return inst


static func is_filled(inst: ItemInstance) -> bool:
	return inst != null and inst.state.get(KEY) is Dictionary


## 把 [param packed] 从 [param board] 上收进箱子。箱子得是借来的、和它们在同一块棋盘上（已经装着东西就接着装）；有一件不在就整笔不做
static func fill(box: ItemInstance, packed: Array[ItemInstance], board: GridInventory) -> bool:
	if not is_loan(box) or packed.is_empty() or board == null or board.get_item(box.uid) != box:
		return false
	for m in packed:
		if m == null or m == box or board.get_item(m.uid) != m:
			return false
	board.begin_batch()
	for m in packed:
		board.remove(m.uid)
	pack(box, packed)
	board.end_batch()
	board.touch()
	return true


## 把已经拿下棋盘的 [param packed] 写进箱子
static func pack(box: ItemInstance, packed: Array[ItemInstance]) -> void:
	var was: Dictionary = box.state.get(KEY, {})
	var rows: Array = (was.get("items", []) as Array).duplicate()
	var heavy := int(was.get("weight", 0))
	for m in packed:
		rows.append(m.to_dict())
		heavy += ItemWeight.of_in(m, null)
	box.state[KEY] = {"items": rows, "weight": heavy}


## 封着的东西有多重（没封 = 0）。箱子自己的重量另算
static func weight(inst: ItemInstance) -> int:
	return int((inst.state[KEY] as Dictionary).get("weight", 0)) if is_filled(inst) else 0


## 封着的东西，照原编号还原成实例（不动箱子）
static func members(inst: ItemInstance, items: ItemDatabase) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if not is_filled(inst) or items == null:
		return out
	for row in (inst.state[KEY] as Dictionary).get("items", []):
		var it := ItemInstance.from_dict(row, items) if row is Dictionary else null
		if it != null and it.def != null:
			out.append(it)
	return out


## 读档：封着的编号也算用过（[method ItemInstance.from_dict] 调）
static func reserve_uids(inst: ItemInstance) -> void:
	if is_filled(inst):
		for row in (inst.state[KEY] as Dictionary).get("items", []):
			if row is Dictionary:
				ItemInstance.reserve_uid_above(int((row as Dictionary).get("uid", 0)))
