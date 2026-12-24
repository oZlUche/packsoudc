## LINK-01 接着走之前先送回营的一批：3×3，和矿车的车斗（[MineCart]）同一套放进取出、同一套「放不进去的原因」
class_name HomeBed
extends MineCart


func _init() -> void:
	bed = GridInventory.new(LinkedTrip.HOME_SIZE, BED_ID, false)


static func open(run: RunState) -> HomeBed:
	var c := HomeBed.new()
	c._board_up(run)
	return c


## 摆在上面的几件（还没拿走）
func picked() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	out.assign(bed.items())
	return out
