## 商店（087；290 重做，作者 2026-11-07 15:11 定）：**左边商人的大棋盘，右边自己的背包**（棋盘 + 地上，[InventoryPanel]），
## 最左边一架包（[ShopRack]，作者 2026-12-25），同一层拖拽盖着全部；中下一座天秤（[ShopScale]），秤座就是「成交」键；关闭是右上角的 ×（作者 2026-12-05）。
##
## **放上桌 = 拖过去**：商人的货拖进自己的包 / 地上，自己的东西拖进商人的棋盘；挪过去的东西染「待成交」色（半透明金底 + 金色虚线边，
## UI设计 15:38 定）。拖回去、悬浮窗里的「收回」、双击都能撤。天秤：左盘 = 你拿的货的售价，右盘 = 你给的东西的收购价 + 你放上的钱；
## **右 ≥ 左「成交」才亮**。457（作者 2026-12-05）：差价自动补（[method ShopSession.settle]），两个钱袋只显示不能点；
## 哪一方的钱不够，「成交」变红按不下，店主说一句（[method NpcBadge.remark]）。离开（Esc 同）= 桌上的各回各家。
## 账全在 [ShopSession]：这里挪东西、挪完叫 [method ShopSession.sync]，画天秤与标色。
## 货架下的随身格：点一格放上桌，成交才进腰带
extends GameScreen

const ServicePages := preload("res://ui/game/service_pages.gd")
const OddCounter := preload("res://ui/game/odd_counter.gd")     # SHOP-KIND-01

## 作者 2026-10-29（选 A 木货匣）：商店的棋盘（商人棋盘、随身格）用 board 的 `shop` 框
const SHOP_BOARD := "shop"
## 待成交色（UI设计 15:38：和 279 拼接描边同一种金）
const PENDING_GOLD := Color("e0b040")
const PENDING_FILL := Color(0.95, 0.78, 0.30, 0.22)
const PENDING_DASH := 3.0

var _session: ShopSession = null
## AREA-01：没有人的摊子（不是 = null）：没有店主、钱袋和押台，多一个「直接拿走」
var _lantern: LanternStall = null
var _grab_btn: Button = null
var _view: InventoryView = null
## 作者 2026-12-25：最左边的包架（这家店没有 = null）
var _rack: ShopRack = null
## 160 补一：「随身」那几格（第 i 个 = [member ShopSession.belt_offers] 第 i 格）
var _belt_row: HBoxContainer = null
## SHOP-KIND-01：怪店的柜面（普通商店 = null）
var _odd: OddCounter = null
var _belt_btns: Array[Control] = []
var _scale: ShopScale = null
var _deal_btn: Button = null
const COLUMN_WIDTH := 680.0
var _clear_btn: Button
## 319：「换一批货」币座键（点了「局内商店刷新」科技才有）
var _refresh_btn: Button = null
## COLLECTOR-03：服务键与服务页（没开 = null）
var _services_btn: Button = null
## COLLECTOR-06：私人商店的【投资】键与【定向进货】的选择
const Invest := preload("res://core/run/roles/collector_invest.gd")
var _invest_btn: Button = null
var _quote_btn: Button = null
## ENVOY-02：代订的货在这儿取
var _collect_btn: Button = null
var _order_btn: Button = null
var _services: Control = null
## 右下角自己的钱袋、左下角商人的钱袋
var _pouch: CoinPouch = null
var _his_pouch: CoinPouch = null
## PAWN-01：押台（几家店共用的 3×3 小棋盘）
var _pawn: PawnBoard = null
var _pawn_view: InventoryView = null
var _pawn_queued := false
## TRADE-01：这家店想要什么（只有行商有）
var _wants: Label = null
var _inv: InventoryPanelScript
## 282：店主
var npc: NpcBadge = null
var _sync_queued := false
const INSET := 88
## 有包架时两栏加包架一共多宽
const ROW_WIDTH := 1456.0
var _tray: ShopTray
## SIGN-01：这家店收这一件给多少；不收的不写
func _sell_price(inst: ItemInstance) -> int:
	return _session.sell_price_of(inst.def, inst)


## 457：钱不够时「成交」染的红；上一次是哪一方不够（换了一方才再说一句）
const SHORT_TINT := Color(1.0, 0.45, 0.4)
var _short_said: StringName = &""


