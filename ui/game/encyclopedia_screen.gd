## 百科屏（114，作者定）：左栏搜索框 + 按分类的目录，右栏一页。页里认得的词是**链接**（点开跳页，比悬浮稳），
## 顶上「← 上一页」记一条浏览栈。数据是 [Encyclopedia]（[method GameFlow.encyclopedia]），这里只画。
##
## 两个入口：主菜单（独立一屏，「返回」回主菜单）、地图的暂停菜单（嵌进遮罩，[member back] 回暂停菜单，Esc 先关它）。
## 打开时 `payload = {"page": id}` 直接定位（将来悬浮窗「右键 → 百科」用它）
extends GameScreen

const TOC_WIDTH := 300.0
const PAGE_WIDTH := 760.0
## 226 批四：页纸的内边距（左右让开纸的毛边）
const PAPER_PAD := 40
const PAPER_PAD_Y := 26
## 作者 12-07「滚动条的位置靠右一些」：页底右边只留这么宽，滚动条贴着它；正文自己再往里缩回原来的右边距
const SCROLL_PAD_R := 12

## 嵌在暂停菜单里时的「返回」；空 = 独立的一屏，回主菜单
var back: Callable = Callable()

## 图书馆稿：真 = 图书馆里的一页（没有压暗和窗框，铺满、正文更宽，回总览的键在顶栏）
var in_page := false

const PAGE_TEXT := 1080.0
## 目录里翻开着的那一类；搜索时不分类
var _open_cat := ""

var book: Encyclopedia = null
var _ctx: Dictionary = {}
var _current: String = ""
var _history: Array[String] = []
var _query: String = ""

var _search: LineEdit
## 分类键（图书馆稿：一直都在，写着几页）；底下 [member _toc] 只列翻开着的那一类
var _cats: GridContainer
var _toc: VBoxContainer
var _title: Label
var _body: RichTextLabel
var _shots: VBoxContainer = null
## 页底（作者 11-28 v4）：深石板 + 正中一枚这一类的淡底纹
var _paper: CodexPage = null
var _prev_btn: Button


func open(payload: Dictionary) -> void:
	book = flow.encyclopedia()
	_ctx = TextTemplate.context_for(flow.run) if flow.run != null else {"_items": flow.items, "_faiths": flow.faith_defs}
	var panel: Container
	if in_page:
		panel = UiTheme.panel(PanelContainer.new(), -1, UiTheme.PANEL_HOME_BOX)
		panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(panel)
	else:
		_backdrop(Color(0.04, 0.05, 0.07, 0.96))
		panel = _centered_panel(Vector2(TOC_WIDTH + PAGE_WIDTH + 80, 820), 20)
		_frame_title(UiText.t("menu.encyclopedia"))     # 157：标题在石板框的标题条上
	var row := _hbox(20)
	panel.add_child(row)

	var left := _vbox(8)
	left.custom_minimum_size.x = TOC_WIDTH
	row.add_child(left)
	_search = StoneField.new(UiText.t("codex.search"))     # 乙 石刻：刻槽输入框 + 放大镜
	_search.text_changed.connect(set_query)
	left.add_child(_search)
	_cats = UiTheme.grid(2, 4)
	left.add_child(_cats)
	var toc_scroll := UiTheme.vscroll()
	left.add_child(toc_scroll)
	_toc = _vbox(2)
	_toc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toc_scroll.add_child(_toc)
	var back_key := ScrollKey.make(UiText.t("setup.back") if back.is_valid() else UiText.t("setup.main_menu"), go_back)     # 乙 石刻
	back_key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_key.visible = not in_page
	left.add_child(back_key)

	var right := _vbox(10)
	right.custom_minimum_size.x = PAGE_WIDTH
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	_prev_btn = ScrollKey.short(UiText.t("codex.prev"), go_previous)
	_prev_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	right.add_child(_prev_btn)
	# v4（作者 11-28）：页底是调浅的深石板，正中一枚这一页所属大类的淡底纹，浅字
	_paper = CodexPage.new(PAPER_PAD, PAPER_PAD_Y, SCROLL_PAD_R)
	_paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_paper)
	var sheet := _vbox(10)
	_paper.add_child(sheet)
	var head := _vbox(10)
	sheet.add_child(_right_inset(head))
	_title = UiTheme.fixed_color(_label("", 24, CodexPage.TEXT), CodexPage.TEXT)
	head.add_child(_title)
	head.add_child(CodexPage.BrassRule.new())
	_scroll = UiTheme.vscroll()
	var page_scroll := _scroll
	sheet.add_child(page_scroll)
	page_scroll.get_v_scroll_bar().theme_type_variation = UiTheme.SCROLLBAR_RAIL     # 作者 12-07：词条正文用 B（铜线槽 + 深木把手），别处用 A
	var page_col := _vbox(10)
	page_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_scroll.add_child(_right_inset(page_col, CodexPage.INSET_BODY))
	_shots = _vbox(8)     # 377：页头截图（这一页写了 shots 才有）
	_shots.name = "Shots"
	page_col.add_child(_shots)
	_body = UiTheme.rich_block(_text_width(), UiTheme.RICH_BODY_SIZE)     # 121：正文档（现 20 号、行距 8）
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.meta_underlined = true
	_body.meta_clicked.connect(func(meta: Variant): open_page(String(meta)))
	page_col.add_child(_body)

	_fill_toc()
	var first := String(payload.get("page", ""))
	if not book.has_page(first):
		first = book.ids()[0] if not book.ids().is_empty() else ""
	open_page(first, false)
	for c in _toc.get_children():
		if c.has_meta("page") and String(c.get_meta("page")) == first:
			KeyWalk.home(c)     # KEYS-01：开着哪页就停在哪页


