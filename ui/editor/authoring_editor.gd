## 141：内容编辑器（道具 / 事件 / buff / 套装）共用的一段 —— 列表、草稿、判脏、打开、存盘、另存、套用 JSON、放弃、重扫、状态文本。
##
## 四个编辑器以前各写一份，只有种类、导出 / 导入的那一对函数、表单和提示语不同；各写一份的代价是漂移
## （套装编辑器多处理了「草稿里有、盘上没有」，别的三个没有）。现在那段只在这里，四个编辑器一样：
##
## - 列表 = 盘上的 id + 还没存过盘的草稿；改 id 时旧名字下那份草稿撤掉，盘上也没有就从列表里消失
## - 草稿只在内存里（关掉编辑器就没了），按「打开时的 id」记；和盘上那份规范化 JSON 一样就不算草稿
## - 存盘 = 导出成 JSON、经导入器建资产（与命令行一致），有错不写；同时写 `.json` 与 `.tres`
##
## 子类要给：[member _kind]（`_init` 里填，[ContentPaths] 的种类）、[method _export]、[method _import]、[method _new_def]，
## 界面那几样（[member _list]、[member _status]、[member _json]）在 `_build_ui` 里造（三栏、列表、id 行、校验、JSON 这几块用「开场与界面」里现成的）；
## 按需覆盖 [method _before_build]、[method _on_bound]、[method _fill_fields]、[method _form_skip]、[method _collect]、
## [method _on_refreshed]、[method _t]、[method _saved_text]。测试直接碰的私有名字（`_def`、`_ids`、`_drafts`……）都在这里
class_name AuthoringEditor
extends Control

## 176：带整个库的导入上下文（不写 class_name，按路径取）
const AuthoringContext := preload("res://core/authoring/authoring_context.gd")

## 状态栏的默认提示语（道具 / 事件编辑器用的这一套）；子类在 `_init` 里换 [member _texts]
const TEXTS := {
	"ok": "✓ 没有问题",
	"unreadable": "读不出 %s.json",
	"err_id": "id 不能为空",
	"err_save": "有错误，没有保存",
	"err_write": "作者数据写入失败",
	"warn_asset": "JSON 存了，但资产写入失败 —— 跑一次 import_content",
	"err_json": "JSON 语法错误",
	"saved": "已保存 {id}.json，并生成 {id}.tres",
}
## 标签 / 套装 / 铸炉 / 构件编辑器用的那一套
const LIBRARY_TEXTS := {
	"ok": "没有问题", "unreadable": "%s.json 读不到", "err_id": "先给一个 id", "err_save": "有错，没存",
	"err_write": "写不进作者目录", "warn_asset": "JSON 存了，.tres 没写成", "err_json": "JSON 读不通",
	"saved": "已存：{kind}/{id}.json 与 .tres",
}
## 界面上那几个固定的字（[member _texts] 里没有的键到这里找）
const LABELS := {
	"new": "新建", "rescan": "刷新列表", "discard": "放弃改动", "id": "id", "save": "保存", "save_as": "另存为新 id", "save_sync": "保存并同步",
	"name": "名字", "validation": "校验", "code": "JSON（可直接改）", "apply_code": "套用上面的 JSON",
}

## [ContentPaths] 的种类（"items" / "events" / "buffs" / "sets"）
var _kind: String = ""
## 提示语用哪一套
var _texts: Dictionary = TEXTS
var _font: Font
## 列表里的 id：盘上的 + 没存过盘的草稿，按 id 排
var _ids: Array[String] = []
## 当前这件打开时的 id（新建的为空）
var _current_id: String = ""
## 正在编辑的对象
var _def = null
## 改过但还没存盘的：列表键 → 正在编辑的对象。**切走不丢改动**
var _drafts: Dictionary = {}
## 列表键 → 盘上那份的规范化 JSON（读进来再导出一遍），判脏用：手改过格式的文件不会一打开就算改过
var _baseline: Dictionary = {}
@warning_ignore("unused_private_class_variable")     # 子类（各编辑器）用
var _ctx: ContentImporter.Context = null
## 往表单里回填时为真：这时候的 changed 信号不算编辑
@warning_ignore("unused_private_class_variable")
var _syncing: bool = false

