## LINK-01 接着走之前先送回营的一批：3×3，和矿车的车斗（[MineCart]）同一套放进取出、同一套「放不进去的原因」
class_name HomeBed
extends MineCart


func _init() -> void:
	bed = GridInventory.new(LinkedTrip.HOME_SIZE, BED_ID, false)


static func open(run: RunState) -> HomeBed:
	var c := HomeBed.new()
	c._board_up(run)
	return c


## TROPHY-01：先送回营的大件，把 3×3 全占了；没送 = null
var big: ItemInstance = null


## 没搬的那件大件；没有 = 空
func big_id() -> StringName:
	var m := TrophyModule.of(_run)
	return m.trophy if m != null and m.stage == TrophyModule.LEFT else &""


## 把大件放上去（别的先退回去），已经在上面就拿下来
func toggle_big() -> bool:
	if big != null:
		bed.remove(big.uid)
		big = null
		return true
	var def := _run.items.get_def(big_id())
	if def == null:
		return false
	unload()
	def = def.duplicate() as ItemDef
	def.shape = ItemShape.new()
	for y in bed.size.y:
		for x in bed.size.x:
			def.shape.cells.append(Vector2i(x, y))
	big = ItemInstance.create(def)
	return bed.place(big, Vector2i.ZERO)


## 大件不是从背包里来的，不退回背包
func unload() -> int:
	if big != null:
		bed.remove(big.uid)
		big = null
	return super()


## 摆在上面的几件（还没拿走），大件不算
func picked() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	out.assign(bed.items().filter(func(i: ItemInstance) -> bool: return i != big))
	return out
