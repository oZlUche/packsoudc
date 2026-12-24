## AREA-01：没有人看的摊子 —— 就是一家不收钱的 [ShopSession]：台面、计价、拖过来放回去都是它的，这里只改「怎么算成交」。
##
## 你放上去的东西按收购价加起来，够得上你拿的货的卖价才成，多放的不找。留下的东西就是这一摊的货，这一趟里按卖价还能换回来。
## 也可以什么都不放，拿走一件（[method grab]）：灯灭了，这一摊不再换
class_name LanternStall
extends ShopSession

## 直接拿走了一件
signal grabbed(inst: ItemInstance)


func _init(p_node: MapNode, p_rules: EconomyRules, p_items: ItemDatabase, p_wallet: Wallet, table: Vector2i) -> void:
	board_size = table
	super(p_node, p_rules, p_items, p_wallet)
	purse = 0


func _roll_belt() -> void:
	belt_offers = []


## 不收钱：两边都不补差价
func settle() -> void:
	my_coins = 0
	his_coins = 0


func short_side() -> StringName:
	return &"mine" if not table_empty() and goods_right() < goods_left() else &""


func status() -> Dictionary:
	var d := goods_left() - goods_right()
	return {"kind": "short", "n": d} if d > 0 else {"kind": "even", "n": 0}


## 光放东西不拿不算换
func can_deal() -> bool:
	return not taken.is_empty() and super()


func deal() -> bool:
	if not super():
		return false
	resale.clear()     # 换回来照卖价，不按刚才抵的价
	table_changed.emit()
	return true


## 能不能直接拿走：台面上正好拿了一件、什么都没放。返回那一件的 uid，不能是 -1
func grab_uid() -> int:
	return int(taken.keys()[0]) if active and given.is_empty() and taken.size() == 1 else -1


func grab() -> bool:
	sync()
	var uid := grab_uid()
	var inst := _find_home(uid) if uid >= 0 else null
	if inst == null:
		return false
	inst.state.erase(SOLD_IN_KEY)
	_owned.erase(uid)
	taken.clear()
	node.content[LanternRow.KEY]["dark"] = true
	_commit_owned()
	_persist()
	grabbed.emit(inst)
	return true
