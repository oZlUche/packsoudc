## COLLECTOR-04 私人商店里「要先选一样」的三张小页：专人运输（选一件）、收买情报（在小地图上点一个搜索点）、私人拍卖会（看货）。
## 只摆界面：能选哪些、多少钱、为什么不行都问 [member ShopSession.service_options]，买交给 [param on_pick]
extends RefCounted

const Services := preload("res://core/run/roles/private_services.gd")
const ICON := 44.0
const LOT_ICON := 96.0
const LIST_SIZE := Vector2(460, 420)
const MAP_SIZE := Vector2(980, 560)


## 图；鼠标停上去开完整的道具说明（付钱前看得清是什么）
static func _icon(def: ItemDef, side: float, tip: HoverTip) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = ItemPainter.art_of(def, side)
	icon.custom_minimum_size = Vector2(side, side)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_entered.connect(func() -> void:
		var rect := icon.get_global_rect()
		tip.show_kind(def, rect.end, rect, true))
	icon.mouse_exited.connect(tip.hide_tip)
	return icon


static func _key(row: Dictionary, text: String, on_pick: Callable) -> Button:
	var key := ScrollKey.make(text, on_pick.bind(StringName(row["id"]), row["arg"]), true, int(row["price"]))
	key.name = "Pick_%d" % int(row["arg"])
	key.disabled = String(row["why"]) != ""
	key.tooltip_text = String(row["why"])
	return key


## 选一件送走：图、名字、运费，一行一件
static func courier(rows: Array, tip: HoverTip, on_pick: Callable) -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "CourierList"
	scroll.custom_minimum_size = Vector2(LIST_SIZE.x, minf(LIST_SIZE.y, rows.size() * 64.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col := UiTheme.vbox(8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	for row: Dictionary in rows:
		var line := UiTheme.hbox(12)
		line.add_child(_icon(row["def"], ICON, tip))
		var key := _key(row, String(row["name"]), on_pick)
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(key)
		col.add_child(line)
	return scroll


## 小地图：能打听的点亮着，点一下就买
static func intel(run: RunState, rows: Array, on_pick: Callable) -> MapView:
	var nodes := {}
	for row: Dictionary in rows:
		nodes[int(row["node"])] = 1
	var view := MapView.new()
	view.name = "IntelMap"
	view.custom_minimum_size = MAP_SIZE
	view.clip_contents = true
	view.skin = run.chapter.map_skin if run.chapter != null else &""
	view.graph = run.map
	view.current_id = run.travel.current_id
	view.store_labels = Services.tip_labels(run)
	view.pick_ids = nodes
	view.resized.connect(view.fit)
	view.node_pressed.connect(func(id: int, button: int, _shift: bool) -> void:
		if button == MOUSE_BUTTON_LEFT and nodes.has(id):
			on_pick.call(Services.INTEL, id))
	return view


## 拍卖会：三件货并排，图、名字、标价
static func auction(rows: Array, tip: HoverTip, on_pick: Callable) -> Control:
	var line := UiTheme.hbox(24)
	line.name = "AuctionLots"
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	for row: Dictionary in rows:
		var def := row["def"] as ItemDef
		var col := UiTheme.vbox(8)
		col.custom_minimum_size.x = 190
		var icon := _icon(def, LOT_ICON, tip)
		icon.name = "Lot_%d" % int(row["arg"])
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if bool(row["sold"]):
			icon.modulate = Color(1, 1, 1, 0.35)
		col.add_child(icon)
		var name_l := UiTheme.make_label(String(row["name"]), 18, UiPalette.rarity_color(def.rarity))
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(name_l)
		col.add_child(_key(row, UiText.t("shop.lot_sold" if bool(row["sold"]) else "shop.lot_buy"), on_pick))
		line.add_child(col)
	return line


const Invest := preload("res://core/run/roles/collector_invest.gd")


## COLLECTOR-06 投资栏：现在和投下去之后，各档货色的权重上下对照
static func invest(run: RunState, session: ShopSession, on_invest: Callable) -> Control:
	var col := UiTheme.vbox(12)
	col.name = "InvestCol"
	var lv := Invest.level(run)
	var more := Invest.extra(run)
	var top := lv >= Invest.COSTS.size()
	var grid := UiTheme.grid(Invest.RED + 2, 16)
	grid.name = "InvestTable"
	col.add_child(grid)
	grid.add_child(UiTheme.make_label("", 16, UiPalette.DIM))
	for r in Invest.RED + 1:
		grid.add_child(_cell(UiText.t("tip.rarity_%d" % r), UiPalette.rarity_color(r)))
	var now_name := UiText.pick(Invest.LEVEL_NAMES[lv]) + (" +%d" % more if more > 0 else "")
	var next_name := UiText.pick(Invest.LEVEL_NAMES[mini(lv + 1, Invest.COSTS.size())]) + (" +%d" % (more + 1) if top else "")
	_mix(grid, now_name, Invest.weights(lv, more), UiPalette.FG)
	_mix(grid, next_name, Invest.weights(lv + 1, more + 1 if top else 0), UiPalette.DIM)
	var line := UiText.t("shop.invest_paid") % Invest.paid(run)
	if Invest.dividend_milli(run) > 0:
		line += " · " + UiText.t("shop.invest_dividend") % Invest.dividend_text(run)
	var note := UiTheme.make_label(line, 16, UiPalette.FG)
	note.name = "InvestLine"
	col.add_child(note)
	var key := ScrollKey.make(UiText.t("shop.invest_more" if top else "shop.invest_pay") % Invest.next_cost(run), on_invest)     # 五位数的价钱放不进价签，写在字里
	key.name = "InvestPay"
	var why := Invest.why_not(run, session)
	key.disabled = why != ""
	key.tooltip_text = UiText.t("shop.invest_tip") + ("" if why == "" else "\n" + why)
	col.add_child(key)
	return col


static func _cell(text: String, color: Color) -> Label:
	var l := UiTheme.make_label(text, 16, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


static func _mix(grid: GridContainer, title: String, table: Array[int], color: Color) -> void:
	grid.add_child(UiTheme.make_label(title, 16, color))
	for w in table:
		grid.add_child(_cell(str(w), color))
