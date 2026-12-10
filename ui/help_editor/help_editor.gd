## 百科编辑器（467，作者 12-07）：百科里手写的那类页（机制页，[HelpPageDef]）的新建、修改、删除、排序与插图。
## 双击项目根的「百科编辑器.bat」直接打开（不进游戏），也能从启动器进。
##
## 和别的编辑器同一条原则：**不是另一条通路，只是同一条通路的另一个入口。** 存的是 `data/authoring/help_pages/<id>.json`，
## 校验走导入器（`import_help_page`），保存同时产出 `.tres`。列表 / 草稿 / 存盘在 [AuthoringEditor]（141）。
##
## - 插图（作者选 A）：正文光标处插一行 `{img:名字}`，图复制进 `assets/help/shots/zh/`；页头截图（`shots`）照旧
## - 先后：同一分类里 0、1、2……连着排。存盘时把这一页插到它写的位置、别的页往后挪（改到的页一起重存）；删页之后补齐
## - 删页：JSON、`.tres` 一起删；这一页用过、别的页没用的图也删
## - 正文里有字体子集没有的字：状态栏列出来（合并前云端补字）
extends AuthoringEditor

const KIND := "help_pages"
## 插进来的图最宽多少（百科正文宽的两倍，高分屏够用，仓库不至于塞大图）
const MAX_IMAGE_WIDTH := 1360
## 预览里正文的宽：和百科屏一样（`encyclopedia_screen.gd` 的 body_width：页宽 760 − 20 − 两边 40）
const PREVIEW_WIDTH := 580

var _items: ItemDatabase = null
## 预览用的语言
var _preview_lang := "zh"

var _title_en: LineEdit
var _category: OptionButton
var _order: SpinBox
var _needs_faith: CheckBox
var _text_zh: TextEdit
var _text_en: TextEdit
## 最近一次有焦点的正文框（插图插到它的光标处）
var _last_text: TextEdit = null
var _texts_box: BoxContainer
## 预览用的百科（和游戏同一套渲染：词条链接、页链接）；存盘后重建
var _book: Encyclopedia = null
var _related_host: HFlowContainer
var _related_edit: LineEdit
var _items_host: HFlowContainer
var _items_edit: LineEdit
var _shots_host: HFlowContainer
var _preview_title: Label
var _preview_shots: VBoxContainer
var _preview_body: RichTextLabel
var _preview_scroll: ScrollContainer
var _glyph_note: Label
var _file_dialog: FileDialog = null
## 文件选好之后干什么：插进正文（"inline"）还是加到页头（"shot"）
var _pick_for := "inline"
var _confirm_delete: ConfirmationDialog = null
var _search_picker: SearchPicker = null
## 存盘时新图没导入就起一次导入（测试关掉：导入要一两分钟）
var auto_import := true


func _init() -> void:
	_kind = KIND
	_texts = LIBRARY_TEXTS


func _ready() -> void:
	super._ready()
	StandaloneEditor.setup(self, "百科编辑器")
	# 467 补充三：把图片文件拖进窗口 = 插在光标处
	get_window().files_dropped.connect(_on_files_dropped)


func _exit_tree() -> void:
	if get_window().files_dropped.is_connected(_on_files_dropped):
		get_window().files_dropped.disconnect(_on_files_dropped)


func _on_files_dropped(files: PackedStringArray) -> void:
	for f in files:
		if f.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]:
			add_image_file(f, "inline")


## 467 补充三：剪贴板里是图（截图）时 Ctrl+V = 插图
func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or not k.is_command_or_control_pressed() or k.keycode != KEY_V:
		return
	if not DisplayServer.clipboard_has_image() or DisplayServer.clipboard_has():
		return
	if paste_image(DisplayServer.clipboard_get_image()) != "":
		get_viewport().set_input_as_handled()


## 把一张内存里的图（剪贴板）插进正文（测试直接调）
func paste_image(img: Image) -> String:
	if img == null or img.is_empty():
		return ""
	var tmp := ProjectSettings.globalize_path("user://editor_paste.png")
	if img.save_png(tmp) != OK:
		return ""
	var img_name := add_image_file(tmp, "inline")
	DirAccess.remove_absolute(tmp)
	return img_name


## 上移 / 下移一位（[param step] -1 / +1）并存盘
func move_page(step: int) -> void:
	if _def == null:
		return
	var to := maxi(0, _def.order + step)
	if to == _def.order:
		return
	_def.order = to
	_sync_fields()
	_refresh()
	_save()


func _before_build() -> void:
	_items = ItemDatabase.new()
	_items.load_dir()
	# 「相关」查得到别的页（单独导入一页时上下文里没有它们）
	for h in GameFlow.load_help_pages():
		_ctx.register_help_page(h)