var _list: ItemList
## 467 补充三：列表每一行对应的 id（分组标题是空串）、搜索框
var _rows: Array[String] = []
var _list_search: LineEdit = null
var _list_query := ""
var _id_edit: LineEdit
## 名字框（铸炉 / 道具 / 事件没有）
var _name_edit: LineEdit
var _form_host: VBoxContainer
var _status: RichTextLabel
## JSON 预览（能直接改了套用）
var _json: TextEdit
## 467：这一次打开编辑器以来写过 / 删过的文件（`res://` 路径 → 真），【保存并同步】推的就是这些
var _touched: Dictionary = {}
## 467 补充三：没存的草稿每隔这么多秒写一份到本机（崩溃、断电不丢），下次打开问要不要恢复
const DRAFT_BACKUP_SECONDS := 30.0
const DRAFT_BACKUP_DIR := "user://editor_drafts/"
var _backup_timer: Timer = null
var _close_dialog: ConfirmationDialog = null
## 145：铺满编辑器的弹窗层（规则浮窗挂在这里）。平时不挡鼠标，浮窗开着时接住「点外面」
var _popup_layer: Control = null

const PropertyFormScript := preload("res://ui/editor/property_form.gd")


#region 子类实现
## 对象 → 作者数据（JSON 那份字典）
func _export(_d) -> Dictionary:
	return {}


## 作者数据 → 对象（走导入器）
func _import(_data: Dictionary, _report: ImportReport) -> Resource:
	return null


## 新建的那一件
func _new_def() -> Resource:
	return null


## 上下文有了之后、造界面之前（标签 / 套装 / 铸炉在这儿读道具库）
func _before_build() -> void:
	pass


## 造界面（现成的几块在「开场与界面」）
func _build_ui() -> void:
	pass


## 对象接上界面之后：回填字段、重建表单
func _on_bound() -> void:
	_sync_fields()
	_rebuild_form()


## 回填 id 与名字之外的字段（这时 [member _syncing] 为真）
func _fill_fields() -> void:
	pass


## 表单里跳过的字段（类名 → 字段名）：上面有专门的控件，免得两处能改同一个值
func _form_skip() -> Dictionary:
	return {}


## 刷新之前：把界面上不走信号的东西（道具的形状画板）收回对象里
func _collect() -> void:
	pass


## 刷新的其余部分（摘要、预览、DPS……）
func _on_refreshed() -> void:
	pass


## 状态栏提示语、界面上那几个固定的字
func _t(key: String) -> String:
	return String(_texts.get(key, LABELS.get(key, key)))


## 存好之后的那一句
func _saved_text(id: String) -> String:
	return _t("saved").format({"kind": _kind, "id": id})


## 171：存盘成功之后（标签制作器借它把新标签登记进注册表，别的编辑器的下拉马上看得到）
func _after_save(_built: Resource) -> void:
	pass
#endregion


#region 菜单栏与工具栏（作者 12-07：「不能做成工具栏吗？常见的类似 windows 那样的布局」）
## 最上面：菜单栏（文件 / 编辑 / 插入 / 视图）+ 一排工具按钮；按钮都在这里，表单里只留要填的内容。
## 子类用 [method _extra_menus] 往菜单里加项、用 [method _extra_tools] 往工具栏里加按钮
const MENU_ORDER := ["文件", "编辑", "插入", "视图"]
var _menu_bar: MenuBar
var _menus: Dictionary = {}          # 菜单名 → PopupMenu
var _menu_calls: Dictionary = {}     # PopupMenu 的 instance id → {项 id: Callable}
var _toolbar: HBoxContainer          # 左边一排常用按钮
var _toolbar_mid: HBoxContainer      # 子类的（格式栏等），撑开
var _toolbar_end: HBoxContainer      # 右端：收起预览
var _view_preview_index := -1
var _can_create := true
var _menus_built := false
## 最近有焦点的输入框（「撤销 / 重做」改它）
var _last_edit: Control = null


func _build_top_bar(root: VBoxContainer) -> void:
	_menu_bar = MenuBar.new()
	_menu_bar.flat = true
	root.add_child(_menu_bar)
	for title in MENU_ORDER:
		var pm := PopupMenu.new()
		pm.name = title
		pm.add_theme_font_size_override("font_size", 14)
		pm.id_pressed.connect(func(id: int): _on_menu(pm, id))
		_menu_bar.add_child(pm)
		_menus[title] = pm
		_menu_calls[pm.get_instance_id()] = {}
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	root.add_child(bar)
	_toolbar = HBoxContainer.new()
	_toolbar.add_theme_constant_override("separation", 6)
	bar.add_child(_toolbar)
	_toolbar_mid = HBoxContainer.new()
	_toolbar_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_toolbar_mid)
	_toolbar_end = HBoxContainer.new()
	_toolbar_end.add_theme_constant_override("separation", 6)
	bar.add_child(_toolbar_end)
	root.add_child(HSeparator.new())
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func _on_focus_changed(c: Control) -> void:
	if c is TextEdit or c is LineEdit:
		_last_edit = c


