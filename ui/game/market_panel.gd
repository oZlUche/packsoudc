## 251：基地「集市」页（[Market]）。补充一 §10.1（作者 14:49；15:57 第三版）：木凉棚 —— 货散放在一张透视的大平桌上、前后两排（[MarketStage]：底图 + `market/layout.json`
## 的货位 foot / scale，按级数取前 4 / 6 / 8 个），每个货位是一块只有那件大小的小棋盘（作者 10-31「集市的物品格子要设计成透明的」：不套框、不铺内垫、不画格缝，货直接摆在桌上），货前面平放一张金币价签（[PriceTag] 金币式），卖掉的盖「已售」；
## 钱袋读数是金币 + 数字（[CoinLabel]）。页面上不写等级（在科技页）；没点出集市只画空棚 + 一块签说去科技页点。
## 买法不变：双击 / 右键「买下」（价钱是金币 + 数字）；买到的进仓库（包进包架），钱不够 / 仓库满说一句。
## 补充二 §12.1（作者 10-25 14:20「集市里不需要显示仓库」）：整页，不露仓库（[constant MetaScreen.SHELF_TABS] 里没有它），告示说「进了仓库」；底图 1300×950 定稿
## 270（作者 2026-10-31）分摊位：左列六颗摊位木牌（铁匠铺那套 [CatKey]），记住上次看的（[member MetaState.market_stall]）。
## 固定摊 → [StallView]（通用底图 + 货格 + 翻页，货单 [method Market.catalogue]，不断货）；散货摊 → 这座木凉棚，钱牌下多一颗【换货】（[RefreshKey]），
## 货的右键菜单多「锁定 / 解锁」，锁着的货左上一枚小锁（230 那枚）
extends VBoxContainer

## StallView 只读；这里只替换其建页实例来源为预览编号，避免陈列或定位分配真实编号。
class PreviewStallView extends StallView:
	func _build_page() -> void:
		for v in _views:
			v.queue_free()
		for p in _prices:
			p.queue_free()
		_views.clear()
		_prices.clear()
		_ids.clear()
		var from := first_index()
		for j in range(from, mini(_defs.size(), from + per_page())):
			var def := _defs[j]
			var grid := GridInventory.new(def.shape.size_rotated(0) if def.shape != null else Vector2i.ONE, 0, false)
			grid.place(ItemInstance.create_preview(def, 0, j - from + 1), Vector2i.ZERO, 0)
			var view := InventoryView.make(grid, font)
			var id := def.id
			view.item_double_clicked.connect(func(_v: ContainerView, _uid: int): if on_buy.is_valid(): on_buy.call(id))
			view.actions_for = func(_uid: int) -> Array: return actions_for.call(id) if actions_for.is_valid() else []
			stage.add_child(view)
			view.idle_tint = false
			BoardFrame.mark(view, stage, StallView.CLEAR_SEAMS)
			var price_n: int = _price_of.call(def) if _price_of.is_valid() else 0
			var price := PriceTag.coins(price_n)
			price.title = Names.of(def)
			price.poor = funds.amount < price_n
			view.tracked_ids = tracked
			stage.add_child(price)
			_views.append(view)
			_prices.append(price)
			_ids.append(id)
			if tip != null:
				tip.watch(view)
		_place()

signal changed()
signal nursery_requested(plot: int)
signal expedition_requested()

## 货位格子边长至少这么大（像素；面板太窄时）—— 不小于框能套的最窄一格（[constant BoardFrame.MIN_SIDE]，再窄框会被裁）
const CELL_MIN := BoardFrame.MIN_SIDE
## 作者 10-31：透明格 —— 格缝和亮线都不画（格子区本来就没底）
const CLEAR_SEAMS := {"seam_alpha": 0.0, "hi_alpha": 0.0, "empty_alpha": 0.0}
## 价签离货底多远（平放在货前面）
const TAG_GAP := 2.0
## 作者 10-31 14:56：武器横放后一件货最宽多少（设计像素，前排货位间距约 235–255），超了按比例缩格子
const LIE_MAX_W := 240.0
## 卖掉的货压多灰（UI替换美术 10-25：货还在、压灰，章盖在价签上）
const SOLD_TINT := Color(0.55, 0.55, 0.55, 0.75)
## 补充二（12.1 补二）：「每局回来换一批货」钉在左柱上的便条（底图里没画；设计像素、略斜），便条按整页缩放整块缩
const RESTOCK_AT := Rect2(66, 250, 190, 78)
const RESTOCK_TILT := -0.06
## 便条最高挪到这（设计像素：凉棚横梁下沿）
const RESTOCK_TOP := 180.0
## 钱牌上金币 + 数字的字号 = 钱牌高的这么多倍（整页跟着缩放）
const FUNDS_FONT := 0.55
## 270：【换货】键的左上角（凉棚底图像素，钱牌正下方）
const REFRESH_AT := Vector2(1076, 196)
## 摊位木牌之间的空、木牌列与摊之间的空（原尺寸）
const KEY_GAP := 6.0
const KEYS_GAP := 12
## 木牌列顶上让出多少（原尺寸，同铁匠铺木牌在底图里的高度）
const KEYS_TOP := 128.0
## 木牌跟着整页缩放：按凉棚底图的高算
const PERGOLA_H := 950.0