#region 界面
func _build_ui() -> void:
	UiTheme.prepare_root(self, false)
	var left := _left_column(240)
	_list_block(left, "百科页")

	var mid := _mid_column(left)
	var id_row := _id_row()
	mid.add_child(id_row)
	var body := _scroll_body(mid, 12)

	_section(body, "基本信息", false)
	body.add_child(_name_row())
	_title_en = _line_row(body, "英文标题", func(text: String):
		_def.display_names = _with_lang(_def.display_names, "en", text))

	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 12)
	meta.add_child(UiTheme.make_label("分类", 13, UiPalette.DIM))
	_category = OptionButton.new()
	for cat in HelpPageDef.CATEGORIES:
		_category.add_item(String(HelpPageDef.CATEGORY_NAMES[cat]["zh"]))
	_category.item_selected.connect(func(i: int):
		if _syncing or _def == null:
			return
		_def.category = StringName(HelpPageDef.CATEGORIES[i])
		_refresh())
	meta.add_child(_category)
	meta.add_child(UiTheme.make_label("第几页（从 0 起）", 13, UiPalette.DIM))
	_order = SpinBox.new()
	_order.min_value = 0
	_order.max_value = 99
	_order.value_changed.connect(func(v: float):
		if _syncing or _def == null:
			return
		_def.order = int(v)
		_refresh())
	meta.add_child(_order)
	# 467 补充三：上移 / 下移一位并马上存（同分类别的页跟着挪）
	meta.add_child(UiTheme.make_button("上移", func(): move_page(-1), UiTheme.TIER_PLAIN, 13))
	meta.add_child(UiTheme.make_button("下移", func(): move_page(1), UiTheme.TIER_PLAIN, 13))
	_needs_faith = CheckBox.new()
	_needs_faith.text = "奉神之后才列出"
	_needs_faith.toggled.connect(func(on: bool):
		if _syncing or _def == null:
			return
		_def.needs_faith = on
		_refresh())
	meta.add_child(_needs_faith)
	body.add_child(meta)

	_section(body, "正文")
	# 467：格式按钮（小标题、加粗……）在最上面的工具栏；插图也在那里和「插入」菜单里（作者 12-07：Windows 那样的布局）
	body.add_child(UiTheme.make_label("图插在光标那一行；正文里 {img:名字} 那一行就是图。也可以把图片拖进窗口，或 Ctrl+V 贴上截图", 12, UiPalette.DIM))
	_texts_box = BoxContainer.new()
	_texts_box.vertical = true
	_texts_box.add_theme_constant_override("separation", 14)
	body.add_child(_texts_box)
	var zh_col := VBoxContainer.new()
	zh_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texts_box.add_child(zh_col)
	zh_col.add_child(UiTheme.make_label("正文（中文）", 13, UiPalette.DIM))
	_text_zh = _text_box(zh_col, 280, func(text: String): _def.text = text)
	var en_col := VBoxContainer.new()
	en_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texts_box.add_child(en_col)
	en_col.add_child(UiTheme.make_label("正文（英文，空 = 用中文）", 13, UiPalette.DIM))
	_text_en = _text_box(en_col, 200, func(text: String):
		_def.texts = _with_lang(_def.texts, "en", text))
	_last_text = _text_zh

	_section(body, "相关")
	body.add_child(UiTheme.make_label("相关（别的页的 id，或词条名）", 13, UiPalette.DIM))
	_related_host = HFlowContainer.new()
	_related_host.add_theme_constant_override("h_separation", 8)
	_related_host.add_theme_constant_override("v_separation", 8)
	body.add_child(_related_host)
	_related_edit = _add_row(body, "页 id / 词条名", _add_related, related_rows, "挑一页或一个词条")
	body.add_child(UiTheme.make_label("相关道具（道具 id）", 13, UiPalette.DIM))
	_items_host = HFlowContainer.new()
	_items_host.add_theme_constant_override("h_separation", 8)
	_items_host.add_theme_constant_override("v_separation", 8)
	body.add_child(_items_host)
	_items_edit = _add_row(body, "道具 id", _add_item, item_rows, "挑一件道具")
	_section(body, "页头截图")
	_shots_host = HFlowContainer.new()
	_shots_host.add_theme_constant_override("h_separation", 8)
	_shots_host.add_theme_constant_override("v_separation", 8)
	body.add_child(_shots_host)
	body.add_child(UiTheme.make_button("加一张页头图", func(): _pick_image("shot"), UiTheme.TIER_PLAIN, 13))

	# 右：预览 / 校验 / JSON
	var side := _side_column(mid, PREVIEW_WIDTH + 50)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.add_child(UiTheme.make_label("预览", 14, UiPalette.FG))
	var lang_btn := OptionButton.new()
	lang_btn.add_item("中文")
	lang_btn.add_item("English")
	lang_btn.item_selected.connect(func(i: int):
		_preview_lang = "zh" if i == 0 else "en"
		_paint_preview())
	head.add_child(lang_btn)
	side.add_child(head)
	var paper := PanelContainer.new()
	var paper_style := StyleBoxFlat.new()
	paper_style.bg_color = CodexPage.TOP
	paper_style.set_content_margin_all(22)
	paper.add_theme_stylebox_override("panel", paper_style)
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(paper)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(scroll)
	_preview_scroll = scroll
	var col := UiTheme.vbox(12)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	_preview_title = UiTheme.fixed_color(UiTheme.make_label("", 22, CodexPage.TEXT), CodexPage.TEXT)
	col.add_child(_preview_title)
	_preview_shots = UiTheme.vbox(6)
	col.add_child(_preview_shots)
	_preview_body = RichTextLabel.new()
	_preview_body.bbcode_enabled = true
	_preview_body.fit_content = true
	_preview_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_body.add_theme_font_override("normal_font", _font)
	_preview_body.add_theme_font_size_override("normal_font_size", 15)
	_preview_body.add_theme_color_override("default_color", CodexPage.TEXT)
	col.add_child(_preview_body)
	_glyph_note = UiTheme.make_wrapped("", 12, UiPalette.STAMINA, PREVIEW_WIDTH)
	side.add_child(_glyph_note)
	_status_block(side, 50)
	_json_block(side, 220, true)     # 预览占大头，JSON 收起来