## 菜单加一项；[param tip] 是写在后面的快捷键
func menu_item(menu: String, label: String, action: Callable, tip: String = "") -> int:
	var pm: PopupMenu = _menus[menu]
	var id := pm.item_count
	pm.add_item(label + ("　" + tip if tip != "" else ""), id)
	(_menu_calls[pm.get_instance_id()] as Dictionary)[id] = action
	return pm.get_item_index(id)


func menu_check(menu: String, label: String, on: bool, action: Callable) -> int:
	var pm: PopupMenu = _menus[menu]
	var id := pm.item_count
	pm.add_check_item(label, id)
	pm.set_item_checked(pm.get_item_index(id), on)
	(_menu_calls[pm.get_instance_id()] as Dictionary)[id] = action
	return pm.get_item_index(id)


func menu_sep(menu: String) -> void:
	(_menus[menu] as PopupMenu).add_separator()


func _on_menu(pm: PopupMenu, id: int) -> void:
	var idx := pm.get_item_index(id)
	if pm.is_item_checkable(idx):
		pm.set_item_checked(idx, not pm.is_item_checked(idx))
		(_menu_calls[pm.get_instance_id()][id] as Callable).call(pm.is_item_checked(idx))
	else:
		(_menu_calls[pm.get_instance_id()][id] as Callable).call()


## 工具栏加一颗按钮
func add_tool(label: String, action: Callable, tip: String = "") -> Button:
	var b := UiTheme.make_button(label, action, UiTheme.TIER_PLAIN, 13)
	b.tooltip_text = tip
	_toolbar.add_child(b)
	return b


func add_tool_sep() -> void:
	var sep := VSeparator.new()
	sep.custom_minimum_size.x = 10
	_toolbar.add_child(sep)


## 文件 / 编辑 / 视图的公共项 + 工具栏常用按钮；子类的在中间补上
func _build_menus() -> void:
	if _menus_built or _menu_bar == null:
		return
	_menus_built = true
	if _can_create:
		menu_item("文件", _t("new"), _menu_new)
	_extra_new_items()
	menu_item("文件", _t("save"), func(): _save(), "Ctrl+S")
	menu_item("文件", _t("save_as"), _save_as)
	menu_item("文件", _t("save_sync"), _save_and_sync, "Ctrl+Shift+S")
	menu_sep("文件")
	menu_item("文件", _t("rescan"), _on_rescan)
	menu_item("文件", _t("discard"), _on_discard)
	menu_item("编辑", "撤销", func(): edit_call("undo"), "Ctrl+Z")
	menu_item("编辑", "重做", func(): edit_call("redo"), "Ctrl+Y")
	if _side != null:
		_view_preview_index = menu_check("视图", "预览", _side.visible, func(on: bool): set_side_folded(not on))
	if _can_create:
		add_tool(_t("new"), _menu_new)
	add_tool(_t("save"), func(): _save(), "Ctrl+S")
	add_tool(_t("save_sync"), _save_and_sync, "保存，再把这次存过的文件推到仓库分支 editor-sync（Ctrl+Shift+S）")
	add_tool_sep()
	add_tool("撤销", func(): edit_call("undo"), "Ctrl+Z")
	add_tool("重做", func(): edit_call("redo"), "Ctrl+Y")
	_extra_menus()
	_extra_tools()
	if _toolbar_mid.get_child_count() == 0:
		_toolbar_mid.add_child(Control.new())
	for title in MENU_ORDER:
		var pm: PopupMenu = _menus[title]
		_menu_bar.set_menu_hidden(MENU_ORDER.find(title), pm.item_count == 0)


func _sync_view_menu() -> void:
	if _view_preview_index >= 0 and _menus.has("视图") and _side != null:
		(_menus["视图"] as PopupMenu).set_item_checked(_view_preview_index, _side.visible)


## 撤销 / 重做最近有焦点的输入框
func edit_call(method: String) -> void:
	var box := _last_edit
	if box == null or not is_instance_valid(box):
		return
	box.call(method)
	if box is TextEdit:
		(box as TextEdit).text_changed.emit()
	elif box is LineEdit:
		(box as LineEdit).text_changed.emit((box as LineEdit).text)


## 「文件 → 新建」（道具编辑器换成自己的，选中列表里那一行）
func _menu_new() -> void:
	_new_entry()


