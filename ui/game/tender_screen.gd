## HUNTER-04 收拾的人那辆板车：叠在地图上的一层。左边 4×4 是车，右边是自己的背包，各点一件，差不多值钱就换。
## 他装满走了以后，同一屏是堆在撤离点旁边的那一堆：只点左边，按原价三成买。规则都在 [ErrandHunter]
class_name TenderScreen
extends GameScreen

const INFO_W := 300.0

var _cart_view: InventoryView = null
var _bag_view: InventoryView = null
var _rows: LedgerRows = null
var _why: Label = null
var _go_key: Button = null
var _his := -1
var _mine := -1


func open(_payload: Dictionary) -> void:
	var h := _tender()
	var panel := _centered_panel(Vector2.ZERO)
	_frame_title(UiText.t("errand.cart_title" if h.alive else "errand.pile"))
	var row := _hbox(24)
	panel.add_child(row)
	var left := _vbox(8)
	row.add_child(left)
	_cart_view = _pick_board(left, h.cart, pick_his)
	_rows = LedgerRows.new()
	_rows.name = "Worth"
	_rows.custom_minimum_size.x = INFO_W
	left.add_child(_rows)
	_why = _wrapped("", 16, UiPalette.FG, INFO_W)
	_why.name = "Why"
	left.add_child(_why)
	var keys := _hbox(8)
	_go_key = ScrollKey.primary(UiText.t("errand.swap" if h.alive else "errand.take"), deal)
	KeyWalk.risky(_go_key)
	_go_key.name = "Deal"
	keys.add_child(_go_key)
	keys.add_child(ScrollKey.make(UiText.t("fire.close"), leave))
	left.add_child(keys)
	_bag_view = _pick_board(row, flow.run.board, pick_mine, "player")
	BoardFrame.brown(_bag_view)
	_bag_view.select_mode = h.alive
	_tip = HoverTip.new()
	add_child(_tip)
	_tip.watch(_cart_view)
	_tip.watch(_bag_view)
	_refresh()


func _pick_board(to: Container, board: GridInventory, on_pick: Callable, frame: String = "") -> InventoryView:
	var v := InventoryView.make(board, font, frame != "")
	v.select_mode = true
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	v.item_picked.connect(func(_v: InventoryView, uid: int) -> void: on_pick.call(uid))
	to.add_child(v)
	if frame != "":
		BoardFrame.wrap(v, frame)
	else:
		BoardFrame.wrap(v)
	return v


func _tender() -> Hunter:
	return ErrandHunter.cart_here(flow.run)


#region 公开动作
## 再点同一件 = 放下
func pick_his(uid: int) -> void:
	_his = -1 if uid == _his else uid
	_refresh()


func pick_mine(uid: int) -> void:
	_mine = -1 if uid == _mine else uid
	_refresh()


## 换，或者买
func deal() -> bool:
	var h := _tender()
	var got := h.cart.get_item(_his) if h != null else null
	if got == null or not flow.tender_deal(_his, _mine):
		return false
	say(UiText.t("gift.got") % Names.of_item(got))
	_his = -1
	_mine = -1
	if _tender() == null:
		return leave()
	_refresh()
	return true


func leave() -> bool:
	return flow.hide_overlay()


func escape() -> bool:
	return leave()
#endregion


func _refresh() -> void:
	var h := _tender()
	var his := h.cart.get_item(_his)
	var mine := flow.run.board.get_item(_mine)
	_cart_view.selected = {_his: true} if his != null else {}
	_bag_view.selected = {_mine: true} if mine != null else {}
	_cart_view.queue_redraw()
	_bag_view.queue_redraw()
	_rows.clear()
	var why := ""
	if h.alive:
		for inst: ItemInstance in [his, mine]:
			if inst != null:
				_rows.add_row(Names.of_item(inst), "%d%s" % [ErrandHunter.worth(flow.run, inst), LedgerRows.COIN])
		why = ErrandHunter.swap_why(flow.run, h, his, mine)
	elif his == null:
		why = "take"
	else:
		var price := ErrandHunter.pile_price(flow.run, his)
		var short := not flow.run.wallet.can_afford(price)
		_rows.add_row(Names.of_item(his), "%d%s" % [price, LedgerRows.COIN], UiPalette.HP if short else Color(0, 0, 0, 0))
		_go_key.disabled = short
		_why.text = ""
		return
	_go_key.disabled = why != ""
	_why.text = UiText.t("errand.why_" + why) if why != "" else ""
