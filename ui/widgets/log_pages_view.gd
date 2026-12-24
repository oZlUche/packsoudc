## PAGES-01：图鉴「巡路员的日志」—— 五张主图各一行，收过的写正文，没收过的只写地图名；PAGES-02：收到挎包后多两行
extends ScrollContainer

const TITLE_FONT := 19
const TEXT_FONT := 19


func setup(flow: GameFlow) -> void:
	name = "LogPages"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 300
	var list := UiTheme.vbox(14)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(list)
	for row in rows(flow):
		var head := UiTheme.label(Label.new(), TITLE_FONT)
		head.text = row[0]
		list.add_child(head)
		if row[1] == "":
			continue
		var body := UiTheme.label(Label.new(), TEXT_FONT)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.text = row[1]
		list.add_child(body)


## 每行 [地图名, 正文]；没收过正文是空串
static func rows(flow: GameFlow) -> Array:
	var out := []
	for id: StringName in LogPages.listed(flow.meta):
		var chapter := flow.chapter_of(id)
		if chapter == null:
			continue
		var def: EventDef = flow.event_defs.get(LogPages.page_of(id), null)
		out.append([Names.of(chapter), def.text_for() if def != null and LogPages.found(flow.meta, id) else ""])
	return out
