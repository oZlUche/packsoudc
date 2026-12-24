## 图书馆 · 道具图鉴（图书馆稿 #codex 暂定稿）：左边大类（和下面几本见闻），顶上收集进度、按名字找、格子大中小、占格底、点没点亮和收藏，
## 右边一排稀有度、下面等大的格子。几样条件叠着用；没点亮的名字照样遮着，按名字也找不到。
## 见闻几本（核心、日志、旧物、信、唱段、院子）翻到时换掉右边那块，有了才列
class_name LibraryCodex
extends VBoxContainer

const SIDE_W := 220.0
const GAP := 8
const KEY := Vector2(0, 38)
## 大中小三档格子最窄多宽（1778 宽的屏上一行 6、8、10 个）、字号
const SIZES := {"big": [212.0, 18], "mid": [156.0, 15], "small": [124.0, 13]}
const TILE_RATIO := 1.0
## 大类 → 标签（任一）；"bag" 看是不是包，"other" = 都不是
const CATS := [["all", []], ["weapon", [&"weapon"]], ["armor", [&"armor", &"shield"]], ["trinket", [&"trinket"]], ["bag", []], ["food", [&"food"]],
	["remedy", [&"remedy"]], ["ingredient", [&"ingredient"]], ["material", [&"material", &"component"]], ["valuable", [&"valuable"]],
	["supply", [&"supply", &"ammo"]], ["other", []]]
const STATES := ["all", "lit", "dark", "fav"]
const BOOKS := ["cores", "pages", "relics", "letters", "songs", "yard"]

var flow: GameFlow = null
var tiles: Array[CodexTile] = []
var grid: GridContainer = null
## 状态和见闻的键（"all" / "fav" / "cores"……）
var keys: Dictionary = {}
## 现在翻着的：[constant STATES] 或 [constant BOOKS] 里的一个
var shown := "all"
var category := "all"
var rarity := -1
var query := ""
var size_key := "mid"
## 见闻各页（键 → 那一页）
var books: Dictionary = {}
var item_page: Control = null
var _scroll: ScrollContainer = null
var _progress: Label = null
var _count: Label = null
var _cat_keys := {}
var _rarity_keys := {}
var _size_keys := {}
var _tools: Control = null


## [param make_tile]：道具定义 → 接好悬浮窗和点击的格子
func setup(p_flow: GameFlow, make_tile: Callable) -> void:
	flow = p_flow
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_tools()
	var cols := UiTheme.hbox(14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cols)
	_build_side(cols)
	var right := UiTheme.vbox(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	item_page = UiTheme.vbox(10)
	item_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(item_page)
	var rares := UiTheme.hbox(8)
	item_page.add_child(rares)
	for r in range(-1, 6):
		var b := StoneChip.make(UiText.t("codex.rarity_all" if r < 0 else "tip.rarity_%d" % r), pick_rarity.bind(r), Color(0, 0, 0, 0) if r < 0 else ItemPainter.RARITY_COLORS[r])
		b.custom_minimum_size = KEY
		rares.add_child(b)
		_rarity_keys[r] = b
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rares.add_child(gap)
	var tag := StoneKit.tag("", 16)
	_count = tag.get_node("Text")
	rares.add_child(tag)
	_scroll = UiTheme.vscroll()
	_scroll.custom_minimum_size.y = 300
	item_page.add_child(_scroll)
	grid = UiTheme.grid(1, GAP)
	_scroll.add_child(grid)
	_scroll.resized.connect(func(): fit(_scroll.size.x))
	for def in _listed_defs():
		var tile: CodexTile = make_tile.call(def)
		grid.add_child(tile)
		tiles.append(tile)
	_build_books(right)
	show_page("all")


func _listed_defs() -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for id: StringName in flow.items.ids(true):     # 091：锁着的也列（灰的，写着怎么解锁）
		var def := flow.items.get_def(id)
		if flow.faith_open() or not def.has_faith():     # 377：万神院没来，不列信物、赐福版这类信仰道具
			out.append(def)
	out.sort_custom(func(a: ItemDef, b: ItemDef) -> bool:
		return a.rarity < b.rarity if a.rarity != b.rarity else String(a.id) < String(b.id))
	return out


func _build_tools() -> void:
	var row := UiTheme.hbox(8)
	add_child(row)
	var tag := StoneKit.tag("", 18)
	_progress = tag.get_node("Text")
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tag)
	_tools = UiTheme.hbox(8)
	_tools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_tools)
	var find := StoneField.new(UiText.t("codex.find"))
	find.name = "Find"
	find.custom_minimum_size.x = 240
	find.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	find.text_changed.connect(func(text: String):
		query = text
		refilter())
	_tools.add_child(find)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tools.add_child(gap)
	for k: String in SIZES:
		var b := StoneChip.make(UiText.t("codex.size_" + k), pick_size.bind(k))
		b.custom_minimum_size = KEY
		_tools.add_child(b)
		_size_keys[k] = b
	var cells := StoneChip.toggle(UiText.t("codex.cells"), func(): _set_cells(not CodexTile.show_cells))
	cells.name = "Cells"
	cells.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cells.set_pressed_no_signal(CodexTile.show_cells)
	_tools.add_child(cells)
	_tools.add_child(VSeparator.new())
	for k: String in STATES:
		var b := StoneChip.make(UiText.t({"all": "meta.all", "fav": "meta.codex_fav"}.get(k, "codex.state_" + k)), show_page.bind(k))
		b.custom_minimum_size = KEY
		_tools.add_child(b)
		keys[k] = b


