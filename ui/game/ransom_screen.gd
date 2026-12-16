## 求饶（256，安德烈乌斯）：打输了 / 逃跑失败、对方开了价，回放之后弹这一屏 —— 一整块天平舞台（[BalanceScale]，作者 15:49 定稿四层图）
## 浮在压暗的底屏上：左盘上方一块托盘（小棋盘，有框有格），把包里的东西拖上来，每件按局内出售价算重量；石台左边一只金币步进件（±10）。
## 右盘是开价（打赢对方的钱 × 倍数），梁上的差额牌写还差多少。左 ≥ 右「成交」才亮：钱从钱包出、托盘上的东西归对方、不扣体力；
## 「不求饶」= 照常扣体力（归零就战败）。关窗（Esc）也是不求饶，托盘上的东西先回包里。舞台右边是自己的背包（和商店一样）
extends GameScreen

const TRAY_ID := 5
## 6 × 3：美术稿托盘的格数（tray_rect 300 × 168）
const TRAY_SIZE := Vector2i(6, 3)
const COIN_STEP := 10
## 比别的叠层压得暗一点（美术：「窗后面那层遮罩可以压暗一点，盘子之间是透明的」）
const SHADE := 0.8
## 标题字离石牌边留的空（像素，底座层坐标）
const TITLE_PAD := 8.0

var _price := 0
var coins := 0
var _tray: GridInventory = null
var _tray_view: InventoryView = null
var _scale: BalanceScale = null
var _coins: StoneStepper = null
var _pay_btn: Button = null
var _inv: InventoryPanelScript = null
## P07-L1-04：无信的安德烈乌斯持谈判 / 讨个价时的那一栏（没有 = null）、讨个价开没开
var _deal: VBoxContainer = null
var _deal_lines: VBoxContainer = null
var _haggle_btn: Button = null
var _haggle_line: Label = null
## QA-Faithless-Choice：讨个价那一行右边的偷袭余次、底部还需补、整栏的滚动
var _haggle_ambush: Label = null
var _deal_due: VBoxContainer = null
var _deal_scroll: ScrollContainer = null
const DEAL_W := 280.0
const DEAL_MAX_H := 520.0
var haggle_on := false