func open(payload: Dictionary) -> void:
	_session = payload.get("session", null)
	_lantern = _session as LanternStall
	var panel := _centered_panel(Vector2(0, 0), 16, OverlayFrame.SKIN_TENT)     # 233（作者 21:42 选乙）：集市帐篷
	var col := _vbox(0)
	panel.add_child(col)
	_frame_title(OddShop.name_of(_session.odd) if _session != null and _session.odd != &"" else UiText.t("node.label.shop") if _lantern == null else UiText.t("lantern.title") % LanternRow.kind_name(_lantern.node))     # 157：标题在框的标题条上
	_close_corner(UiText.t("shop.leave_tip" if _lantern == null else "lantern.leave_tip"), leave)     # 作者 12-05：右上角 ×，右下角的「离开」删了
	var row := _hbox(24)
	col.add_child(row)
	# 两侧各占一半，格子首行对齐。商人框内缩 16，玩家框内缩 24。
	var left := _vbox(18)
	left.custom_minimum_size.x = COLUMN_WIDTH - INSET
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inset_column(row, left, "margin_left")
	_left_col = left
	var shelf := UiTheme.margins(MarginContainer.new(), 0, 8, 0, 0)
	shelf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(shelf)
	var pcol := _hbox(16)
	pcol.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(pcol)
	if _lantern == null and flow != null and flow.run != null:
		npc = NpcBadge.make(NpcDef.SHOPKEEPER, flow.meta, flow.run.items, flow.run, 72)
		npc.flow = flow     # NPC-01
		npc.on_done = _regular_done
		npc.watch = func(v: InventoryView): _tip.watch(v)
		npc.greet_on_enter = true     # 300 §2.2：进店问候一句
		if _session != null and _session.odd != &"":
			npc.greet_text = UiText.t("oddshop.%s_say" % _session.odd)
		npc.greet_quiet = func() -> Array: return [_view, _inv.board_view if _inv != null else null, _rack]     # 指针进了哪块棋盘就收
		npc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN     # UI设计 11-07：随身格比头像宽时别把头像拉成横椭圆
	_belt_row = _hbox(10)
	pcol.add_child(_belt_row)
	BoardFrame.wrap(_belt_row, SHOP_BOARD)
	pcol.visible = _lantern == null
	if _lantern == null and _session != null and flow != null and flow.run != null and Pace.on(flow.run, "pawn_board"):
		pcol.add_child(_make_pawn())
	_view = InventoryView.make(_session.board if _session != null else GridInventory.new(ShopSession.BOARD_SIZE, 0, false), font)
	KeyWalk.home(_view)
	_view.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_view.item_double_clicked.connect(func(_v: ContainerView, uid: int): _double_merchant(uid))
	_view.actions_for = _merchant_actions
	var goods_col := _vbox(12)
	shelf.add_child(goods_col)
	goods_col.add_child(_view)
	BoardFrame.wrap(_view, SHOP_BOARD)
	# 右：自己的背包（棋盘 + 地上），和商人的棋盘共用一层拖拽；双击自己的东西 = 放上他的棋盘
	var right := _vbox(0)
	right.custom_minimum_size.x = COLUMN_WIDTH - INSET
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inset_column(row, right, "margin_right")
	_right_col = right
	_inv = _mount_bag(right, _view, _session.board if _session != null else null)
	_inv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_add_satchel(_inv.board_view.get_parent() as BoardFrame)
	if _session != null and not _session.rack.is_empty():
		_add_rack(row)
	if _session != null and _session.odd != &"":
		_odd = OddCounter.new()
		_odd.setup(self, _session, SHOP_BOARD)
		goods_col.add_child(_odd)
		goods_col.move_child(_odd, 0)
	if _session != null and _session.odd == &"" and not _session.private and _lantern == null and RoadSigns.shop_open(flow.run, flow.run.travel.current_id):     # SIGN-01「别信他」
		for v: InventoryView in [_view, _inv.board_view]:
			preload("res://ui/widgets/price_layer.gd").over(v, _sell_price)
	_drag.drop_outside_to_stash = false     # 店里放到外面 = 放回原处
	_drag.drop_filter = _allow_drop
	_inv.fuse_filter = _allow_craft     # 审查 A1：没成交的货不能拿去合成（会被消耗掉、结不了账）
	_inv.quick_action = _offer_action
	_inv.extra_actions = _pawn_actions
	if _pawn_view != null:
		_drag.register_view(_pawn_view)
		_tip.watch(_pawn_view)
	_mark(_view)
	_mark(_inv.board_view)

	if _session != null and _session.stall_active:
		_stall_row = HFlowContainer.new()
		col.add_child(_stall_row)
		_show_stall()

	# 两侧保留等宽空间，让成交和天秤固定在中央。
	var bottom := _hbox(14)
	col.add_child(bottom)
	var lsec := _hbox(8)
	lsec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(lsec)
	_his_pouch = CoinPouch.new()
	lsec.add_child(_bottom_hold(_his_pouch))
	if npc != null:
		npc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lsec.add_child(npc)
	_his_pouch.visible = _lantern == null
	var talk := _vbox(8)
	talk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	talk.size_flags_vertical = Control.SIZE_SHRINK_END
	lsec.add_child(talk)
	var keys := HFlowContainer.new()     # 找店主办事的键都挨着店主（排在右边会压住「临时放置」），多了折行
	keys.name = "ShopkeeperKeys"
	keys.alignment = FlowContainer.ALIGNMENT_CENTER
	talk.add_child(keys)
	if _session != null and _session.market != null:     # TRADE-01：这家店想要什么
		var slip := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 24, 6, 24, 6) as PanelContainer
		slip.name = "Wants"
		slip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		slip.tooltip_text = _session.market.tip()
		_wants = UiTheme.label(Label.new(), 15, UiPalette.FG)
		slip.add_child(_wants)
		talk.add_child(slip)
	var pivot := Control.new()
	pivot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(pivot)
	_scale = ShopScale.new()
	pivot.add_child(_scale)
	_scale.scale = Vector2.ONE * 0.9
	_scale.size = _scale.custom_minimum_size
	pivot.custom_minimum_size = _scale.size * _scale.scale
	_deal_btn = ScrollKey.make(UiText.t("shop.deal"), deal)
	_deal_btn.name = "DealKey"
	_scale.add_child(_deal_btn)
	var seat := _scale.control_rect("deal")
	var km := _deal_btn.get_combined_minimum_size()
	_deal_btn.size = Vector2(maxf(km.x, seat.size.x), km.y)
	_deal_btn.position = Vector2(seat.get_center().x - _deal_btn.size.x * 0.5, seat.end.y - _deal_btn.size.y)
	var rsec := _hbox(14)
	rsec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rsec.alignment = BoxContainer.ALIGNMENT_END
	rsec.mouse_filter = Control.MOUSE_FILTER_IGNORE     # 这一栏的空处压着「临时放置」，不能接鼠标：接了那里的东西就拿不起来
	bottom.add_child(rsec)
	if _session != null and _session.service_rows.is_valid():     # COLLECTOR-03 私人商店的服务页
		_services_btn = ScrollKey.make(UiText.t("shop.services"), open_services)
		_services_btn.name = "ServicesKey"
		keys.add_child(_services_btn)
	if _session != null and _session.private and Invest.opened(flow.run):
		_invest_btn = ScrollKey.make(UiText.t("shop.invest"), open_invest)
		_invest_btn.name = "InvestKey"
		keys.add_child(_invest_btn)
	var quote := RouteQuoteModule.of(flow.run) if flow != null and flow.run != null else null
	if quote != null and quote.can_ask():     # ENVOY-01 沿途报价：头一家店问一次
		_quote_btn = ScrollKey.make(UiText.t("quote.key"), ask_quote)
		_quote_btn.name = "QuoteKey"
		_quote_btn.tooltip_text = UiText.t("quote.tip")
		keys.add_child(_quote_btn)
	var order := AdvanceOrderModule.of(flow.run) if flow != null and flow.run != null else null
	if order != null and order.can_collect():     # ENVOY-02 代订
		_collect_btn = ScrollKey.make(UiText.t("order.collect") % order.left, collect_order)
		_collect_btn.name = "CollectKey"
		_collect_btn.tooltip_text = UiText.t("order.tip") % Names.of(order.goods.def)
		keys.add_child(_collect_btn)
	_add_joint_key(keys)
	if npc != null and keys.get_child_count() > 0:
		npc.note_above = true     # 店主说话别盖住旁边的键
	if _session != null and _session.refreshes > 0:     # 319
		_refresh_btn = ScrollKey.make(UiText.t("shop.refresh"), restock, true, _session.refresh_price())
		_refresh_btn.name = "RefreshKey"
		_refresh_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_refresh_btn.tooltip_text = UiText.t("shop.private_refresh_tip" if _session.private else "shop.refresh_tip")
		if _session.private and Invest.order_open(flow.run):     # COLLECTOR-06【定向进货】：叠在刷新键上面
			var refresh_box := _vbox(4)
			refresh_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_order_btn = _button("", cycle_order, 14)
			_order_btn.name = "OrderKey"
			_order_btn.tooltip_text = UiText.t("shop.order_tip")
			refresh_box.add_child(_order_btn)
			refresh_box.add_child(_refresh_btn)
			pcol.add_child(refresh_box)
			_show_order()
		else:
			pcol.add_child(_refresh_btn)
	_clear_btn = ScrollKey.make(UiText.t("shop.clear_order"), clear_order)
	_clear_btn.name = "ClearOrder"
	_clear_btn.visible = false
	_scale.add_child(_clear_btn)
	_clear_btn.size = _clear_btn.get_combined_minimum_size()
	_clear_btn.position = Vector2(_deal_btn.position.x + _deal_btn.size.x + 12, _deal_btn.position.y)
	_tray = ShopTray.new()
	pivot.add_child(_tray)
	_tray.position = Vector2(410, -20)
	_tray.setup(flow.run.storage, font)
	_drag.register_view(_tray)
	_tray.item_double_clicked.connect(func(view: ContainerView, uid: int):
		if pending(uid):
			withdraw(uid)
		else:
			_inv.quick_move(view, uid))
	_tray.actions_for = func(uid: int) -> Array:
		if pending(uid):
			return [_offer_action(flow.run.storage.get_item(uid))]
		return [ItemActions.make(&"quick", UiText.t("act.take"), func(): _inv.quick_move(_tray, uid))]
	_mark(_tray)
	_pouch = CoinPouch.new()
	rsec.add_child(_bottom_hold(_pouch))
	if _lantern != null:
		_pouch.visible = false
		_grab_btn = ScrollKey.make(UiText.t("lantern.grab"), grab)
		_grab_btn.name = "GrabKey"
		keys.add_child(_grab_btn)

	if _session != null:
		_session.table_changed.connect(_refresh)
		_session.dealt.connect(_on_dealt)
		for c in [_session.board, flow.run.board, flow.run.storage] + _session.rack:
			(c as ItemContainer).changed.connect(_queue_sync)
		flow.run.wallet.changed.connect(func(_b: int, _d: int, _r: StringName): _queue_sync())     # 457：钱变了秤上的钱跟着重放
	_rebuild_belt()
	_refresh()
	_first_visit_hint()
	resized.connect(_fit_board)
	_overlay_frame.minimum_size_changed.connect(_fit_board)
	_fit_board()


## COLLECTOR-03：两栏太高会把底下的天秤、【成交】顶出屏幕 —— 高出去多少，就把高过目标的那一栏的格子收小多少。
## 只收不放；本来就放得下的那一栏，格子不变
const MIN_CELL := 34.0
var _left_col: Control
var _right_col: Control


func _fit_board() -> void:
	if not is_inside_tree() or _inv == null or _overlay_frame == null or size.y <= 0.0:
		return
	_fit_columns()
	if _rack != null:
		_rack.fit(_inv.board_view.cell_px)


func _fit_columns() -> void:
	var room := size.y - HudHost.bar_height_in(get_tree()) - _overlay_frame.outset_top() - _overlay_frame.outset_bottom()
	var over := _overlay_frame.get_combined_minimum_size().y - room
	if over <= 0.0:
		return
	var left := _left_col.get_combined_minimum_size().y
	var right := _right_col.get_combined_minimum_size().y
	var goal := maxf(left, right) - over
	_shrink_cells(_view, left - goal)
	_shrink_cells(_inv.board_view, right - goal)


