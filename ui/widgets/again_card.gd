## AGAIN-01：【照上回】那张小石板，酿桶、食堂、铁匠铺、集市、小摊共用。
## 酿桶、食堂和小摊点一下就照样摆好，花料的还是原来那颗【封桶】【开饭】；铁匠铺和集市点一下先列要什么、多少钱，再点一次才做。
## 差的料写差几份，集市里有卖的旁边多一颗【补齐】，写着价钱
extends VBoxContainer

## 摆了、补了、打了、买了
signal acted()

const W := 300.0
const NARROW := 256.0
const KEY := Vector2(150, 46)
const ROWS_H := 190.0
const LACK := Color("e07a5f")

var flow: GameFlow = null
var place: StringName = &""
## 点过一下，正列着报价
var armed := false
var shown: Dictionary = {}
var key: Button = null
var fill_key: Button = null
var _rows: VBoxContainer = null
var _scroll: ScrollContainer = null
var _why: Label = null
var _cost: CoinLabel = null
var _fill_row: HBoxContainer = null
var _fill_cost: CoinLabel = null


func setup(p_flow: GameFlow, p_place: StringName) -> void:
	flow = p_flow
	place = p_place
	name = "AgainCard"
	var card := StoneKit.slate(14)
	card.custom_minimum_size.x = NARROW if place == SameAgain.MARKET else W
	add_child(card)
	var col := UiTheme.vbox(8)
	card.add_child(col)
	_scroll = UiTheme.vscroll()
	col.add_child(_scroll)
	_rows = UiTheme.vbox(4)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	_why = UiTheme.make_label("", 16, LACK)
	_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_why)
	var line := UiTheme.hbox(12)
	col.add_child(line)
	key = UiTheme.make_stone_button("", press, true, KEY, 18)
	key.name = "Again"
	line.add_child(key)
	_cost = CoinLabel.make(0, 19, StoneKit.GOLD)
	_cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_cost)
	_fill_row = UiTheme.hbox(12)
	col.add_child(_fill_row)
	fill_key = UiTheme.make_stone_button("", fill, false, KEY, 17)
	fill_key.name = "Fill"
	_fill_row.add_child(fill_key)
	_fill_cost = CoinLabel.make(0, 18, StoneKit.GOLD)
	_fill_cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fill_row.add_child(_fill_cost)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			armed = false)
	refresh()


## 摆好就算数的三处
func lays() -> bool:
	return place in [SameAgain.BREW, SameAgain.POT, SameAgain.STALL]


func refresh() -> void:
	visible = AgainDesk.open(flow, place)
	armed = armed and visible
	shown = AgainDesk.plan(flow, place) if armed else {}
	var miss := int(shown.get("miss", 0))
	var listing := armed and (not lays() or miss > 0)
	UiTheme.clear_children(_rows)
	for r: Dictionary in shown.get("rows", []) if listing else []:
		var short := int(r["miss"]) > 0
		_rows.add_child(StoneKit.row(Names.of(flow.items.get_def(r["id"])),
			"×%d  %s" % [r["n"], UiText.t("same.lack") % r["miss"]] if short else "×%d" % r["n"], LACK if short else StoneKit.GOLD, 17))
	_scroll.visible = listing
	_scroll.custom_minimum_size.y = minf(_rows.get_minimum_size().y, ROWS_H)
	var why := String(shown.get("why", ""))
	_why.text = why
	_why.visible = why != ""
	key.text = UiText.t("same.key")
	if armed and not lays():
		key.text = UiText.t("same.buy") if place == SameAgain.MARKET else UiText.t("same.forge") % shown["count"]
	key.disabled = why != "" or place == SameAgain.BREW and flow.meta.canteen.barrel.is_sealed() \
		or place == SameAgain.STALL and visible and flow.meta.stall.gaps_of(AgainDesk.cells(flow, place)).is_empty()
	_cost.visible = armed and not lays() and int(shown["cost"]) > 0
	_cost.amount = int(shown.get("cost", 0))
	_cost.short = flow.meta.funds < _cost.amount
	var fills: Dictionary = shown.get("fill", {})
	_fill_row.visible = not fills.is_empty()
	fill_key.text = UiText.t("same.fill") % fills.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	fill_key.disabled = String(shown.get("fill_why", "")) != ""
	fill_key.tooltip_text = String(shown.get("fill_why", ""))
	_fill_cost.amount = int(shown.get("fill_cost", 0))
	_fill_cost.short = flow.meta.funds < _fill_cost.amount


## 点【照上回】
func press() -> void:
	if lays():
		armed = true
		_lay()
		return
	if not armed:
		armed = true
		refresh()
		return
	var was := shown
	var why := AgainDesk.go(flow, place, was["key"])
	armed = why != ""
	if why != "":
		NoticeLayer.post(self, why)
	elif place == SameAgain.FORGE:
		NoticeLayer.post(self, UiText.t("smithy.forged") % ("%s ×%d" % [Names.of(flow.items.get_def(was["out"])), was["count"]]))
	else:
		NoticeLayer.post(self, UiText.t("same.bought") % [was["rows"].reduce(func(a: int, r: Dictionary) -> int: return a + int(r["n"]) - int(r["miss"]), 0), was["cost"], flow.meta.funds])
	_after()


## 点【补齐】：买来就接着摆好
func fill() -> void:
	var why := AgainDesk.fill(flow, place, shown["key"])
	if why != "":
		NoticeLayer.post(self, why)
	elif lays():
		_lay()
		return
	_after()


func _lay() -> void:
	if place == SameAgain.POT:
		flow.canteen_again()
	elif place == SameAgain.STALL:
		if not flow.stall_again():
			NoticeLayer.post(self, UiText.t("brew.why_save"))
	else:
		flow.brew(&"again")
	_after()


func _after() -> void:
	refresh()
	acted.emit()