#region 公开动作（测试与输入都走这里）
## 翻到一页；[param remember] 为真时把当前页压进浏览栈（「← 上一页」回得去）。页不存在返回 false
func open_page(id: String, remember: bool = true) -> bool:
	if book == null or not book.has_page(id):
		return false
	if remember and _current != "" and _current != id:
		_history.append(_current)
	_current = id
	_title.text = String(book.page(id)["title"])
	# 169：颜色名按所在的底取版；467：正文里的插图按正文宽画
	UiTheme.set_rich(_body, HelpPageDef.expand_images(_gold_links(book.render(id, _ctx)), int(_text_width())))
	_body.theme_type_variation = CodexPage.FRAMED_BODY if id == Encyclopedia.STATS_PAGE else UiTheme.RICH_BODY
	_paper.set_motif(String(book.page(id).get("category", Encyclopedia.TERMS_CATEGORY)))
	_fill_shots(id)
	_prev_btn.disabled = _history.is_empty()
	_show_category(_category_of(id))
	for c in _toc.get_children():
		if c is Button and c.has_meta("page"):
			(c as Button).set_pressed_no_signal(String(c.get_meta("page")) == id)
	return true


## 正文那一栏的宽（插图按它缩）
static func body_width() -> float:
	return PAGE_WIDTH - 20 - 2 * PAPER_PAD - CodexPage.BODY_GAP


func _text_width() -> float:
	return PAGE_TEXT if in_page else body_width()


## 右边缩进一层（滚动条贴边，内容退回原来的位置；缩多少在 [method CodexPage.page_theme]）
static func _right_inset(c: Control, variation: StringName = CodexPage.INSET) -> MarginContainer:
	var m := MarginContainer.new()
	m.theme_type_variation = variation
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(c)
	return m


## 链接写成金色（下划线是富文本自带的）
static func _gold_links(bbcode: String) -> String:
	var re := RegEx.create_from_string("\\[url=([^\\]]*)\\](.*?)\\[/url\\]")
	return re.sub(bbcode, "[url=$1][color=#%s]$2[/color][/url]" % CodexPage.LINK.to_html(false), true)


## 377：这一页的截图（当前语言那一套），按页宽缩
func _fill_shots(id: String) -> void:
	for c in _shots.get_children():
		_shots.remove_child(c)
		c.queue_free()
	if id == String(TwinPage.PAGE) and flow != null:     # FORD-BOSS-03：那一页画的是当时的背包
		var pack := InventoryView.make(TwinPage.board_of(flow.meta, flow.items), get_theme_default_font())
		pack.name = "Pack"
		_shots.add_child(pack)
		BoardFrame.wrap(pack)     # 227
		_shots.visible = true
		return
	var def := flow.help_page(StringName(id)) if flow != null else null
	if def == null:
		_shots.visible = false
		return
	var w := _text_width()
	for p in def.shot_paths():
		var tex := load(p) as Texture2D if ResourceLoader.exists(p) else null
		if tex == null:
			continue
		var pic := TextureRect.new()
		pic.name = "Shot"
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(w, w * tex.get_height() / maxf(1.0, tex.get_width()))
		_shots.add_child(pic)
	_shots.visible = _shots.get_child_count() > 0


