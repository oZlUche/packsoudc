## TROPHY-01 打赢首领以后那一屏的左边（[method GameFlow.offer_trophy]）：正好摆得下这件大件的一块，只收它。
## 和矿车的车斗（[MineCart]）同一套拿起、放回，没拿的退回首领脚下的地上
class_name TrophyStand
extends MineCart


static func open(run: RunState) -> TrophyStand:
	var c := TrophyStand.new()
	var def := run.items.get_def(TrophyModule.of(run).trophy)
	c.bed = GridInventory.new(def.shape.size_rotated(0), BED_ID, false)
	c._board_up(run)
	for inst: ItemInstance in run.storage.items().duplicate():
		if inst.def.id == def.id:
			run.storage.remove(inst.uid)
			c.bed.try_add(inst)
	var held := TrophyModule.of(run).held()
	if held != null:
		c._homes[held.uid] = []     # 又放下的留在地上，不自己跳回背包
	return c


func why_not(inst: ItemInstance) -> String:
	return "" if inst != null and inst.def.id == TrophyModule.of(_run).trophy else WHY_SIZE