#region 菜单栏与工具栏（作者 12-07）
var _format_bar: FormatBar = null


func _extra_new_items() -> void:
	pass


func _extra_menus() -> void:
	menu_sep("文件")
	menu_item("文件", "删除这一页…", _ask_delete)
	menu_sep("编辑")
	menu_item("编辑", "在全部页里查找替换…", _open_replace)
	menu_sep("编辑")
	menu_item("编辑", "上移一位", func(): move_page(-1))
	menu_item("编辑", "下移一位", func(): move_page(1))
	menu_item("插入", "图片…", func(): _pick_image("inline"), "也可拖进窗口 / Ctrl+V")
	menu_item("插入", "页头图…", func(): _pick_image("shot"))
	menu_sep("插入")
	menu_item("插入", "引用道具…", func(): _format_bar.pick("item"))
	menu_item("插入", "链接到页…", func(): _format_bar.pick("link"))
	# 467 补充三：中英并排对照（勾上左右放，不勾上下放）
	menu_check("视图", "中英并排", false, func(on: bool): _texts_box.vertical = not on)
	menu_check("视图", "JSON", false, func(on: bool): _json_toggle.button_pressed = on)


func _extra_tools() -> void:
	add_tool("插入图片", func(): _pick_image("inline"), "图插在光标那一行（也可拖进窗口 / Ctrl+V 贴上截图）")
	add_tool_sep()
	# 467：编辑栏照网页百科 —— 小标题、加粗、斜体、下划线、删除线、颜色、列表、引用道具、链接到页
	_format_bar = FormatBar.create(func() -> TextEdit: return _last_text, item_rows, page_rows, false)
	_format_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toolbar_mid.add_child(_format_bar)
#endregion


## 一段的标题：上面空一截 + 标题 + 分隔线（作者 12-07：「太紧凑了」）
func _section(body: VBoxContainer, title: String, gap_above: bool = true) -> void:
	if gap_above:
		var gap := Control.new()
		gap.custom_minimum_size.y = 10
		body.add_child(gap)
	body.add_child(UiTheme.make_label(title, 16, UiPalette.FG))
	body.add_child(HSeparator.new())


func _line_row(body: VBoxContainer, label: String, apply: Callable) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UiTheme.make_label(label, 13, UiPalette.DIM))
	var edit := LineEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text_changed.connect(func(text: String):
		if _syncing or _def == null:
			return
		apply.call(text)
		_refresh())
	row.add_child(edit)
	body.add_child(row)
	return edit


func _text_box(body: Container, h: float, apply: Callable) -> TextEdit:
	var box := TextEdit.new()
	box.custom_minimum_size.y = h
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.add_theme_font_override("font", _font)
	box.add_theme_font_size_override("font_size", 14)
	box.add_theme_constant_override("line_spacing", 8)
	box.text_changed.connect(func():
		if _syncing or _def == null:
			return
		apply.call(box.text)
		_refresh())
	box.focus_entered.connect(func(): _last_text = box)
	body.add_child(box)
	return box


