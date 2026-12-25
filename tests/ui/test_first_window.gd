## 第一次打开时的说明窗（[FirstWindow]）：每条有页、有中英文；每个存档一次；关了提示不出；营地里各页、小题册开放时
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "first_window"


static func run_rows(t: TestCase) -> void:
	t.begin("说明窗 · 每条都有百科页、中英文，不长；一句话提示也都翻得到百科页")
	var ids := {}
	for h in GameFlow.load_help_pages():
		ids[String(h.id)] = true
	for id: StringName in FirstWindow.rows():
		var row: Dictionary = FirstWindow.rows()[id]
		t.check(ids.has(String(row["page"])), "%s 的页 %s" % [id, row["page"]])
		var zh := TextTemplate.strip_bbcode(TextTemplate.render(row["text"]))
		t.check(zh != "" and zh.length() <= 110 and String(row["texts"]["en"]) != "", "%s 中英文都有，%d 个字" % [id, zh.length()])
	var ruled := preload("res://ui/game/map_screen.gd").RULE_PAGES
	for id: StringName in ruled:
		t.check(ids.has(ruled[id]) and not FirstWindow.rows().has(id), "%s 的规则卡翻得到百科页，不再另开说明窗" % id)
	for id: StringName in FirstMetNote.lines():
		t.check(ids.has(FirstMetNote.page_of(FirstMetNote.lines()[id])), "%s 翻得到百科页" % id)


static func _flow() -> GameFlow:
	var f := S.flow(TestSupport.load_content("free_mode"), PREFIX)
	f.help_pages = GameFlow.load_help_pages()
	return f


static func frame_once(t: TestCase, root: Window) -> void:
	t.begin("说明窗 · 一扇一扇来，每个存档一次，存读以后不再来；关了提示不出")
	var f := _flow()
	var host := Control.new()
	host.size = Vector2(1280, 720)
	root.add_child(host)
	var went := [0]
	var win := FirstWindow.offer(host, f, &"puzzle_book", ["去", func() -> void: went[0] += 1])
	t.check(win != null and FirstWindow.showing(), "开了")
	t.check(FirstWindow.offer(host, f, &"smithy") == null, "正开着一扇，另一扇等下次")
	win.key("去").pressed.emit()
	t.check(went[0] == 1 and not FirstWindow.showing(), "点了就关，去那里")
	f.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta_rules, f.tech_defs)
	t.check(FirstWindow.offer(host, f, &"puzzle_book") == null, "说过了")
	f.settings.first_hints = false
	t.check(FirstWindow.offer(host, f, &"smithy") == null and FirstWindow.offer(host, f, &"没有这条") == null, "关了提示、没有这一条")
	host.queue_free()
	S.cleanup(PREFIX)