var flow: GameFlow = null
## 282：散货摊的摊主（固定摊不站人；跟着散货摊的台子一起显隐）
var npc: NpcBadge = null
var _extra: OptionButton = null
var font: Font = null
var _stage: MarketStage = null
var _funds: CoinLabel = null
var _capacity: PanelContainer
var _capacity_text: Label
var _note: PanelContainer = null
var _restock: PanelContainer = null
## 离下一回大集还有几次出征（作者 2026-12-24）
var _fair_note: PanelContainer = null
var _fair_text: Label = null
var _views: Array[InventoryView] = []
var _frames: Array[Control] = []
## 作者 2026-12-05：每件货摆在哪个货位（[method spot_order]）
var _slot_spot: Array[int] = []
var _prices: Array[PriceTag] = []
var _tip: HoverTip = null
var _refresh: RefreshKey = null
var _order: OptionButton = null
## 270：左列摊位木牌（摊 id → 键）、木牌列顶上的空、固定摊那一页、两页共用的格子（摊在这里面切）
var _keys: VBoxContainer = null
var _keys_top: Control = null
var _stall_keys: Dictionary = {}
var _stall: StallView = null
var _charm_key: Button = null
var _body: Control = null
var _stall_id: StringName = &""
## 开着的「按数量买」小窗（测试看）
var qty_modal: QtyBuyModal = null
var wish_list := preload("res://ui/widgets/market_wish_list.gd").new()
var carry_list: CarrySupplyList = preload("res://ui/widgets/carry_supply_list.gd").new()
var _supply_active: bool = false
var _tracked: Dictionary = {}
var _slot_shown_ids: Array[StringName] = []
var _shown_market_seed: int = 0
var _located_view: InventoryView = null


## AGAIN-01
const AgainCard := preload("res://ui/widgets/again_card.gd")
var again: AgainCard = null


func setup(p_flow: GameFlow, p_font: Font) -> void:
	flow = p_flow
	font = p_font
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := UiTheme.hbox(KEYS_GAP)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(row)
	var col := UiTheme.vbox(0)
	row.add_child(col)
	_keys_top = Control.new()
	_keys_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_keys_top)
	_keys = UiTheme.vbox(int(KEY_GAP))
	col.add_child(_keys)
	for st in Market.stalls():
		var key := CatKey.make(Names.of(st), show_stall.bind(st.id))
		_keys.add_child(key)
		_stall_keys[st.id] = key
	_charm_key = CatKey.make(UiText.t("old_charm.stall"), open_charms)     # CHARM-ID-01
	(_charm_key as CatKey).toggle_mode = false
	_keys.add_child(_charm_key)
	_body = Control.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.resized.connect(_place)
	row.add_child(_body)
	_stage = MarketStage.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.custom_minimum_size = Vector2(240, 320)
	_stage.sign_text = Names.of(Market.stall(Market.LOOSE))
	_stage.resized.connect(_place)
	_body.add_child(_stage)
	_stall = PreviewStallView.new()
	_stall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stall.font = font
	_stall.on_buy = func(id: StringName): ask_qty(id)     # 作者 12-05：双击 / 右键弹「按数量买」
	_stall.actions_for = _listed_actions
	_body.add_child(_stall)
	_capacity = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 12, 4, 12, 4)
	_capacity_text = Label.new()
	_capacity.add_child(_capacity_text)
	_body.add_child(_capacity)
	_fair_note = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 12, 4, 12, 4)
	_fair_note.name = "FairNote"
	_fair_text = Label.new()
	_fair_note.add_child(_fair_text)
	_body.add_child(_fair_note)
	flow.meta.warehouse.changed.connect(_update_capacity)
	_stall.stage.resized.connect(_place_capacity)
	_funds = CoinLabel.make(0, 18)
	_funds.centered = true
	_funds.tooltip_text = UiText.t("hud.wallet")
	_stage.add_child(_funds)
	_refresh = RefreshKey.new()
	_refresh.tooltip_text = UiText.t("market.locked")
	_refresh.pressed.connect(refresh)
	_stage.add_child(_refresh)
	_order = OptionButton.new()     # TECH-TREE-01：订货格要哪一类
	_order.name = "OrderKind"
	_order.focus_mode = Control.FOCUS_NONE
	_order.fit_to_longest_item = false
	_order.tooltip_text = UiText.t("market.order_tip")
	UiTheme.dress_wood_option(_order, 15)
	_order.item_selected.connect(func(i: int) -> void: order_kind(StringName(String(_order.get_item_metadata(i)))))
	_stage.add_child(_order)
	_extra = OptionButton.new()     # NPC-01：店主多摆的那一件要哪一类
	_extra.name = "ExtraKind"
	_extra.focus_mode = Control.FOCUS_NONE
	_extra.fit_to_longest_item = false
	_extra.tooltip_text = UiText.t("regular.extra_tip")
	UiTheme.dress_wood_option(_extra, 15)
	_extra.item_selected.connect(func(i: int) -> void: flow.choose_extra_kind(StringName(String(_extra.get_item_metadata(i)))))
	_stage.add_child(_extra)
	_tip = HoverTip.new()
	_tip.top_level = true     # 不占排版
	add_child(_tip)
	_stall.tip = _tip
	_restock = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_SUMMARY_NOTE, 10, 6, 10, 6)
	UiTheme.apply_tone(_restock, UiTheme.PANEL_SUMMARY_NOTE)
	_restock.rotation = RESTOCK_TILT
	var rl := Label.new()
	rl.text = UiText.t("market.restock_note")
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_restock.add_child(rl)
	_stage.add_child(_restock)
	npc = NpcBadge.make(NpcDef.STALL_KEEPER, flow.meta, flow.items)
	npc.note_above = true
	npc.flow = flow     # NPC-01
	npc.on_done = func(_got: ItemInstance): changed.emit()
	_stage.add_child(npc)
	carry_list.locate_requested.connect(_on_wish_locate)
	carry_list.plot_requested.connect(_on_plot_requested)
	carry_list.close_requested.connect(close_carry_supply)
	carry_list.return_requested.connect(_return_from_supply)
	add_child(carry_list)
	add_child(wish_list)
	wish_list.edit_requested.connect(set_wish)
	wish_list.plot_requested.connect(_on_plot_requested)
	wish_list.locate_requested.connect(_on_wish_locate)
	again = AgainCard.new()
	again.setup(flow, SameAgain.MARKET)
	again.acted.connect(func() -> void: changed.emit())
	var under := Control.new()     # 不占排版：挂在木牌下面
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(under)
	under.add_child(again)
	flow.meta.changed.connect(rebuild)
	if not flow.run_changed.is_connected(_on_run_changed):
		flow.run_changed.connect(_on_run_changed)
	if not visibility_changed.is_connected(_on_visibility_changed):
		visibility_changed.connect(_on_visibility_changed)
	var last := flow.meta.market_stall
	_stall_id = last if _stall_keys.has(last) else (Market.stalls()[0].id if not Market.stalls().is_empty() else Market.LOOSE)
	rebuild()