## 一行：手打 id + 「添加」，旁边「挑…」开搜索框挑（467 补充三：不用记 id）
func _add_row(body: VBoxContainer, hint: String, add: Callable, rows: Callable = Callable(), pick_title: String = "") -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var edit := LineEdit.new()
	edit.placeholder_text = hint
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text_submitted.connect(func(_submitted: String): add.call())
	row.add_child(edit)
	row.add_child(UiTheme.make_button("添加", add, UiTheme.TIER_PLAIN, 13))
	if rows.is_valid():
		row.add_child(UiTheme.make_button("挑…", func():
			_picker().open(pick_title, rows.call(), func(id: String):
				edit.text = id
				add.call()), UiTheme.TIER_PLAIN, 13))
	body.add_child(row)
	return edit


## 一排「× 名字」：点一下删掉那一条
func _chips(host: HFlowContainer, values: Array, remove: Callable) -> void:
	UiTheme.clear_children(host)
	for v in values:
		var entry := String(v)
		host.add_child(UiTheme.make_button("× " + entry, func(): remove.call(entry), UiTheme.TIER_PLAIN, 12))


static func _with_lang(table: Dictionary, lang: String, text: String) -> Dictionary:
	var out := table.duplicate()
	if text.strip_edges() == "":
		out.erase(lang)
	else:
		out[lang] = text
	return out
#endregion


#region 列表与草稿（公共的在 AuthoringEditor）
func _export(d) -> Dictionary:
	return ContentExporter.dump(d)


func _import(data: Dictionary, report: ImportReport) -> Resource:
	return ContentImporter.import_help_page(data, _ctx, report)


func _new_def() -> Resource:
	var def_ := HelpPageDef.new()
	def_.id = &"new_page"
	def_.display_name = "新的一页"
	def_.category = &"flow"
	def_.order = _pages_in("flow").size()
	def_.text = "正文"
	return def_


## 没有反射表单（字段都是上面专门的控件）
func _on_bound() -> void:
	_sync_fields()


func _fill_fields() -> void:
	_title_en.text = String(_def.display_names.get("en", ""))
	_category.select(maxi(0, HelpPageDef.CATEGORIES.find(String(_def.category))))
	_order.value = _def.order
	_needs_faith.button_pressed = _def.needs_faith
	_text_zh.text = _def.text
	_text_en.text = String(_def.texts.get("en", ""))


## 「相关」「相关道具」：单独导入一页时导入器查不全（相关要等全部导完、道具库是空的），这里补上
func _validate() -> ImportReport:
	var report := super._validate()
	for i in _def.related.size():
		var r := String(_def.related[i])
		if r != String(_def.id) and not _ctx.help_pages.has(StringName(r)) and not Glossary.TERMS.has(r):
			report.error("related[%d]" % i, "「%s」既不是百科页 id 也不是词条名" % r)
	for body in [_def.text] + Array(_def.texts.values()):     # 467：正文里的页链接
		for m in TextTemplate.cached_regex(HelpPageDef.LINK_PATTERN).search_all(String(body)):
			var target := m.get_string(1)
			if target != String(_def.id) and not _ctx.help_pages.has(StringName(target)):
				report.error("text", "链接指到的页 %s 不存在" % target)
	for i in _def.see_items.size():
		if _items.get_def(_def.see_items[i]) == null:
			report.error("see_items[%d]" % i, "道具库里没有 %s" % _def.see_items[i])
	return report


func _on_refreshed() -> void:
	_chips(_related_host, Array(_def.related), func(r: String):
		_def.related.erase(r)
		_refresh())
	_chips(_items_host, Array(_def.see_items), func(r: String):
		_def.see_items.erase(StringName(r))
		_refresh())
	_chips(_shots_host, Array(_def.shots), func(r: String):
		_def.shots.erase(r)
		_refresh())
	var missing := StandaloneEditor.missing_glyphs(_def.display_name + _def.text)
	_glyph_note.text = "" if missing == "" else "字体里还没有这些字：%s —— 合并前要在云端补字（font_charset.py + subset_fonts.sh），游戏里才显示得出来" % missing
	_paint_preview()


