## 264 §六（作者 16:43「按推荐来」= A 工具列）：基地「仓库」页包架下面两块牌 —— 筛选牌（标签下拉 + 稀有度下拉 + 「清除」小键，
## 右边仓库不匹配的格压灰、页签计数改匹配数，[method WarehousePages.set_filter]）。作者 10-31：账牌不要了（「仓库不需要账目栏」）。
## 木牌定稿（UI替换美术 plaque264）：小木牌 [constant UiTheme.PANEL_HOME_PLAQUE_SMALL]（橡木框 + 羊皮面，浅底墨字）
## 268（作者 10-30 15:23 定 C；补充一 15:27）：出售页删了 —— 筛选牌下面一颗【快速出售】主档木牌键（按下态 = 出售模式开着：
## 键下面露出「出售条」[SellStrip]、右边仓库单击勾选；开关由 [MetaScreen] 接 [signal sell_mode_toggled]）。
## 268 补充二（作者 10-31 11:25）：快速出售只改右边仓库的勾选状态 —— 模式里筛选牌照常可用，就是出售的筛选（压灰与【全选】的范围跟着它）
## 导航稿（作者 12-21）：横成一条，摆在仓库下面那一排；券夹 [member ticket_plate] 交给顶栏
class_name WarehouseTools
extends HBoxContainer

## 268：【快速出售】按下 / 抬起
signal sell_mode_toggled(on: bool)

const FONT := 16
const CLEAR_SIZE := Vector2(76, 40)
## 268：【快速出售】
const QUICK_SIZE := Vector2(130, 50)
const QUICK_FONT := 18
const TIGHT := &"tight"
const TIGHT_PAD := 12.0
## 稀有度下拉：[文本键, 稀有度上限]，第一项「全部」（出售页那几档反过来摆）
const RARITIES := [["meta.all", -1], ["meta.sell_white", 0], ["meta.sell_green", 1], ["meta.sell_blue", 2], ["meta.sell_purple", 3], ["meta.sell_gold", 4]]

var flow: GameFlow = null
var meta: MetaState = null
var shelf: WarehousePages = null
var tag_pick: OptionButton = null
var rarity_pick: OptionButton = null
var clear_btn: Button = null
## 265：「只看收藏」（按下 = 只看）
var fav_btn: Button = null
## USE-01：「眼下用得到」（按下 = 只看追踪的科技、接下的委托、摆法册里要的）
var now_btn: Button = null
var filter_plate: PanelContainer = null
## 268：快速出售（按下态 = 出售模式开着）
var quick_btn: Button = null
## 作者 11-28「制式券之类的道具不该占据仓库格子数」：券夹 —— 手上有的券各一行（小图 + ×张数），一张都没有整块不露
var ticket_plate: PanelContainer = null
var ticket_row: HBoxContainer = null
const TICKET_PX := 32
## 这一排最宽多少（[method fit]）；0 = 不管
var _room := 0.0