func open(payload: Dictionary) -> void:
	_price = int(payload.get("price", flow.run.events.pending_ransom.get("price", 0)))
	_shade(SHADE)
	var center := _full_center()
	center.offset_top = HudHost.bar_height_in(get_tree()) if is_inside_tree() else 0.0     # 在顶端栏下面居中
	add_child(center)
	var row := _hbox(24)
	center.add_child(row)

	if P07FaithlessRun.in_play(flow.run):
		row.add_child(_deal_panel())     # P07-L1-04：天平左边列原报价、托盘、多抵、偷袭和还需补的
	_scale = BalanceScale.new()
	_scale.right = _price
	row.add_child(_scale)
	# 底座上的字都落在石牌 / 石台上（226）
	var title := _label(UiText.t("ransom.title"), 22, BalanceScale.INK)
	var plate := _scale.control_rect("title")
	TextFit.shrink_label(title, plate.size.x - 2.0 * TITLE_PAD, UiTheme.sz(22), 16)     # 测试 v5.93：英文大字「Beg for Mercy」比石牌宽，两头被切
	TextFit.shrink_label_height(title, plate.size.y, 16)     # 中文大字贴着牌子下沿
	_place(title, "title", true)
	var intro := _label(UiText.t("ransom.intro"), 17, BalanceScale.INK)     # 正面在前；限制写在石台底下的小字（作者 10-26：短处后放、小字）
	_place(intro, "subtitle", true)
	_place(_label(UiText.t("ransom.limits"), 13, BalanceScale.INK_SOFT), "hint", true)
	# 托盘：左盘上方，底边坐在盘里两根矮柱上（柱间堆放上来的金币）
	_tray = GridInventory.new(TRAY_SIZE, TRAY_ID, false)
	_tray_view = InventoryView.make(_tray, font)
	_tray_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_tray_view.tooltip_text = UiText.t("ransom.tray_tip")
	_scale.tray_slot.add_child(_tray_view)
	var tray_frame := BoardFrame.wrap(_tray_view)     # 227：素框 + 格缝
	tray_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# 格子按托盘那块地缩（美术稿 300 × 168 放 6 × 3 格连框），不按背包的大格
	var sb := tray_frame.get_theme_stylebox("panel")
	var room := _scale.tray_slot.size - Vector2(sb.content_margin_left + sb.content_margin_right, sb.content_margin_top + sb.content_margin_bottom)
	_tray_view.cell_px = floorf(minf(room.x / TRAY_SIZE.x, room.y / TRAY_SIZE.y))
	# 石台：金币步进件（左边那块凹槽里）、成交 / 不求饶两把平石键
	_coins = StoneStepper.new(func() -> void: set_coins(step_down()), func() -> void: set_coins(step_up()))
	_coins.tooltip_text = UiText.t("ransom.coins_tip")
	_place(_coins, "stepper", true)
	_pay_btn = StoneChip.make(UiText.t("ransom.pay"), func(): pay())     # 平的石键（作者 10-21：小功能键不要立体）
	_pay_btn.tooltip_text = UiText.t("ransom.price_tip") % String.num(flow.run.buff_context().ransom_mult, 2)
	_place(_pay_btn, "deal", false)
	var no := StoneChip.make(UiText.t("ransom.refuse"), func(): refuse())
	no.tooltip_text = UiText.t("ransom.refuse_tip")
	_place(no, "refuse", false)

	_inv = _mount_bag(row, _tray_view, _tray)     # 棋盘上双击 → 托盘
	_tray_view.item_double_clicked.connect(func(_v: ContainerView, uid: int): take_back(uid))
	_tip_double(_tray_view, "act.take_back")
	_drag.drop_outside_to_stash = false     # 放到外面 = 放回原处
	_drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
		if target != _tray:
			return true
		var why := cant_offer(inst)
		if why != "":
			say(why)
		return why == ""
	_tray.changed.connect(_refresh)
	flow.run.wallet.changed.connect(func(_b: int, _d: int, _r: StringName): _refresh())
	_refresh()


