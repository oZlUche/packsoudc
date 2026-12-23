## ROLE-MERCHANT-01：行商在地图上的运输单小账（左下角）：这一单送到哪、报酬、货在不在身上、本图净收益，和「放弃这单」。
## 每次刷新按现在的账重写；交货 / 作废 / 开新单的提示由地图屏按前后两次的账比出来
class_name MerchantLedger
extends PanelContainer

var flow: GameFlow = null
## 每张进行中的单一段（字、挑终点的两个键、放弃键），每次刷新重排
var _rows: VBoxContainer = null
var _profit: Label = null


func _init(p_flow: GameFlow) -> void:
	flow = p_flow
	name = "MerchantLedger"
	UiTheme.panel_margins(self, UiTheme.PANEL_PARCHMENT, 12, 8, 12, 8)
	var col := VBoxContainer.new()
	add_child(col)
	var title := UiTheme.label(Label.new(), 15, UiPalette.FG)
	title.text = MerchantRoute.tx("order_title")
	col.add_child(title)
	_rows = VBoxContainer.new()
	_rows.name = "Orders"
	col.add_child(_rows)
	_profit = UiTheme.label(Label.new(), 13, UiPalette.DIM)
	_profit.name = "Profit"
	col.add_child(_profit)


func refresh() -> void:
	var run := flow.run if flow != null else null
	if run == null or MerchantRoute.state(run).is_empty():
		visible = false
		return
	visible = true
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var open := MerchantRoute.open_orders(run)
	if open.is_empty():
		_add_line(MerchantRoute.tx("order_none"))
	for order in open:
		_add_order(run, order, open.size() > 1)
	_profit.text = MerchantRoute.tx("profit") % MerchantRoute.profit(run)


func _add_line(text: String) -> void:
	var line := UiTheme.label(Label.new(), 13, UiPalette.FG)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(260, 0)
	line.text = text
	_rows.add_child(line)


func _add_order(run: RunState, order: Dictionary, many: bool) -> void:
	var n := int(order["n"])
	var two := MerchantRoute.dest_choices(order)
	if two.is_empty():
		var text := MerchantRoute.tx("order_line") % [n, _place(run, int(order["to"])), MerchantRoute.pay_of(order)]
		if order.has("in"):
			text += "\n" + MerchantRoute.tx("pack_in")
		if MerchantRoute.cargo_where(run, order) != "board":
			text += "\n" + MerchantRoute.tx("cargo_away")
		_add_line(text)
	else:     # MERCHANT-02【挑终点】
		_add_line(MerchantRoute.tx("order_pick") % n)
		var from := int(order["from"])
		var dist := run.map.spread({from: 0}, [from] as Array[int])
		for far: bool in [false, true]:
			var to := two[1 if far else 0]
			var pay := MerchantRoute.pay_of(order) + (MerchantCards.FAR_PAY if far else 0)
			var key := Button.new()
			key.name = "Pick%d%s" % [n, "Far" if far else "Near"]
			key.text = MerchantRoute.tx("pick_dest") % [_place(run, to), int(dist.get(to, 0)), pay]
			key.pressed.connect(func(): pick(n, far))
			_rows.add_child(key)
	var drop := Button.new()
	drop.name = "DropOrder%d" % n
	drop.text = MerchantRoute.tx("abandon_n") % n if many else MerchantRoute.tx("abandon")
	drop.pressed.connect(func(): abandon(n))
	_rows.add_child(drop)


static func _place(run: RunState, id: int) -> String:
	var to := run.map.get_node(id)
	return NodeText.label_of(NodeEvents.effective_type(to)) if to != null else "?"


func pick(n: int, far: bool) -> String:
	var why := flow.merchant_pick(n, far) if flow != null else MerchantRoute.tx(MerchantRoute.X_NO_ORDER)
	_resync()
	return why


func abandon(n: int = -1) -> String:
	var why := flow.merchant_abandon(n) if flow != null else MerchantRoute.tx(MerchantRoute.X_NO_ORDER)
	_resync()
	return why


func _resync() -> void:
	if get_parent() != null and get_parent().has_method("_sync_station"):
		get_parent()._sync_station()     # 地图屏比账：作废提示、新单的货弹窗、收货点标记
	refresh()


func line_text() -> String:
	var out: Array[String] = []
	for c in _rows.get_children():
		if c is Label:
			out.append((c as Label).text)
	return "\n".join(out)