## 子类：「文件」里「新建」下面再加的（道具编辑器的「新建武器」）
func _extra_new_items() -> void:
	pass


## 子类：往菜单里加项（编辑 / 插入 / 视图）
func _extra_menus() -> void:
	pass


## 子类：往工具栏中间加按钮（格式栏等）
func _extra_tools() -> void:
	pass
#endregion


#region 开场与界面
## 标签 / 套装 / buff / 铸炉 / 构件编辑器的开场（道具与事件编辑器各有自己的 `_ready`）
func _ready() -> void:
	_font = UiPalette.cjk_font()
	var settings := GameSettings.load_from()
	UiText.apply(settings)
	UiPalette.apply(settings)
	_ctx = AuthoringContext.context()
	_before_build()
	_build_ui()
	_start()


## 三栏一栏一栏要，上一栏填完再要下一栏。左栏：铺满的外边距 + 分栏 + 左边那一列
func _left_column(width: float) -> VBoxContainer:
	var margin := UiTheme.margins(MarginContainer.new(), 20, 20, 20, 20)
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var root := UiTheme.vbox(10)
	margin.add_child(root)
	_build_top_bar(root)
	var columns := HSplitContainer.new()
	columns.add_theme_constant_override("separation", 18)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(columns)
	var left := UiTheme.vbox(10)
	left.custom_minimum_size.x = width
	columns.add_child(left)
	return left


## 中栏：右边再分一次栏，中间那一列
func _mid_column(left: VBoxContainer) -> VBoxContainer:
	var right_split := HSplitContainer.new()
	right_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_split.add_theme_constant_override("separation", 18)
	left.get_parent().add_child(right_split)
	var mid := UiTheme.vbox(12)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_split.add_child(mid)
	return mid


## 右栏（作者 12-07：预览能收起来，编辑区铺满）。收没收记在本机，下次打开照旧
func _side_column(mid: VBoxContainer, width: float) -> VBoxContainer:
	var side := UiTheme.vbox(12)
	side.custom_minimum_size.x = width
	mid.get_parent().add_child(side)
	_side = side
	_side_toggle = UiTheme.make_button("", func(): set_side_folded(side.visible), UiTheme.TIER_PLAIN, 13)
	_side_toggle.tooltip_text = "收起 / 展开右边的预览、校验和 JSON"
	_toolbar_end.add_child(_side_toggle)
	var cfg := ConfigFile.new()
	cfg.load(LAYOUT_FILE)
	set_side_folded(bool(cfg.get_value("side_folded", String(_kind), false)), false)
	return side


const LAYOUT_FILE := "user://editor_layout.cfg"
var _side: Control
var _side_toggle: Button


## 收起 / 展开右栏（预览、校验、JSON）
func set_side_folded(folded: bool, remember: bool = true) -> void:
	if _side == null:
		return
	_side.visible = not folded
	if _side_toggle != null:
		_side_toggle.text = "展开预览" if folded else "收起预览"
	_sync_view_menu()
	if remember:
		var cfg := ConfigFile.new()
		cfg.load(LAYOUT_FILE)
		cfg.set_value("side_folded", String(_kind), folded)
		cfg.save(LAYOUT_FILE)


func side_folded() -> bool:
	return _side != null and not _side.visible


## 左栏的标题、列表与列表下面那排按钮（[param can_create] 假 = 没有「新建」：铸炉的三张表是固定的）
func _list_block(left: VBoxContainer, title: String, can_create: bool = true) -> void:
	left.add_child(UiTheme.make_label(title, 16, UiPalette.FG))
	# 467 补充三：列表上面一个搜索框（id 或名字）
	_list_search = LineEdit.new()
	_list_search.placeholder_text = "搜索"
	_list_search.clear_button_enabled = true
	_list_search.text_changed.connect(func(q: String):
		_list_query = q.strip_edges().to_lower()
		_repaint_list())
	left.add_child(_list_search)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("v_separation", 8)
	_list.item_selected.connect(func(i: int):
		var id := String(_rows[i]) if i < _rows.size() else ""
		if id != "":
			_open(id))
	left.add_child(_list)
	_can_create = can_create     # 新建、刷新、放弃改动在「文件」菜单和工具栏里（作者 12-07：Windows 那样的布局）


## id 行：id 框、保存、另存
func _id_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiTheme.make_label(_t("id"), 13, UiPalette.DIM))
	_id_edit = LineEdit.new()
	_id_edit.custom_minimum_size.x = 160
	_id_edit.text_changed.connect(_on_id_edited)
	row.add_child(_id_edit)
	return row     # 保存、另存、保存并同步在「文件」菜单和工具栏里


