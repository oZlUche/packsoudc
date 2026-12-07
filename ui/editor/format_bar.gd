## 467（作者 12-07，「参考网页的百科页面编辑器」）：正文框上面那排编辑按钮 ——
## 撤销 / 重做、小标题、加粗、斜体、下划线、删除线、颜色、列表、引用道具、链接到页。
## 点一下把选中的字前后包上 [TextTemplate] 的记号（`{h}`、`{b}`、`{i}`、`{u}`、`{s}`、`{c:颜色名}`）；没选中就插一对，光标在中间。
## 「列表」在选中的每一行（没选中 = 光标那一行）行首加「· 」，再点一次去掉。
## 「引用道具」插 `{item:id}`（游戏里显示成按稀有度上色的道具名）；「链接到页」插 `{link:页 id}`（百科里显示成那一页标题的链接）。
## 记号是文字，存进 JSON 原样；游戏里由 [TextTemplate] / [Encyclopedia] 换成富文本。百科编辑器、事件编辑器共用
class_name FormatBar
extends HFlowContainer

## 按钮 → 记号名
const STYLES := [["小标题", "h"], ["加粗", "b"], ["斜体", "i"], ["下划线", "u"], ["删除线", "s"]]
## 颜色下拉里给人看的名字（键 = [constant TextTemplate.STYLE_NAMES]）
const COLOR_LABELS := {
	"fg": "正文", "dim": "暗", "hp": "生命", "armor": "护甲", "stamina": "耐力", "mana": "法力", "heal": "治疗",
	"grant": "增益", "receive": "受益", "warn": "警告", "danger": "危险", "good": "好", "faith": "信仰",
	"fire": "火焰", "frost": "冰霜", "thunder": "雷电", "toxin": "毒素", "true": "真实",
	"scorch": "灼烧", "chill": "冰冷", "shock": "感电", "poison": "中毒", "bleed": "流血",
}
## 列表行首
const BULLET := "· "

## 返回要改的那个 TextEdit（百科编辑器有中英两个框，取最近有焦点的那个）
var target: Callable
## 「引用道具」「链接到页」的候选：返回 [[id, 名字] …]；无效 = 没有这颗按钮
var items_source: Callable
var pages_source: Callable
var _picker: SearchPicker = null


## [param undo] 假 = 不要撤销 / 重做（编辑器工具栏前面已经有了）
static func create(get_target: Callable, items: Callable = Callable(), pages: Callable = Callable(), undo: bool = true) -> FormatBar:
	var bar := FormatBar.new()
	bar.add_theme_constant_override("h_separation", 8)
	bar.add_theme_constant_override("v_separation", 8)
	bar.target = get_target
	bar.items_source = items
	bar.pages_source = pages
	if undo:
		bar.add_child(UiTheme.make_button("撤销", func(): bar._box_call("undo"), UiTheme.TIER_PLAIN, 13))
		bar.add_child(UiTheme.make_button("重做", func(): bar._box_call("redo"), UiTheme.TIER_PLAIN, 13))
	for pair in STYLES:
		var tag: String = pair[1]
		bar.add_child(UiTheme.make_button(String(pair[0]), func(): bar.wrap("{%s}" % tag, "{/%s}" % tag), UiTheme.TIER_PLAIN, 13))
	var colors := OptionButton.new()
	colors.add_item("颜色…")
	for key in TextTemplate.STYLE_NAMES:
		colors.add_item(String(COLOR_LABELS.get(key, key)))
	colors.item_selected.connect(func(i: int):
		if i > 0:
			bar.wrap("{c:%s}" % TextTemplate.STYLE_NAMES[i - 1], "{/c}")
		colors.select(0))
	bar.add_child(colors)
	bar.add_child(UiTheme.make_button("列表", bar.toggle_list, UiTheme.TIER_PLAIN, 13))
	if items.is_valid():
		bar.add_child(UiTheme.make_button("引用道具", func(): bar._open_picker("item"), UiTheme.TIER_PLAIN, 13))
	if pages.is_valid():
		bar.add_child(UiTheme.make_button("链接到页", func(): bar._open_picker("link"), UiTheme.TIER_PLAIN, 13))
	return bar


func _box() -> TextEdit:
	return target.call() as TextEdit if target.is_valid() else null


func _box_call(method: String) -> void:
	var box := _box()
	if box != null:
		box.call(method)
		box.text_changed.emit()


## 选中的字前后包上 [param open] / [param close]；没选中就插一对、光标放中间
func wrap(open: String, close: String) -> void:
	var box := _box()
	if box == null:
		return
	if box.has_selection():
		box.insert_text_at_caret(open + box.get_selected_text() + close)
	else:
		box.insert_text_at_caret(open + close)
		box.set_caret_column(box.get_caret_column() - close.length())
	box.grab_focus()


## 光标处插一段字（选中的会被换掉）
func insert(text: String) -> void:
	var box := _box()
	if box == null:
		return
	box.insert_text_at_caret(text)
	box.grab_focus()


## 选中的每一行（没选中 = 光标那一行）行首加「· 」；都已经有了就去掉
func toggle_list() -> void:
	var box := _box()
	if box == null:
		return
	var from := box.get_selection_from_line() if box.has_selection() else box.get_caret_line()
	var to := box.get_selection_to_line() if box.has_selection() else from
	var all_listed := true
	for line in range(from, to + 1):
		all_listed = all_listed and box.get_line(line).begins_with(BULLET)
	box.begin_complex_operation()
	for line in range(from, to + 1):
		var t := box.get_line(line)
		box.set_line(line, t.trim_prefix(BULLET) if all_listed else BULLET + t)
	box.end_complex_operation()
	box.text_changed.emit()
	box.grab_focus()


#region 挑道具 / 挑页
## 「插入」菜单用：开搜索框挑一件道具（"item"）或一页（"link"）
func pick(kind: String) -> void:
	_open_picker(kind)


func _open_picker(kind: String) -> void:
	if _picker == null:
		_picker = SearchPicker.new()
		add_child(_picker)
	if kind == "item":
		_picker.open("挑一件道具", items_source.call(), func(id: String): insert("{item:%s}" % id))
	else:
		_picker.open("挑一页", pages_source.call(), func(id: String): insert("{link:%s}" % id))
#endregion