## 467 补充三：按分类分组（分类名一行、下面按先后排），id 后面带标题，英文正文空着的标「缺英文」；搜索框按 id / 标题筛
func _list_entries() -> Array:
	var by_cat := {}
	for id in _ids:
		var d := _page_data(id)
		var cat := String(d.get("category", "flow"))
		if not by_cat.has(cat):
			by_cat[cat] = []
		(by_cat[cat] as Array).append([int(d.get("order", 0)), id, d])
	var out: Array = []
	for cat in HelpPageDef.CATEGORIES:
		var rows: Array = by_cat.get(cat, [])
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else String(a[1]) < String(b[1]))
		var lines: Array = []
		for r in rows:
			var id := String(r[1])
			var d: Dictionary = r[2]
			var title := String(d.get("display_name", ""))
			if not _list_hit(id, title):
				continue
			var no_en := String((d.get("texts", {}) as Dictionary).get("en", "")).strip_edges() == ""
			lines.append([id, "%s%s　%s%s" % ["● " if _drafts.has(id) else "", id, title, "　缺英文" if no_en else ""]])
		if not lines.is_empty():
			out.append(["", "—— %s ——" % String(HelpPageDef.CATEGORY_NAMES[cat]["zh"])])
			out.append_array(lines)
	return out


## 列表用：一页现在的样子（有草稿用草稿，没有读盘）
func _page_data(id: String) -> Dictionary:
	if _drafts.has(id):
		return _export(_drafts[id])
	if not FileAccess.file_exists(_file_of(id)):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(_file_of(id)))
	return parsed if parsed is Dictionary else {}


## 列表里 id 后面带上标题（盘上那份）
func _title_of(id: String) -> String:
	if _drafts.has(id):
		return String(_drafts[id].display_name)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(_file_of(id))) if FileAccess.file_exists(_file_of(id)) else null
	return String(parsed.get("display_name", "")) if parsed is Dictionary else ""
#endregion


#region 预览
func _paint_preview() -> void:
	if _def == null:
		return
	_preview_title.text = String(_def.display_names.get(_preview_lang, "")) if _preview_lang != "zh" and String(_def.display_names.get(_preview_lang, "")) != "" else _def.display_name
	UiTheme.clear_children(_preview_shots)
	var w := float(PREVIEW_WIDTH)
	for s in _def.shots:
		var tex := StandaloneEditor.texture_from_file(HelpPageDef.image_path(s, _preview_lang, _file_exists))
		if tex != null:
			_preview_shots.add_child(_picture(tex, w))
	var body := String(_def.texts.get(_preview_lang, "")) if _preview_lang != "zh" else ""
	if body == "":
		body = _def.text
	var ctx := {"_items": _items}
	# 467 补充三：和游戏里百科同一套渲染（词条词自动链接、{link:} 页链接），链接画成金色下划线
	body = _codex().render_body(body, String(_def.id), ctx)
	body = TextTemplate.cached_regex("\\[url=([^\\]]*)\\](.*?)\\[/url\\]").sub(body, "[u][color=#%s]$2[/color][/u]" % CodexPage.LINK.to_html(false), true)
	var re := TextTemplate.cached_regex(HelpPageDef.IMG_PATTERN)
	_preview_body.clear()
	var at := 0
	var tone := UiTheme.tone_at(_preview_body)
	for m in re.search_all(body):
		_preview_body.append_text(UiPalette.toned(body.substr(at, m.get_start() - at), tone))
		var tex := StandaloneEditor.texture_from_file(HelpPageDef.image_path(m.get_string(1), _preview_lang, _file_exists))
		if tex != null:
			_preview_body.add_image(tex, int(w), int(w * tex.get_height() / maxf(1.0, tex.get_width())))
		else:
			_preview_body.append_text("[color=#d9534f]（缺图 %s）[/color]" % m.get_string(1))
		at = m.get_end()
	_preview_body.append_text(UiPalette.toned(body.substr(at), tone))


func _codex() -> Encyclopedia:
	if _book == null:
		_book = Encyclopedia.build(GameFlow.load_help_pages(), _items)
	return _book


static func _file_exists(p: String) -> bool:
	return FileAccess.file_exists(p)


static func _picture(tex: Texture2D, w: float) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(w, w * tex.get_height() / maxf(1.0, tex.get_width()))
	return pic
#endregion


#region 相关 / 道具
func _add_related() -> void:
	var r := _related_edit.text.strip_edges()
	if r == "" or _def.related.has(r):
		return
	_def.related.append(r)
	_related_edit.text = ""
	_refresh()


func _add_item() -> void:
	var r := StringName(_items_edit.text.strip_edges())
	if r == &"" or _def.see_items.has(r):
		return
	_def.see_items.append(r)
	_items_edit.text = ""
	_refresh()
#endregion


#region 插图
func _pick_image(for_what: String) -> void:
	_pick_for = for_what
	if _file_dialog == null:
		_file_dialog = FileDialog.new()
		_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; 图片"])
		_file_dialog.use_native_dialog = true
		_file_dialog.file_selected.connect(func(path: String): add_image_file(path, _pick_for))
		add_child(_file_dialog)
	_file_dialog.popup_centered_ratio(0.6)