## 270：翻到这个摊（左列的木牌）；记下来，下回进集市还是它
func _update_capacity() -> void:
	var free := 0
	var total := 0
	for page in flow.meta.warehouse.pages:
		free += page.free_cell_count()
		total += page.usable_cell_count()
	_capacity_text.text = UiText.t("market.capacity") % [free, total]
	_fair_note.visible = flow.fair_listed()
	if _fair_note.visible:
		var left := CampFair.runs_left(flow.meta)
		_fair_text.text = UiText.t("fair.on") if flow.fair_open() else UiText.t("fair.until_1") if left == 1 else UiText.t("fair.until") % left
	_place_capacity()


func _place_capacity() -> void:
	if _capacity == null:
		return
	var surface := _stage if on_loose() else _stall.stage
	var funds := surface.to_local_rect(surface.layout().get("funds", {}))
	_capacity.size = _capacity.get_combined_minimum_size()
	_capacity.position = (surface.position + Vector2(funds.position.x - 18 - _capacity.size.x, funds.get_center().y - _capacity.size.y * 0.5)).round()
	_fair_note.size = _fair_note.get_combined_minimum_size()
	if on_loose() or not _fair_note.visible:
		_fair_note.position = _capacity.position - Vector2(_fair_note.size.x + 12, 0)
		return
	# 固定摊的横梁左边是分类键，并排会盖住最后一颗，两块牌上下叠着放
	var half := (_capacity.size.y + 4) * 0.5
	_fair_note.position = Vector2(_capacity.get_rect().end.x - _fair_note.size.x, _capacity.position.y - half).round()
	_capacity.position.y = roundf(_capacity.position.y + half)


func show_stall(id: StringName) -> void:
	if not _stall_keys.has(id):
		return
	var changed_stall := _stall_id != id
	_stall_id = id
	flow.meta.market_stall = id
	rebuild(not changed_stall)


## CHARM-ID-01：见过蒙尘的护符，左列才多这一颗
func open_charms() -> CharmStallModal:
	var stall := CharmStallModal.open(self, flow, font)
	FirstWindow.offer(stall, flow, &"charm_stall")
	return stall


func stall_id() -> StringName:
	return _stall_id


func open_carry_supply() -> void:
	_supply_active = true
	wish_list.hide()
	carry_list.visible = true
	_refresh_carry_supply()


func close_carry_supply() -> void:
	_supply_active = false
	carry_list.visible = false
	wish_list.visible = not flow.meta.market_wishes.is_empty()


func supply_active() -> bool:
	return _supply_active


func carry_supply_plan() -> Dictionary:
	return carry_list.shown_plan()


func _return_from_supply() -> void:
	close_carry_supply()
	expedition_requested.emit()


func _on_run_changed(_run: RunState) -> void:
	if _supply_active:
		close_carry_supply()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree() and _supply_active:
		close_carry_supply()


func _refresh_carry_supply() -> void:
	if _supply_active:
		wish_list.hide()
		carry_list.show_plan(CarrySupplyPlan.current(flow))


## 现在看的是不是散货摊
func on_loose() -> bool:
	var st := Market.stall(_stall_id)
	return st == null or not st.fixed