func _build_side(cols: Control) -> void:
	var side := StoneKit.frame(14)
	side.name = "Side"
	side.custom_minimum_size.x = SIDE_W
	cols.add_child(side)
	var scroll := UiTheme.vscroll()
	side.add_child(scroll)
	var list := UiTheme.vbox(4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for row: Array in CATS:
		var b := StoneChip.entry("", pick_category.bind(row[0]))
		b.name = "Cat_" + String(row[0])
		list.add_child(b)
		_cat_keys[row[0]] = b
	list.add_child(HSeparator.new())
	var names := {"cores": UiText.t("codex.cores"), "pages": UiText.t("pages.title"), "relics": UiText.t("relic.title"),
		"letters": UiText.t("letters.title"), "songs": UiText.t("gate.songs"), "yard": UiText.t("yard.title")}
	for k: String in BOOKS:
		var b := StoneChip.entry(names[k], show_page.bind(k))
		b.name = "Book_" + k
		list.add_child(b)
		keys[k] = b


func _build_books(right: Control) -> void:
	var journal: Control = preload("res://ui/widgets/core_journal.gd").new()
	journal.call("setup", flow)
	for part: Array in [["LibraryKnowledge", flow.meta.library_learned, func() -> String: return preload("res://ui/game/inverted_library_view.gd").journal()],
			["LoftKnowledge", flow.meta.loft_learned, StillLoftBox.journal], ["IceRoadKnowledge", flow.meta.ice_road_learned, IceRoadBox.journal],
			["BunkhouseKnowledge", flow.meta.bunkhouse_learned, BunkhouseBox.journal], ["CloudKnowledge", flow.meta.cloud_learned, CloudStationBox.journal],
			["RootHouseKnowledge", flow.meta.root_house_learned, RootHouseBox.journal], ["RollingHoldKnowledge", flow.meta.rolling_hold_learned, RollingHoldBox.journal]]:
		if not part[1]:
			continue
		var said := Label.new()
		said.name = part[0]
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.text = (part[2] as Callable).call()
		journal.get_child(0).add_child(said)
	books["cores"] = journal
	for pair in [["pages", preload("res://ui/widgets/log_pages_view.gd")], ["relics", preload("res://ui/widgets/relics_view.gd")],
			["letters", preload("res://ui/widgets/letters_view.gd")], ["yard", preload("res://ui/widgets/yard_notes.gd")]]:
		var view: Control = (pair[1] as GDScript).new()
		view.call("setup", flow)
		books[pair[0]] = view
	books["songs"] = UiTheme.vbox(18)
	for k: String in BOOKS:
		right.add_child(books[k])


## 翻到一档（[constant STATES]）或一本见闻（[constant BOOKS]）；不认识的 = 全部
func show_page(key: String) -> void:
	shown = key if keys.has(key) else "all"
	(keys["letters"] as Button).visible = WatchLetters.came(flow.meta) > 0     # 一封没来过就不列
	(keys["songs"] as Button).visible = GateCallers.songs(flow.meta) > 0
	(keys["yard"] as Button).visible = not flow.meta.yard.seen.is_empty()
	for k: String in books:
		(books[k] as Control).visible = k == shown
	if shown in ["relics", "letters", "yard"]:
		(books[shown] as Control).call("refresh")
	if shown == "songs":
		UiTheme.clear_children(books["songs"])
		for i in GateCallers.songs(flow.meta):
			(books["songs"] as Control).add_child(UiTheme.make_wrapped(UiText.pick(GateCallers.SONGS[i]), 20, UiPalette.FG, 700.0))
	item_page.visible = not BOOKS.has(shown)
	_tools.visible = item_page.visible
	refilter()


func pick_category(key: String) -> void:
	category = key
	if BOOKS.has(shown):
		show_page("all")
	else:
		refilter()


func pick_rarity(r: int) -> void:
	rarity = r
	refilter()


func pick_size(key: String) -> void:
	size_key = key
	fit(_scroll.size.x)
	refilter()


func _set_cells(on: bool) -> void:
	CodexTile.show_cells = on
	for t in tiles:
		t.queue_redraw()


static func in_category(def: ItemDef, key: String) -> bool:
	if key == "all":
		return true
	if key == "bag":
		return def.is_bag
	if key == "other":
		return not CATS.any(func(row: Array) -> bool: return not row[0] in ["all", "other"] and in_category(def, row[0]))
	for row: Array in CATS:
		if row[0] == key:
			return (row[1] as Array).any(func(tag: StringName) -> bool: return def.tags.has(tag))
	return false


func _state_fits(t: CodexTile) -> bool:
	match shown:
		"lit":
			return t.lit
		"dark":
			return not t.lit
		"fav":
			return ItemFavorites.has(t.def.id) or t.variants.any(func(v: ItemDef) -> bool: return v != null and ItemFavorites.has(v.id))
	return true


func refilter() -> void:
	var lit := 0
	var seen := 0
	var per := {}
	var q := query.strip_edges().to_lower()
	for t in tiles:
		if t.lit:
			lit += 1
		for row: Array in CATS:
			if in_category(t.def, row[0]):
				per[row[0]] = int(per.get(row[0], 0)) + 1
		t.visible = _state_fits(t) and in_category(t.def, category) and (rarity < 0 or t.def.rarity == rarity) \
			and (q == "" or t.shown_name().to_lower().contains(q))
		if t.visible:
			seen += 1
	_progress.text = UiText.t("codex.progress") % [lit, tiles.size()]
	_count.text = UiText.t("codex.count") % seen
	for k: String in _cat_keys:
		var b := _cat_keys[k] as Button
		b.text = UiText.t("codex.cat_" + k) + "　" + str(int(per.get(k, 0)))
		b.set_pressed_no_signal(k == category and item_page.visible)
	for r: int in _rarity_keys:
		(_rarity_keys[r] as Button).set_pressed_no_signal(r == rarity)
	for k: String in _size_keys:
		(_size_keys[k] as Button).set_pressed_no_signal(k == size_key)
	for k: String in keys:
		(keys[k] as Button).set_pressed_no_signal(k == shown)


## 这一档格子在 [param width] 里一行几个（扣掉竖滚动条），至少一个
static func columns_for(width: float, p_size: String = "mid") -> int:
	return maxi(1, floori((width - 14.0 + GAP) / (float(SIZES[p_size][0]) + GAP)))


## 一行排满 [param width]，格子一样大
func fit(width: float) -> void:
	grid.columns = columns_for(width, size_key)
	var w := floorf(maxf(float(SIZES[size_key][0]), (width - 14.0 - GAP * (grid.columns - 1)) / grid.columns))
	for t in tiles:
		t.name_size = SIZES[size_key][1]
		t.custom_minimum_size = Vector2(w, w * TILE_RATIO)
		t.queue_redraw()
