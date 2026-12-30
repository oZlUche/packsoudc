## 道具离开一局时要还原的东西，只写在这一处（CHK-1225-182、183）。撤离、托付、牺牲匣、回包架、中途送回营、遗失包裹、作废局打捞都走这里。
## 以后加「只管这一局」的记号：会改数值或形状、结算页要看到原样的写进 [method undo]，别的写进 [method wipe]。
##
## 侵蚀不在这里：正常撤离才清，战败和遗失包裹照旧留着（320 A9）。耐久、品质、词条、附魔、加工、锁定是道具自己的，不动
class_name RunMarks
extends RefCounted

## 拿掉就完事的记号。后四个的键定义在 core/run（这一层不认识一局），所以写字面：蜜脾付过的火、在哪家店卖过、猜价货、联合集市的订货
const KEYS: Array[String] = [ItemInstance.BASIS_KEY, ItemInstance.RESERVED_KEY, ItemInstance.STAKED_KEY, TradeKits.TOUCHED,
	"bee_paid", "sold_in", "unpriced", "joint_order"]


## 局里临时改过的样子变回来：移入的词条、被寄生的包。[param base] = 这件的原定义（没有就不动寄生的包）
static func undo(inst: ItemInstance, base: ItemDef = null) -> void:
	inst.state.erase(MovedAffix.KEY)     # SCAV-MOVE-01
	FungusBag.revert(inst, base)     # GARDENER-04


static func undo_all(lists: Array, items: ItemDatabase) -> void:
	for list in lists:
		for inst: ItemInstance in list:
			undo(inst, items.get_def(inst.def.id))


## 进局外之前全部还原。[param ran] = 算一次完整进出（法杖记次数）；遗失包裹和作废的局不算
static func wipe(inst: ItemInstance, base: ItemDef = null, ran := false) -> void:
	undo(inst, base)
	GrowthProfile.on_leave(inst)     # 207：长到哪一阶都清零（reset_on_leave）
	LivingBand.shrink(inst)     # MAP06-E：活根环缩回一格
	inst.set_benched(false)     # 244：「不参战」是这一局的事
	for key in KEYS:
		inst.state.erase(key)
	if not ran:
		inst.state.erase(ItemInstance.RUN_IN_KEY)
	inst.close_run()