func _name_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UiTheme.make_label(_t("name"), 13, UiPalette.DIM))
	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text_changed.connect(_on_name_edited)
	row.add_child(_name_edit)
	return row


## 中栏里能滚的那一块，返回里面那一列（[param gap] 是它的间距，负数 = 不设）
func _scroll_body(mid: VBoxContainer, gap: int = 12) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.add_child(scroll)
	var body: VBoxContainer = UiTheme.vbox(gap) if gap >= 0 else VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	return body


func _status_block(side: VBoxContainer, min_h: float = 90.0) -> void:
	side.add_child(UiTheme.make_label(_t("validation"), 14, UiPalette.FG))
	_status = RichTextLabel.new()
	_status.bbcode_enabled = true
	_status.custom_minimum_size.y = min_h
	_status.add_theme_font_override("normal_font", _font)
	_status.add_theme_font_size_override("normal_font_size", 12)
	side.add_child(_status)


var _json_toggle: CheckButton = null


## [param folded] 真 = 先收起来，点「显示 JSON」才展开（百科编辑器：右栏留给预览）
func _json_block(side: VBoxContainer, min_h: float = 0.0, folded: bool = false) -> void:
	var box := UiTheme.vbox(8)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_json = TextEdit.new()
	_json.custom_minimum_size.y = min_h
	_json.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_json.add_theme_font_size_override("font_size", 12)
	if folded:
		var toggle := CheckButton.new()
		_json_toggle = toggle
		toggle.text = "显示 JSON"
		toggle.toggled.connect(func(on: bool): box.visible = on)
		side.add_child(toggle)
		box.visible = false
		box.size_flags_vertical = Control.SIZE_FILL
	else:
		box.add_child(UiTheme.make_label(_t("code"), 12, UiPalette.DIM))
	box.add_child(_json)
	box.add_child(UiTheme.make_button(_t("apply_code"), _apply_json, UiTheme.TIER_PLAIN, 13))
	side.add_child(box)


func _on_id_edited(text: String) -> void:
	if _syncing or _def == null:
		return
	_def.id = StringName(text.strip_edges())
	_refresh()


func _on_name_edited(text: String) -> void:
	if _syncing or _def == null:
		return
	_def.display_name = text
	_refresh()


## 回填：id、名字（有名字框的），其余的走 [method _fill_fields]
func _sync_fields() -> void:
	_syncing = true
	_id_edit.text = String(_def.id)
	if _name_edit != null:
		_name_edit.text = _def.display_name
	_fill_fields()
	_syncing = false


func _rebuild_form() -> void:
	UiTheme.clear_children(_form_host)
	if _def == null:
		return
	_form_host.add_child(_form_for(_def, _form_skip()))
#endregion


#region 467 补充三：快捷键、关窗提醒、草稿留底、标题栏
## Ctrl+S 保存，Ctrl+Shift+S 保存并同步
func _shortcut_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or not k.is_command_or_control_pressed() or k.keycode != KEY_S:
		return
	if k.shift_pressed:
		_save_and_sync()
	else:
		_save()
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and StandaloneEditor.title_of(self) != "":
		_ask_close()


## 单独打开时点关窗口：没有没存的就直接关；有就问「全部保存 / 不存，关掉 / 取消」
func _ask_close() -> void:
	if not has_unsaved_changes():
		_backup_drafts()
		get_tree().quit()
		return
	if _close_dialog == null:
		_close_dialog = ConfirmationDialog.new()
		_close_dialog.ok_button_text = "全部保存再关"
		_close_dialog.cancel_button_text = "取消"
		_close_dialog.add_button("不存，关掉", true, "discard")
		_close_dialog.confirmed.connect(func():
			if save_all_drafts():
				get_tree().quit())
		_close_dialog.custom_action.connect(func(action: StringName):
			if action == &"discard":
				_drafts.clear()
				_backup_drafts()
				get_tree().quit())
		add_child(_close_dialog)
	_close_dialog.dialog_text = "还有 %d 处没存：%s" % [_drafts.size(), "、".join(_drafts.keys())]
	_close_dialog.popup_centered()


## 把所有草稿挨个存盘（有一份存不上就停在它那里、返回 false，让作者看校验）
func save_all_drafts() -> bool:
	_stash_current()
	for key in _drafts.keys():
		_bind(_drafts[key], key)
		if not _save():
			return false
	return true