func _shrink_cells(view: InventoryView, over: float) -> void:
	if over <= 0.0 or view.inventory == null or view.cell_px <= MIN_CELL:
		return
	view.cell_px = maxf(MIN_CELL, floorf(view.cell_px - over / float(maxi(1, view.inventory.size.y))))


## 309（v5.85 体验 E05）：头一回进店说一句怎么买（记在局外的 coach_seen，每个存档位一次；帮助页照旧能看）
const VISIT_HINT_SEEN := "shop_first_visit"


## 313（复测 v5.93 发现 1）：这句是三步操作，3 秒读不完 —— 停到玩家在店里头一回按下鼠标再收，最多停这么久
const VISIT_HINT_SEC := 60.0
var _visit_hint_up := false


## AREA-01：没有人的摊子怎么换，另说一次
const LANTERN_HINT_SEEN := "lantern_first_visit"


## 说了返回真
func _first_visit_hint() -> bool:
	var seen := VISIT_HINT_SEEN if _lantern == null else LANTERN_HINT_SEEN
	if _session == null or not _session.offers.is_empty() or flow == null or flow.meta == null or flow.meta.coach_seen.has(seen):
		return false
	flow.meta.coach_seen.append(seen)
	notice_layer().push(_visit_hint(), false, notice_cap(), notice_beside(), (get_viewport_rect().size.y if is_inside_tree() else 1000.0) * 0.91, VISIT_HINT_SEC)
	_visit_hint_up = true
	if is_inside_tree():
		get_tree().process_frame.connect(_seat_visit_hint, CONNECT_ONE_SHOT)
	return true


## 说明排在天秤右边的空处：居中会盖住【成交】。等这一屏排好版才知道天秤在哪
func _seat_visit_hint() -> void:
	if not _visit_hint_up or _scale == null:
		return
	var at := _scale.get_global_rect()
	notice_layer().seat(notice_cap(), at.end.x - get_viewport_rect().size.x * 0.5 + 12.0, at.position.y)


func _input(event: InputEvent) -> void:
	if _visit_hint_up and event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_visit_hint_up = false
		notice_layer().dismiss(_visit_hint())


func _visit_hint() -> String:
	return UiText.t("shop.first_visit" if _lantern == null else "lantern.first")


#region 押台（PAWN-01）
const PAWN_CELL := 40.0


func _make_pawn() -> Control:
	_pawn = PawnBoard.of(flow.run)
	var box := _vbox(6)
	box.name = "Pawn"
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var slip := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 24, 4, 24, 4) as PanelContainer
	slip.name = "PawnSlip"
	slip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slip.tooltip_text = UiText.t("pawn.tip") % [PawnBoard.SHARE_PCT, PawnBoard.FEE_PCT]
	var title := UiTheme.label(Label.new(), 15, UiPalette.FG)
	title.text = UiText.t("pawn.title")
	slip.add_child(title)
	box.add_child(slip)
	_pawn_view = InventoryView.make(_pawn.board, font)
	_pawn_view.name = "PawnView"
	_pawn_view.cell_px = PAWN_CELL
	_pawn_view.item_double_clicked.connect(func(_v: ContainerView, uid: int): redeem(uid))
	_pawn_view.actions_for = _redeem_actions
	box.add_child(_pawn_view)
	BoardFrame.wrap(_pawn_view, SHOP_BOARD)
	var shade := PawnShade.new()
	shade.screen = self
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pawn_view.add_child(shade)
	_pawn.board.changed.connect(_queue_pawn)
	return box


func first_things() -> Array:
	var out: Array = []
	if _odd != null:
		out.append([StringName("odd_shop_" + String(_session.odd)), FirstMetNote.rect_of.bind(_inv.board_view if _session.odd == OddShop.SLAB else _view)])
	if _pawn_view != null:
		out.append([CodexMet.PAWN, FirstMetNote.rect_of.bind(_pawn_view)])
	return out


func pawn_view() -> InventoryView:
	return _pawn_view


## 押身上的一件（自动找位）。返回原因，空串 = 押了
func pawn(uid: int) -> String:
	var home := flow.run.holder_of(uid)
	var inst := home.get_item(uid) if home != null else null
	var why := _pawn.pawn(flow.run, _session, uid)
	if why != "":
		say(why)
	else:
		_say_pawned(inst)
	return why


## 赎回一件。返回原因，空串 = 赎了
func redeem(uid: int) -> String:
	var inst := _pawn.board.get_item(uid)
	var price := _pawn.redeem_price(uid)
	var why := _pawn.redeem(flow.run, _session, uid)
	say(why if why != "" else UiText.t("pawn.got") % [Names.of(inst.def), price])
	return why


## 赎不起的那几件压暗
func can_redeem(uid: int) -> bool:
	return not _pawn.cash.has(uid) or flow.run.wallet.can_afford(_pawn.redeem_price(uid))


func _say_pawned(inst: ItemInstance) -> void:
	say(UiText.t("pawn.done") % [Names.of(inst.def), int(_pawn.cash.get(inst.uid, 0)), _pawn.redeem_price(inst.uid)])


func _pawn_actions(inst: ItemInstance) -> Array:
	if _pawn == null or _session == null or _session.is_merchants(inst.uid):
		return []
	var a := ItemActions.make(&"pawn", UiText.t("pawn.key"), func(): pawn(inst.uid))
	var why := PawnBoard.refuse(_session, inst)
	if why != "":
		return [ItemActions.disable(a, why)]
	a.coin = PawnBoard.offer_of(_session, inst)
	return [a]


func _redeem_actions(uid: int) -> Array:
	if not _pawn.cash.has(uid):
		return []
	var a := ItemActions.make(&"redeem", UiText.t("pawn.redeem"), func(): redeem(uid))
	a.coin = _pawn.redeem_price(uid)
	return [a if can_redeem(uid) else ItemActions.disable(a, _pawn.short_text(flow.run, uid))]


## 拖完等这一帧挪完再收付钱；离店前没等到的当场算（[method leave]）
func _queue_pawn() -> void:
	if _pawn_queued:
		return
	_pawn_queued = true
	_flush_pawn.call_deferred()


func _flush_pawn() -> void:
	_pawn_queued = false
	if _pawn == null or _session == null or not _session.active or flow.run == null:
		return
	var done := _pawn.sync(flow.run, _session)
	if String(done["why"]) != "":
		say(done["why"])
	elif not (done["pawned"] as Array).is_empty():
		_say_pawned((done["pawned"] as Array).back())
	elif not (done["redeemed"] as Array).is_empty():
		say(UiText.t("pawn.got") % [Names.of(((done["redeemed"] as Array).back() as ItemInstance).def), int(done["paid"])])


class PawnShade extends Control:
	var screen = null

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if screen == null or not is_instance_valid(screen) or screen._pawn == null:
			return
		for v in screen._pawn.board.items():
			var uid := (v as ItemInstance).uid
			if not screen.can_redeem(uid):
				draw_rect(screen._pawn_view.item_rect(uid), Color(0.05, 0.04, 0.03, 0.55))
#endregion


func _bottom_hold(c: Control) -> Control:
	var hold := CenterContainer.new()
	hold.size_flags_vertical = Control.SIZE_SHRINK_END
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.add_child(c)
	return hold


## 251：「这里只收三成；带回基地能卖五成」—— 两个数从规则读
func sell_hint() -> String:
	var here := _session.rules.shop_sell_ratio if _session != null and _session.rules != null else 0.5
	return UiText.t("shop.sell_hint") % [UiText.tenths(here), UiText.tenths(flow.sell_ratio())]


## 问到的那句挂多久
const QUOTE_SEC := 8.0


## ENVOY-01：打听最近的另一家店在卖哪一类。问过收起，地图上那家店下面写着
func ask_quote() -> String:
	var quote := RouteQuoteModule.of(flow.run)
	var said := quote.ask() if quote != null else ""
	if said != "":
		_quote_btn.visible = false
		notice_layer().dismiss(UiText.t("shop.first_visit"))     # 头一回进店那句还挂着，让位
		notice_layer().push(said, false, notice_cap(), notice_beside(), notice_top(), QUOTE_SEC)
		flow.save()
	return said


