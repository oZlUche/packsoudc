## 354：「炼金」页（[Alchemy]）。炼金定稿（docs/plans/2026-12-21-navigation/alchemy.html 第六轮，作者 12-21）：左仓右单。
## [codeblock]
## 左：仓库进勾选模式（[method rule]），挂牌右边一排筛选（标签、稀有度，和仓库页是同一个筛选）和【一键炼金】（[member tools]，[MetaScreen] 摆上去）
## 右：浅石框 —— 已选材料：几种几件
##               深石板清单，同种跨页合一行：图标和名字｜−[数量]+｜出售价｜×（悬停名字看各页几件）；拿不回来的名字写红
##               深石板：尘 现在 → 炼完、+N；出售能得多少、折损
##               【清空】【炼化 n 件】
## [/codeblock]
## 清单按先后排，加减不换行序：加先拿当前页的，跳过锁定、收藏、独有、委托要交和出征携带的（[method Alchemy.auto_picks]）；减到零就去掉这一行。
## 顶上两颗签【炼化】【转换】切换（[Transmute]）：转换一次一件（作者 12-27）。左边点一件，右边清单换成一块棋盘摆着它（[member pad]，只摆样子，东西还在仓库里），
## 下面写要付多少尘。转完棋盘上换成新的那件，写明「甲 变成了 乙」，新的接着选着，可以再转。食材仓库是左边多出的一个页签
## 【炼化】两步确认，改了清单就重来；里面有拿不回来的（第七节）改成弹窗一样样列出来（[signal confirm_asked]）
extends MarginContainer

signal changed()
## 有话要说（炼了多少；不能炼的原因）
signal said(text: String, warn: bool)
## 头一回点开【转换】
signal transmute_opened()
## 里面有拿不回来的：[MetaScreen] 弹窗列出来，点了确认调 [param go]。[param batch]：`[{"def", "n", "own"}]`
signal confirm_asked(batch: Array[Dictionary], go: Callable)

const ART := "alchemy/"
const CONFIRM_SEC := 2.0
const WIDTH := 640.0
const ICON := 42.0
const ROW_H := 54.0
const FONT := 18
const COL_COUNT := 156.0
const COL_SELL := 80.0
const COL_X := 40.0
const TAG_W := 170.0
const RARITY_W := 150.0
const FILTER_H := 40.0
const LOSS_RED := Color("ff8a70")
## 转换那块棋盘：几格见方（能转的都放得下）、一格多大
const PAD := Vector2i(4, 4)
const PAD_CELL := 72.0
## 转完等这么久才能再转：连点两下不会把刚换来的又转掉
const AGAIN_SEC := 0.6

var flow: GameFlow = null
## 正在转换（false = 炼化）
var transmuting := false
## 转换时能转的：道具 id → [ItemInstance]（[method Transmute.stock]）
var _stocked: Dictionary = {}
## 转换要用的分组（[method Transmute.groups]），一次刷新算一遍
var _groups: Dictionary = {}
var _mode_btns: Array[Button] = []
var _title: Label = null
var pad: InventoryView = null
var _pad_box: Control = null
var _table: Control = null
## 「甲 变成了 乙」
var _change: Label = null
var _changed := ""
var _pool: Label = null
## 刚换来的那件：还选着它就一直写着变化
var _fresh_uid := -1
var _again_left := 0.0
## 正在转：中途仓库的变动不刷新，转完一起刷
var _running := false
## 左边多出的那页：食材仓库（食堂没开、里面没东西就不出来）
var pantry: InventoryView = null
var _sell_row: Control = null
var shelf: WarehousePages = null
## 仓库挂牌右边那一排：筛选和【一键炼金】
var tools: HBoxContainer = null
var go_btn: Button = null
var auto_btn: Button = null
var clear_btn: Button = null
var tag_pick: OptionButton = null
var rarity_pick: OptionButton = null
var confirm_left := 0.0
var _skip: Label = null
var _sum: Label = null
var _list: VBoxContainer = null
## 道具 id → 那一行，按先后
var _rows: Dictionary = {}
var _have: Label = null
var _gain: Label = null
var _funds: CoinLabel = null
var _loss: Label = null