## 把一张本机图片收进仓库（`assets/help/shots/zh/<名字>.png`，太宽的缩到 [constant MAX_IMAGE_WIDTH]），
## [param for_what] "inline" = 在正文光标处插一行 `{img:名字}`，"shot" = 加到页头。返回名字，失败返回空串（测试直接调）
func add_image_file(path: String, for_what: String = "inline") -> String:
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		_status.text = "[color=#d9534f]读不出这张图：%s[/color]" % path
		return ""
	if img.get_width() > MAX_IMAGE_WIDTH:
		img.resize(MAX_IMAGE_WIDTH, int(img.get_height() * float(MAX_IMAGE_WIDTH) / img.get_width()), Image.INTERPOLATE_LANCZOS)
	var img_name := _free_image_name()
	var dst := "%szh/%s.png" % [HelpPageDef.SHOT_DIR, img_name]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dst.get_base_dir()))
	if img.save_png(ProjectSettings.globalize_path(dst)) != OK:
		_status.text = "[color=#d9534f]图存不进 %s[/color]" % dst
		return ""
	_touched[dst] = true
	_touched[dst + ".import"] = true
	if for_what == "shot":
		_def.shots.append(img_name)
		_refresh()
		return img_name
	var box := _last_text
	var line := box.get_caret_line()
	var token := "{img:%s}" % img_name
	# 图单独占一行：光标那一行有字就插在它下面
	if box.get_line(line).strip_edges() == "":
		box.set_line(line, token)
	elif line + 1 < box.get_line_count():
		box.insert_line_at(line + 1, token)
	else:
		box.set_line(line, box.get_line(line) + "\n" + token)
	box.text_changed.emit()
	return img_name


## 这一页下一张图叫什么：`<页 id>_<序号>`，盘上已有的跳过
func _free_image_name() -> String:
	var base := String(_def.id).strip_edges()
	if base == "":
		base = "page"
	var n := 1
	while FileAccess.file_exists("%szh/%s_%d.png" % [HelpPageDef.SHOT_DIR, base, n]):
		n += 1
	return "%s_%d" % [base, n]


## 这一页用到的图（页头 + 正文，中英）
static func images_of(data: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for s in data.get("shots", []):
		out.append(String(s))
	var bodies: Array = [String(data.get("text", ""))]
	bodies.append_array((data.get("texts", {}) as Dictionary).values())
	for b in bodies:
		for n in HelpPageDef.image_names(String(b)):
			if not out.has(n):
				out.append(n)
	return out
#endregion


#region 存盘：先后补齐、新图导入
func _save() -> bool:
	if not super._save():
		return false
	_book = null     # 标题、页变了：预览的百科重建
	var report := ImportReport.new()
	_renumber(String(_def.id), report)
	_ensure_imported()
	return true


## 每个分类的先后排成 0、1、2……：[param pinned] 那一页放在它写的位置，同一分类里别的页按原来的先后往后挪。改到的页重存 JSON 与 `.tres`
func _renumber(pinned: String, report: ImportReport) -> void:
	for cat in HelpPageDef.CATEGORIES:
		var pages := _pages_in(cat)
		var ids: Array[String] = []
		for p in pages:
			if String(p["id"]) != pinned:
				ids.append(String(p["id"]))
		var pin_at := -1
		for p in pages:
			if String(p["id"]) == pinned:
				pin_at = clampi(int(p.get("order", 0)), 0, ids.size())
		if pin_at >= 0:
			ids.insert(pin_at, pinned)
		var by_id := {}
		for p in pages:
			by_id[String(p["id"])] = p
		for i in ids.size():
			var data: Dictionary = by_id[ids[i]]
			if int(data.get("order", 0)) == i:
				continue
			data["order"] = i
			_write_page(data, report)
			if _def != null and ids[i] == String(_def.id):
				_def.order = i
				_baseline[ids[i]] = ContentExporter.to_json(_export(_def))
				_sync_fields()


## 盘上某个分类的页（读 JSON，按 order、id 排）
func _pages_in(cat: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in ContentPaths.ids_in(ContentPaths.dirs_of(KIND)[0]):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(_file_of(id)))
		if parsed is Dictionary and String(parsed.get("category", "flow")) == cat:
			out.append(parsed)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var oa := int(a.get("order", 0))
		var ob := int(b.get("order", 0))
		return oa < ob if oa != ob else String(a["id"]) < String(b["id"]))
	return out


