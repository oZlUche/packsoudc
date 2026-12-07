## 467 补充三：带搜索的挑选框 —— 上面一行搜索（id 或名字都行），下面列表，双击或「确定」挑中。
## 编辑栏的「引用道具」「链接到页」、百科编辑器的「相关」「相关道具」共用
class_name SearchPicker
extends ConfirmationDialog

var _search: LineEdit
var _list: ItemList
var _rows: Array = []
var _on_pick: Callable


func _init() -> void:
	min_size = Vector2i(440, 500)
	var col := VBoxContainer.new()
	_search = LineEdit.new()
	_search.placeholder_text = "搜索 id / 名字"
	_search.text_changed.connect(func(_q: String): _fill())
	_search.text_submitted.connect(func(_q: String):
		if _list.item_count > 0:
			_list.select(0)
			_pick()
			hide())
	col.add_child(_search)
	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(420, 420)
	_list.item_activated.connect(func(_i: int):
		_pick()
		hide())
	col.add_child(_list)
	add_child(col)
	confirmed.connect(_pick)


## 打开：[param rows] 是 [[id, 名字] …]，挑中了调 [param on_pick]（参数是 id）
func open(title_text: String, rows: Array, on_pick: Callable) -> void:
	title = title_text
	_rows = rows
	_on_pick = on_pick
	_search.text = ""
	_fill()
	popup_centered()
	_search.grab_focus()


func _fill() -> void:
	_list.clear()
	var q := _search.text.strip_edges().to_lower()
	for row in _rows:
		var line := "%s　%s" % [String(row[0]), String(row[1])]
		if q == "" or line.to_lower().contains(q):
			_list.add_item(line)
			_list.set_item_metadata(_list.item_count - 1, String(row[0]))


## 现在列着几行（测试看）
func shown_count() -> int:
	return _list.item_count


func _pick() -> void:
	var sel := _list.get_selected_items()
	if sel.is_empty() or not _on_pick.is_valid():
		return
	_on_pick.call(String(_list.get_item_metadata(sel[0])))