## ENVOY-02 代订：付定金，这件从货架上取下来留着
func book(uid: int) -> String:
	var order := AdvanceOrderModule.of(flow.run)
	var said := order.book(uid) if order != null else ""
	if said != "":
		say(said)
		flow.save()
	return said


## 补余款取货，落在地上
func collect_order() -> String:
	var order := AdvanceOrderModule.of(flow.run)
	if order == null or not order.can_collect():
		return ""
	var short := order.left - flow.run.wallet.balance
	if short > 0:
		say(UiText.t("shop.gap_short") + CoinShort.coin(short))
		return ""
	var said := order.collect()
	if said != "":
		_collect_btn.visible = false
		say(said)
		flow.save()
	return said


#region JOINT-04、JOINT-05 店里用的联合服务
var _joint_key: Button = null
var _joint_panel: JointPanel = null
var _joint_gift: Control = null


## 这一趟带的是晶货鉴样、种苗集市或回程配货，还能用时在；随行商人那儿没有
func _add_joint_key(row: Control) -> void:
	var mod := JointModule.of(flow.run) if flow != null and flow.run != null else null
	if mod == null or not mod.alive() or not mod.service in [JointServices.ASSAY, JointServices.SEEDS, JointServices.ORDER] or _session == null or _session.private:
		return
	_joint_key = ScrollKey.make(JointServices.name_of(mod.service), use_joint)
	_joint_key.name = "JointKey"
	row.add_child(_joint_key)
	_session.table_changed.connect(_sync_joint)
	flow.run.board.changed.connect(_sync_joint)
	_sync_joint()


func _sync_joint() -> void:
	if _joint_key == null or _session == null or not _session.active:
		return
	_close_joint()     # 桌上、背包动过了，报价可能变了
	var mod := JointModule.of(flow.run)
	var why := "" if mod.can_lock() else mod.why_not()
	_joint_key.visible = mod.alive()
	_joint_key.disabled = why != ""
	_joint_key.tooltip_text = why if why != "" else JointServices.text_of(mod.service, mod.tier)


## 翻开小纸片（再点合上）
func use_joint() -> void:
	if _joint_panel != null:
		_close_joint()
		return
	var mod := JointModule.of(flow.run)
	if not mod.can_lock() and mod.why_not() != "":
		return
	_joint_panel = JointPanel.new(mod)
	_joint_panel.done.connect(_joint_done)
	_joint_panel.traded.connect(_joint_traded)
	add_child(_joint_panel)
	_joint_panel.resized.connect(_place_joint)
	_place_joint()


## 盖在货架上，右边不压背包（英文长，就往左让）
func _place_joint() -> void:
	if _joint_panel == null:
		return
	var at := _view.global_position - Vector2(24, 28)
	at.x = maxf(0.0, minf(at.x, _inv.board_view.global_position.x - 28.0 - _joint_panel.size.x))
	_joint_panel.global_position = at


func joint_panel() -> JointPanel:
	return _joint_panel


func _close_joint() -> void:
	if _joint_panel != null:
		_joint_panel.queue_free()
		_joint_panel = null


func _joint_done(said: String) -> void:
	_close_joint()
	_sync_joint()
	if said != "":
		say(said)
	flow.save()


func _joint_traded(inst: ItemInstance) -> void:
	_joint_gift = _gift_page([inst], func():
		_joint_gift.queue_free()
		_joint_gift = null)
#endregion


## NPC-01：店主请的那一件，东西在地上
var _regular_gift: Control = null


func _regular_done(got: ItemInstance) -> void:
	if got == null:
		return
	_regular_gift = _gift_page([got] as Array[ItemInstance], func():
		_regular_gift.queue_free()
		_regular_gift = null)


## 251：第一次在局内卖东西说一次（记在局外的 coach_seen，每个存档位一次）
const SELL_HINT_SEEN := "shop_sell_hint"


## 第一次给出东西时说的那句；说过了返回空串
func _first_sale_hint() -> String:
	if flow.meta == null or flow.meta.coach_seen.has(SELL_HINT_SEEN):
		return ""
	flow.meta.coach_seen.append(SELL_HINT_SEEN)
	return sell_hint()


#region 公开动作
## 把商人的一件拿过来（先进包、放不下到地上）。不是他的、店关了返回 false
func take(uid: int) -> bool:
	if _session == null or not _session.active or _session.on_display(uid) == null or not _session.is_merchants(uid):
		return false
	var pocket := _session.pocket_of(uid)
	if pocket == null:
		if not _take_one(_session.board, uid):
			return false
	else:
		for inst: ItemInstance in pocket.items().duplicate():     # 裂隙双袋两只一起拿
			if not _take_one(pocket, inst.uid):
				_session.sync()
				return false
	_session.sync()
	return true


func _take_one(from: GridInventory, uid: int) -> bool:
	if InventoryService.transfer_auto(from, uid, flow.run.board):
		return true
	var inst := from.remove(uid)
	return inst != null and flow.run.storage.insert(inst, -1, _ground_spot(inst))


## 包里放不下、落到地上的那件放在自己这边（UI设计 11-07）：天秤右边、钱袋左边那条空地的底上，别压住天秤和钱袋
func _ground_spot(inst: ItemInstance) -> Vector2:
	var vp := get_viewport_rect().size if is_inside_tree() else Vector2.ZERO
	if vp.x <= 0.0 or vp.y <= 0.0 or _scale == null or not _scale.is_inside_tree():
		return ItemStash.NO_SPOT
	var span := flow.run.storage.span_of(inst)
	var w := maxf(span.x * vp.x, span.y * vp.y)     # 落地会翻到重心最低的朝向（长条躺平），按长边留位
	var lo := _scale.get_global_rect().end.x + 16.0
	var hi := lo + w
	var right_key: Control = _pouch
	if right_key != null and right_key.is_inside_tree():
		hi = right_key.get_global_rect().position.x - 16.0
	var x := (lo + hi - w) * 0.5 if hi - lo >= w else lo     # 空地够宽就放正中，不够就贴天秤右边
	return Vector2(x / vp.x, 1.0 - ItemStash.SPOT_MARGIN - span.y)


## 把自己的一件放上他的棋盘（自动找位）。不让上桌的说一句原因、返回 false
func offer(uid: int) -> bool:
	if _session == null or not _session.active:
		return false
	var from := flow.run.holder_of(uid)
	var inst := from.get_item(uid) if from != null else null
	if inst == null or _session.is_merchants(uid):
		return false
	var why := _session.refuse_reason(inst)
	if why != "":
		Regulars.on_refused(flow.run, inst)     # NPC-01
		say(why)
		return false
	if not InventoryService.transfer_auto(from, uid, _session.board):
		say(UiText.t("shop.board_full"))
		return false
	_session.sync()
	return true


## 撤下桌上的一件：你拿的放回他棋盘原位，你给的回自己的包（放不下到地上）
func withdraw(uid: int) -> bool:
	if _session == null or not _session.active:
		return false
	if _session.taken.has(uid):
		var pocket := _session.home_pocket(uid)
		for id: int in _session.taken.keys():
			if (id == uid or (pocket != null and _session.home_pocket(id) == pocket)) and not _give_back(id):     # 裂隙双袋两只一起放回
				_session.sync()
				return false
	elif _session.given.has(uid):
		if not InventoryService.transfer_auto(_session.board, uid, flow.run.board):
			var inst := _session.board.remove(uid)
			if inst == null or not flow.run.storage.insert(inst, -1, _ground_spot(inst)):
				return false
	else:
		return false
	_session.sync()
	return true


func _give_back(uid: int) -> bool:
	var from := flow.run.holder_of(uid)
	var inst := _session.take_back(uid)     # QA-Shop-Bag：装着东西的包先把里面的倒回你这边
	if inst == null:
		return false
	if _session.put_home(inst):
		return true
	if not (from is GridInventory and (from as GridInventory).place(inst, inst.origin, inst.rotation)):
		flow.run.storage.admit(inst)
	return false


## 160 补一：随身第 i 格放上桌 / 撤下。返回原因（空串 = 动了）
func toggle_belt(i: int) -> String:
	var why := _session.toggle_belt(i) if _session != null else UiText.t("shop.no_shop")
	if why != "":
		say(why)
	return why