## 写一页别的页（先后挪了）：JSON + `.tres`
func _write_page(data: Dictionary, report: ImportReport) -> void:
	var id := String(data["id"])
	var built := ContentImporter.import_help_page(data, _ctx, report)
	if built == null:
		return
	# 存规范化的那份（默认值不写，和导出器一致）
	if ContentExporter.save(ContentExporter.dump(built), _file_of(id)) == OK:
		_touched[_file_of(id)] = true
	if ResourceSaver.save(built, ContentPaths.asset_file(KIND, id)) == OK:
		_touched[ContentPaths.asset_file(KIND, id)] = true


## 新插进来、还没导入的图：跑一次导入（游戏里才读得到，`.import` 也要跟着推）
func _ensure_imported() -> void:
	if not auto_import:
		return
	for n in images_of(_export(_def)):
		var p := "%szh/%s.png" % [HelpPageDef.SHOT_DIR, n]
		if FileAccess.file_exists(p) and not FileAccess.file_exists(p + ".import"):
			_status.text += "\n正在导入新图……"
			StandaloneEditor.import_assets()
			return
#endregion


#region 467 补充三：全部页查找替换
var _replace_dialog: AcceptDialog = null
var _find_edit: LineEdit
var _replace_edit: LineEdit
var _hits_list: ItemList


func _open_replace() -> void:
	if _replace_dialog == null:
		_replace_dialog = AcceptDialog.new()
		_replace_dialog.title = "全部页查找替换"
		_replace_dialog.ok_button_text = "关闭"
		_replace_dialog.min_size = Vector2i(640, 520)
		var col := VBoxContainer.new()
		_find_edit = LineEdit.new()
		_find_edit.placeholder_text = "找什么（标题、中英正文都找）"
		_find_edit.text_changed.connect(func(_q: String): _fill_hits())
		col.add_child(_find_edit)
		_replace_edit = LineEdit.new()
		_replace_edit.placeholder_text = "换成什么"
		col.add_child(_replace_edit)
		_hits_list = ItemList.new()
		_hits_list.custom_minimum_size = Vector2(620, 380)
		_hits_list.item_activated.connect(func(i: int):
			_open(String(_hits_list.get_item_metadata(i)))
			_replace_dialog.hide())
		col.add_child(_hits_list)
		var row := HBoxContainer.new()
		row.add_child(UiTheme.make_button("全部替换并保存", func():
			var n := replace_in_pages(_find_edit.text, _replace_edit.text)
			_fill_hits()
			if n >= 0:
				_status.text = "[color=#5cb85c]换了 %d 页，已保存[/color]" % n, UiTheme.TIER_PLAIN, 13))
		col.add_child(row)
		_replace_dialog.add_child(col)
		add_child(_replace_dialog)
	_replace_dialog.popup_centered()
	_find_edit.grab_focus()


func _fill_hits() -> void:
	_hits_list.clear()
	for h in find_in_pages(_find_edit.text):
		_hits_list.add_item("%s（%s）　%s" % [h[0], h[1], h[2]])
		_hits_list.set_item_metadata(_hits_list.item_count - 1, h[0])


## 全部页里找 [param q]：[[页 id, 哪一栏, 前后一小段] …]（测试直接调）
func find_in_pages(q: String) -> Array:
	var out: Array = []
	if q == "":
		return out
	for id in ContentPaths.ids_in(ContentPaths.dirs_of(KIND)[0]):
		var d := _page_data(id)
		for field in _text_fields(d):
			var body := String(field[1])
			var at := body.find(q)
			if at >= 0:
				var from := maxi(0, at - 12)
				out.append([id, field[0], body.substr(from, q.length() + 24).replace("\n", " ")])
	return out


## 一页里能替换的栏：[[栏名, 文字] …]
static func _text_fields(d: Dictionary) -> Array:
	var out: Array = [["标题", String(d.get("display_name", ""))], ["正文", String(d.get("text", ""))]]
	for lang in (d.get("display_names", {}) as Dictionary):
		out.append(["标题 " + String(lang), String(d["display_names"][lang])])
	for lang in (d.get("texts", {}) as Dictionary):
		out.append(["正文 " + String(lang), String(d["texts"][lang])])
	return out


## 全部页里把 [param q] 换成 [param r] 并存盘（JSON + .tres），返回改了几页。有没存的改动时不做（返回 -1，状态栏说为什么）
func replace_in_pages(q: String, r: String) -> int:
	if q == "":
		return 0
	_stash_current()
	if not _drafts.is_empty():
		_status.text = "[color=#d9534f]先保存或放弃没存的改动（%s），再全部替换[/color]" % "、".join(_drafts.keys())
		return -1
	var n := 0
	var report := ImportReport.new()
	for id in ContentPaths.ids_in(ContentPaths.dirs_of(KIND)[0]):
		var d := _page_data(id)
		var before := JSON.stringify(d)
		d["display_name"] = String(d.get("display_name", "")).replace(q, r)
		d["text"] = String(d.get("text", "")).replace(q, r)
		for key in ["display_names", "texts"]:
			var table: Dictionary = (d.get(key, {}) as Dictionary).duplicate()
			for lang in table:
				table[lang] = String(table[lang]).replace(q, r)
			if not table.is_empty():
				d[key] = table
		if JSON.stringify(d) != before:
			_write_page(d, report)
			n += 1
	# 当前这页从盘上重读
	var current := _current_id
	_baseline.clear()
	_def = null
	_current_id = ""
	_reload_list()
	if current != "" and _ids.has(current):
		_open(current)
	elif not _ids.is_empty():
		_open(_ids[0])
	return n
