## 图书馆 · 陈列柜（图书馆稿 #exhibit 定稿）：「我的陈列」六个展位，摆点亮过的道具，能换能撤；神话藏品、武器、特殊道具三类自己列好。
## 摆的是收集记录，东西不用还在仓库里（[member MetaState.showcase]）
class_name LibraryShowcase
extends VBoxContainer

const TABS := ["mine", "myth", "weapon", "keep"]
const SLOTS := MetaState.SHOWCASE_SLOTS
const COLUMNS := 3
const KEY := Vector2(0, 38)
const SLOT := Vector2(420, 300)
const ART := 170.0
const TILE := Vector2(176, 176)

var flow: GameFlow = null
var tab := "mine"
## 特殊道具那几格（图鉴的计数也算它们）
var keep_tiles: Array[CodexTile] = []
## 正给第几个展位挑（-1 = 没在挑）
var picking := -1
var _make: Callable
var _tab_keys := {}
var _count: Label = null
var _case: GridContainer = null
var _wall_scroll: ScrollContainer = null
var _wall: HFlowContainer = null
var _keeps: HFlowContainer = null
var _find: StoneField = null
var _back: Button = null


## [param make_tile]：(道具定义, 点亮没有) → 接好悬浮窗的格子
func setup(p_flow: GameFlow, make_tile: Callable) -> void:
	flow = p_flow
	_make = make_tile
	UiTheme.spacing(self, 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := UiTheme.hbox(8)
	add_child(row)
	for k: String in TABS:
		var b := StoneChip.make(UiText.t("show.tab_" + k), show_tab.bind(k))
		b.name = "Tab_" + k
		b.custom_minimum_size = KEY
		row.add_child(b)
		_tab_keys[k] = b
	_find = StoneField.new(UiText.t("codex.find"))
	_find.custom_minimum_size.x = 260
	_find.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_find.text_changed.connect(func(_t: String): _fill_wall())
	row.add_child(_find)
	_back = UiTheme.make_stone_button(UiText.t("hand_in.cancel"), stop_picking, false, KEY, 17)
	row.add_child(_back)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var tag := StoneKit.tag("", 17)
	_count = tag.get_node("Text")
	row.add_child(tag)
	_case = UiTheme.grid(COLUMNS, 16)
	_case.name = "Case"
	_case.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_case)
	_wall_scroll = UiTheme.vscroll()
	add_child(_wall_scroll)
	var walls := UiTheme.vbox(0)
	walls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wall_scroll.add_child(walls)
	_wall = UiTheme.hflow(10)
	_wall.name = "Wall"
	_keeps = UiTheme.hflow(10)
	_keeps.name = "Keepsakes"
	for w: Control in [_wall, _keeps]:
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		walls.add_child(w)
	var ids: Array = flow.items.keepsake_ids()
	ids.sort()
	for id: StringName in ids:
		var t := _tile(flow.items.get_def(id), flow.meta.has_keepsake(id))
		_keeps.add_child(t)
		keep_tiles.append(t)
	refresh()


func _tile(def: ItemDef, lit: bool) -> CodexTile:
	var t: CodexTile = _make.call(def, lit)
	t.custom_minimum_size = TILE
	t.name_size = 16
	return t


func show_tab(key: String) -> void:
	tab = key
	picking = -1
	_find.text = ""
	refresh()


## 给第 [param slot] 个展位挑一件
func start_picking(slot: int) -> void:
	picking = slot
	_find.text = ""
	refresh()


func stop_picking() -> void:
	picking = -1
	refresh()


## 摆上 / 换成 [param id]；已经摆着的不再摆第二件
func put(slot: int, id: StringName) -> bool:
	var case := flow.meta.showcase
	if case.has(id) or not (flow.meta.codex_lit(id) or flow.meta.has_keepsake(id)):
		return false
	if slot < case.size():
		case[slot] = id
	elif case.size() < SLOTS:
		case.append(id)
	else:
		return false
	flow.save()
	stop_picking()
	return true


func take_down(slot: int) -> void:
	if slot >= 0 and slot < flow.meta.showcase.size():
		flow.meta.showcase.remove_at(slot)
		flow.save()
		refresh()


## 点亮过的里，这一类有哪些（挑展品时全列）
func wall_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	var q := _find.text.strip_edges().to_lower()
	for id: StringName in flow.items.ids(true) + (flow.items.keepsake_ids() if picking >= 0 else []):
		var def := flow.items.get_def(id)
		if not (flow.meta.codex_lit(id) or flow.meta.has_keepsake(id)) or q != "" and not Names.of(def).to_lower().contains(q):
			continue
		if picking >= 0 and not flow.meta.showcase.has(id) or picking < 0 and (tab == "myth" and def.rarity >= 5 or tab == "weapon" and def.tags.has(&"weapon")):
			out.append(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		var x := flow.items.get_def(a).rarity
		var y := flow.items.get_def(b).rarity
		return x > y if x != y else String(a) < String(b))
	return out


func refresh() -> void:
	var case := tab == "mine" and picking < 0
	for k: String in _tab_keys:
		(_tab_keys[k] as Button).set_pressed_no_signal(k == tab)
	_case.visible = case
	_wall_scroll.visible = not case
	_find.visible = picking >= 0 or tab in ["myth", "weapon"]
	_back.visible = picking >= 0
	_wall.visible = picking >= 0 or tab != "keep"
	_keeps.visible = picking < 0 and tab == "keep"
	if case:
		_fill_case()
		_count.text = "%d / %d" % [flow.meta.showcase.size(), SLOTS]
	elif _keeps.visible:
		_count.text = "%d / %d" % [keep_tiles.filter(func(t: CodexTile) -> bool: return t.lit).size(), keep_tiles.size()]
	else:
		_fill_wall()


func _fill_wall() -> void:
	UiTheme.clear_children(_wall)
	var ids := wall_ids()
	for id in ids:
		var t := _tile(flow.items.get_def(id), true)
		if picking >= 0:
			t.pressed.connect(func(_t: CodexTile): put(picking, id))
		_wall.add_child(t)
	_count.text = str(ids.size())


func _fill_case() -> void:
	UiTheme.clear_children(_case)
	for i in SLOTS:
		_case.add_child(_filled(i) if i < flow.meta.showcase.size() else _empty(i))


func _filled(i: int) -> Control:
	var def := flow.items.get_def(flow.meta.showcase[i])
	var p := StoneKit.slate(16)
	p.name = "Slot%d" % i
	p.custom_minimum_size = SLOT
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := UiTheme.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(col)
	var icon := ForgeDrawer.MatIcon.new()
	icon.def = def
	icon.custom_minimum_size = Vector2(ART, ART)
	icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(icon)
	var name_ := UiTheme.make_label(Names.of(def), 21, ItemPainter.rarity_color(def))
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_)
	var row := UiTheme.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	for spec: Array in [["show.swap", start_picking.bind(i), "Swap"], ["show.take", take_down.bind(i), "Take"]]:
		var b := UiTheme.make_stone_button(UiText.t(spec[0]), spec[1], false, Vector2(88, 36), 16)
		b.name = spec[2]
		row.add_child(b)
	return p


func _empty(i: int) -> Control:
	var b := UiTheme.make_stone_button("+", start_picking.bind(i), false, SLOT, 44)
	b.name = "Slot%d" % i
	b.theme_type_variation = UiKit.BUTTON_NICHE     # 空位是凹进去的深木格，不是一大块木键
	b.tooltip_text = UiText.t("show.add")
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return b