func _start_backup() -> void:
	_offer_restore()
	if _backup_timer != null:
		return
	_backup_timer = Timer.new()
	_backup_timer.wait_time = DRAFT_BACKUP_SECONDS
	_backup_timer.timeout.connect(_backup_drafts)
	add_child(_backup_timer)
	_backup_timer.start()


func _backup_file() -> String:
	return DRAFT_BACKUP_DIR + _kind + ".json"


## 草稿写一份到本机（没有草稿就删掉那份）
func _backup_drafts() -> void:
	_stash_current()
	var path := _backup_file()
	if _drafts.is_empty():
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		return
	var out := {}
	for key in _drafts:
		out[key] = _export(_drafts[key])
	DirAccess.make_dir_recursive_absolute(DRAFT_BACKUP_DIR)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "  "))


## 上次有没存的草稿（备份文件还在）→ 问要不要恢复
func _offer_restore() -> void:
	var path := _backup_file()
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary) or (parsed as Dictionary).is_empty():
		return
	var dlg := ConfirmationDialog.new()
	dlg.dialog_text = "上次有 %d 处没存的改动：%s\n恢复吗？（不恢复就丢掉）" % [parsed.size(), "、".join(parsed.keys())]
	dlg.ok_button_text = "恢复"
	dlg.cancel_button_text = "丢掉"
	dlg.confirmed.connect(func(): restore_drafts(parsed))
	dlg.canceled.connect(func(): DirAccess.remove_absolute(path))
	add_child(dlg)
	dlg.popup_centered.call_deferred()


## 把备份里的草稿装回来（测试直接调）
func restore_drafts(saved: Dictionary) -> void:
	for key in saved:
		var report := ImportReport.new()
		var def = _import(saved[key], report)
		if def != null:
			_drafts[String(key)] = def
	_reload_list()
	if not _drafts.is_empty():
		var first: String = _drafts.keys()[0]
		_bind(_drafts[first], first)


## 窗口标题：编辑器名 —— 当前这件（* = 没存）· 几处没存 · 待同步几个文件。只在单独打开时改
func _update_title() -> void:
	var base := StandaloneEditor.title_of(self)
	if base == "" or _def == null:
		return
	var key := _draft_key()
	var parts: Array[String] = ["%s — %s%s" % [base, String(_def.id), " *" if _drafts.has(key) else ""]]
	if not _drafts.is_empty():
		parts.append("%d 处没存" % _drafts.size())
	if not _touched.is_empty():
		parts.append("待同步 %d 个文件" % _touched.size())
	get_window().title = "　·　".join(parts)
#endregion


#region 列表与草稿
## 开场：读列表，打开第一件；一件都没有就新建一件
func _start() -> void:
	_build_menus()
	_start_backup()
	_reload_list()
	# 146：从别的编辑器「去库里改」过来的，直接打开那一份
	var focus := PropertyFormScript.library_focus
	PropertyFormScript.library_focus = ""
	if _ids.is_empty():
		_new_entry()
	elif _ids.has(focus):
		_open(focus)
	else:
		_open(_ids[0])


func _reload_list() -> void:
	_ids = ContentPaths.ids_in(ContentPaths.dirs_of(_kind)[0])
	# 草稿里可能有还没存过盘的新条目，它们不在目录里但得看得见
	for key in _drafts:
		if not _ids.has(key):
			_ids.append(key)
	_ids.sort()
	_on_list_reloaded()
	_repaint_list()


## 列表重读之后、重画之前（道具编辑器在这儿读标签）
func _on_list_reloaded() -> void:
	pass


## 有未保存改动的条目前面加一个点。467 补充三：按搜索框筛；子类给 [method _list_entries] 就能加分组标题、名字
func _repaint_list() -> void:
	_list.clear()
	_rows.clear()
	for entry in _list_entries():
		var id := String(entry[0])
		_list.add_item(String(entry[1]))
		_rows.append(id)
		if id == "":     # 分组标题：不能选
			_list.set_item_selectable(_list.item_count - 1, false)
			_list.set_item_custom_fg_color(_list.item_count - 1, UiPalette.DIM)
	_select_in_list(_draft_key())


## 列表的行：[[id, 显示的字] …]，id 空 = 分组标题。默认：按 id 排、草稿前面一个点、按搜索框筛
func _list_entries() -> Array:
	var out: Array = []
	for id in _ids:
		if _list_hit(id, ""):
			out.append([id, ("● " if _drafts.has(id) else "") + id])
	return out


