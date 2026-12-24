## 导航稿（作者 12-21）：铁匠铺右上展开的「仓库选料」—— 左边这一项能用的料，价值低的在前，一样的并成一行用 − / ＋ 增减；
## 右边仓库的格子（分页签在上面），能用的亮着，点一件挑上、再点一次撤下。两边是同一份选择。
## 核对用料（[method show_review]）：左边列出这次要用掉的全部，格子里也只亮它们，不能再改
class_name ForgePicker
extends StonePanel

## 这一项现在挑了哪几件
signal picks_changed(key: String, uids: Array)
signal said(text: String)

const WIDTH := 800.0
const LIST_W := 318.0
const ROW_H := 46.0
const ICON := 34.0
const CELL_ROOM := Vector2(410.0, 330.0)

var pages: WarehousePages = null
var clear_btn: Button = null
var _flow: GameFlow = null
var _title: Label = null
var _what: Label = null
var _list: VBoxContainer = null
var _recipe: SmithRecipeDef = null
var _key := ""
var _need := 0
var _picks: Dictionary = {}
var _review := false
## 正在把选择抄进格子：别当成玩家点的
var _syncing := false


func setup(flow: GameFlow, font: Font) -> ForgePicker:
	_flow = flow
	name = "ForgePicker"
	UiTheme.stone(self, UiTheme.ART_STONE_FRAME, 16)
	custom_minimum_size.x = WIDTH
	var col := UiTheme.vbox(10)
	add_child(col)
	var head := UiTheme.hbox(12)
	col.add_child(head)
	var tag := StoneKit.tag("")
	_title = tag.get_node("Text")
	head.add_child(tag)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var what := StoneKit.tag("")
	_what = what.get_node("Text")
	head.add_child(what)
	var row := UiTheme.hbox(14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	var slate := StoneKit.slate(10)
	slate.custom_minimum_size.x = LIST_W
	slate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slate)
	var pane := UiTheme.vscroll()
	slate.add_child(pane)
	_list = UiTheme.vbox(4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane.add_child(_list)
	var right := UiTheme.vbox(8)
	row.add_child(right)
	var tabs := UiTheme.hbox(0)
	right.add_child(tabs)
	pages = WarehousePages.new()
	pages.tab_host = tabs
	pages.tab_variation = UiTheme.BUTTON_STONE
	pages.tab_height = 44.0
	right.add_child(pages)
	pages.setup(flow.meta.warehouse, font)
	pages.fit(CELL_ROOM.x, CELL_ROOM.y)
	pages.selection_changed.connect(_on_selection)
	pages.refused.connect(func(it: ItemInstance): said.emit(why_not(it)))
	var pad := Control.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(pad)
	clear_btn = UiTheme.make_stone_button(UiText.t("smithy.clear_line"), func(): _set_picks([]), false, Vector2(0, 44), 17)
	clear_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(clear_btn)
	return self


## 挑 [param key] 这一项（要 [param need] 件真材料）；[param picks] 是整张配方现在的选择
func show_line(r: SmithRecipeDef, key: String, line_name: String, need: int, picks: Dictionary) -> void:
	var moved := _recipe != r or _key != key or _review
	_recipe = r
	_key = key
	_need = need
	_picks = picks
	_review = false
	_title.text = UiText.t("smithy.pick_title")
	_what.text = "%s　%d / %d" % [line_name, _mine().size(), need]
	clear_btn.visible = true
	clear_btn.disabled = _mine().is_empty()
	_mirror(_mine(), _fits)
	_fill_list(Smithy.line_choices(_flow.meta, r, key))
	if moved:
		var at := _mine()
		var first := Smithy.line_choices(_flow.meta, r, key)
		if not at.is_empty():
			pages.show_item(int(at[0]))
		elif not first.is_empty():
			pages.show_item(first[0].uid)


## 核对：这次要用掉的
func show_review(r: SmithRecipeDef, picks: Dictionary) -> void:
	_recipe = r
	_picks = picks
	_review = true
	_title.text = UiText.t("smithy.check")
	var used: Array[ItemInstance] = []
	for key in Smithy.line_keys(r):
		for u in picks.get(key, []):
			var it := _flow.meta.warehouse.get_item(int(u))
			if it != null:
				used.append(it)
	_what.text = UiText.count(used.size(), "unit.item")
	clear_btn.visible = false
	var uids := used.map(func(it: ItemInstance) -> int: return it.uid)
	_mirror(uids, func(it: ItemInstance) -> bool: return uids.has(it.uid))
	_fill_list(used)


func reviewing() -> bool:
	return _review


func line() -> String:
	return _key


func _mine() -> Array:
	return _picks.get(_key, [])


## 别的行挑走了的
func _taken(uid: int) -> bool:
	for k in _picks:
		if k != _key and (_picks[k] as Array).has(uid):
			return true
	return false


func _fits(it: ItemInstance) -> bool:
	return Smithy.line_fits(_recipe, _key, it) and not _taken(it.uid)


## 点了一件用不上的：为什么
func why_not(it: ItemInstance) -> String:
	if it.is_locked_by_player():
		return UiText.t("smithy.why_locked") % Names.of(it.def)
	if _taken(it.uid):
		return UiText.t("smithy.why_taken") % Names.of(it.def)
	return UiText.t("smithy.why_unfit") % Names.of(it.def)


func _mirror(uids: Array, rule: Callable) -> void:
	_syncing = true
	pages.set_select_mode(true, rule)
	pages.select_only(uids)
	_syncing = false


## 格子上点了一件（或仓库变了，挑着的没了）
func _on_selection() -> void:
	if _syncing or _recipe == null:
		return
	if _review:
		show_review.call_deferred(_recipe, _picks)
		return
	var now: Array = pages.selected.keys()
	if now.size() > _need:     # 满了：先撤下一件
		said.emit(UiText.t("smithy.line_full"))
		_mirror(_mine(), _fits)
		return
	_set_picks(now)


func _set_picks(uids: Array) -> void:
	picks_changed.emit(_key, uids.map(func(u) -> int: return int(u)))


## 一样的并成一行：同种、同档、同价值
func _fill_list(all: Array[ItemInstance]) -> void:
	UiTheme.clear_children(_list)
	var groups := {}
	for it in all:
		var k := "%s|%d|%d" % [it.def.id, it.rarity(), ItemValue.of_instance(it)]
		if not groups.has(k):
			groups[k] = [] as Array[ItemInstance]
		(groups[k] as Array).append(it)
	for k in groups:
		_list.add_child(_row(groups[k]))
	if all.is_empty():
		_list.add_child(UiTheme.make_label(UiText.t("smithy.no_choice"), 17, StoneKit.DIM))


func _row(group: Array) -> Control:
	var it: ItemInstance = group[0]
	var mine := _mine()
	var on := group.filter(func(x: ItemInstance) -> bool: return mine.has(x.uid)) if not _review else group
	var free := group.filter(func(x: ItemInstance) -> bool: return not mine.has(x.uid) and not _taken(x.uid))
	var b := UiTheme.make_stone_button("", func(): pages.show_item((on[0] if not on.is_empty() else it).uid), false, Vector2(0, ROW_H), 16)     # 点名字 = 翻到它那页
	b.name = "Pick_%s_%d" % [it.def.id, it.uid]
	b.size_flags_horizontal = Control.SIZE_FILL
	var h := UiTheme.hbox(6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8.0
	h.offset_right = -6.0
	b.add_child(h)
	var icon := ForgeDrawer.MatIcon.new()
	icon.def = it.def
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	var ink := UiPalette.for_tone(UiPalette.rarity_color(it.rarity()), UiTheme.TONE_LIGHT)
	var name_ := UiTheme.fixed_color(UiTheme.make_label(Names.of_item(it), 16, ink), ink)
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_.clip_text = true
	name_.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(name_)
	var coin := CoinLabel.make(ItemValue.of_instance(it), UiTheme.sz(15), UiTheme.STONE_INK)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(coin)
	var n := UiTheme.make_label("%d/%d" % [on.size(), group.size()] if not _review else "×%d" % group.size(), 16, UiTheme.STONE_INK)
	n.custom_minimum_size.x = 34.0
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(n)
	if _review:
		return b
	var less := _step("−", func(): _drop((on.back() as ItemInstance).uid))
	less.name = "Less"
	less.disabled = on.is_empty()
	h.add_child(less)
	var more := _step("＋", func(): _add((free[0] as ItemInstance).uid))
	more.name = "More"
	more.disabled = free.is_empty() or mine.size() >= _need
	h.add_child(more)
	return b


## − / ＋：平的小方键
static func _step(text: String, handler: Callable) -> Button:
	var b := UiTheme.flat_key(text, StoneKit.TEXT, UiTheme.STONE_INK, StoneKit.GOLD, UiTheme.STONE_INK, Vector2(30, 30), 18)
	b.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	b.add_theme_color_override("font_disabled_color", Color(UiTheme.STONE_INK, 0.35))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(handler)
	return b


func _add(uid: int) -> void:
	pages.show_item(uid)
	_set_picks(_mine() + [uid])


func _drop(uid: int) -> void:
	_set_picks(_mine().filter(func(u) -> bool: return int(u) != uid))