func setup(p_flow: GameFlow, p_shelf: WarehousePages) -> void:
	flow = p_flow
	shelf = p_shelf
	name = "AlchemyPanel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_tools()
	_build()
	shelf.selection_changed.connect(_on_picked)
	shelf.filter_changed.connect(refresh)
	flow.meta.warehouse.changed.connect(_refresh_tags)
	flow.meta.warehouse.changed.connect(_on_stock_changed)     # 锁定、解锁、卖掉
	visibility_changed.connect(_reset_confirm)
	visibility_changed.connect(_sync_pantry)
	tree_exiting.connect(func():
		if is_queued_for_deletion() and is_instance_valid(tools) and tools.get_parent() == null:
			tools.queue_free())
	_refresh_tags()
	refresh()


func _build_tools() -> void:
	tools = UiTheme.hbox(8)
	tools.name = "AlchemyTools"
	tools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.set_tone(tools, UiTheme.TONE_LIGHT)
	tag_pick = _pick("AlchemyTag", TAG_W)
	tag_pick.item_selected.connect(func(i: int): shelf.set_filter(StringName(String(tag_pick.get_item_metadata(i))), shelf.filter_rarity))
	rarity_pick = _pick("AlchemyRarity", RARITY_W)
	WarehouseTools.fill_rarities(rarity_pick)
	rarity_pick.item_selected.connect(func(i: int): shelf.set_filter(shelf.filter_tag, int(WarehouseTools.RARITIES[i][1])))
	var skip_tag := StoneKit.tag("", 15)     # 跳过几件写在小签里（字不裸）
	skip_tag.name = "Skipped"
	skip_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skip = skip_tag.get_node("Text") as Label
	tools.add_child(skip_tag)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools.add_child(gap)
	auto_btn = UiTheme.make_stone_button(UiText.t("alchemy.auto"), one_click, false, Vector2(140, FILTER_H), FONT)
	auto_btn.name = "AlchemyAuto"
	auto_btn.tooltip_text = UiText.t("alchemy.auto_tip")
	auto_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tools.add_child(auto_btn)


func _pick(node_name: String, w: float) -> OptionButton:
	var p := OptionButton.new()
	p.name = node_name
	p.custom_minimum_size = Vector2(w, FILTER_H)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.fit_to_longest_item = false     # 宽定死，字长了缩字号
	p.clip_text = true
	UiTheme.dress_wood_option(p, 16)
	tools.add_child(p)
	return p


func _build() -> void:
	var box := StoneKit.frame(20)
	box.custom_minimum_size.x = WIDTH
	add_child(box)
	var col := UiTheme.vbox(12)
	box.add_child(col)
	var modes := UiTheme.hbox(10)
	modes.name = "Modes"
	col.add_child(modes)
	for i in 2:
		var b := UiTheme.make_stone_button(UiText.t(["alchemy.go", "transmute.go"][i]), set_mode.bind(i == 1), false, Vector2(150, 44), FONT)
		b.name = ["ModeDissolve", "ModeTransmute"][i]
		b.toggle_mode = true
		modes.add_child(b)
		_mode_btns.append(b)
	var head := UiTheme.hbox(14)
	col.add_child(head)
	var title := UiTheme.make_label(UiText.t("alchemy.picked"), 24, UiTheme.STONE_INK)
	title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	head.add_child(title)
	_title = title
	_sum = UiTheme.make_label("", FONT, UiTheme.STONE_INK)
	_sum.name = "Sum"
	_sum.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_sum)

	var card := StoneKit.slate(14)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(card)
	var table := UiTheme.vbox(4)
	card.add_child(table)
	_table = table
	card.add_child(_build_pad())
	var cols := UiTheme.hbox(10)
	table.add_child(cols)
	cols.add_child(_cell(UiText.t("alchemy.col_item"), 16, StoneKit.BRASS, 0.0))
	cols.add_child(_cell(UiText.t("alchemy.col_count"), 16, StoneKit.BRASS, COL_COUNT))
	cols.add_child(_cell(UiText.t("alchemy.col_sell"), 16, StoneKit.BRASS, COL_SELL))
	cols.add_child(_cell("", 16, StoneKit.BRASS, COL_X))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.add_child(scroll)
	_list = UiTheme.vbox(4)
	_list.name = "Picked"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)

	var result := StoneKit.slate(14)
	result.name = "Result"
	col.add_child(result)
	var lines := UiTheme.vbox(8)
	result.add_child(lines)
	var dust := UiTheme.hbox(10)
	lines.add_child(dust)
	dust.add_child(dust_icon(46.0))
	dust.add_child(_cell(UiText.t("alchemy.dust"), FONT, StoneKit.TEXT, 0.0))
	_have = _cell("", 24, StoneKit.TEXT, 1.0)
	dust.add_child(_have)
	_gain = _cell("", 24, StoneKit.GOLD, 1.0)
	_gain.name = "Gain"
	dust.add_child(_gain)
	var sell := UiTheme.hbox(8)
	lines.add_child(sell)
	_sell_row = sell
	var or_sell := _cell(UiText.t("alchemy.or_sell"), 16, StoneKit.DIM, 1.0)
	sell.add_child(or_sell)
	_funds = CoinLabel.make(0, UiTheme.sz(16), StoneKit.TEXT)
	_funds.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_funds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell.add_child(_funds)
	_loss = _cell("", 16, LOSS_RED, 1.0)
	_loss.name = "Loss"
	_loss.mouse_filter = Control.MOUSE_FILTER_PASS
	sell.add_child(_loss)

	var foot := UiTheme.hbox(12)
	col.add_child(foot)
	clear_btn = UiTheme.make_stone_button(UiText.t("alchemy.clear"), func(): shelf.clear_selection(), false, Vector2(140, 60), FONT)
	clear_btn.name = "AlchemyClear"
	foot.add_child(clear_btn)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	go_btn = UiTheme.make_stone_button(UiText.t("alchemy.go"), press_go, true, Vector2(250, 60), 22)
	KeyWalk.risky(go_btn)
	go_btn.name = "AlchemyGo"
	RightCancel.bind(go_btn, disarm)     # 409 第 2 条：等第二下时右键 = 立刻回弹
	foot.add_child(go_btn)