## 这一行合不合搜索框（[param extra] 是名字之类，一起比）
func _list_hit(id: String, extra: String) -> bool:
	return _list_query == "" or id.to_lower().contains(_list_query) or extra.to_lower().contains(_list_query)


func _select_in_list(id: String) -> void:
	var i := _rows.find(id)
	if i >= 0 and i < _list.item_count:
		_list.select(i)


func _on_rescan() -> void:
	_stash_current()
	_reload_list()
	_select_in_list(_draft_key())


## 丢掉当前这件的草稿，从盘上重读。**只影响当前这一件**（一键清空所有草稿太容易误点）。盘上没有的（新建没存过）：重读列表、再新建一件
func _on_discard() -> void:
	var key := _draft_key()
	_drafts.erase(key)
	_baseline.erase(key)
	# 先清掉当前状态再重读：否则 _open 认出「点的就是当前这件」直接返回，_stash_current 又把它标成脏的
	_def = null
	_current_id = ""
	if key != "" and FileAccess.file_exists(_file_of(key)):
		_open(key)
		_select_in_list(key)
	else:
		_reload_list()
		_new_entry()


## 当前这件在草稿表里的键：**打开时的那个 id**，不是输入框里的当前值（否则边改 id 边切走，草稿散在一堆半成品名字下）。新建的用当前 id
func _draft_key() -> String:
	if _current_id != "":
		return _current_id
	return String(_def.id) if _def != null else ""


func _dump() -> String:
	return ContentExporter.to_json(_export(_def))


## 当前内容与盘上不一致时收进草稿；一致就撤掉（比的是规范化 JSON，改了又改回去不留假脏标记）
func _stash_current() -> void:
	if _def == null:
		return
	var key := _draft_key()
	if key == "":
		return
	if _baseline.has(key) and _baseline[key] == _dump():
		_drafts.erase(key)
	else:
		_drafts[key] = _def


func _track_draft() -> void:
	var key := _draft_key()
	if key == "":
		return
	var was := _drafts.has(key)
	var dirty := false
	# 新建的还没存盘时草稿键就是它的 id；作者边敲边改 id，旧键下那份是同一个对象，不能留成孤儿 ——
	# 否则每敲一个字列表里就多一条。盘上没有的旧名字也从列表里撤掉
	for k in _drafts.keys():
		if k != key and _drafts[k] == _def:
			_drafts.erase(k)
			if not _baseline.has(k) and not FileAccess.file_exists(_file_of(k)):
				_ids.erase(k)
			dirty = true
	if _baseline.has(key) and _baseline[key] == _dump():
		_drafts.erase(key)
	else:
		_drafts[key] = _def
		if not _ids.has(key):
			_ids.append(key)
			_ids.sort()
			dirty = true
	if dirty or was != _drafts.has(key):
		_repaint_list()


func _open(id: String) -> void:
	if id == _draft_key() and _def != null:
		return     # 点的就是当前这件
	_stash_current()
	# 有草稿就接着改那一份，不从盘上覆盖回去
	if _drafts.has(id):
		_bind(_drafts[id], id)
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(_file_of(id)))
	if not (parsed is Dictionary):
		_status.text = "[color=#d9534f]%s[/color]" % (_t("unreadable") % id)
		return
	var report := ImportReport.new()
	report.source = id
	var def := _import(parsed, report)
	# 基准必须在 _bind 之前写好：_bind 会刷新一次，没有基准就当作改过了 —— 刚打开就被标成脏。只有【从盘上读】才刷新基准
	_baseline[id] = ContentExporter.to_json(_export(def))
	_bind(def, id)


## 套用一份作者数据（JSON 预览改了套用）。算一次编辑，不刷新基准
func _load_dict(data: Dictionary, id: String) -> void:
	var report := ImportReport.new()
	report.source = id
	_bind(_import(data, report), id)


## 145：四个编辑器的属性表单都从这里拿：规则表是列表 + 浮窗，改动走 [method _refresh]。
## 换了对象（表单重建）时开着的规则浮窗一起关掉 —— 它改的是旧对象里的规则
func _form_for(def, skip_map: Dictionary) -> PropertyForm:
	_close_popups()
	var form: PropertyForm = PropertyFormScript.create(def, _font, skip_map)
	form.popup_layer = _popups()
	form.changed.connect(_refresh)
	return form


func _popups() -> Control:
	if _popup_layer == null:
		_popup_layer = Control.new()
		_popup_layer.name = "Popups"
		_popup_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_popup_layer)
	return _popup_layer


func _close_popups() -> void:
	if _popup_layer == null:
		return
	for c in _popup_layer.get_children():
		if c.has_method("close"):
			c.close()
		else:
			c.queue_free()
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE


## 把一个对象接到界面上
func _bind(def, id: String) -> void:
	_def = def
	_current_id = id
	_on_bound()
	_refresh()
	_repaint_list()


func _new_entry() -> void:
	_stash_current()
	_bind(_new_def(), "")


func _file_of(id: String) -> String:
	return ContentPaths.authoring_file(_kind, id)
#endregion


#region 刷新、保存与校验
func _refresh() -> void:
	if _def == null:
		return
	_collect()
	_track_draft()
	_json.text = _dump()
	_status.text = _status_text(_validate())
	_on_refreshed()
	_update_title()


## 校验走的就是导入器本身（不另写一份规则，界面和命令行才不会给出不同的答案）
func _validate() -> ImportReport:
	var report := ImportReport.new()
	report.source = String(_def.id)
	_import(_export(_def), report)
	return report


## 状态栏的文字（[method ImportReport.bbcode]），「没有问题」那句按编辑器来。测试直接调
func _status_text(report: ImportReport) -> String:
	return report.bbcode(_t("ok"))


func _save() -> bool:
	if _def == null:
		return false
	var id := String(_def.id).strip_edges()
	if id == "":
		_status.text = "[color=#d9534f]%s[/color]" % _t("err_id")
		return false
	# 校验顺带把资产也建出来：导出成 JSON 再导入回来，和命令行导入器完全一致
	var data := _export(_def)
	var report := ImportReport.new()
	report.source = id
	var built := _import(data, report)
	if not report.ok():
		# 有错就不写盘：半套内容比没内容更难查
		_status.text = "[color=#d9534f]%s[/color]\n" % _t("err_save") + _status_text(report)
		return false
	var dirs := ContentPaths.dirs_of(_kind)
	DirAccess.make_dir_recursive_absolute(dirs[0])
	if ContentExporter.save(data, _file_of(id)) != OK:
		_status.text = "[color=#d9534f]%s[/color]" % _t("err_write")
		return false
	_touched[_file_of(id)] = true
	# 顺手产出引擎资产，省掉「改完还要记得跑一次导入」（忘了跑的表现是改了没生效）
	DirAccess.make_dir_recursive_absolute(dirs[1])
	if ResourceSaver.save(built, ContentPaths.asset_file(_kind, id)) != OK:
		_status.text = "[color=#f0ad4e]%s[/color]" % _t("warn_asset")
		return false
	_touched[ContentPaths.asset_file(_kind, id)] = true
	# 146：库（buff / 规则构件）变了，下拉和导出器下次重读
	ContentLibrary.reset()
	_after_save(built)
	# 存下去了，草稿没意义了；基准换成刚写出去的那份
	_drafts.erase(_draft_key())
	_drafts.erase(id)
	_baseline[id] = ContentExporter.to_json(data)
	_current_id = id
	_reload_list()
	_select_in_list(id)
	_refresh()
	_status.text = "[color=#5cb85c]%s[/color]\n" % _saved_text(id) + _status_text(report)
	if _backup_timer != null:
		_backup_drafts()     # 467 补充三：留底跟着更新（刚存的不再算草稿）
	return true


## 467：保存，再把这次打开编辑器以来存过 / 删过的文件推到仓库（[StandaloneEditor]，推到专用分支，不碰 main）
func _save_and_sync() -> void:
	if not _save():
		return
	var saved := _status.text
	var res := StandaloneEditor.sync(_touched.keys(), "编辑器同步：%s/%s" % [_kind, String(_def.id)])
	if bool(res["ok"]):
		_touched.clear()     # 推上去了：标题栏的「待同步」清零
		_update_title()
	_status.text = "[color=%s]%s[/color]\n" % ["#5cb85c" if bool(res["ok"]) else "#d9534f", String(res["text"])] + saved


## 改了 id 再保存就是另一个文件；旧的留着，删不删由作者决定
func _save_as() -> void:
	_current_id = ""
	_save()


## 让作者直接改 JSON：界面覆盖不到的角落不该把人挡在外面
func _apply_json() -> void:
	var parsed = JSON.parse_string(_json.text)
	if not (parsed is Dictionary):
		_status.text = "[color=#d9534f]%s[/color]" % _t("err_json")
		return
	_load_dict(parsed, _current_id)


## [DevNav] 会问这一句再决定要不要拦一下返回（草稿只在内存里，切走场景就没了）
func has_unsaved_changes() -> bool:
	_stash_current()
	return not _drafts.is_empty()
#endregion