## 成交（右 ≥ 左才成）
func deal() -> bool:
	if _session == null:
		return false
	if not _session.deal():
		var st := _session.status()
		if String(st["kind"]) == "short":
			say(UiText.t("shop.gap_short") + CoinShort.coin(int(st["n"])))
		return false
	return true


func clear_order() -> void:
	if _session == null or not _session.active or _drag.is_dragging():
		return
	_session.cancel_table()


## AREA-01：什么都不放，拿走台面外的那一件，这一摊就收了
func grab() -> bool:
	if _drag != null and _drag.is_dragging():
		_drag.cancel()
	if _lantern == null or not _lantern.grab():
		return false
	leave()
	return true


func leave() -> void:
	_drop_visit_hint()
	if _drag != null and _drag.is_dragging():
		_drag.cancel()     # PAWN-01：手上那件先回原处，押台才对得上账
	_flush_pawn()
	if _session != null:
		_session.leave()


## 290：「收起」删了 —— 回地图就是离开（桌上的各回各家）
func to_map() -> bool:
	leave()
	return true


## 090：Esc = 离开
func escape() -> bool:
	if _joint_panel != null:
		_close_joint()     # JOINT-05
		return true
	return to_map()


func drag_layer() -> DragLayer:
	return _drag


func merchant_view() -> InventoryView:
	return _view


func bag_rack() -> ShopRack:
	return _rack


func odd_counter() -> OddCounter:
	return _odd


func scale_widget() -> ShopScale:
	return _scale


func deal_key() -> Button:
	return _deal_btn


## 319：「换一批货」那把钥匙（没点科技 = null）
func refresh_key() -> Button:
	return _refresh_btn


## 319：付钱换一批货。拖着东西、秤上有东西、钱不够、换过了都不换，说一句原因
func restock() -> bool:
	if _session == null:
		return false
	var why := _session.refresh_reason()
	if why == "" and _drag != null and _drag.is_dragging():
		why = UiText.t("shop.refresh_table")
	if why != "":
		say(why)
		return false
	if not _session.refresh():
		say(UiText.t("shop.refresh_none"))
		return false
	_refresh()
	return true


## COLLECTOR-03 服务页：每项一行（名字 + 价钱），买不了的灰着、悬浮写原因。点一行就买
func open_services() -> bool:
	if _session == null or not _session.service_rows.is_valid() or _services != null:
		return false
	_services = _shade(0.7, true)
	ModalFocus.esc(_services, close_services)     # 清单 83
	_services.name = "Services"
	var panel := _modal_panel(UiText.t("shop.services_title"), 20)
	_services.get_child(0).add_child(panel)
	var col := _vbox(8)
	panel.content.add_child(col)
	for raw in _session.service_rows.call():
		var row := raw as Dictionary
		var id := StringName(row["id"])
		var pick := bool(row.get("pick", false))
		var key := ScrollKey.make(String(row["name"]), (open_pick if pick else buy_service).bind(id), int(row["price"]) >= 0, int(row["price"]))
		key.name = "Service_%s" % String(id)
		var why := String(row["why"])
		key.disabled = why != ""
		key.tooltip_text = String(row["tip"]) + ("" if why == "" else "\n" + why)
		col.add_child(key)
	col.add_child(_button(UiText.t("role.cancel"), close_services, 14))
	return true


## COLLECTOR-04：要先选一样的服务 —— 收起服务页，开它自己的小页（送哪一件 / 打听哪一处 / 拍卖会的货）
func open_pick(id: StringName) -> void:
	if _session == null or not _session.service_options.is_valid():
		return
	close_services()
	var rows: Array = _session.service_options.call(id)
	_services = _shade(0.7, true)
	ModalFocus.esc(_services, close_services)     # 清单 83
	_services.name = "ServicePick"
	var title := UiText.t("shop.%s_title" % String(id))
	if id == ServicePages.Services.INTEL:
		title = title % int(ServicePages.Services.PRICES[id])
	var panel := _modal_panel(title, 20)
	_services.get_child(0).add_child(panel)
	var col := _vbox(12)
	panel.content.add_child(col)
	var tip := HoverTip.new()     # 挂在小页上，收起一起走
	_services.add_child(tip)
	match id:
		ServicePages.Services.COURIER:
			col.add_child(ServicePages.courier(rows, tip, buy_pick))
		ServicePages.Services.INTEL:
			col.add_child(ServicePages.intel(flow.run, rows, buy_pick))
		ServicePages.Services.AUCTION:
			if not rows.is_empty():
				col.add_child(ServicePages.auction(rows, tip, buy_pick))
			var price := int(ServicePages.Services.PRICES[id])
			var hold := ScrollKey.make(UiText.t("shop.auction_hold" if rows.is_empty() else "shop.auction_again"), buy_pick.bind(id, null), true, price)
			hold.name = "AuctionHold"
			hold.disabled = not flow.run.wallet.can_afford(price)
			hold.tooltip_text = UiText.t("shop.refresh_poor") if hold.disabled else ""
			hold.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			col.add_child(hold)
	col.add_child(_button(UiText.t("role.cancel"), close_services, 14))


## 小页上选了一样：买成了就收起说一句（拍卖会留着接着看货），买不了说原因
func buy_pick(id: StringName, arg: Variant) -> String:
	if _session == null or not _session.buy_service.is_valid():
		return "none"
	var inst: ItemInstance = null
	if id == ServicePages.Services.COURIER:
		var holder := flow.run.holder_of(int(arg))
		inst = holder.get_item(int(arg)) if holder != null else null
	var why := String(_session.buy_service.call(id, arg))
	close_services()
	if why != "":
		say(why)
	elif id == ServicePages.Services.COURIER:
		say(UiText.t("entrust_remote.done") % Names.of(inst.def))
	elif id == ServicePages.Services.INTEL:
		say(UiText.t("shop.intel_got") % Names.of(ServicePages.Services.tip_item(flow.run, flow.run.map.get_node(int(arg)))))
	if id == ServicePages.Services.AUCTION:
		open_pick(id)
	_refresh()
	return why


## COLLECTOR-06 投资栏：铺子几级、累计投了多少、分红，投下去前后的货色对照，一把付钱的键
func open_invest() -> bool:
	if _session == null or not Invest.opened(flow.run) or _services != null:
		return false
	_services = _shade(0.7, true)
	ModalFocus.esc(_services, close_services)     # 清单 83
	_services.name = "InvestPage"
	var panel := _modal_panel(UiText.t("shop.invest"), 20)
	_services.get_child(0).add_child(panel)
	panel.content.add_child(ServicePages.invest(flow.run, _session, invest))
	(panel.content.get_child(0) as Control).add_child(_button(UiText.t("role.cancel"), close_services, 14))
	return true


## 投一次。空串 = 投成了（留在这一页接着看），否则说原因
func invest() -> String:
	var cost := Invest.next_cost(flow.run)
	var why := Invest.invest(flow.run, _session)
	close_services()
	say(UiText.t("shop.invest_done") % cost if why == "" else why)
	if why == "":
		_refresh()
		open_invest()
	return why


func cycle_order() -> void:
	Invest.cycle_kind(flow.run)
	_show_order()


func _show_order() -> void:
	_order_btn.text = UiText.t("shop.order") % Invest.kind_name(Invest.order_kind(flow.run))


func close_services() -> void:
	if _services != null:
		_services.queue_free()
		_services = null


func services_page() -> Control:
	return _services


## 买一项服务：空串 = 买成了（服务页收起，说一句），否则说原因
func buy_service(id: StringName) -> String:
	if _session == null or not _session.buy_service.is_valid():
		return "none"
	var why := String(_session.buy_service.call(id))
	close_services()
	if why != "":
		say(why)
		return why
	if not _session.active:
		return ""     # 清场：店已经收了，回地图
	if id == ServicePages.Services.RENTAL:
		_services = _gift_page([ServicePages.Services.rental(flow.run)] as Array[ItemInstance], close_services)
		_refresh()
		return ""
	for raw in _session.service_rows.call():
		if StringName((raw as Dictionary)["id"]) == id:
			say(UiText.t("shop.service_bought") % String((raw as Dictionary)["name"]))
	_refresh()
	return ""


func pouches() -> Array[CoinPouch]:
	return [_his_pouch, _pouch] as Array[CoinPouch]