func setup(p_flow: GameFlow, p_shelf: WarehousePages) -> WarehouseTools:
	flow = p_flow
	meta = p_flow.meta
	shelf = p_shelf
	add_theme_constant_override("separation", 12)
	filter_plate = StoneKit.frame(8)
	add_child(filter_plate)
	var fcol := UiTheme.hbox(6)
	filter_plate.add_child(fcol)
	tag_pick = OptionButton.new()
	tag_pick.item_selected.connect(func(i: int): set_filter(StringName(String(tag_pick.get_item_metadata(i))), shelf.filter_rarity))
	UiTheme.dress_wood_option(tag_pick, FONT)
	tag_pick.fit_to_longest_item = false     # 宽跟着选中的那项走：最长的标签不把整排撑出屏
	fcol.add_child(tag_pick)
	rarity_pick = OptionButton.new()
	fill_rarities(rarity_pick)
	rarity_pick.item_selected.connect(func(i: int): set_filter(shelf.filter_tag, int(RARITIES[i][1])))
	UiTheme.dress_wood_option(rarity_pick, FONT)
	rarity_pick.fit_to_longest_item = false
	fcol.add_child(rarity_pick)
	now_btn = UiTheme.make_stone_button(UiText.t("meta.filter_now"), func(): set_now(now_btn.button_pressed), false, CLEAR_SIZE, FONT)
	now_btn.name = "FilterNow"
	now_btn.toggle_mode = true
	fcol.add_child(now_btn)
	fav_btn = UiTheme.make_stone_button(UiText.t("meta.filter_fav"), func(): set_filter(shelf.filter_tag, shelf.filter_rarity, fav_btn.button_pressed), false, CLEAR_SIZE, FONT)
	fav_btn.toggle_mode = true
	fcol.add_child(fav_btn)
	clear_btn = UiTheme.make_stone_button(UiText.t("meta.filter_clear"), clear, false, CLEAR_SIZE, FONT)
	fcol.add_child(clear_btn)
	quick_btn = UiTheme.make_stone_button(UiText.t("wh.quick_sell"), func(): sell_mode_toggled.emit(quick_btn.button_pressed), true, QUICK_SIZE, QUICK_FONT)
	quick_btn.toggle_mode = true
	quick_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quick_btn.tooltip_text = UiText.t("wh.quick_sell_tip")
	add_child(quick_btn)
	ticket_plate = StoneKit.strip([14, 6, 14, 6])
	ticket_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ticket_row = UiTheme.hbox(14)
	ticket_plate.add_child(ticket_row)
	meta.warehouse.changed.connect(refresh)
	meta.changed.connect(refresh)
	shelf.filter_changed.connect(func():     # 354 第七节：炼金页也改得了筛选
		_sync_picks()
		_refresh_clear())
	refresh()
	return self


## 整排放进 [param width]：放不下就缩键上的字，不把那一栏撑出屏
func fit(width: float) -> void:
	_room = width
	for b: Button in [now_btn, fav_btn, clear_btn]:
		b.custom_minimum_size.x = CLEAR_SIZE.x
	quick_btn.custom_minimum_size.x = QUICK_SIZE.x
	TextFit.shrink_line(self, _room)
	if get_combined_minimum_size().x <= _room:
		return
	for b: Button in [now_btn, fav_btn, clear_btn, quick_btn]:     # 清单 178：字缩到底还放不下，键跟着字走，两边的空也收窄
		b.custom_minimum_size.x = 0.0
		if not b.has_meta(TIGHT):
			b.set_meta(TIGHT, true)
			for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
				var box := b.get_theme_stylebox(state).duplicate() as StyleBox
				box.content_margin_left = minf(box.get_margin(SIDE_LEFT), TIGHT_PAD)
				box.content_margin_right = minf(box.get_margin(SIDE_RIGHT), TIGHT_PAD)
				b.add_theme_stylebox_override(state, box)
	TextFit.shrink_line(self, _room)


## 设筛选（标签已经不在仓库里了就回「不限」）
func set_filter(tag: StringName, rarity_max: int, fav_only: bool = shelf.filter_fav if shelf != null else false) -> void:
	if tag != &"" and not meta.sell_tags().has(tag):
		tag = &""
	shelf.set_filter(tag, rarity_max, fav_only)
	_sync_picks()
	_refresh_clear()


func clear() -> void:
	shelf.filter_now = Callable()
	set_filter(&"", -1, false)


## USE-01：按下 / 放开【眼下用得到】
func set_now(on: bool) -> void:
	shelf.filter_now = ItemUses.now_filter(meta, flow.tech_defs) if on else Callable()
	set_filter(shelf.filter_tag, shelf.filter_rarity)


## 仓库变了：标签下拉重建（按大类分组，组间一条分隔，同出售页）
func refresh() -> void:
	if meta == null:
		return
	var tags := meta.sell_tags()
	if shelf.filter_now.is_valid():
		shelf.filter_now = ItemUses.now_filter(meta, flow.tech_defs)     # USE-01：交了、接了、换了追踪的，重挑一遍
		shelf.set_filter(shelf.filter_tag, shelf.filter_rarity)
	if shelf.filter_tag != &"" and not tags.has(shelf.filter_tag):
		shelf.set_filter(&"", shelf.filter_rarity)
	elif shelf.filter_fav:
		shelf.set_filter(shelf.filter_tag, shelf.filter_rarity, true)     # 265：收藏变了，页签上的匹配数重算
	fill_tags(tag_pick, tags)
	_sync_picks()
	_refresh_clear()
	_refresh_tickets()