func _build_pad() -> Control:
	var col := UiTheme.vbox(14)
	col.name = "TransmutePad"
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_pad_box = col
	pad = InventoryView.make(GridInventory.new(PAD, -1, false), null)
	pad.cell_px = PAD_CELL
	pad.select_mode = true
	pad.auto_tooltip = true
	pad.item_picked.connect(func(_v: InventoryView, _uid: int) -> void: shelf.clear_selection())     # 点棋盘上那件 = 放回去
	col.add_child(pad)
	BoardFrame.wrap(pad, "plain").size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_change = _wrapped(22, StoneKit.GOLD)
	_change.name = "Change"
	_change.custom_minimum_size.y = 34.0     # 出字时棋盘不跳
	col.add_child(_change)
	_pool = _wrapped(16, StoneKit.DIM)
	_pool.name = "Pool"
	_pool.custom_minimum_size.y = 46.0
	_pool.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	col.add_child(_pool)
	return col


func _wrapped(font: int, ink: Color) -> Label:
	var l := UiTheme.fixed_color(UiTheme.make_label("", font, ink), ink)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## 一格字：[param w] = 0 占满、左对齐、放不下收成省略号；别的右对齐
func _cell(text: String, font: int, ink: Color, w: float) -> Label:
	var l := UiTheme.fixed_color(UiTheme.make_label(text, font, ink), ink)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if w > 0.0:
		l.custom_minimum_size.x = w
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