## 这件现在算「待成交」（标金色）
func pending(uid: int) -> bool:
	return _session != null and (_session.taken.has(uid) or _session.given.has(uid))


## TECH-TREE-01：这件上面压哪张小签（打折的头一件、换货时留下的那件；没有空串）
func badge_of(uid: int) -> String:
	if _session == null:
		return ""
	if uid == _session.first_uid:
		return UiText.t("shop.first")
	return UiText.t("shop.held") if uid == _session.held_uid and _session.board.has_item(uid) else ""


## 226 批一：最新一句告示（测试看）
func line_text() -> String:
	return notice_layer().current_text()
#endregion


## 「能不能放到那儿」：商人的棋盘收他自己的货（放回 / 挪位）和你能上桌的东西；你那边（棋盘、地上）什么都收（拿他的货 = 放上桌）
func _allow_drop(inst: ItemInstance, target: ItemContainer) -> bool:
	if _session == null or inst == null or not _session.active:
		return false
	var pawned := _pawn != null and _pawn.cash.has(inst.uid)
	if _pawn != null and target == _pawn.board:     # PAWN-01
		var no := "" if pawned else (UiText.t("act.bag_full") if _drag != null and _drag.carrying_contents() else PawnBoard.refuse(_session, inst))
		if no != "":
			say(no)
		return no == ""
	if pawned:
		if target == _session.board:
			return false
		if not can_redeem(inst.uid):
			say(_pawn.short_text(flow.run, inst.uid))
			return false
	if target == _session.board:
		if _session.is_merchants(inst.uid):
			return true
		if _drag != null and _drag.carrying_contents():
			say(UiText.t("act.bag_full"))
			return false
		var why := _session.refuse_reason(inst)
		if why != "":
			Regulars.on_refused(flow.run, inst)     # NPC-01
			say(why)
			return false
		return true
	if target is GridInventory and _session.rack.has(target):     # 包架只收从那一格拿走的包
		return _session.home_pocket(inst.uid) == target
	return target == flow.run.board or target == flow.run.storage


## PAWN-01：押着的也不行（叠上去就等于没付钱赎走）。审查 A1：没成交的东西（他的货、你放上桌的）不能压上去合成；QA-Shop-Stack：也不能叠成一摞（拿着没付的、放上秤的都算）
func _allow_craft(inst: ItemInstance) -> bool:
	return _session == null or inst == null or not ((_pawn != null and _pawn.cash.has(inst.uid)) or _session.is_merchants(inst.uid) or _session.board.has_item(inst.uid) or pending(inst.uid))


## 拖完、双击完、按钮挪完：等这一帧挪完再重算一次桌上（几个容器的 changed 合成一次）
func _queue_sync() -> void:
	if _sync_queued or _session == null:
		return
	_sync_queued = true
	_flush_sync.call_deferred()     # 方法 Callable：屏在这一帧里被释放了就不调（lambda 会撞上已释放的 self）


func _flush_sync() -> void:
	_sync_queued = false
	if _session != null and _session.active and flow.run != null:
		_session.sync()


func _double_merchant(uid: int) -> void:
	if _session == null:
		return
	if _session.given.has(uid):
		withdraw(uid)
	else:
		take(uid)


## 悬浮窗按钮：商人棋盘上他的货「拿过来 ◎N」，你放上去的「收回」
func _merchant_actions(uid: int) -> Array:
	if _session == null:
		return []
	if _session.given.has(uid):
		return [ItemActions.make(&"withdraw", UiText.t("shop.withdraw"), func(): withdraw(uid))]
	var inst := _session.on_display(uid)
	if inst == null:
		return []
	var a := ItemActions.make(&"take", UiText.t("shop.take"), func(): take(uid))
	a.coin = _session.price_if_taken(inst)
	var out := [a]
	if _session.can_hold(uid) or _session.held_uid == uid:     # TECH-TREE-01：换货时留一件
		out.append(ItemActions.make(&"hold", UiText.t("shop.unhold" if _session.held_uid == uid else "shop.hold"), func(): _session.toggle_hold(uid)))
	var order := AdvanceOrderModule.of(flow.run) if flow != null else null
	if order != null and order.offered(inst):     # ENVOY-02
		var b := ItemActions.make(&"order", UiText.t("order.key") % AdvanceOrderModule.deposit_of(_session.tag_price(inst)), func(): book(uid))
		var why := order.why(inst)
		out.append(b if why == "" else ItemActions.disable(b, why))
	return out


## 自己那边「双击做的那件事」：你的东西「放上桌 ◎收购价」（不能上桌的灰着写原因），拿过来没成交的「收回」
func _offer_action(inst: ItemInstance) -> ItemActions.Action:
	if _session != null and _session.is_merchants(inst.uid):
		return ItemActions.make(&"withdraw", UiText.t("shop.withdraw"), func(): withdraw(inst.uid))
	var a := ItemActions.make(&"offer", UiText.t("shop.offer"), func(): offer(inst.uid))
	if _session == null:
		return a
	a.coin = _session.offer_price_of(inst)
	var why := _session.refuse_reason(inst)
	if why != "":
		a.coin = -1
		return ItemActions.disable(a, why)
	# 仅预览新增一件后的整桌差额，保持按钮上的单件收购价。
	if _lantern == null and _session.active and not _session.board.has_item(inst.uid):
		var quote := preload("res://core/run/shop_quote.gd").preview(
			_session.goods_left(), _session.goods_right(), a.coin,
			_session.wallet.balance if _session.wallet != null else 0, _session.purse)
		a.reason = preload("res://ui/widgets/shop_quote_hint.gd").describe(quote, UiText.lang == "en")
	return a


func _on_dealt(got: Array, gave: Array, _paid: int, _change: int) -> void:
	var names: Array[String] = []
	for inst in got + gave:
		names.append(Names.of((inst as ItemInstance).def))
	if _lantern != null:
		var mod := LanternModule.of(flow.run)
		var first := mod.take_line() if mod != null else ""
		say(first if first != "" else UiText.t("shop.dealt") % "、".join(names))
		return
	var line := UiText.t("shop.dealt") % "、".join(names) if not names.is_empty() else UiText.t("shop.dealt_plain")
	var hint := _first_sale_hint() if not gave.is_empty() else ""
	say("　".join(([line, hint] + _session.notes).filter(func(s: String) -> bool: return s != "")))
	_rebuild_belt()


## 待成交色：盖在一块视图上的一层（不接鼠标；棋盘或地上），标出这块视图里桌上的东西
func _mark(view: ContainerView) -> Control:
	var m := PendingMarks.new()
	m.view = view
	m.screen = self
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.add_child(m)
	return m


## 自己的棋盘装在皮囊里（12-25，和搜索屏、背包窗同一只），垫在棋盘框后面、不占位置
func _add_satchel(frame: BoardFrame) -> void:
	if UiTheme.art_meta("bag/layout").is_empty():     # 没有美术目录：只留棋盘框
		return
	var satchel := Satchel.new()
	satchel.show_behind_parent = true
	frame.add_child(satchel)
	frame.sort_children.connect(func() -> void:
		satchel.position = Vector2.ZERO
		satchel.size = frame.size)


## 包架立在最左边，两栏让出缩进的空处，整块面板不变宽
func _add_rack(row: HBoxContainer) -> void:
	row.custom_minimum_size.x = ROW_WIDTH
	for col: Control in [_left_col, _right_col]:
		col.custom_minimum_size.x = 0
		UiTheme.margins(col.get_parent() as MarginContainer, 0, 0, 0, 0)
	_left_col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rack = ShopRack.make(_session, font)
	var box := UiTheme.margins(MarginContainer.new(), 26, 8, 0, 0)
	box.add_child(_rack)
	row.add_child(box)
	row.move_child(box, 0)
	for v in _rack.views:
		_drag.register_view(v)
		_tip.watch(v)
		v.item_double_clicked.connect(func(_v: ContainerView, uid: int): take(uid))
		v.actions_for = _merchant_actions
		_mark(v)


func _inset_column(row: HBoxContainer, column: Control, side: String) -> void:
	var margin := UiTheme.margins(MarginContainer.new(), INSET if side == "margin_left" else 0, 0, INSET if side == "margin_right" else 0, 0)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(margin)
	margin.add_child(column)


