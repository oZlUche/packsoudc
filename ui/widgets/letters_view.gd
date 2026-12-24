## LETTER-01：图鉴「守夜人的信」—— 来过的信按先后排，下面写着自己怎么回的
extends ScrollContainer

const TEXT_FONT := 19

var _flow: GameFlow = null
var _list: VBoxContainer = null


func setup(flow: GameFlow) -> void:
	_flow = flow
	name = "WatchLetters"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 300
	_list = UiTheme.vbox(22)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_list)
	refresh()


func refresh() -> void:
	UiTheme.clear_children(_list)
	for row in rows(_flow.meta):
		var one := UiTheme.vbox(8)
		_list.add_child(one)
		one.add_child(_line(row[0], HORIZONTAL_ALIGNMENT_LEFT))
		if row[1] != "":
			one.add_child(_line(row[1], HORIZONTAL_ALIGNMENT_RIGHT))
		one.add_child(HSeparator.new())


func _line(text: String, side: HorizontalAlignment) -> Label:
	var l := UiTheme.label(Label.new(), TEXT_FONT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = side
	l.text = text
	return l


## 每行 [信, 自己的回信]；没回的回信是空串
static func rows(meta: MetaState) -> Array:
	var out := []
	var said := WatchLetters.said(meta)
	for i in WatchLetters.came(meta):
		out.append([WatchLetters.text_of(meta, i), WatchLetters.replies_of(i)[int(said[i])] if i < said.size() else ""])
	return out