static func dust_icon(side: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiTheme.art(ART + "dust")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(side, side)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.tooltip_text = UiText.t("alchemy.dust")
	return r


## 勾选模式里能勾哪件（[method WarehousePages.set_select_mode] 的规矩）：第七节起锁定的以外都能
func rule() -> Callable:
	if transmuting:
		return func(it: ItemInstance) -> bool: return it != null and _stocked.get(it.def.id, []).has(it)
	return func(it: ItemInstance) -> bool: return Alchemy.can_dissolve(it)


## 勾不上的那件说一句为什么
func refusal(it: ItemInstance) -> String:
	if transmuting:
		var why := Transmute.why_not(flow.meta, it, flow.items, Alchemy.hand_in_uids(flow.meta))
		return UiText.t("transmute.why_" + why) % Names.of(it.def) if why != "" else ""
	return UiText.t("alchemy.why_" + Alchemy.why_not(it)) % Names.of(it.def)


## 【炼化】【转换】切换：勾着的清掉
func set_mode(on: bool) -> void:
	if transmuting != on:
		transmuting = on
		_restock()
		shelf.clear_selection()
		shelf.set_select_mode(true, rule())
		_sync_pantry()
	refresh()
	if on:
		transmute_opened.emit()


## 仓库里动过：能转的重算；棋盘上那件锁上了就放回去
func _on_stock_changed() -> void:
	if not transmuting or not is_visible_in_tree() or _running:
		return
	var it := Alchemy.held(flow.meta, int(shelf.selected.keys()[0])) if not shelf.selected.is_empty() else null
	if it != null and it.is_locked_by_player():
		shelf.clear_selection()     # 里面会 refresh
	else:
		refresh()


func _restock() -> void:
	_groups = Transmute.groups(flow.items, flow.meta) if transmuting else {}
	_stocked = Transmute.stock(flow.meta, flow.items, _groups) if transmuting else {}


## 主仓库加食材仓库（355：筛「食材」也能一键炼）
func _stock() -> Array:
	var pool: Array = flow.meta.warehouse.items()
	if flow.meta.canteen_open():
		pool.append_array(flow.meta.canteen.store.items())
	return pool


## 第七节：一键炼金看的范围 = 仓库里合筛选的
func auto_pool() -> Array:
	return _stock().filter(func(it) -> bool: return shelf.matches(it as ItemInstance))


## 第七节：一键炼金会勾哪些、跳过几件（[method Alchemy.auto_picks]）；没选标签 = 不圈范围，什么都不勾
func auto_plan() -> Dictionary:
	if shelf.filter_tag == &"":
		return {"uids": [], "skipped": 0, "why": {}}
	return Alchemy.auto_picks(flow.meta, auto_pool())


## 勾着的正好是一键炼金那一批
func auto_selected(plan: Dictionary = {}) -> bool:
	var p := plan if not plan.is_empty() else auto_plan()
	var uids: Array = p["uids"]
	return not uids.is_empty() and uids.size() == shelf.selected.size() and uids.all(func(u) -> bool: return shelf.selected.has(int(u)))


## 【一键炼金】：勾上这一批（清单里看过再按【炼化】）；已经勾着这一批再点 = 全不选
func one_click() -> void:
	var plan := auto_plan()
	if auto_selected(plan):
		shelf.clear_selection()
	else:
		shelf.select_only(plan["uids"])


func _refresh_tags() -> void:
	if tag_pick == null or flow == null or flow.meta == null:
		return
	var tags := flow.meta.sell_tags()
	if flow.meta.canteen_open() and flow.meta.canteen.store.item_count() > 0 and not tags.has(Canteen.TAG):
		tags.append(Canteen.TAG)     # 355：食材仓库里有东西就能筛「食材」
	WarehouseTools.fill_tags(tag_pick, tags)
	WarehouseTools.sync_picks(shelf, tag_pick, rarity_pick)


#region 清单
## 勾着的按种类归拢：道具 id → [ItemInstance]，照勾的先后
func picked() -> Dictionary:
	var out := {}
	for uid in shelf.selected:
		var it := Alchemy.held(flow.meta, int(uid))
		if it == null:
			continue
		if not out.has(it.def.id):
			out[it.def.id] = []
		(out[it.def.id] as Array).append(it)
	return out


## 这一种还能再加哪几件（当前页的在前）
func more_of(id: StringName) -> Array:
	var same := _stock().filter(func(it: ItemInstance) -> bool: return it.def.id == id)
	var out: Array = (Alchemy.auto_picks(flow.meta, same)["uids"] as Array).filter(func(u) -> bool: return not shelf.selected.has(int(u)))
	return _near_first(out)


func _near_first(uids: Array) -> Array:
	var here := shelf.current_page()
	var near := uids.filter(func(u) -> bool: return here != null and here.has_item(int(u)))
	return near + uids.filter(func(u) -> bool: return not near.has(u))


## 这一种要炼几件：多了按能加的截住，0 = 去掉这一行。返回定下的件数
func set_count(id: StringName, n: int) -> int:
	var now: Array = picked().get(id, [])
	var uids: Array = now.map(func(it: ItemInstance) -> int: return it.uid)
	var add := n - uids.size()
	if add == 0:
		return n
	var keep: Array = shelf.selected.keys()
	if add > 0:
		keep.append_array(more_of(id).slice(0, add))
	else:
		uids.reverse()     # 后勾的先放回去
		for u in _near_first(uids).slice(0, -add):
			keep.erase(u)
	shelf.select_only(keep)
	return (picked().get(id, []) as Array).size()


## 清单里那一行（测试看）
func row_of(id: StringName) -> PickRow:
	return _rows.get(id, null)


func _sync_rows(now: Dictionary, risky: Array[ItemInstance]) -> void:
	for id: StringName in _rows.keys():
		if not now.has(id):
			(_rows[id] as PickRow).queue_free()
			_rows.erase(id)
	for id: StringName in now:
		if not _rows.has(id):
			var row := PickRow.new()
			row.build(self, id)
			_list.add_child(row)
			_rows[id] = row
		var items: Array = now[id]
		(_rows[id] as PickRow).show_items(items, more_of(id).size(), risky.any(func(it: ItemInstance) -> bool: return it.def.id == id))


## 清单一行。原地改数，不重建：正打着字的数量框不丢焦点
class PickRow extends HBoxContainer:
	var panel: Object = null
	var id: StringName = &""
	var step: CountStepper = null
	var title: Label = null
	var sell: Label = null
	var icon: ForgeDrawer.MatIcon = null

	func build(p_panel: Object, p_id: StringName) -> void:
		panel = p_panel
		id = p_id
		name = "Pick_" + String(id)
		custom_minimum_size.y = ROW_H
		UiTheme.spacing(self, 10)
		draw.connect(func(): draw_line(Vector2(0, -2), Vector2(size.x, -2), StoneKit.RULE, 1.0))
		icon = ForgeDrawer.MatIcon.new()
		icon.custom_minimum_size = Vector2(ICON, ICON)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(icon)
		title = panel._cell("", FONT, StoneKit.TEXT, 0.0)
		title.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(title)
		step = CountStepper.new()
		step.custom_minimum_size.x = COL_COUNT
		step.wanted.connect(func(n: int): panel.set_count(id, n))
		add_child(step)
		sell = panel._cell("", FONT, StoneKit.GOLD, COL_SELL)
		add_child(sell)
		var x := UiTheme.make_stone_button("×", func(): panel.set_count(id, 0), false, Vector2(COL_X, CountStepper.STEP.y), 20)
		x.name = "Drop"
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(x)

	func show_items(items: Array, more: int, risky: bool) -> void:
		var first := items[0] as ItemInstance
		icon.def = first.def
		icon.queue_redraw()
		title.text = Names.of(first.def)
		UiTheme.fixed_color(title, LOSS_RED if risky else StoneKit.TEXT)
		title.tooltip_text = panel.where_text(items, risky)
		step.show_count(items.size(), more > 0)
		sell.text = str(int(panel.flow.alchemy_preview(items.map(func(it: ItemInstance) -> int: return it.uid))["funds"]))


## 棋盘下面：会变成哪几种
func pool_text(def: ItemDef) -> String:
	return UiText.t("transmute.pool") % UiText.t("setup.list_sep").join(Transmute.pool(def, flow.items, flow.meta, _groups).map(func(d: ItemDef) -> String: return Names.of(d)))


## 名字的悬停：各页选了几件；拿不回来的再写一句
func where_text(items: Array, risky: bool) -> String:
	var lines: Array[String] = [Names.of((items[0] as ItemInstance).def)]
	for i in flow.meta.warehouse.pages.size():
		var n := items.filter(func(it: ItemInstance) -> bool: return flow.meta.warehouse.pages[i].has_item(it.uid)).size()
		if n > 0:
			lines.append(UiText.t("alchemy.on_page") % [i + 1, n])
	if risky:
		lines.append(UiText.t("alchemy.guard_tail"))
	return "\n".join(lines)
#endregion


## 【炼化】：第一下变「再点一次」，再点才炼；有拿不回来的改问一声。返回 {"count", "dust"}（还没炼 = 空）
func press_go() -> Dictionary:
	if shelf.selected.is_empty():
		return {}
	if transmuting:
		transmute()
		return {}
	var risky := Alchemy.guarded_of(flow.meta, shelf.selected.keys())
	if not risky.is_empty():
		confirm_asked.emit(_batch_of(risky), dissolve)
		return {}
	if confirm_left <= 0.0:
		confirm_left = CONFIRM_SEC
		go_btn.text = UiText.t("act.confirm")
		TextFit.shrink_button(go_btn, 12)
		return {}
	return dissolve()


## 勾着的都炼了
func dissolve() -> Dictionary:
	_reset_confirm()
	var got := flow.dissolve_items(shelf.selected.keys())
	shelf.clear_selection()
	if int(got["count"]) > 0:
		said.emit(UiText.t("alchemy.done") % [int(got["count"]), int(got["dust"])], false)
	refresh()
	changed.emit()
	return got


## 棋盘上那件转了：左边翻到换来的那件，它接着选着。返回换来的（没做 = null）
func transmute() -> ItemInstance:
	if shelf.selected.is_empty() or _again_left > 0.0:
		return null
	var was := Alchemy.held(flow.meta, int(shelf.selected.keys()[0]))
	_running = true
	var got := flow.transmute_items([shelf.selected.keys()[0]])
	_running = false
	if got.is_empty():
		return null
	var now := got[0]
	_again_left = AGAIN_SEC
	_fresh_uid = now.uid
	_changed = UiText.t("transmute.changed") % [Names.of(was.def), Names.of(now.def)]
	_restock()
	shelf.set_select_mode(true, rule())
	shelf.select_only([now.uid])
	_sync_pantry()
	if not shelf.show_item(now.uid) and flow.meta.canteen.store.has_item(now.uid):
		shelf.show_extra()
	changed.emit()
	return now


## 摆在棋盘正中；横竖都摆不正就随便找个放得下的地方
func _put_on_pad(it: ItemInstance) -> void:
	for rot in 2:
		var box := it.def.shape.size_rotated(rot)
		@warning_ignore("integer_division")
		if pad.inventory.place(it, (PAD - box) / 2, rot):
			return
	pad.inventory.try_add(it, true)


## 食材仓库那一页：只在转换时出来
func _sync_pantry() -> void:
	if not is_instance_valid(shelf) or shelf.view == null:
		return
	var on := transmuting and is_visible_in_tree() and flow.meta.canteen_open() and flow.meta.canteen.store.item_count() > 0
	if on and pantry == null:
		pantry = InventoryView.make(null, null)
		pantry.ground = InventoryView.GROUND_WAREHOUSE
		pantry.select_mode = true
		pantry.auto_tooltip = true
		pantry.selected = shelf.selected
		pantry.dim_filter = func(it: ItemInstance) -> bool: return shelf.matches(it) and bool(rule().call(it))
		pantry.item_picked.connect(func(_v: InventoryView, uid: int) -> void: _pick_pantry(uid))
		shelf.add_extra(pantry)
	if pantry == null:
		return
	if on:
		if pantry.inventory != flow.meta.canteen.store:
			pantry.inventory = flow.meta.canteen.store
		pantry.cell_px = shelf.view.cell_px
		pantry.queue_redraw()
	shelf.set_extra_tab(on, "%s\n%d" % [UiText.t("transmute.pantry"), flow.meta.canteen.store.item_count() if on else 0], UiText.t("canteen.store"))


func _pick_pantry(uid: int) -> void:
	var it := flow.meta.canteen.store.get_item(uid)
	if it == null:
		return
	if shelf.selected.has(uid):
		shelf.clear_selection()
	elif bool(rule().call(it)):
		shelf.select_only([uid])
	else:
		shelf.refused.emit(it)


## 弹窗里列的：拿不回来的几样，各炼几件、现有几件
func _batch_of(risky: Array[ItemInstance]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it in risky:
		var at := out.find_custom(func(b: Dictionary) -> bool: return b["def"] == WeaponFold.plain(it.def))
		if at >= 0:
			out[at]["n"] += 1
		else:
			out.append({"def": WeaponFold.plain(it.def), "n": 1, "own": _stock().filter(func(o: ItemInstance) -> bool: return WeaponFold.plain(o.def) == WeaponFold.plain(it.def)).size()})
	return out


## 409 第 2 条：不等了，马上回弹。返回原来是不是在等
func disarm() -> bool:
	if confirm_left <= 0.0:
		return false
	_reset_confirm()
	return true


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if _again_left > 0.0:
		_again_left -= delta
		if _again_left <= 0.0:
			refresh()
	if confirm_left <= 0.0:
		return
	confirm_left -= delta
	if confirm_left <= 0.0:
		_reset_confirm()


func _reset_confirm() -> void:
	confirm_left = 0.0
	if go_btn != null and shelf != null:
		if transmuting:
			go_btn.text = UiText.t("transmute.go")
		else:
			go_btn.text = UiText.t("alchemy.go_n") % shelf.selected.size() if not shelf.selected.is_empty() else UiText.t("alchemy.go")
		TextFit.shrink_button(go_btn, 12)


func preview() -> Dictionary:
	return flow.alchemy_preview(shelf.selected.keys())


## 清单一变，等第二下的那次不算
func _on_picked() -> void:
	if transmuting and shelf.selected.size() > 1:     # 一次一件：点了别的就换成它
		shelf.select_only([shelf.selected.keys()[-1]])
		return
	_reset_confirm()
	refresh()


func refresh() -> void:
	if flow == null or flow.meta == null or _have == null or not shelf.select_mode and not shelf.selected.is_empty():
		return
	for i in 2:
		_mode_btns[i].set_pressed_no_signal(transmuting == (i == 1))
	_title.text = UiText.t("transmute.title" if transmuting else "alchemy.picked")
	_table.visible = not transmuting
	_pad_box.visible = transmuting
	_sell_row.visible = not transmuting
	go_btn.tooltip_text = ""
	UiTheme.fixed_color(_gain, StoneKit.GOLD)
	auto_btn.visible = not transmuting
	if transmuting:
		_refresh_transmute()
		return
	var now := picked()
	_sync_rows(now, Alchemy.guarded_of(flow.meta, shelf.selected.keys()))
	var p := preview()
	var some := int(p["count"]) > 0
	_sum.text = UiText.t("alchemy.sum") % [now.size(), int(p["count"])] if some else ""
	_have.text = "%d → %d" % [flow.meta.dust, flow.meta.dust + int(p["dust"])] if some else str(flow.meta.dust)
	_gain.text = "+%d" % int(p["dust"]) if some else ""
	_funds.amount = int(p["funds"])
	_loss.text = UiText.t("alchemy.loss") % roundi(Alchemy.loss(flow.meta) * 100.0)
	_loss.tooltip_text = UiText.t("alchemy.loss_tip")
	var plan := auto_plan()
	var on := auto_selected(plan)
	auto_btn.text = UiText.t("sell.select_none" if on else "alchemy.auto")
	auto_btn.disabled = not on and (plan["uids"] as Array).is_empty()
	_skip.text = UiText.t("alchemy.skipped") % int(plan["skipped"])
	(_skip.get_parent() as Control).visible = int(plan["skipped"]) > 0
	WarehouseTools.sync_picks(shelf, tag_pick, rarity_pick)
	go_btn.disabled = not some
	clear_btn.disabled = not some
	if confirm_left <= 0.0:
		_reset_confirm()
	for b in [tag_pick, rarity_pick, auto_btn, go_btn]:
		TextFit.shrink_button(b as Button, 12)


func _refresh_transmute() -> void:
	_restock()
	_sync_rows({}, [] as Array[ItemInstance])
	var it := Alchemy.held(flow.meta, int(shelf.selected.keys()[0])) if not shelf.selected.is_empty() else null
	pad.inventory.clear()
	if it != null:
		_put_on_pad(ItemInstance.from_dict(it.to_dict(), flow.items))
	var price := Transmute.cost(flow.meta, [it.uid], flow.items, _groups) if it != null else 0     # 0 = 这件转不了（刚换来的正好委托要交）
	var short := price > flow.meta.dust
	_change.text = _changed if it != null and it.uid == _fresh_uid else ""
	_pool.text = pool_text(it.def) if price > 0 else ""
	_sum.text = UiText.t("transmute.none") if _stocked.is_empty() else ""
	_have.text = "%d → %d" % [flow.meta.dust, flow.meta.dust - price] if price > 0 and not short else str(flow.meta.dust)
	_gain.text = "−%d" % price if price > 0 else ""
	UiTheme.fixed_color(_gain, LOSS_RED if short else StoneKit.GOLD)
	(_skip.get_parent() as Control).visible = false
	WarehouseTools.sync_picks(shelf, tag_pick, rarity_pick)
	_sync_pantry()
	go_btn.disabled = price == 0 or short or _again_left > 0.0
	go_btn.tooltip_text = UiText.t("smithy.no_dust") if short else ""
	clear_btn.disabled = it == null
	_reset_confirm()