## 券夹：手上每种券一组「小图 ×N」，悬停写名字；没有券整块藏起来
func _refresh_tickets() -> void:
	if ticket_row == null:
		return
	for c in ticket_row.get_children():
		ticket_row.remove_child(c)
		c.queue_free()
	var ids := meta.ticket_ids()
	if flow != null and flow.items != null:     # 低档的券在前（制式 → 精锐）
		ids.sort_custom(func(x: StringName, y: StringName) -> bool:
			var dx := flow.items.get_def(x)
			var dy := flow.items.get_def(y)
			return (dx.rarity if dx != null else 0) < (dy.rarity if dy != null else 0))
	ticket_plate.visible = not ids.is_empty()
	for id in ids:
		var def := flow.items.get_def(id) if flow != null and flow.items != null else null
		var cell := UiTheme.hbox(2)
		cell.name = "Ticket_" + String(id)
		cell.tooltip_text = Names.of(def) if def != null else String(id)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		var pic := TextureRect.new()
		pic.texture = ItemPainter.art_of(def) if def != null else null
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(TICKET_PX, TICKET_PX)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(pic)
		var n := UiTheme.make_label("×%d" % meta.ticket_count(id), FONT)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(n)
		ticket_row.add_child(cell)


## 券夹里列着的券 {id: 张数}（测试读）
func ticket_counts() -> Dictionary:
	var out := {}
	if ticket_plate == null or not ticket_plate.visible:
		return out
	for id in meta.ticket_ids():
		out[id] = meta.ticket_count(id)
	return out


## 标签下拉：第一项「不限标签」，按大类分组、组间一条分隔（354 第七节炼金页的筛选也用）
static func fill_tags(pick: OptionButton, tags: Array) -> void:
	pick.clear()
	pick.add_item(UiText.t("meta.sell_any_tag"))
	pick.set_item_metadata(0, "")
	var last_rank := -1
	for t in tags:
		var rank := TagRegistry.category_rank(t)
		if last_rank >= 0 and rank != last_rank:
			pick.add_separator()
		last_rank = rank
		pick.add_item(Glossary.tag_name(t))
		pick.set_item_metadata(pick.item_count - 1, String(t))


## 稀有度下拉（[constant RARITIES]）
static func fill_rarities(pick: OptionButton) -> void:
	pick.clear()
	for i in RARITIES.size():
		pick.add_item(UiText.t(String(RARITIES[i][0])), i)


## 两个下拉选中 [param p_shelf] 现在的筛选
static func sync_picks(p_shelf: WarehousePages, tags: OptionButton, rarities: OptionButton) -> void:
	for i in tags.item_count:
		if not tags.is_item_separator(i) and String(tags.get_item_metadata(i)) == String(p_shelf.filter_tag):
			tags.select(i)
	for i in RARITIES.size():
		if int(RARITIES[i][1]) == p_shelf.filter_rarity:
			rarities.select(i)


func _sync_picks() -> void:
	sync_picks(shelf, tag_pick, rarity_pick)
	fav_btn.set_pressed_no_signal(shelf.filter_fav)
	now_btn.set_pressed_no_signal(shelf.filter_now.is_valid())
	TextFit.shrink_line(self, _room)     # 标签下拉跟着选中的那项变宽


func _refresh_clear() -> void:
	clear_btn.disabled = not shelf.filtering()


## 268：出售模式开 / 关 —— 键的按下态跟着、出售条 [param strip] 露出来；筛选牌不动（补充二）
func set_sell_mode(on: bool, strip: Control = null) -> void:
	quick_btn.set_pressed_no_signal(on)
	if strip != null:
		strip.visible = on


## 标签下拉现在列的标签（不含「不限标签」，测试读）
func tag_options() -> Array:
	var out: Array = []
	for i in tag_pick.item_count:
		var tag := String(tag_pick.get_item_metadata(i)) if not tag_pick.is_item_separator(i) else ""
		if tag != "":
			out.append(StringName(tag))
	return out
