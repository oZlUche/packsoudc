## 188（作者 2026-10-17 17:29）：「前四张截图的文本都删掉。信仰说明的悬浮窗需要重新排版和设计字体颜色」。
## 背包面板不再写操作提示、地上说明、参战 / 可用格读数、信仰行；信仰窗 = 名字行 / 神赐 / 经验值来源 / 献祭，颜色全走模板
## （作者 2026-11-30 删了信力等级：名字行不写 Lv 与经验值，不挂进度条，神赐不分阶）
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")


static func _power(id: StringName, points: int) -> FaithPower:
	var p := FaithPower.new()
	p.points[String(id)] = points
	return p


static func run_faith_layout(t: TestCase) -> void:
	t.begin("188 · 信仰窗：名字行只写神名（不写 Lv / 经验值 / 进度条）；神赐全亮；不写括号注 / 背景 / 阈值 / 道具清单 / 机制说明")
	var defs := FaithDef.load_all()
	var brute: FaithDef = defs.get(&"brute", null)
	t.not_null(brute, "蛮神")
	if brute == null:
		return
	var full := FaithTooltip.describe_full(brute, _power(&"brute", 45))
	var head := Glossary.strip_bbcode(String(full["head"]))
	t.check(head.contains("蛮神") and not head.contains("Lv.") and not head.contains("45"), "名字行只有神名（%s）" % head)
	var text := Glossary.strip_bbcode(String(full["text"]))
	for word in ["阈值", "暴力与杀戮", "帝国", "这个信仰的道具", "休眠，只保留", "右键信物", "信力怎么涨", "Lv.", "阶"]:
		t.check(not text.contains(word), "不写「%s」" % word)
	t.check(not full.has("bar"), "没有进度条")
	var sections: Array = full["sections"]
	t.check(sections.size() == 3, "三段：神赐、经验值来源、献祭（%d）" % sections.size())
	t.check(not String(sections[0]).contains("[color=@dim]"), "神赐全亮（奉神即全部生效）")
	t.check(Glossary.strip_bbcode(String(sections[1])).begins_with("经验值来源"), "第二段经验值来源")
	t.check(Glossary.strip_bbcode(String(sections[2])).begins_with("献祭"), "第三段献祭")
	t.check(String(full["head"]).contains("[color=@faith]"), "神名是信仰色（257）")
	var hex := RegEx.create_from_string("\\[color=#")
	var leaks: Array[String] = []
	for id in defs:
		var f := FaithTooltip.describe_full(defs[id], _power(id, 100000))
		if hex.search(String(f["text"])) != null:
			leaks.append(String(id))
	t.check(leaks.is_empty(), "没有写死的十六进制色：%s" % "，".join(leaks))
	var hunt: FaithDef = defs.get(&"hunt", null)
	if hunt != null and hunt.perks.is_empty():
		t.check(Glossary.strip_bbcode(String(FaithTooltip.describe_full(hunt)["sections"][0])).begins_with("经验值来源"), "没有阶效果的狩猎之神：第一段就是经验值来源")
	t.check(FaithTooltip.describe_full(null).is_empty(), "没有信仰：不开窗")


static func frame_faith_window(t: TestCase, root: Window) -> void:
	t.begin("188 · 信仰窗：宽 360、各段之间虚线（作者 2026-11-30 删了信力等级：不再挂阶的进度条）；换别的窗信仰窗的件摘掉")
	var brute: FaithDef = FaithDef.load_all().get(&"brute", null)
	if brute == null:
		t.check(false, "蛮神")
		return
	var tip := HoverTip.new()
	root.add_child(tip)
	var full := FaithTooltip.describe_full(brute, _power(&"brute", 45))
	t.check(not full.has("bar"), "没有进度条数据")
	tip.show_faith(full, Vector2(100, 100))
	t.eq(tip._faith_parts.size(), 2 * ((full["sections"] as Array).size() - 1), "第一段之后每段一条虚线 + 一段")
	tip._refit()
	t.eq(tip._panel.body.custom_minimum_size.x, HoverTip.scaled(HoverTip.MAX_WIDTH), "宽 360（258：随字号档），不按内容收窄")
	tip.show_text("别的", Vector2(100, 100))
	t.check(tip._faith_parts.is_empty() and tip._panel.body.visible, "换别的窗：信仰窗的件都摘了")
	tip.show_faith({}, Vector2(100, 100))
	t.eq(tip.text(), "别的", "没有信仰：不开")
	tip.queue_free()


static func frame_panel_texts(t: TestCase, root: Window) -> void:
	t.begin("188 · 背包面板：找不到操作提示、地上说明、参战 / 可用格读数、停上去看、信仰行；顶出来的回话交给宿主")
	var c := CS._content()
	var s := CS._start(c, null)
	if s == null:
		t.check(false, "开不了局")
		return
	var panel: Control = (load("res://ui/game/inventory_panel.gd") as GDScript).new()
	var heard: Array[String] = []
	panel.hint_sink = func(text: String): heard.append(text)
	root.add_child(panel)
	panel.setup(s, UiPalette.cjk_font())
	var texts: Array[String] = []
	for n in panel.find_children("*", "Label", true, false):
		texts.append((n as Label).text)
	var joined := "\n".join(texts)
	for word in ["左键拖动", "地上（不限件数）", "参战", "可用格", "停上去看效果", "信仰：", "作战棋盘"]:
		t.check(not joined.contains(word), "没有「%s」" % word)
	panel._on_displaced([], false)
	t.eq(heard.size(), 1, "顶出来的话交给宿主")
	panel.queue_free()