## FIRST-HOUR-01：离店就收 —— 按 Esc 走的没点过鼠标，原来这句会一路跟到地图、战斗和结算
func _drop_visit_hint() -> void:
	if _visit_hint_up:
		_visit_hint_up = false
		notice_layer().dismiss(_visit_hint())


func _exit_tree() -> void:
	_drop_visit_hint()
	if _pawn != null and _pawn.board.changed.is_connected(_queue_pawn):
		_pawn.board.changed.disconnect(_queue_pawn)


class PendingMarks extends Control:
	var view: ContainerView = null
	var screen = null

	func _process(_d: float) -> void:
		queue_redraw()     # 拖拽时道具跟着挪，标记跟着画

	func _draw() -> void:
		if view == null or screen == null or not is_instance_valid(screen) or view.container() == null:
			return
		for v in view.container().items():
			var inst := v as ItemInstance
			var badge: String = screen.badge_of(inst.uid)
			if badge != "":
				_draw_badge(view.item_rect(inst.uid), badge)
			if not screen.pending(inst.uid):
				continue
			var r: Rect2 = view.item_rect(inst.uid)
			if not r.has_area():
				continue
			r = r.grow(-3.0)
			draw_rect(r, PENDING_FILL)
			var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
			for i in 4:
				draw_dashed_line(pts[i], pts[i + 1], PENDING_GOLD, PENDING_DASH, 9.0)

	## 左上角一张小签
	func _draw_badge(r: Rect2, text: String) -> void:
		var f := UiPalette.cjk_font_bold()
		var fs := 15
		var box := Rect2(r.position + Vector2(2, 2), f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs) + Vector2(10, 2))
		draw_rect(box, Color("2a1d0c"))
		draw_rect(box, PENDING_GOLD, false, 1.0)
		draw_string(f, box.position + Vector2(5, f.get_ascent(fs) + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PENDING_GOLD)


## 160 补一：「随身」那几格：每种一格（图标，没图写名字头一个字），格下挂价签；点一下放上桌 / 撤下，卖掉的变灰
func _rebuild_belt() -> void:
	if _belt_row == null:
		return
	UiTheme.clear_children(_belt_row)
	_belt_btns.clear()
	var frame := _belt_row.get_parent() as Control
	var offers: Array = _session.belt_offers if _session != null else []
	if frame != null:
		frame.visible = not offers.is_empty()
	for i in offers.size():
		var idx := i
		var def := BeltSkillDef.find(StringName(String(offers[i]["id"])))
		var cell := _vbox(4)
		var view := InventoryView.make(GridInventory.new(Vector2i.ONE, 0, false), font)
		view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		view.seams = BoardFrame.seams_of(SHOP_BOARD).merged({"edge": true})
		cell.add_child(view)
		var tile := BeltTile.new()
		tile.def = def
		tile.set_anchors_preset(Control.PRESET_FULL_RECT)
		tile.tooltip_text = UiText.t("shop.belt_tip") % [Names.description_of(def), def.describe()] if def != null else ""
		tile.clicked.connect(func(): toggle_belt(idx))
		view.add_child(tile)
		var price := PriceTag.coins(int(offers[i]["price"]))
		price.name = "BeltPrice%d" % idx
		cell.add_child(price)
		_belt_row.add_child(cell)
		_belt_btns.append(tile)
	_refresh()


## 随身格的一格：画随身技能的图标（没图写名字头一个字），点一下放上桌 / 撤下；放上桌的描金，卖掉了变灰
class BeltTile extends Control:
	signal clicked
	var def: BeltSkillDef = null:
		set(v):
			def = v
			_icon = def.icon() if def != null else null     # 拿住贴图：_draw 里现读的图画完就被放掉，画出来是白块
	var _icon: Texture2D = null
	var sold := false:
		set(v):
			sold = v
			queue_redraw()
	var on_table := false:
		set(v):
			on_table = v
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not sold:
			clicked.emit()
			accept_event()

	func _draw() -> void:
		var c := size * 0.5
		var tint := Color(1, 1, 1, 0.35) if sold else Color.WHITE
		if on_table:
			var r := Rect2(Vector2.ZERO, size).grow(-3.0)
			draw_rect(r, PENDING_FILL)
			draw_rect(r, PENDING_GOLD, false, PENDING_DASH)
		if _icon != null:
			var s := minf(size.x, size.y) - 8.0
			draw_texture_rect(_icon, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, tint)
		else:
			var f := UiPalette.cjk_font_bold()
			var glyph := (Names.of(def) if def != null else "?").left(1)
			var fs := 30
			var w := f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			draw_string(f, c + Vector2(-w.x * 0.5, fs * 0.35), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("2a1d0c") * tint)


func _refresh() -> void:
	if _session == null or _scale == null:
		return
	_scale.left = _session.left_total()
	_scale.right = _session.right_total()
	_scale.left_coins = _session.his_coins
	_scale.right_coins = _session.my_coins
	var st := _session.status()
	_scale.plate = plate_text(st)
	_clear_btn.visible = _session.taken.size() + _session.given.size() + _session.belt_on.size() > 1
	_deal_btn.disabled = not _session.can_deal()
	if _grab_btn != null:
		var mod := LanternModule.of(flow.run)
		_grab_btn.disabled = _lantern.grab_uid() < 0
		_grab_btn.tooltip_text = UiText.t("lantern.grab_how") if _grab_btn.disabled or mod == null else UiText.t("lantern.grab_tip") % mod.chance(1)
	var short := _session.short_side()
	_deal_btn.self_modulate = SHORT_TINT if short != &"" else Color.WHITE     # 457：哪一方钱不够，「成交」变红
	if short != _short_said:
		_short_said = short
		if short != &"" and npc != null:
			npc.remark(NpcLine.SHORT_MINE if short == &"mine" else NpcLine.SHORT_HIS)
	if _odd != null:
		_odd.refresh()
	if _rack != null:
		_rack.refresh()
	if _refresh_btn != null:
		_refresh_btn.disabled = _session.refresh_reason() != ""
	_pouch.amount = flow.run.wallet.balance - _session.my_coins
	_his_pouch.amount = _session.purse - _session.his_coins
	if _wants != null:
		_wants.text = _session.market.text()
	for i in _belt_btns.size():
		var tile := _belt_btns[i] as BeltTile
		tile.sold = _session.belt_sold.has(i)
		tile.on_table = _session.belt_on.has(i)
		var price := _belt_row.get_child(i).get_node_or_null("BeltPrice%d" % i) as PriceTag
		if price != null:
			price.sold = tile.sold


## 自动补差后两盘相等，按玩家视角显示实际收付，缺钱时显示还缺多少。
func plate_text(st: Dictionary) -> String:
	if _session == null or _session.table_empty():
		return ""
	if _session.split_pair():     # BAG-PACK-01
		return UiText.t("shop.gap_pair")
	var net := _session.goods_left() - _session.goods_right()
	match String(st["kind"]):
		"short":
			return UiText.t("shop.gap_short") + CoinShort.coin(int(st["n"]))
		"cant_pay":
			return UiText.t("shop.merchant_short") + CoinShort.coin(-net - int(st["n"]))
	if net == 0:
		return UiText.t("shop.net_even")
	return UiText.t("shop.net_pay" if net > 0 else "shop.net_receive") + CoinShort.coin(absi(net))


## 商店内按页展示同一份地面物品。横放只改变显示，不写回旋转、落点或背包。
class ShopTray extends GroundLayer:
	const CELL := 54.0
	const GRID := Vector2i(6, 3)
	const OFFSET := Vector2(10, 40)
	var pages: Array[Dictionary] = []
	var page := 0
	var previous: Button
	var following: Button
	var title: Label
	var last_count := 0

	func setup(items: ItemStash, f: Font) -> void:
		size = Vector2(344, 212)
		title = Label.new()
		title.position = Vector2(12, 5)
		UiTheme.typeface(title, f, 20)
		UiTheme.fixed_color(title, Color("50371e"))
		add_child(title)
		previous = _arrow("<", 262, -1)
		following = _arrow(">", 301, 1)
		stash = items
		_repack()

	func _arrow(caption: String, x: int, step: int) -> Button:
		var b := Button.new()
		b.text = caption
		b.position = Vector2(x, 4)
		b.size = Vector2(33, 32)
		b.pressed.connect(func():
			page = clampi(page + step, 0, pages.size() - 1)
			_update_page())
		add_child(b)
		return b

	# 地面模拟由导演持有的全屏层负责。此视图不重复模拟或修改地面坐标。
	func _sync_norms() -> void:
		pass

	func wake_bumps(_landed: Array = []) -> void:
		pass

	func _on_stash_changed() -> void:
		_repack.call_deferred()

	func _repack() -> void:
		pages = [{}]
		var used: Array[Dictionary] = [{}]
		var ordered := stash.items().duplicate()
		# 先排大件和长件，空隙留给小物；不改地面清单的实际顺序。
		ordered.sort_custom(func(a: ItemInstance, b: ItemInstance):
			var x := a.def.shape.size_rotated(0)
			var y := b.def.shape.size_rotated(0)
			if x.x * x.y != y.x * y.y:
				return x.x * x.y > y.x * y.y
			if maxi(x.x, x.y) != maxi(y.x, y.y):
				return maxi(x.x, x.y) > maxi(y.x, y.y)
			return a.uid < b.uid)
		for v in ordered:
			var inst := v as ItemInstance
			var rot := inst.rotation
			var span := inst.def.shape.size_rotated(rot)
			if span.y > span.x:
				rot = (rot + 1) % 4
				span = inst.def.shape.size_rotated(rot)
			var box := Vector2i(mini(span.x, GRID.x), mini(span.y, GRID.y))
			var index := 0
			var origin := _space(used[index], box)
			while origin.x < 0:
				index += 1
				if index == pages.size():
					pages.append({})
					used.append({})
				origin = _space(used[index], box)
			for y in box.y:
				for x in box.x:
					used[index][origin + Vector2i(x, y)] = true
			var cell := CELL * minf(float(box.x) / span.x, float(box.y) / span.y)
			var extent := Vector2(span) * cell
			var pos := OFFSET + Vector2(origin) * CELL + (Vector2(box) * CELL - extent) * 0.5
			pages[index][inst.uid] = {"rect": Rect2(pos, extent), "rot": rot, "cell": cell}
		page = mini(page, pages.size() - 1)
		if ordered.size() > last_count:
			var newest: ItemInstance = stash.items().back()
			for i in pages.size():
				if pages[i].has(newest.uid):
					page = i
		last_count = ordered.size()
		_update_page()

	func _space(used: Dictionary, box: Vector2i) -> Vector2i:
		for y in GRID.y - box.y + 1:
			for x in GRID.x - box.x + 1:
				var free := true
				for dy in box.y:
					for dx in box.x:
						if used.has(Vector2i(x + dx, y + dy)):
							free = false
				if free:
					return Vector2i(x, y)
		return Vector2i(-1, -1)

	func _update_page() -> void:
		visible = last_count > 0
		title.text = UiText.t("shop.tray") + "  " + str(last_count)
		previous.visible = pages.size() > 1
		following.visible = previous.visible
		if previous.visible:
			title.text += "     %d / %d" % [page + 1, pages.size()]
		previous.disabled = page == 0
		following.disabled = page == pages.size() - 1
		queue_redraw()

	func item_rect(uid: int) -> Rect2:
		return pages[page][uid].rect if not pages.is_empty() and pages[page].has(uid) else Rect2()

	func uid_at_local(p: Vector2) -> int:
		for uid in pages[page]:
			if item_rect(uid).has_point(p):
				return uid
		return -1

	func grab_cell_at(uid: int, local: Vector2) -> Vector2i:
		var slot: Dictionary = pages[page][uid]
		var inst := stash.get_item(uid)
		var point := Vector2i(((local - item_rect(uid).position) / float(slot.cell)).floor())
		return inst.def.shape.transform_point(inst.def.shape.untransform_point(point, slot.rot), inst.rotation)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("dcc192"))
		draw_rect(Rect2(OFFSET, Vector2(GRID) * CELL), Color("9b724d"))
		for uid in pages[page]:
			var inst := stash.get_item(uid)
			if inst == null:
				continue
			var slot: Dictionary = pages[page][uid]
			var at := item_rect(uid).position
			if not ItemPainter.draw_art(self, inst.def, slot.rot, at, slot.cell, ItemPainter.runs_tint(inst), Transform2D.IDENTITY, ItemPainter.variant_of(inst)):
				ItemPainter.draw_item(self, inst.def.cells_rotated(slot.rot), at, slot.cell, ItemPainter.body_color(inst.def, inst.rarity()), ItemPainter.rarity_color(inst.def, inst.rarity()))