## 货变了（买了、换货、升级、换摊）：重摆。[param keep_page] 固定摊留在当前页
func rebuild(keep_page: bool = true) -> void:
	if _stage == null:
		return
	_refresh_wishes()
	again.refresh()
	_place_again.call_deferred()
	for id in _stall_keys:
		var key := _stall_keys[id] as Button
		key.set_pressed_no_signal(id == _stall_id)
		key.queue_redraw()
	_charm_key.visible = not flow.dusty_charms().is_empty() or CodexMet.has(CodexMet.OLD_CHARM, flow.meta, null, flow.chapters)
	var loose := on_loose()
	_stage.visible = loose
	_stall.visible = not loose
	if not loose and npc != null:
		npc.close()
	if not loose:
		var st := Market.stall(_stall_id)
		var defs: Array[ItemDef] = []
		for id in Market.catalogue(flow.market(), flow.items, st, Market.level(flow.meta)):
			defs.append(flow.items.get_def(id))
		_stall.tooltip_text = UiText.t("market.stall_tip")
		_stall.tracked = tracked_ids()
		_stall.show_stall(defs, func(d: ItemDef) -> int: return Market.price_of(flow.market(), d), flow.meta.funds, keep_page, _stall_id)
	for f in _frames:
		f.queue_free()
	for p in _prices:
		p.queue_free()
	if _note != null:
		_note.queue_free()
		_note = null
	_views.clear()
	_frames.clear()
	_prices.clear()
	_slot_shown_ids.clear()
	_located_view = null
	_shown_market_seed = int(flow.meta.market_seed)
	_stage.tooltip_text = UiText.t("market.restock_tip")
	_funds.amount = flow.meta.funds
	_update_capacity()
	_refresh.price = Market.refresh_cost(flow.meta, flow.market())
	_refresh.poor = Market.can_refresh(flow.meta, flow.market(), flow.items) != ""
	_fill_order()
	_fill_extra()
	_refresh.tooltip_text = UiText.t("market.locked")     # 钱不够：键压灰、价钱写红就是了，悬停照旧说换什么
	_tracked = tracked_ids()
	if flow.meta.market_stock.is_empty():
		_note = _make_note(UiText.t("market.empty"))
	else:
		var n := mini(flow.meta.market_stock.size(), _stage.spots(flow.meta.market_stock.size()).size())
		for i in n:
			_add_spot(i)
	_place()


## AGAIN-01：【照上回】在左列木牌下面，右缘不压货架
func _place_again() -> void:
	again.reset_size()
	again.position = Vector2(minf(0.0, _keys.size.x - again.size.x), 14)


func _add_spot(i: int) -> void:
	var def := Market.def_at(flow.meta, flow.items, i)
	var shown_id: StringName = def.id if def != null else &""
	var round_seed: int = _shown_market_seed
	_slot_shown_ids.append(shown_id)
	var rot := lie_flat_rot(def)
	var size_ := def.shape.size_rotated(rot) if def != null and def.shape != null else Vector2i.ONE
	var grid := GridInventory.new(size_, 0, false)
	var sold := Market.is_sold(flow.meta, i)
	if def != null:
		var shown := ItemInstance.create_preview(def, 0, i + 1)
		shown.set_locked(Market.is_locked(flow.meta, i))     # 270：锁着的货左上画 230 那枚小锁
		grid.place(shown, Vector2i.ZERO, rot)     # 卖掉的也摆着（压灰），「已售」章盖在价签上
	var view := InventoryView.make(grid, font)
	view.item_double_clicked.connect(func(_v: ContainerView, _uid: int): _buy_spot(i, shown_id, round_seed))
	view.actions_for = func(_uid: int) -> Array: return [_buy_action(i), _lock_action(i)]
	if sold:
		view.modulate = SOLD_TINT
	_stage.add_child(view)
	view.idle_tint = true     # 作者 2026-12-05：货下面铺稀有度底色（只铺货占的格，格缝照旧不画）
	BoardFrame.mark(view, _stage, CLEAR_SEAMS)     # 作者 10-31：格子透明 —— 屏自己的桌面就是底（227 守门认它）
	var frame: Control = view
	var price := PriceTag.coins(Market.price_of(flow.market(), def))
	price.title = Names.of(def) if def != null else ""     # 作者 2026-12-05：价签上写货名
	var back := Regulars.resale(flow.meta, def, flow.sell_ratio())     # NPC-01
	if back >= 0:
		price.suffix = UiText.t("regular.resale") % back
	view.tracked_ids = _tracked
	price.sold = sold
	price.poor = not sold and flow.meta.funds < price.coin
	_stage.add_child(price)
	_views.append(view)
	_frames.append(frame)
	_prices.append(price)
	_tip.watch(view)


## 作者 2026-12-05（选 A）：科技页追踪着的那项科技还缺的材料（道具 id → true）；没追踪 / 不缺 = 空
func tracked_ids() -> Dictionary:
	var out := {}
	if flow.meta.tracked_tech == &"":
		return out
	var short := TechTarget.shortfall(flow.meta, TechService.find(flow.tech_defs, flow.meta.tracked_tech))
	for key in short.get("items", {}):
		out[StringName(String(key))] = true
	return out


## 作者 2026-12-05：货摆到哪个货位 —— 只用前 N 个货位，高的（行多的）先占后排（foot.y 小的），矮的放前排，免得前排高个挡住后排；
## 一样高的按上货顺序。返回每件货（按上货下标）对应的货位下标
static func spot_order(sizes: Array, spots: Array) -> Array[int]:
	var n := mini(sizes.size(), spots.size())
	var spot_ids: Array = range(n)
	spot_ids.sort_custom(func(a: int, b: int) -> bool:
		var ya := float((spots[a].get("foot", [0, 0]) as Array)[1])
		var yb := float((spots[b].get("foot", [0, 0]) as Array)[1])
		return ya < yb if ya != yb else a < b)
	var items: Array = range(n)
	items.sort_custom(func(a: int, b: int) -> bool:
		var ha := (sizes[a] as Vector2i).y
		var hb := (sizes[b] as Vector2i).y
		return ha > hb if ha != hb else a < b)
	var out: Array[int] = []
	out.resize(n)
	for k in n:
		out[items[k]] = spot_ids[k]
	return out


