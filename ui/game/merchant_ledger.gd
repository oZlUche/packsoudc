## ROLE-MERCHANT-01：行商在地图上的运输单小账（左下角）：这一单送到哪、报酬、货在不在身上、本图净收益，和「放弃这单」。
## 每次刷新按现在的账重写；交货 / 作废 / 开新单的提示由地图屏按前后两次的账比出来
class_name MerchantLedger
extends PanelContainer

var flow: GameFlow = null
var _line: Label = null
var _profit: Label = null
var _drop: Button = null


func _init(p_flow: GameFlow) -> void:
	flow = p_flow
	name = "MerchantLedger"
	UiTheme.panel_margins(self, UiTheme.PANEL_PARCHMENT, 12, 8, 12, 8)
	var col := VBoxContainer.new()
	add_child(col)
	var title := UiTheme.label(Label.new(), 15, UiPalette.FG)
	title.text = MerchantRoute.tx("order_title")
	col.add_child(title)
	_line = UiTheme.label(Label.new(), 13, UiPalette.FG)
	_line.name = "OrderLine"
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(260, 0)
	col.add_child(_line)
	_profit = UiTheme.label(Label.new(), 13, UiPalette.DIM)
	_profit.name = "Profit"
	col.add_child(_profit)
	_drop = Button.new()
	_drop.name = "DropOrder"
	_drop.text = MerchantRoute.tx("abandon")
	_drop.pressed.connect(func(): abandon())
	col.add_child(_drop)


func refresh() -> void:
	var run := flow.run if flow != null else null
	if run == null or MerchantRoute.state(run).is_empty():
		visible = false
		return
	visible = true
	var order := MerchantRoute.current_order(run)
	if order.is_empty():
		_line.text = MerchantRoute.tx("order_none")
	else:
		var to := run.map.get_node(int(order["to"]))
		_line.text = MerchantRoute.tx("order_line") % [int(order["n"]), NodeText.label_of(NodeEvents.effective_type(to)) if to != null else "?", MerchantRoute.PAY]
		if MerchantRoute.cargo_where(run, order) != "board":
			_line.text += "\n" + MerchantRoute.tx("cargo_away")
	_profit.text = MerchantRoute.tx("profit") % MerchantRoute.profit(run)
	_drop.visible = not order.is_empty()


func abandon() -> String:
	var why := flow.merchant_abandon() if flow != null else MerchantRoute.X_NO_ORDER
	if get_parent() != null and get_parent().has_method("_sync_station"):
		get_parent()._sync_station()     # 地图屏比账：作废提示、新单的货弹窗、收货点标记
	refresh()
	return why


func line_text() -> String:
	return _line.text