## 破烂摊不占用天秤或普通商人的格子。只有选中后按购买键才扣钱。
var _stall_row: HFlowContainer
var _stall_id: StringName = &""
var _stall_qty := 1


func _show_stall() -> void:
	if _stall_row == null or _session == null:
		return
	UiTheme.clear_children(_stall_row)
	_stall_row.add_child(_label(UiText.t("junk.title"), 14, Color.WHITE))
	var selected: Dictionary = {}
	for row: Dictionary in _session.stall_offer_list():
		if row.count <= 0:
			continue
		var key := StringName(row.id)
		if _stall_id == &"":
			_stall_id = key
		if _stall_id == key:
			selected = row
		var btn := _button("%s ×%d" % [Names.of(row.def), row.count], _select_stall.bind(key), 13)
		btn.tooltip_text = UiText.t("junk.price") % [row.price_each, row.price_total]
		btn.disabled = _stall_id == key
		_stall_row.add_child(btn)
	if selected.is_empty():
		_stall_row.add_child(_label(UiText.t("junk.sold_out"), 14, Color.WHITE))
		return
	var goods: ItemDef = selected.def
	_stall_qty = clampi(_stall_qty, 1, int(selected.count))
	if selected.count > 1:
		var less := _button("−", _adjust_stall.bind(-1), 14)
		less.disabled = _stall_qty <= 1
		_stall_row.add_child(less)
		var more := _button("+", _adjust_stall.bind(1), 14)
		more.disabled = _stall_qty >= selected.count
		_stall_row.add_child(more)
	var buy := _button(UiText.t("junk.buy") % [_stall_qty, selected.price_each * _stall_qty], _buy_stall, 14)
	buy.name = "BuyStall"
	_stall_row.add_child(buy)
	var info := UiText.t("junk.info") % [selected.price_each, goods.cell_count() * _stall_qty, ItemWeight.of(goods) * _stall_qty]
	if ScavengerRun.SALVAGE.has(goods.id):
		var parts: Array[String] = []
		for id in ScavengerRun.SALVAGE[goods.id]:
			var owned := 0
			for it: ItemInstance in flow.run.board.items():
				if it.def.id == id:
					owned += it.stack_count()
			parts.append(UiText.t("junk.part") % [Names.of(flow.run.items.get_def(id)), owned])
		info += UiText.t("junk.parts") + UiText.t("role.worth_join").join(parts)
	buy.tooltip_text = info
	_stall_row.add_child(_label(info, 12, Color.WHITE))


func _select_stall(key: StringName) -> void:
	_stall_id = key
	_stall_qty = 1
	_show_stall()


func _adjust_stall(delta: int) -> void:
	_stall_qty += delta
	_show_stall()


func _buy_stall() -> void:
	if _session == null or not _session.active or flow.run == null:
		return
	var reason := _session.stall_buy_reason(_stall_id, _stall_qty)
	if not reason.is_empty():
		say(reason)
		return
	var board: GridInventory = flow.run.board
	var previous := {}
	for prior: ItemInstance in board.items():
		previous[prior.uid] = true
	if not _session.buy_stall_item(_stall_id, _stall_qty, board):
		say(UiText.t("junk.no_room"))
		return
	const Bundle := preload("res://core/run/scavenger_bundle.gd")
	for it: ItemInstance in board.items().duplicate():
		if previous.has(it.uid) or it.def.id != _stall_id or not it.def.has_tag(&"component"):
			continue
		for dest: ItemInstance in board.items():
			if previous.has(dest.uid) and Bundle.join(flow.run, it, board, dest, board):
				break
		if board.has_item(it.uid):
			previous[it.uid] = true
	if _session.stall_count(_stall_id) == 0:
		_stall_id = &""
	_stall_qty = 1
	_show_stall()
	_refresh()