## 作者 2026-12-05「摊上的道具全部等比缩小，保证不重叠」：所有货的格子乘同一个系数（≤ 1，后排小前排大的透视照旧），
## 取两两外框都不重叠（贴边算不重叠）的最大系数。[param feet] 货底中点，[param sizes] 格数，[param cells] 不缩时的格子边长
static func fit_scale(feet: Array, sizes: Array, cells: Array) -> float:
	if _clear(feet, sizes, cells, 1.0):
		return 1.0
	var lo := 0.0
	var hi := 1.0
	for _i in 20:
		var mid := (lo + hi) * 0.5
		if _clear(feet, sizes, cells, mid):
			lo = mid
		else:
			hi = mid
	return lo


static func _clear(feet: Array, sizes: Array, cells: Array, k: float) -> bool:
	for i in feet.size():
		for j in range(i + 1, feet.size()):
			if overlap_share(rect_at(feet[i], sizes[i], cells[i] * k), rect_at(feet[j], sizes[j], cells[j] * k)) > 0.001:
				return false
	return true


## 一件货摆在桌上的外框：底中点 [param foot]、[param cells] 格、每格 [param cell] 像素
static func rect_at(foot: Vector2, cells: Vector2i, cell: float) -> Rect2:
	var w := cells.x * cell
	var h := cells.y * cell
	return Rect2(foot.x - w * 0.5, foot.y - h, w, h)


## 两个外框的重叠面积占小的那个的多少（0～1）
static func overlap_share(a: Rect2, b: Rect2) -> float:
	var small := minf(a.get_area(), b.get_area())
	if small <= 0.0:
		return 0.0
	return a.intersection(b).get_area() / small


## 第 [param i] 件货摆在哪个货位
func spot_of(i: int) -> int:
	return _slot_spot[i] if i < _slot_spot.size() else i


## 作者 10-31 14:56：武器横放在桌上 —— 竖着长的（行比列多）转 90°，长边贴桌面；别的货不转
static func lie_flat_rot(def: ItemDef) -> int:
	if def == null or def.shape == null or not def.tags.has(&"weapon"):
		return 0
	var s := def.shape.size_rotated(0)
	return 1 if s.y > s.x else 0