#endregion


#region 删页
func _ask_delete() -> void:
	if _def == null or _current_id == "":
		return
	if _confirm_delete == null:
		_confirm_delete = ConfirmationDialog.new()
		_confirm_delete.confirmed.connect(func(): delete_page(_current_id))
		add_child(_confirm_delete)
	_confirm_delete.dialog_text = "删掉「%s」（%s）？\nJSON、.tres 和只有这一页用的图一起删。" % [_def.display_name, _current_id]
	_confirm_delete.popup_centered()


## 删一页（测试直接调）：JSON、`.tres`、只有这一页用的图；同分类的先后补齐。返回删没删成
func delete_page(id: String) -> bool:
	var file := _file_of(id)
	if not FileAccess.file_exists(file):
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(file))
	var mine: Array[String] = []
	if parsed is Dictionary:
		mine = images_of(parsed)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	_touched[file] = true
	var asset := ContentPaths.asset_file(KIND, id)
	if FileAccess.file_exists(asset):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(asset))
		_touched[asset] = true
	# 别的页还在用的图留着
	var used := {}
	for other in ContentPaths.ids_in(ContentPaths.dirs_of(KIND)[0]):
		var d = JSON.parse_string(FileAccess.get_file_as_string(_file_of(other)))
		if d is Dictionary:
			for n in images_of(d):
				used[n] = true
	for n in mine:
		if used.has(n):
			continue
		for lang in ["zh", "en"]:
			var p := "%s%s/%s.png" % [HelpPageDef.SHOT_DIR, lang, n]
			for f in [p, p + ".import"]:
				if FileAccess.file_exists(f):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
					_touched[f] = true
	_ctx.help_pages.erase(StringName(id))
	_drafts.erase(id)
	_baseline.erase(id)
	_def = null
	_current_id = ""
	_renumber("", ImportReport.new())
	_reload_list()
	if _ids.is_empty():
		_new_entry()
	else:
		_open(_ids[0])
	_status.text = "[color=#5cb85c]已删除 %s[/color]" % id
	return true
#endregion


#region 公开（测试直接调）
## 「引用道具」的候选：[[id, 名字] …]
func item_rows() -> Array:
	var out: Array = []
	var ids := _items.all_ids()
	ids.sort()
	for id in ids:
		out.append([String(id), Names.of(_items.get_def(id))])
	return out


func _picker() -> SearchPicker:
	if _search_picker == null:
		_search_picker = SearchPicker.new()
		add_child(_search_picker)
	return _search_picker


## 「相关」的候选：别的页 + 词条名
func related_rows() -> Array:
	var out := page_rows()
	var terms := Glossary.TERMS.keys()
	terms.sort()
	for term in terms:
		out.append([String(term), "词条"])
	return out


## 「链接到页」的候选：[[id, 标题] …]
func page_rows() -> Array:
	var out: Array = []
	for id in ContentPaths.ids_in(ContentPaths.dirs_of(KIND)[0]):
		out.append([id, _title_of(id)])
	return out


## 截图用（tools/capture_scene.gd）：打开一页带页头图的，在第一段后面插一张图（只在内存里，不存盘）
func demo_fill() -> void:
	if not _ids.has("altar_offering"):
		return
	_open("altar_offering")
	var text := String(_def.text)
	var cut := text.find("\n\n")
	var extra := "\n{img:pantheon_pick}\n{h}小标题{/h}\n· {u}下划线{/u}、{s}删除线{/s}、{c:fire}颜色{/c}\n· 引用道具 {item:bone_dice}，链接到页 {link:armor}"
	_text_zh.text = (text.left(cut) + extra + text.substr(cut)) if cut > 0 else text + extra
	_text_zh.text_changed.emit()
	get_tree().create_timer(0.0).timeout.connect(func(): _preview_scroll.scroll_vertical = 520)     # 截图看得到插图和格式那几行


func def() -> HelpPageDef:
	return _def


func preview_text() -> String:
	return _preview_body.get_parsed_text()

#endregion