## 测试看：这一页现在挂着几张截图
func shot_count() -> int:
	return _shots.get_child_count() if _shots.visible else 0


## 回到上一页（浏览栈弹一页）。没有上一页返回 false
func go_previous() -> bool:
	if _history.is_empty():
		return false
	var id: String = _history.pop_back()
	open_page(id, false)
	return true


## 搜索：空 = 全目录；有字 = 只列命中的页
func set_query(q: String) -> void:
	_query = q
	_fill_toc()


func current_page() -> String:
	return _current


## KEYS-01：这一页没看完先滚，看完了翻到目录里的上一页、下一页
var _scroll: ScrollContainer = null


func key_page(by: int) -> bool:
	if KeyWalk.roll(_scroll, by):
		return true
	var ids := listed()
	var at := ids.find(current_page()) + by
	if at < 0 or at >= ids.size() or not open_page(ids[at]):
		return false
	_scroll.scroll_vertical = 0
	for c in _toc.get_children():
		if c.has_meta("page") and String(c.get_meta("page")) == ids[at]:
			KeyWalk.turn_to(c)
	return true


## 目录里现在列着的页 id（测试看）
func listed() -> Array[String]:
	var out: Array[String] = []
	for c in _toc.get_children():
		if c is Button and c.has_meta("page"):
			out.append(String(c.get_meta("page")))
	return out


func go_back() -> void:
	if back.is_valid():
		back.call()
	else:
		flow.to_main_menu()


func escape() -> bool:
	go_back()
	return true
#endregion


func _fill_toc() -> void:
	UiTheme.clear_children(_toc)
	UiTheme.clear_children(_cats)
	if _query.strip_edges() != "":
		var hits := book.search(_query, _ctx)
		# 226 批二：「找到 N 页」删了（命中的就是下面这几条）
		for id in hits:
			_toc.add_child(_page_button(id))
		return
	for cat in book.toc():
		var ids: Array = []
		var members: Array[Control] = []
		for g in cat["groups"]:
			if HelpPageDef.GROUP_NAMES.has(g["group"]):     # CODEX-03：一类太长的分小组，组名一行小字
				var plate := PanelContainer.new()     # 226：没有裸字，小组名坐在一小块牌上
				plate.theme_type_variation = UiTheme.PANEL_HOME_CHIP
				plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				plate.add_child(_label(String(g["name"]), 16, UiPalette.FG))
				members.append(plate)
			for id in g["ids"]:
				ids.append(id)
				members.append(_page_button(id))
		# 图书馆稿：目录按类收着，一次翻开一类，类名后面写几页
		var key := String(cat["category"])
		var head := UiTheme.make_stone_button("", _show_category.bind(key), false, Vector2(0, 34), 16)
		head.toggle_mode = true
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.set_meta("category", key)
		head.text = "%s　%d" % [cat["name"], ids.size()]
		_cats.add_child(head)
		for m in members:
			m.set_meta("in", key)
			_toc.add_child(m)
	_show_category(_open_cat)


## 翻开目录里的一类，别的收起来
func _show_category(key: String) -> void:
	_open_cat = key
	for c in _toc.get_children():
		if c.has_meta("in"):
			(c as Control).visible = String(c.get_meta("in")) == key
	for c in _cats.get_children():
		(c as Button).set_pressed_no_signal(String(c.get_meta("category")) == key)


## 这一页在目录的哪一类
func _category_of(id: String) -> String:
	for cat in book.toc():
		for g in cat["groups"]:
			if (g["ids"] as Array).has(id):
				return String(cat["category"])
	return _open_cat


func _page_button(id: String) -> Button:
	var b := StoneChip.entry(String(book.page(id)["title"]), func(): open_page(id))     # 乙 石刻：目录条，正在看的那页是书签
	b.set_meta("page", id)
	b.set_pressed_no_signal(id == _current)
	return b