## 一块签（没点出集市 / 今日没货）：浅底纸牌、墨字，摆在头一张木台的位置
func _make_note(text: String) -> PanelContainer:
	var plate := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 14, 8, 14, 8)
	UiTheme.set_tone(plate, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 220
	plate.add_child(l)
	_stage.add_child(plate)
	return plate


## 照棚子的摆法放货位、价签、钱袋读数（棚子大小变了也走这里）：货底中点落在货位的 `foot`、格子按 `scale` 缩（后排小、前排大），
## 价签平放在货前面；后排先画、前排压在上面；价签一律压在所有货上面（前排大件不挡后排价签，UI替换美术 v4.44 验收）
func _place() -> void:
	if _body == null:
		return
	if _body.size.y > 0.0:
		var kk := clampf(_body.size.y / PERGOLA_H, 0.5, 1.0)
		_keys_top.custom_minimum_size.y = roundf(KEYS_TOP * kk)
		CatKey.space(_keys, maxi(2, roundi(KEY_GAP * kk)))
		for id in _stall_keys:
			var key := _stall_keys[id] as Button
			if key is CatKey:
				(key as CatKey).scale_k = kk
		(_charm_key as CatKey).scale_k = kk
	_place_again()
	if _stage.size.x <= 0.0:
		return
	var layout := _stage.layout()
	var fr := _stage.to_local_rect(layout.get("funds", {}))
	_funds.size = fr.size
	_funds.position = fr.position
	_place_capacity()
	_funds.font_size = maxi(14, roundi(fr.size.y * FUNDS_FONT))
	if npc != null and layout.has("npc"):
		npc.fit(_stage.to_local_rect(layout["npc"]))
	_refresh.scale_k = _stage.scale_factor()
	_refresh.position = _stage.at(REFRESH_AT)
	_extra.size = _extra.get_combined_minimum_size()
	_order.size = _order.get_combined_minimum_size()
	_order.position = _refresh.position + Vector2(_refresh.size.x - _order.size.x, -_order.size.y - 6.0)
	_extra.position = _refresh.position + Vector2(_refresh.size.x - _extra.size.x, -_extra.size.y - 6.0 - (_order.size.y + 6.0 if _order.visible else 0.0))
	_restock.position = _stage.at(RESTOCK_AT.position)
	_restock.size = RESTOCK_AT.size
	_restock.scale = Vector2.ONE * _stage.scale_factor()
	if _note != null:
		var ns := _note.get_combined_minimum_size()
		_note.size = ns
		_note.position = Vector2((_stage.size.x - ns.x) * 0.5, _stage.size.y * 0.4)
	var spots := _stage.spots(_views.size())
	_slot_spot = spot_order(_views.map(func(v: InventoryView) -> Vector2i: return v.inventory.size), spots)
	# 前后排各自留出价签高度。沿用货位的左右顺序和透视比例。
	var cells: Array[float] = []
	var feet: Array[Vector2] = []
	var scale_k := _stage.scale_factor()
	var tag_h := 0.0
	for price in _prices:
		price.max_w = floorf((LIE_MAX_W - 12) * scale_k)
		tag_h = maxf(tag_h, price.size.y)
	for i in _views.size():
		var spot: Dictionary = spots[_slot_spot[i]]
		var foot := _stage.foot_of(spot)
		var def := Market.def_at(flow.meta, flow.items, i)
		if def != null and not def.tags.has(&"weapon"):
			cells.append(InventoryView.CELL)
			feet.append(foot)
			continue
		feet.append(foot)
		# 每件只受自身货位约束，单格小物保留所在排的原始格径。
		var shape := _views[i].inventory.size
		var available := 207 * scale_k - tag_h - TAG_GAP - 12.0
		var limit := minf((LIE_MAX_W - 12) * scale_k / shape.x, available / shape.y)
		cells.append(maxf(CELL_MIN, floorf(minf(_stage.cell_of(spot), limit))))
	# 后排先给大件留足净高，前排的物品顶部避开所有后排价签。
	# 同排四格宽的大件相邻时，只平移货位，不压缩道具。
	var sorted := range(feet.size())
	sorted.sort_custom(func(a: int, b: int): return feet[a].x < feet[b].x)
	var edges := [0.0, 0.0]
	for i in sorted:
		var row := 0 if spots[_slot_spot[i]].foot[1] < 600 else 1
		var half: float = maxf(cells[i] * _views[i].inventory.size.x, _prices[i].size.x) * 0.5
		feet[i].x = maxf(feet[i].x, edges[row] + half + 4)
		edges[row] = feet[i].x + half
	var front_top := 0.0
	for i in feet.size():
		if spots[_slot_spot[i]].foot[1] < 600:
			feet[i].y = maxf(feet[i].y, _stage.at(Vector2(0, 320)).y + cells[i] * _views[i].inventory.size.y)
			front_top = maxf(front_top, feet[i].y + TAG_GAP + tag_h + 8)
	for i in feet.size():
		if spots[_slot_spot[i]].foot[1] >= 600:
			feet[i].y = maxf(feet[i].y, front_top + cells[i] * _views[i].inventory.size.y)
	var order: Array = []
	for i in _views.size():
		var foot := feet[i]
		_views[i].cell_px = cells[i]
		var frame := _frames[i]
		frame.size = frame.get_combined_minimum_size()
		frame.position = Vector2(foot.x - frame.size.x * 0.5, foot.y - frame.size.y)
		var price := _prices[i]
		price.position = Vector2(foot.x - price.size.x * 0.5, foot.y + TAG_GAP)
		order.append([foot.y, i])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for o in order:
		_stage.move_child(_frames[o[1]], -1)
	for o in order:
		_stage.move_child(_prices[o[1]], -1)
	_lift_note()


## 游戏测试 v4.91（3）：「每局回来换一批货」便条别被后排的货（包位那只包）挡住 —— 挡着就往上挪（最高到横梁下 [constant RESTOCK_TOP]），
## 再挡也压在货上面画
func _lift_note() -> void:
	var k := _stage.scale_factor()
	var r := Rect2(_stage.at(RESTOCK_AT.position), RESTOCK_AT.size * k)
	var y := r.position.y
	for f in _frames:
		var fr := Rect2(f.position, f.size)
		if fr.position.x < r.end.x and fr.end.x > r.position.x and fr.end.y > r.position.y and fr.position.y < r.end.y:
			y = minf(y, fr.position.y - r.size.y - TAG_GAP)
	_restock.position.y = maxf(_stage.at(Vector2(0, RESTOCK_TOP)).y, y)
	_stage.move_child(_restock, -1)


## 测试看
func restock_note() -> Control:
	return _restock


func _buy_action(i: int) -> ItemActions.Action:
	var def := Market.def_at(flow.meta, flow.items, i)
	var shown_id: StringName = _slot_shown_ids[i] if i >= 0 and i < _slot_shown_ids.size() else &""
	var round_seed: int = _shown_market_seed
	var a := ItemActions.make(&"buy", UiText.t("act.buy_coin"), func(): _buy_spot(i, shown_id, round_seed))
	a.coin = Market.price_of(flow.market(), def)     # 补充一：价钱是金币 + 数字
	var why := Market.can_buy(flow.meta, flow.market(), flow.items, i)
	return a if why == "" else ItemActions.disable(a, why)


## 270：锁定 / 解锁散货摊第 i 格（卖掉的灰着）
func _lock_action(i: int) -> ItemActions.Action:
	var on := Market.is_locked(flow.meta, i)
	var a := ItemActions.make(&"lock", UiText.t("act.unlock" if on else "act.lock"), func(): toggle_lock(i))
	return ItemActions.disable(a, UiText.t("market.sold_out")) if Market.is_sold(flow.meta, i) else a


func toggle_lock(i: int) -> bool:
	var on := flow.toggle_market_lock(i)
	changed.emit()
	return on


## NPC-01：店主那三段办完才有
func _fill_extra() -> void:
	_extra.visible = Regulars.has_perk(flow.meta, NpcDef.SHOPKEEPER)
	if not _extra.visible:
		return
	_extra.clear()
	for kind: StringName in [&""] + Market.order_kinds(flow.market()):
		_extra.add_item(UiText.t("regular.extra") % (UiText.t("regular.extra_any") if kind == &"" else Glossary.tag_name(kind)))
		_extra.set_item_metadata(_extra.item_count - 1, String(kind))
		if kind == Regulars.extra_kind(flow.meta):
			_extra.select(_extra.item_count - 1)


## TECH-TREE-01：订货格的大类单子 —— 没货的灰着；没选这种进货法就收起
func _fill_order() -> void:
	_order.visible = Market.order_on(flow.meta)
	if not _order.visible:
		return
	_order.clear()
	for kind: StringName in [&""] + Market.order_kinds(flow.market()):
		_order.add_item(UiText.t("market.order") % (UiText.t("market.order_off") if kind == &"" else Glossary.tag_name(kind)))
		var i := _order.item_count - 1
		_order.set_item_metadata(i, String(kind))
		_order.set_item_disabled(i, kind != &"" and Market.order_candidates(flow.meta, flow.market(), flow.items, kind).is_empty())
		if kind == flow.meta.market_order:
			_order.select(i)


func order_kind(kind: StringName) -> bool:
	var ok := flow.order_market(kind)
	rebuild()
	return ok


## 270：花钱换货；返回空串 = 换了，否则是原因（说一句）
func refresh() -> String:
	var why := flow.refresh_market()
	if why != "":
		NoticeLayer.post(self, why)     # 说一句（基地的告示卷轴）
	changed.emit()
	return why


## 270：固定摊这一件的「买下」（金币 + 价钱）
func _listed_action(id: StringName) -> ItemActions.Action:
	var a := ItemActions.make(&"buy", UiText.t("act.buy_coin"), func(): ask_qty(id))
	a.coin = Market.price_of(flow.market(), flow.items.get_def(id))
	var why := Market.can_buy_listed(flow.meta, flow.market(), flow.items, Market.stall(_stall_id), id)
	return a if why == "" else ItemActions.disable(a, why)


## 作者 2026-12-05：固定摊的货右键 / 双击 / 悬浮窗【买下】—— 弹「按数量买」小窗（上限 = 仓库还放得下几件、金币够买几件，取小）；
## 一件也买不了就照旧说一句原因。返回开出来的窗（没开 null）
func ask_qty(id: StringName) -> QtyBuyModal:
	var why := Market.can_buy_listed(flow.meta, flow.market(), flow.items, Market.stall(_stall_id), id)
	if why != "":
		_say_bought(flow.items.get_def(id), why)
		return null
	var def := flow.items.get_def(id)
	var limits := Market.qty_limits(flow.meta, flow.market(), def)
	limits["capacity"] = _capacity_text.text
	qty_modal = QtyBuyModal.open(self, def, Market.price_of(flow.market(), def), limits, font,
		func(n: int) -> void: buy_listed_n(id, n))
	return qty_modal


## 一次买 [param n] 件；返回买到几件（0 = 没买成，说原因）
func buy_listed_n(id: StringName, n: int) -> int:
	var def := flow.items.get_def(id)
	var got := flow.buy_listed_n(_stall_id, id, n)
	if got <= 0:
		var why := Market.can_buy_listed(flow.meta, flow.market(), flow.items, Market.stall(_stall_id), id)
		_say_bought(def, why if why != "" else UiText.t("market.full"))
	else:
		NoticeLayer.post(self, UiText.t("market.bought_n") % [Names.of(def), got, Market.price_of(flow.market(), def) * got, flow.meta.funds])
	changed.emit()
	return got


## 270：买固定摊的一件（货单不减）；返回空串 = 买了，否则是原因（说一句）
func buy_listed(id: StringName) -> String:
	var def := flow.items.get_def(id)
	var why := flow.buy_listed(_stall_id, id)
	_say_bought(def, why)
	changed.emit()
	return why


func _say_bought(def: ItemDef, why: String) -> void:
	var name_ := Names.of(def) if def != null else ""
	NoticeLayer.post(self, UiText.t("market.bought") % [name_, Market.price_of(flow.market(), def), flow.meta.funds] if why == "" else UiText.t("shop.cant_buy") % [name_, why])


## 买散货摊第 i 格；返回空串 = 买了，否则是原因（说一句）
func buy(i: int) -> String:
	var shown_id: StringName = _slot_shown_ids[i] if i >= 0 and i < _slot_shown_ids.size() else &""
	return _buy_spot(i, shown_id, _shown_market_seed)


## 旧按钮必须按创建时看到的货与轮次成交；同格换货或同品换轮次都拒绝。
func _buy_spot(i: int, shown_id: StringName, round_seed: int) -> String:
	var def: ItemDef = Market.def_at(flow.meta, flow.items, i)
	var current_shown: StringName = _slot_shown_ids[i] if i >= 0 and i < _slot_shown_ids.size() else &""
	var stale: bool = i < 0 or i >= _slot_shown_ids.size() \
			or round_seed != int(flow.meta.market_seed) or round_seed != _shown_market_seed \
			or current_shown != shown_id or def == null or def.id != shown_id or Market.is_sold(flow.meta, i)
	if stale:
		var why_stale: String = UiText.t("market.sold_out")
		_say_bought(flow.items.get_def(shown_id), why_stale)
		rebuild()
		changed.emit()
		return why_stale
	var why: String = flow.buy_market(i)
	_say_bought(def, why)
	changed.emit()
	return why


## 测试看：货位视图、价签、钱袋读数、没开 / 没货时那块签
func views() -> Array[InventoryView]:
	return _views


func prices() -> Array[PriceTag]:
	return _prices


func funds_label() -> CoinLabel:
	return _funds


func note() -> PanelContainer:
	return _note


func stage() -> MarketStage:
	return _stage


func frames() -> Array:
	return _frames


func stall_view() -> StallView:
	return _stall


func located_view() -> InventoryView:
	return _located_view


func refresh_key() -> RefreshKey:
	return _refresh


func stall_key(id: StringName) -> Button:
	return _stall_keys.get(id, null)


func _listed_actions(id: StringName) -> Array:
	var actions := [_listed_action(id)]
	if Market.level(flow.meta) > 0 and MarketWishes.supports(flow.items.get_def(id)):
		var exists := flow.meta.market_wishes.has(String(id))
		var title := UiText.pick({"zh":"调整心愿", "en":"Edit wish"}) if exists else UiText.pick({"zh":"加入心愿", "en":"Add wish"})
		actions.append(ItemActions.make(&"wish", title, _focus_wish.bind(id)))
	return actions


func _focus_wish(id: StringName) -> void:
	if not flow.meta.market_wishes.has(String(id)) and not set_wish(id, 1):
		return
	_scroll_to_wish.call_deferred(id)


func _scroll_to_wish(id: StringName) -> void:
	var index := flow.meta.market_wishes.keys().find(String(id))
	if index >= 0 and index < wish_list.rows.get_child_count():
		wish_list.scroll.ensure_control_visible(wish_list.rows.get_child(index))


func _refresh_wishes() -> void:
	var rows: Array = MarketWishes.plan(flow.meta, flow.market(), flow.items)
	var batch: Dictionary = WishBatchPlan.build(flow.meta, flow.market(), flow.items, rows)
	wish_list.show_plan(rows, batch)
	_refresh_carry_supply()


func _on_wish_locate(sid: StringName, item_id: StringName, slot: int, expected_seed: int = -1) -> void:
	if not _stall_keys.has(sid):
		return
	var valid: bool = false
	if sid == Market.LOOSE:
		var def: ItemDef = Market.def_at(flow.meta, flow.items, slot) if slot >= 0 else null
		valid = (expected_seed < 0 or expected_seed == int(flow.meta.market_seed)) \
			and slot >= 0 and slot < flow.meta.market_stock.size() \
			and not Market.is_sold(flow.meta, slot) and def != null and def.id == item_id
	else:
		var stall: StallDef = Market.stall(sid)
		valid = stall != null and stall.fixed \
			and Market.catalogue(flow.market(), flow.items, stall, Market.level(flow.meta)).has(item_id)
	if not valid:
		_refresh_wishes()
		NoticeLayer.post(self, UiText.pick({"zh": "货源已变化，请按最新摘要确认", "en": "Stock changed. Confirm with the updated estimate."}))
		return
	_located_view = null
	show_stall(sid)
	if sid == Market.LOOSE:
		if slot >= 0 and slot < _views.size():
			_mark_located(_views[slot])
	else:
		var stall: StallDef = Market.stall(sid)
		var catalogue: Array[StringName] = Market.catalogue(flow.market(), flow.items, stall, Market.level(flow.meta))
		var index: int = catalogue.find(item_id)
		if index >= 0:
			var per: int = maxi(1, _stall.per_page())
			var target_page: int = int(floor(float(index) / float(per)))
			_stall.show_page(target_page)
			var local: int = index - target_page * per
			var target_views: Array[InventoryView] = _stall.views()
			if local >= 0 and local < target_views.size():
				_mark_located(target_views[local])


func _mark_located(view: InventoryView) -> void:
	if view == null:
		return
	_located_view = view
	view.set_meta(&"q119_located", true)
	view.modulate = Color(1.0, 0.94, 0.62, 1.0)


func _on_plot_requested(plot: int) -> void:
	nursery_requested.emit(plot)


func set_wish(id: StringName, target: int) -> bool:
	var m := flow.meta
	var key := String(id)
	if not flow.writable() or Market.level(m) <= 0:
		NoticeLayer.post(self, UiText.pick({"zh":"无法修改心愿", "en":"Cannot edit wishes"}))
		return false
	if target < 0 or target > Market.QTY_OPEN:
		return false
	if not m.market_wishes.has(key):
		if target == 0 or not MarketWishes.supports(flow.items.get_def(id)):
			return false
		if not Market.catalogue(flow.market(), flow.items, Market.stall(_stall_id), Market.level(m)).has(id):
			return false
	var previous := m.market_wishes.duplicate()
	if target == 0:
		m.market_wishes.erase(key)
	else:
		m.market_wishes[key] = target
	if not flow.save_meta():
		m.market_wishes = previous
		NoticeLayer.post(self, UiText.pick({"zh":"心愿未保存，已恢复", "en":"Save failed. Wishes restored."}))
		return false
	_refresh_wishes()
	return true
