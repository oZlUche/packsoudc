## ENVOY-02 代订（边境使团 75 声望）：一局一次，在一家店里挑一件现货，先付两成定金（向上取整）留下来；走到任何一家店补余款取货，东西落在脚边。
## 留下的货离开货架归这里管：不会被刷新换掉，也不在两处各有一份。离开这张图还没取，只损失定金。进度跟存档走（`modules.advance_order`）
class_name AdvanceOrderModule
extends RunModule

const ID := &"advance_order"
const DONE := -2     # LINK-01：第一张图订过了
const PCT := 20

signal updated()

## 留着的那件（取走或没订 = null）
var goods: ItemInstance = null
## 还差多少
var left := 0
## 存档里那件：装上模块时才还原（那时才找得到道具表）
var _saved := {}
## 在哪家店订的（-1 = 这一局还没订过）
var from := -1


static func of(run: RunState) -> AdvanceOrderModule:
	return run.module(ID) as AdvanceOrderModule if run != null else null


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	_run = run
	if goods == null and not _saved.is_empty() and run != null:
		goods = ItemInstance.from_dict(_saved, run.items)
		if goods != null and goods.def == null:
			goods = null
	_saved = {}


func _shop() -> ShopSession:
	var shop := _run.events.current_shop if _run != null and _run.events != null else null
	return shop if shop != null and shop.active and shop.node != null and not shop.private and not paused else null


static func deposit_of(price: int) -> int:
	return ceili(price * PCT / 100.0)


## 这件现货能不能订：空串 = 能。[method offered] 为假的不该列出来
func why(inst: ItemInstance) -> String:
	var shop := _shop()
	if shop == null or not offered(inst):
		return UiText.t("order.no")
	if not shop.table_empty():
		return UiText.t("shop.refresh_table")
	return "" if _run.wallet.can_afford(deposit_of(shop.tag_price(inst))) else UiText.t("shop.refresh_poor")


## 普通现货：不是包、金银，不是你刚卖给他的
func offered(inst: ItemInstance) -> bool:
	var shop := _shop()
	return shop != null and shop.odd == &"" and from == -1 and inst != null and shop.board.get_item(inst.uid) == inst and shop.is_merchants(inst.uid) \
		and not inst.def.is_bag and not inst.def.is_bullion() and not inst.state.has(ShopSession.SOLD_IN_KEY)


## 付定金留下。返回说给玩家的一句；订不了 = 空
func book(uid: int) -> String:
	var shop := _shop()
	var inst := shop.board.get_item(uid) if shop != null else null
	if inst == null or why(inst) != "":
		return ""
	var price := shop.tag_price(inst)
	var paid := deposit_of(price)
	if not _run.wallet.spend(paid, &"shop_deposit"):
		return ""
	goods = shop.set_aside(uid, paid)
	goods.state.erase(ShopSession.SOLD_IN_KEY)
	left = price - paid
	from = shop.node.id
	updated.emit()
	return UiText.t("order.booked") % [Names.of(goods.def), left]


func can_collect() -> bool:
	return goods != null and _shop() != null


## 补余款取货：落在脚边。返回说给玩家的一句；取不了 = 空
func collect() -> String:
	var shop := _shop()
	if goods == null or shop == null or not _run.wallet.can_afford(left) or not _run.storage.can_admit(goods.def):
		return ""
	if left > 0 and not _run.wallet.spend(left, &"shop"):
		return ""
	var got := goods
	var paid := left
	goods = null
	left = 0
	_run.storage.admit(got)
	_run.record_source(got, "shop")
	shop.receive(paid)
	updated.emit()
	return UiText.t("order.collected") % Names.of(got.def)


func to_dict() -> Dictionary:
	return {"goods": goods.to_dict() if goods != null else {}, "left": left, "from": from}


func restore(d: Dictionary) -> void:
	from = int(d.get("from", -1))
	left = maxi(0, int(d.get("left", 0)))
	var raw: Variant = d.get("goods", {})
	goods = null
	_saved = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