## 把一个控件摆进底座上 [param slot] 那一格（`ransom_layout.json` 的 controls）：[param fill] 为真撑满那一格（字居中），否则居中放
func _place(c: Control, slot: String, fill: bool) -> void:
	var r := _scale.control_rect(slot)
	var box := CenterContainer.new()
	box.position = r.position
	box.size = r.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scale.add_child(box)
	if fill and c is Label:
		(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		(c as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c.custom_minimum_size = r.size
	elif not (c is Label):
		c.custom_minimum_size = Vector2(r.size.x, c.custom_minimum_size.y) if fill else c.custom_minimum_size
	box.add_child(c)


#region 公开动作
## 放上左盘的金币：夹在 0 和钱包之间（无信两牌的天平另夹在应付之内，见 [method _refresh]）
func set_coins(n: int) -> void:
	coins = clampi(n, 0, flow.run.wallet.balance)
	_refresh()


## 加键落到几枚：平时每次 [constant COIN_STEP]；无信两牌的天平最后一步只补缺口（sun-preview）
func step_up() -> int:
	return P07FaithlessRun.step_up(coins, deal_quote(), flow.run.wallet.balance, COIN_STEP)


## 减键落到几枚：无信两牌的天平退回下一格（14 → 10 → 0）；平时照旧减 [constant COIN_STEP]
func step_down() -> int:
	return P07FaithlessRun.step_down(coins, deal_quote(), COIN_STEP)


## 左盘一共多重（金币 + 托盘上的道具）
func weight() -> int:
	return flow.run.events.ransom_weight(coins, _tray.items())


func price() -> int:
	return _price


## 这件不能放上托盘的原因（锁着的、钉着的、装着东西的包）；能放空串
func cant_offer(inst: ItemInstance) -> String:
	if inst == null:
		return UiText.t("ransom.none")
	if inst.is_locked_by_player() or inst.is_pinned():
		return UiText.t("item.locked_no") % Names.of(inst.def)
	var board := flow.run.board
	if board.has_item(inst.uid) and board.acts_as_bag(inst.def) and not board.contents_of(inst.uid).is_empty():
		return UiText.t("act.bag_full")
	return ""


## 把包里 / 地上的一件放上托盘（测试直接调）。放不了返回 false
func offer(uid: int) -> bool:
	var from := flow.run.holder_of(uid)
	var inst := from.get_item(uid) if from != null else null
	if inst == null or cant_offer(inst) != "":
		return false
	return InventoryService.transfer_auto(from, uid, _tray)


## 托盘上的一件回包里（放不下到地上）
func take_back(uid: int) -> bool:
	return _tray.get_item(uid) != null and _take_to_player(_tray, uid) != ""


## 成交：够了才成；托盘上的东西归对方（随托盘一起丢掉）。返回空串 = 成交，否则是原因（告示里也说一句）
func pay() -> String:
	var given := _tray.items().duplicate()
	var q := deal_quote()
	var why := flow.pay_ransom(coins, given, P07FaithlessRun.stamp(q) if not q.is_empty() else {})
	if why != "":
		_refresh()     # P07-L1-04：天平有变先刷新，玩家再确认一次
		say(why)
		return why
	for inst in given:
		_tray.remove((inst as ItemInstance).uid)
	say(UiText.t("ransom.paid"))
	return ""


## 不求饶：托盘上的东西先回包里，再照常扣体力
func refuse() -> bool:
	for inst in _tray.items().duplicate():
		take_back((inst as ItemInstance).uid)
	return flow.refuse_ransom()


## Esc / 关窗 = 不求饶
func escape() -> bool:
	return refuse()


func tray() -> GridInventory:
	return _tray


func scale_widget() -> BalanceScale:
	return _scale


func pay_button() -> Button:
	return _pay_btn


func drag_layer() -> DragLayer:
	return _drag


## P07-L1-04：天平此刻的算法（没持牌 / 不在无信 = {}）
func deal_quote() -> Dictionary:
	if _deal == null or not P07FaithlessRun.in_play(flow.run):
		return {}
	return P07FaithlessRun.quote(flow.run, _tray.items(), haggle_on)


## P07-L1-04：开 / 关讨个价。开不了返回原因（只在说明行写，不弹告示）
func set_haggle(on: bool) -> String:
	var why := P07FaithlessRun.haggle_why(flow.run, _tray.items()) if on else ""
	haggle_on = on and why == ""
	_refresh()
	return why


func toggle_haggle() -> void:
	set_haggle(not haggle_on)


func deal_panel() -> Control:
	return _deal


func haggle_button() -> Button:
	return _haggle_btn


## 放金币的加减键（测试点真键）
func coin_stepper() -> StoneStepper:
	return _coins
#endregion


## P07-L1-04：浅石小格上的一栏：标题、几行账、讨个价的键与说明
func _deal_panel() -> Control:
	var p := PanelContainer.new()
	p.name = "FaithlessDeal"
	p.theme_type_variation = UiTheme.PANEL_HUD_WELL
	UiTheme.apply_tone(p, UiTheme.PANEL_HUD_WELL)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.custom_minimum_size.x = DEAL_W
	# QA-Faithless-Choice（验收第 5 条）：上方原报价、托盘、谈判物名与多抵；中段「讨个价 / 取消讨价」并排写实际省金和偷袭余次；
	# 底部突出还需补多少。整栏过高时在栏内滚动，不把天平、成交和拒绝挤出首屏
	_deal_scroll = ScrollContainer.new()
	_deal_scroll.name = "DealScroll"
	_deal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(_deal_scroll)
	_deal = UiTheme.vbox(8)
	_deal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deal_scroll.add_child(_deal)
	var head := UiTheme.make_label(P07FaithlessRun.tx("d_head"), 18, UiTheme.INK)
	head.name = "DealHead"
	_deal.add_child(head)
	_deal_lines = UiTheme.vbox(4)
	_deal_lines.name = "DealLines"
	_deal.add_child(_deal_lines)
	if P07FaithlessRun.holds(flow.run, P07FaithlessRun.HAGGLE):
		var row := UiTheme.hbox(8)
		row.name = "HaggleRow"
		_deal.add_child(row)
		_haggle_btn = StoneChip.make(P07FaithlessRun.tx("k_haggle"), func(): toggle_haggle())
		_haggle_btn.name = "HaggleKey"
		_haggle_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(_haggle_btn)
		var said := UiTheme.vbox(2)
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(said)
		_haggle_line = UiTheme.make_label("", 14, UiTheme.INK)
		_haggle_line.name = "HaggleLine"
		_haggle_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_haggle_line.custom_minimum_size.x = 140
		said.add_child(_haggle_line)
		_haggle_ambush = UiTheme.make_label("", 14, UiTheme.INK_SOFT)
		_haggle_ambush.name = "HaggleAmbush"
		_haggle_ambush.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_haggle_ambush.custom_minimum_size.x = 140
		said.add_child(_haggle_ambush)
	_deal_due = UiTheme.vbox(2)
	_deal_due.name = "DealDue"
	_deal.add_child(_deal_due)
	_deal.minimum_size_changed.connect(_fit_deal)
	return p


## 栏高 = 内容高，最多 [constant DEAL_MAX_H]（再高就在栏内滚）
func _fit_deal() -> void:
	if _deal_scroll != null and _deal != null:
		_deal_scroll.custom_minimum_size = Vector2(DEAL_W, minf(_deal.get_combined_minimum_size().y, DEAL_MAX_H))


func _refresh_deal(q: Dictionary) -> void:
	if _deal == null:
		return
	var given := _tray.items()
	for c in _deal_lines.get_children():
		_deal_lines.remove_child(c)
		c.queue_free()
	var i := 0
	for line in P07FaithlessRun.lines(flow.run, q, given):
		var l := UiTheme.make_label(line, 15, UiTheme.INK)
		l.name = "DealLine%d" % i
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = DEAL_W - 20
		_deal_lines.add_child(l)
		i += 1
	if _haggle_btn != null:
		var why := P07FaithlessRun.haggle_why(flow.run, given)
		_haggle_btn.set_pressed_no_signal(haggle_on)
		_haggle_btn.text = P07FaithlessRun.tx("k_haggle_off" if haggle_on else "k_haggle")
		_haggle_btn.disabled = not haggle_on and why != ""
		_haggle_line.text = P07FaithlessRun.haggle_line(flow.run, given)
		_haggle_ambush.text = P07FaithlessRun.ambush_line(flow.run, q)
	for c in _deal_due.get_children():
		_deal_due.remove_child(c)
		c.queue_free()
	var j := 0
	for line in P07FaithlessRun.due_lines(q, coins):
		var d := UiTheme.make_display(line, 20) if j == 0 else UiTheme.make_label(line, 14, UiTheme.INK_SOFT)     # 还需补多少：最醒目的一行
		d.name = "DealDue%d" % j
		_deal_due.add_child(d)
		j += 1
	_fit_deal()


func _refresh() -> void:
	if _scale == null:
		return
	coins = clampi(coins, 0, flow.run.wallet.balance)
	if haggle_on and P07FaithlessRun.haggle_why(flow.run, _tray.items()) != "":
		haggle_on = false     # P07-L1-04：换了物、讨价不再省钱：自动关，不自己再开
	var q := deal_quote()
	coins = P07FaithlessRun.fit_coins(coins, q)     # sun-preview：应付变少，多放的金币跟着降；变多不自动加
	_scale.coins = coins
	_refresh_deal(q)
	_scale.left = weight() + int(q.get("credit", 0))
	_coins.set_text(str(coins))
	_coins.minus.disabled = coins <= 0
	_coins.plus.disabled = step_up() <= coins
	_pay_btn.disabled = _scale.left < _price
